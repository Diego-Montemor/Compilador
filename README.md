# Compilador

## Base para funções

O léxico reconhece `fn`, `fimfn`, `retorne` e `T_NOME_FN`. Este último
consome o nome e o `(` colado, guardando apenas o nome em `atomo`.
As regras de declaração e chamada devem salvar esse nome antes de ler
parâmetros ou argumentos e não devem exigir outro `T_ABRE` após `T_NOME_FN`.
A gramática de funções e a geração de código para chamadas e retornos
ficam para a próxima etapa.

As assinaturas ficam na tabela `assinaturas`, em `utils.c`, separada das
variáveis. Cada `AssinaturaFuncao` guarda nome, tipo de retorno (`INT` ou
`LOG`), rótulo numérico, quantidade e tipos dos parâmetros na ordem da
declaração. Os limites são `MAX_FUNCOES` e `MAX_PARAMETROS`.

- `registra_funcao(&assinatura)` copia a assinatura completa e retorna seu
  índice. Rejeita nome inválido, função duplicada, tabela cheia e tipos ou
  quantidade de parâmetros inválidos, usando `yyerror`.
- `busca_funcao(nome)` retorna o índice ou `-1` quando a função não existe.
  Quem implementa a chamada trata esse resultado antes de acessar a tabela.
- Quem implementa a declaração atribui o rótulo usando `++rotulo` do
  sintático, preenche os parâmetros em ordem e registra a assinatura.
- Quem implementa a chamada consulta a assinatura para conferir quantidade
  e tipos dos argumentos, obter o tipo de retorno e o rótulo de destino.

Para recompilar e regenerar os arquivos do Flex/Bison, execute `make`.
