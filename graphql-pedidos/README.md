# Integração com GraphQL para criar pedidos

MBA em IA · FIAP · Integration Architecture and Connectors · trabalho individual (14/12/2026)

- **Entrega:** [pedidos_graphql.ipynb](pedidos_graphql.ipynb)
- **Código da aula, usado como base:** `Strawberry_MCP.ipynb`, em <https://github.com/op1154/integration>

## O que foi pedido

"Criar uma integração com GraphQL para criar pedidos": alterar o código da aula feito com GraphQL e ngrok, usando os clientes e os pedidos em memória dados no enunciado.

## O que mudou em relação ao código da aula

| Na aula | Neste trabalho |
|---|---|
| `DB_ALUNOS` | `DB_CLIENTES` e `DB_PEDIDOS` |
| Tipo `Aluno` | Tipos `Cliente` e `Pedido`; o cliente tem o campo `pedidos` |
| `aluno`, `alunos`, `totalAlunos` | `cliente`, `clientes`, `pedido`, `pedidos`, `totalPedidos` |
| `criarAluno` | `criarPedido`, com validação |
| Túnel ngrok | Mantido, com o mesmo segredo `NGROK_TOKEN` |
| REST e MCP | Ficaram de fora: o trabalho pede a integração em GraphQL |

## Schema

```graphql
type Cliente {
  id: String!
  nome: String!
  idade: Int!
  pedidos: [Pedido!]!
}

type Pedido {
  id: String!
  produto: String!
  valor: Float!
  clienteid: String!
}

type Query {
  cliente(id: String!): Cliente
  clientes: [Cliente!]!
  pedido(id: String!): Pedido
  pedidos: [Pedido!]!
  totalPedidos: Int!
}

type Mutation {
  criarPedido(produto: String!, valor: Float!, clienteid: String!): Pedido!
}
```

`criarPedido` recusa cliente que não existe, produto vazio e valor zero ou negativo. O erro volta no campo `errors` da resposta, com HTTP 200, como visto em aula.

## Como rodar

1. Abra o notebook no Google Colab: <https://colab.research.google.com/github/allanroque/fiap-integration-architecture/blob/main/graphql-pedidos/pedidos_graphql.ipynb> (ou File → Upload notebook).
2. No menu lateral, em Secrets (ícone de chave), crie `NGROK_TOKEN` com o seu token do ngrok e libere o acesso ao notebook.
3. Execute as células na ordem (Runtime → Run all).
4. Abra o link do painel GraphiQL que a célula do ngrok imprime e cole as consultas da última seção do notebook.

## Exemplo de integração (extra)

A seção 5 do notebook não é pedida no enunciado. Ela segue o cliente GraphQL mostrado em aula: um cliente Python chama as rotinas por `POST /graphql` e, na última chamada, mostra um erro tratado (cliente inexistente), que volta em `errors`.

## Evidências

Quatro prints do painel GraphiQL, aberto pelo endereço do ngrok, enviados no Portal junto com o notebook:

1. Listar clientes
2. Listar pedidos
3. Criar pedido
4. Validar o pedido criado

## Testes (14/12/2026)

- **No Colab:** o túnel ngrok foi aberto e as quatro consultas acima foram executadas pelo painel GraphiQL, no endereço público.
- **Fora do Colab:** as células de código foram executadas, menos a do `pip` e a do ngrok, com Python 3.12, strawberry-graphql 0.345, FastAPI 0.168 e uvicorn 0.56. As 20 conferências passaram: consultas, criação de pedido, os quatro erros tratados, o painel GraphiQL e o reinício do servidor.
