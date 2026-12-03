/*+−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−
 | UNIFAL − Universidade Federal de Alfenas.
 | BACHARELADO EM CIENCIA DA COMPUTACAO.
 | Trabalho..: Funcao com retorno
 | Disciplina: Teoria de Linguagens e Compiladores
 | Professor.: Luiz Eduardo da Silva
 | Aluno.....: Diego Vianna Leite Montemor (2025.1.08.023) && Pedro Ferreira Prado (2025.1.08.028)
 | Data......: 03/12/2026
 +−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−*/

%{
#include "sintatico.h"
void yyerror(const char *);
int nlinha = 1;
char atomo[30];
%}

identificador [a-zA-Z]([a-zA-Z]|[0-9])*
numero [0-9]+
espaco [ \t]+
novalinha [\n]



%%
programa          { return T_PROG; }
inicio            { return T_INICIO; }
fimprograma       { return T_FIM; }
leia              { return T_LEIA; }
escreva           { return T_ESCREVA; }
se                { return T_SE; }
entao             { return T_ENTAO; }
senao             { return T_SENAO; }
fimse             { return T_FIMSE; }
enquanto          { return T_ENQTO; }
faca              { return T_FACA; }
fimenquanto       { return T_FIMENQTO; }
fn                { return T_FN; }
fimfn             { return T_FIMFN; }
retorne           { return T_RETORNE; }

inteiro           { return T_INTEIRO; }
logico            { return T_LOGICO; }

V                 { return T_V; }
F                 { return T_F; }

"+"               { return T_MAIS; }
"-"               { return T_MENOS; }
"*"               { return T_VEZES; }
div               { return T_DIV; }
">"               { return T_MAIOR; }
"<"               { return T_MENOR; }
"="               { return T_IGUAL; }
e                 { return T_E; }
ou                { return T_OU; }
nao               { return T_NAO; }
"<-"              { return T_ATRIB; }
"("               { return T_ABRE; }
")"               { return T_FECHA; }

{identificador}"(" {
  int tamanho = yyleng - 1;

  if (tamanho >= sizeof(atomo))
      yyerror("Nome de função muito longo");
  memcpy(atomo, yytext, tamanho);
  atomo[tamanho] = '\0';
  return T_NOME_FN;
}
{identificador}   { strcpy(atomo, yytext); return T_IDENTIF; }
{numero}          { strcpy(atomo, yytext); return T_NUMERO; }
{espaco}          { /*não faz nada*/ }
{novalinha}       { nlinha++; }

.                 { 
                    char msg[100];
                    sprintf(msg, " simbolo %s desconhecido!", yytext);
                    yyerror(msg); 
                  }
%%

int yywrap() {
  return 1;
}