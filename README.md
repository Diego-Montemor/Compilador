# Compilador

## Base para funções

O léxico reconhece `fn`, `fimfn`, `retorne` e `T_NOME_FN`. Este último
consome o nome e o `(` colado, guardando apenas o nome em `atomo`.
As regras de declaração e chamada salvam esse nome antes de ler
parâmetros ou argumentos; o `(` já é consumido pelo token `T_NOME_FN`.
Estão implementados declaração, escopos, retornos, chamadas em expressões,
chamadas aninhadas e recursão direta, com parâmetros passados por valor.

As assinaturas ficam na tabela `assinaturas`, em `utils.c`, separada das
variáveis. Cada `AssinaturaFuncao` guarda nome, tipo de retorno (`INT` ou
`LOG`), rótulo numérico, quantidade e tipos dos parâmetros na ordem da
declaração. Os limites são `MAX_FUNCOES` e `MAX_PARAMETROS`.

- `registra_funcao(&assinatura)` copia a assinatura completa e retorna seu
  índice. Rejeita nome inválido, função duplicada, tabela cheia e tipos ou
  quantidade de parâmetros inválidos, usando `yyerror`.
- `busca_funcao(nome)` retorna o índice ou `-1` quando a função não existe.
  Uma chamada a função não declarada gera erro.
- A declaração atribui o rótulo usando `++rotulo` do sintático, preenche os
  parâmetros em ordem e registra a assinatura antes do corpo.
- A chamada consulta a assinatura para conferir quantidade e tipos dos
  argumentos, obter o tipo de retorno e o rótulo de destino.

Para recompilar e regenerar os arquivos do Flex/Bison, execute `make`.

## Declaração e retorno de funções

As funções ficam depois das variáveis globais e antes do `inicio` principal.
Cada parâmetro usa seu próprio tipo, sem vírgulas. Variáveis locais são
declaradas antes do `inicio` da função e podem ser agrupadas por tipo:

```text
programa teste
fn inteiro quadrado(inteiro a)
    inteiro resultado
inicio
    resultado <- a * a
    retorne resultado
fimfn
inicio
    escreva quadrado(5)
fimprograma
```

A assinatura é registrada ao fechar os parâmetros, antes do corpo, para
permitir chamadas recursivas. Outras funções devem ser declaradas antes de
serem usadas. Argumentos são separados por espaço, por exemplo `maior(10 20)`.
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

O teste da declaração está em `testes/quadrado.simples`. Para compilar e
verificar o código gerado:

```bash
make
./simples testes/quadrado.simples
cat testes/quadrado.mvs
```

O corpo de `quadrado` deve conter duas instruções `CRVL -3`, seguidas de
`MULT`, `ARZL -4` e `RTSP 1`. O bloco principal apenas escreve `0`, sem
chamar a função.

## Verificação do trabalho completo

Os quatro programas do PDF estão em `testes/exemplo1.simples` até
`testes/exemplo4.simples`. A suíte compara as traduções com o enunciado,
permitindo apenas diferenças na numeração dos rótulos, e executa os
programas na MVS. Também verifica tipos e quantidade de argumentos,
passagem por valor, escopos, retornos, erros e compilação somente com os
quatro arquivos de entrega:

```bash
python3 testes/testa_trabalho.py
```

Os testes usam uma pasta temporária e exigem Python 3, Flex, Bison e GCC.
`make limpa` remove os arquivos gerados; `make limpar` é um alias mantido
para compatibilidade. O léxico gerado é incluído pelo sintático, permitindo
o comando `gcc sintatico.c -o simples` do modelo do enunciado.

## Entrega

O arquivo `entrega.zip` contém a pasta `Compilador` com somente `lexico.l`,
`sintatico.y`, `utils.c` e `makefile`, conforme solicitado. Depois de alterar
os fontes, regenere o ZIP antes de enviar.
