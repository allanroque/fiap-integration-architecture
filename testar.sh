#!/usr/bin/env bash
# Testa o contrato-erp.json contra o servidor simulado (Prism).
#
#   Terminal 1:  npx --yes @stoplight/prism-cli mock contrato-erp.json
#   Terminal 2:  bash testar.sh
#
# O Prism responde com os exemplos do contrato. Erros que dependem de dados
# (409, 404, 500) são pedidos com o cabeçalho "Prefer: code=...".

BASE="${1:-http://127.0.0.1:4010}"
CHAVE="X-API-Key: chave-de-teste"
JSON="Content-Type: application/json"
ok=0
falhou=0

if ! curl -s -o /dev/null "$BASE/api/clientes"; then
  echo "Não consegui falar com $BASE. O Prism está rodando no outro terminal?"
  exit 2
fi

# testar "descrição" status_esperado "trecho esperado no corpo" argumentos-do-curl...
testar() {
  local descricao="$1" esperado="$2" trecho="$3"
  shift 3
  local saida status corpo
  saida=$(curl -s -w '\n%{http_code}' "$@")
  status="${saida##*$'\n'}"
  corpo="${saida%$'\n'*}"
  if [ "$status" = "$esperado" ] && { [ -z "$trecho" ] || grep -Eq -- "$trecho" <<<"$corpo"; }; then
    printf 'OK      %s  %s\n' "$status" "$descricao"
    ok=$((ok + 1))
  else
    printf 'FALHOU  %s  %s  (esperava %s com: %s)\n        %s\n' "$status" "$descricao" "$esperado" "$trecho" "$corpo"
    falhou=$((falhou + 1))
  fi
}

echo "== Segurança"
testar "GET /api/clientes sem X-API-Key"               401 'NAO_AUTORIZADO'  "$BASE/api/clientes"

echo "== Clientes"
testar "GET /api/clientes"                             200 'Maria Souza'     -H "$CHAVE" "$BASE/api/clientes"
testar "GET /api/clientes/1"                           200 '"id": *1'        -H "$CHAVE" "$BASE/api/clientes/1"
testar "POST /api/clientes (válido)"                   201 '"id": *1'        -H "$CHAVE" -H "$JSON" -X POST "$BASE/api/clientes" \
  -d '{"nome":"Maria Souza","documento":"12345678909","email":"maria.souza@example.com"}'
testar "POST /api/clientes sem nome"                   400 'ERRO_VALIDACAO'  -H "$CHAVE" -H "$JSON" -X POST "$BASE/api/clientes" \
  -d '{"documento":"12345678909","email":"maria.souza@example.com"}'
testar "POST /api/clientes com documento pontuado"     400 'ERRO_VALIDACAO'  -H "$CHAVE" -H "$JSON" -X POST "$BASE/api/clientes" \
  -d '{"nome":"Maria Souza","documento":"123.456.789-09","email":"maria.souza@example.com"}'
testar "POST /api/clientes documento repetido"         409 'DOCUMENTO_DUPLICADO' -H "$CHAVE" -H "$JSON" -H "Prefer: code=409" -X POST "$BASE/api/clientes" \
  -d '{"nome":"Maria Souza","documento":"12345678909","email":"maria.souza@example.com"}'
testar "PUT /api/clientes/1"                           200 'Maria Souza Lima' -H "$CHAVE" -H "$JSON" -X PUT "$BASE/api/clientes/1" \
  -d '{"nome":"Maria Souza Lima","documento":"12345678909","email":"maria.lima@example.com"}'
testar "GET /api/clientes/99 (não existe)"             404 'NAO_ENCONTRADO'  -H "$CHAVE" -H "Prefer: code=404" "$BASE/api/clientes/99"
testar "DELETE /api/clientes/1"                        204 ''                -H "$CHAVE" -X DELETE "$BASE/api/clientes/1"

echo "== Produtos"
testar "GET /api/produtos"                             200 'TEC-001'         -H "$CHAVE" "$BASE/api/produtos"
testar "GET /api/produtos/1"                           200 '"valorUnitario": *160' -H "$CHAVE" "$BASE/api/produtos/1"
testar "POST /api/produtos (válido)"                   201 'Teclado'         -H "$CHAVE" -H "$JSON" -X POST "$BASE/api/produtos" \
  -d '{"sku":"TEC-001","nome":"Teclado Mecânico","valorUnitario":160.00,"idFornecedor":1}'
testar "POST /api/produtos com valorUnitario 0"        400 'ERRO_VALIDACAO'  -H "$CHAVE" -H "$JSON" -X POST "$BASE/api/produtos" \
  -d '{"sku":"TEC-001","nome":"Teclado Mecânico","valorUnitario":0,"idFornecedor":1}'
testar "POST /api/produtos SKU repetido"               409 'SKU_DUPLICADO'   -H "$CHAVE" -H "$JSON" -H "Prefer: code=409" -X POST "$BASE/api/produtos" \
  -d '{"sku":"TEC-001","nome":"Teclado Mecânico","valorUnitario":160.00,"idFornecedor":1}'
