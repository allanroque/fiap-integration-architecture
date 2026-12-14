# Integration Architecture and Connectors — contrato de integração do ERP

MBA em IA · FIAP · Lab hands-on da Aula 1 · entrega individual (09/12/2026)

Contrato de integração, em JSON (OpenAPI 3.0.3), de 4 funcionalidades novas para o ERP de exemplo da disciplina.

- **Entrega:** [contrato-erp.json](contrato-erp.json)
- **Referência (ERP do professor):** <https://github.com/op1154/integration> — hoje só tem Pedidos, em `/api/orders`

> Trabalho seguinte da disciplina: [Integração com GraphQL para criar pedidos](graphql-pedidos/).

## O que foi pedido

Lab "Do formato de dados ao contrato de integração":

- Contrato em **JSON** de **4 funcionalidades novas** para o ERP.
- **3 verbos de ação** (GET, POST, PUT, DELETE) em cada funcionalidade.
- Seguir o caminho da aula: formato da mensagem → tipo de comunicação → interface → contrato.
- Avaliação: clareza do contrato, coerência entre as decisões e tratamento explícito de erros.

## O que foi construído

Quatro cadastros simples, no mesmo nível do `/api/orders` do professor. São 19 operações.

| Funcionalidade | Caminho | Verbos | Campos de entrada |
|---|---|---|---|
| Clientes | `/api/clientes` | GET, POST, PUT, DELETE | `nome`, `documento`, `email` |
| Produtos | `/api/produtos` | GET, POST, PUT, DELETE | `sku`, `nome`, `valorUnitario`, `idFornecedor` |
| Fornecedores | `/api/fornecedores` | GET, POST, PUT, DELETE | `nome`, `documento`, `email` |
| Estoque | `/api/estoques` | GET, PUT, POST | `saldo` · na movimentação: `tipo`, `quantidade`, `motivo` |

Na resposta, o ERP acrescenta o `id` e as datas (`dataCriacao`, `dataAtualizacao`).

**Como se liga ao pedido do ERP:** `customerName` passa a vir de Clientes, `productName` de Produtos, e `quantity` vira uma saída no Estoque (saldo 48, saída de 2, saldo 46). Se a saída for maior que o saldo, a resposta é 409.

## Decisões (as 4 etapas do lab)

| Etapa | Decisão | Por quê |
|---|---|---|
| 1. Formato da mensagem | JSON em UTF-8 | É o formato do ERP |
| 2. Tipo de comunicação | Síncrona (requisição e resposta) | Cadastro e saldo precisam de resposta na hora |
| 3. Interface | REST | A URL diz o recurso; o verbo diz a ação |
| 4. Contrato | OpenAPI 3.0.3 em JSON | Mesmo formato do Swagger do ERP |

**Segurança:** chave de API no cabeçalho `X-API-Key` — a opção simples vista em aula, para uso interno e baixo risco.

## Nomenclatura

- Nomes em português, sem acento nem cedilha (`movimentacoes`, `dataCriacao`).
- URL: substantivo no plural, minúsculas, nunca verbo — `/api/produtos`.
- Campos em camelCase: `id` é a chave do próprio registro; `idProduto` e `idFornecedor` apontam para outro.
- `operationId` = verbo + recurso: `listarClientes`, `buscarProduto`, `criarMovimentacao`.
- Cada palavra significa uma coisa só: `quantidade` é quanto entra ou sai; `saldo` é quanto há no estoque.

## Erros

Todo erro devolve o mesmo corpo: `{ "codigo": "...", "mensagem": "...", "campo": "..." }`.

| Status | `codigo` | Quando |
|---|---|---|
| 400 | `ERRO_VALIDACAO` | Campo ausente, tipo errado ou valor fora do limite |
| 401 | `NAO_AUTORIZADO` | Sem `X-API-Key` |
| 404 | `NAO_ENCONTRADO` | O id da URL não existe |
| 409 | `DOCUMENTO_DUPLICADO`, `SKU_DUPLICADO`, `SALDO_INSUFICIENTE`, `PRODUTO_COM_ESTOQUE`, `FORNECEDOR_COM_PRODUTOS` | Requisição certa que esbarra em uma regra do negócio |
| 500 | `ERRO_INTERNO` | Falha inesperada do ERP |

## Como testar

**Ver o contrato desenhado:** abra <https://editor.swagger.io>, File → Import file, e escolha `contrato-erp.json`.

**Validar a estrutura:**

```bash
npx --yes @redocly/cli lint contrato-erp.json
```

**Simular a API:** em um terminal, suba o servidor simulado; em outro, rode os testes.

```bash
npx --yes @stoplight/prism-cli mock contrato-erp.json
```

```bash
bash testar.sh
```

No simulador, qualquer valor no cabeçalho `X-API-Key` é aceito (ex.: `X-API-Key: chave-de-teste`). Ele devolve os exemplos escritos no contrato; não há implementação por trás, que não faz parte deste lab.

**Resultado em 07/12/2026:** contrato válido no linter (2 avisos de estilo) e 36 de 36 chamadas aprovadas no simulador.

## Arquivos

| Arquivo | O que é |
|---|---|
| [contrato-erp.json](contrato-erp.json) | A entrega: o contrato OpenAPI em JSON |
| [testar.sh](testar.sh) | 36 chamadas que conferem as 19 operações e os 9 códigos de erro |
