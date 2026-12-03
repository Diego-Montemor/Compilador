# Compilador

## Base para funções

O léxico reconhece `fn`, `fimfn`, `retorne` e `T_NOME_FN`. Este último
consome o nome e o `(` colado, guardando apenas o nome em `atomo`.
As regras de declaração e chamada devem salvar esse nome antes de ler
parâmetros ou argumentos e não devem exigir outro `T_ABRE` após `T_NOME_FN`.
A declaração de funções, os escopos e os retornos estão implementados.
A análise de chamadas na linguagem fica para a Pessoa 2.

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

## Declaração e retorno de funções

As funções ficam depois das variáveis globais e antes do `inicio` principal.
Cada parâmetro e cada variável local usa seu próprio tipo, sem vírgulas:

```text
programa teste
fn inteiro quadrado(inteiro a)
    inteiro resultado
    resultado <- a * a
    retorne resultado
fimfn
inicio
    escreva 0
fimprograma
```

A assinatura é registrada ao fechar os parâmetros, antes do corpo, para
permitir chamadas recursivas quando a análise de chamadas for integrada.
Parâmetros e locais podem esconder globais; nomes repetidos dentro do mesmo
escopo são rejeitados. Ao terminar a função, somente seus símbolos saem da
tabela, mantendo globais e assinaturas.

Com `n` parâmetros, o parâmetro de índice `i` (começando em zero) fica em
`i - n - 2`, o resultado em `-(n + 3)` e os locais começam em `0`.
O chamador deve reservar o resultado antes de empilhar os argumentos na
ordem da declaração. Cada retorno armazena o resultado, desaloca os locais
e emite `RTSP n`. O salto inicial pula todos os corpos das funções.

O compilador exige retorno em todos os caminhos: um `retorne` na sequência
ou uma seleção cujos dois ramos retornam. Laços não contam como garantia
de retorno; nesse caso, mantenha um retorno após o laço.

O teste pedido está em `testes/quadrado.simples`. Para compilar e verificar
o código gerado:

```bash
make
./simples testes/quadrado.simples
cat testes/quadrado.mvs
```

O corpo de `quadrado` deve conter duas instruções `CRVL -3`, seguidas de
`MULT`, `ARZL -4` e `RTSP 1`. O bloco principal apenas escreve `0`, sem
chamar a função.