testar "PUT /api/produtos/1 (novo valor)"              200 '"valorUnitario": *175' -H "$CHAVE" -H "$JSON" -X PUT "$BASE/api/produtos/1" \
  -d '{"sku":"TEC-001","nome":"Teclado Mecânico","valorUnitario":175.00,"idFornecedor":1}'
testar "DELETE /api/produtos/1 com saldo"              409 'PRODUTO_COM_ESTOQUE' -H "$CHAVE" -H "Prefer: code=409" -X DELETE "$BASE/api/produtos/1"
testar "DELETE /api/produtos/2"                        204 ''                -H "$CHAVE" -X DELETE "$BASE/api/produtos/2"

echo "== Fornecedores"
testar "GET /api/fornecedores"                         200 'Distribuidora'   -H "$CHAVE" "$BASE/api/fornecedores"
testar "GET /api/fornecedores/1"                       200 '11444777000161'  -H "$CHAVE" "$BASE/api/fornecedores/1"
testar "POST /api/fornecedores (válido)"               201 '"id": *1'        -H "$CHAVE" -H "$JSON" -X POST "$BASE/api/fornecedores" \
  -d '{"nome":"Distribuidora Teclas Ltda","documento":"11444777000161","email":"vendas@teclas.example.com"}'
testar "POST /api/fornecedores com campo a mais"       400 'ERRO_VALIDACAO'  -H "$CHAVE" -H "$JSON" -X POST "$BASE/api/fornecedores" \
  -d '{"nome":"Distribuidora Teclas Ltda","documento":"11444777000161","email":"vendas@teclas.example.com","telefone":"1199999"}'
testar "PUT /api/fornecedores/1"                       200 'pedidos@teclas'  -H "$CHAVE" -H "$JSON" -X PUT "$BASE/api/fornecedores/1" \
  -d '{"nome":"Distribuidora Teclas Ltda","documento":"11444777000161","email":"pedidos@teclas.example.com"}'
testar "DELETE /api/fornecedores/1 com produtos"       409 'FORNECEDOR_COM_PRODUTOS' -H "$CHAVE" -H "Prefer: code=409" -X DELETE "$BASE/api/fornecedores/1"
testar "DELETE /api/fornecedores/2"                    204 ''                -H "$CHAVE" -X DELETE "$BASE/api/fornecedores/2"

echo "== Estoque"
testar "GET /api/estoques"                             200 '"saldo": *48'    -H "$CHAVE" "$BASE/api/estoques"
testar "GET /api/estoques/1"                           200 '"saldo": *48'    -H "$CHAVE" "$BASE/api/estoques/1"
testar "PUT /api/estoques/1 (inventário)"              200 '"saldo": *50'    -H "$CHAVE" -H "$JSON" -X PUT "$BASE/api/estoques/1" \
  -d '{"saldo":50}'
testar "PUT /api/estoques/1 com saldo negativo"        400 'ERRO_VALIDACAO'  -H "$CHAVE" -H "$JSON" -X PUT "$BASE/api/estoques/1" \
  -d '{"saldo":-1}'
testar "POST movimentacoes (saída de 2)"               201 '"saldo": *46'    -H "$CHAVE" -H "$JSON" -X POST "$BASE/api/estoques/1/movimentacoes" \
  -d '{"tipo":"Saida","quantidade":2,"motivo":"Venda do pedido 15"}'
testar "POST movimentacoes com quantidade 0"           400 'ERRO_VALIDACAO'  -H "$CHAVE" -H "$JSON" -X POST "$BASE/api/estoques/1/movimentacoes" \
  -d '{"tipo":"Saida","quantidade":0,"motivo":"Venda do pedido 15"}'
testar "POST movimentacoes com tipo inválido"          400 'ERRO_VALIDACAO'  -H "$CHAVE" -H "$JSON" -X POST "$BASE/api/estoques/1/movimentacoes" \
  -d '{"tipo":"Transferencia","quantidade":2,"motivo":"Teste"}'
testar "POST movimentacoes maior que o saldo"          409 'SALDO_INSUFICIENTE' -H "$CHAVE" -H "$JSON" -H "Prefer: code=409" -X POST "$BASE/api/estoques/1/movimentacoes" \
  -d '{"tipo":"Saida","quantidade":60,"motivo":"Venda do pedido 16"}'
testar "GET /api/estoques/99 (não existe)"             404 'NAO_ENCONTRADO'  -H "$CHAVE" -H "Prefer: code=404" "$BASE/api/estoques/99"
testar "GET /api/estoques/1 com falha do ERP"          500 'ERRO_INTERNO'    -H "$CHAVE" -H "Prefer: code=500" "$BASE/api/estoques/1"
testar "DELETE /api/estoques/1 (verbo que não existe)" 405 ''                -H "$CHAVE" -X DELETE "$BASE/api/estoques/1"

echo
echo "Resultado: $ok passaram, $falhou falharam."
[ "$falhou" -eq 0 ]
