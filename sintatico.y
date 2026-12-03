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
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "utils.c"

int yylex();
void yyerror(const char *);
extern FILE *yyin, *yyout;
extern int nlinha;
extern char atomo[30];
int contavar = 0;
int rotulo = 0;
int tipo;
#define DEBUG(x)

AssinaturaFuncao assinatura_atual;
int funcao_ativa = -1;
int quantidade_locais = 0;
int rotulo_principal;

%}

%token T_PROG
%token T_INICIO
%token T_FIM
%token T_IDENTIF
%token T_LEIA
%token T_ESCREVA
%token T_ENQTO
%token T_FACA
%token T_FIMENQTO
%token T_SE 
%token T_ENTAO
%token T_SENAO
%token T_FIMSE
%token T_ATRIB
%token T_VEZES
%token T_DIV
%token T_MAIS
%token T_MENOS
%token T_MAIOR
%token T_MENOR
%token T_IGUAL
%token T_E 
%token T_OU
%token T_V 
%token T_F 
%token T_NUMERO
%token T_NAO 
%token T_ABRE
%token T_FECHA
%token T_LOGICO
%token T_INTEIRO
%token T_FN
%token T_FIMFN
%token T_RETORNE
%token T_NOME_FN

%define parse.error custom

%left T_E T_OU
%left T_IGUAL
%left T_MAIOR T_MENOR
%left T_MAIS T_MENOS
%left T_VEZES T_DIV

%%
programa
    : cabecalho 
        { fprintf(yyout,"\tINPP\n"); }
      variaveis 
        {
            DEBUG(mostratabela();)
            DEBUG(mostrapilha();)
            empilha(contavar, 'c');
            if (contavar > 0) {   
                fprintf(yyout,"\tAMEM\t%d\n",contavar); 
            }
            rotulo_principal = ++rotulo;
            fprintf(yyout,"\tDSVS\tL%d\n",rotulo_principal);
        }
      funcoes
        {
            fprintf(yyout,"L%d\tNADA\n",rotulo_principal);
        }
      T_INICIO lista_comandos T_FIM
        { 
            int conta = desempilha('c');
            if (conta > 0)
                fprintf(yyout,"\tDMEM\t%d\n", conta);
            fprintf(yyout,"\tFIMP\n"); 
            }
    ;

cabecalho
    : T_PROG T_IDENTIF
    ;

variaveis
    : /* vazio */
    | declaracao_variaveis
    ;

declaracao_variaveis
    : tipo lista_variaveis declaracao_variaveis
    | tipo lista_variaveis
    ;

tipo
    : T_LOGICO
        { tipo = LOG; }
    | T_INTEIRO
        { tipo = INT; }
    ;

lista_variaveis
    : lista_variaveis variavel
    | variavel
    ;

variavel
    : T_IDENTIF
        {
            strcpy(elementab.nome, atomo);
            elementab.tipo = tipo;
            elementab.local = funcao_ativa != -1;
            elementab.end = elementab.local ? quantidade_locais : contavar;
            inseresimbolos(elementab);
            if (elementab.local)
                quantidade_locais++;
            else
                contavar++;
        }
    ;

funcoes
    : /* vazio */
    | funcoes declaracao_funcao
    ;

declaracao_funcao
    : T_FN tipo T_NOME_FN
        {
            assinatura_atual = (AssinaturaFuncao){0};
            strcpy(assinatura_atual.nome, atomo);
            assinatura_atual.tipo_retorno = tipo;
            assinatura_atual.rotulo = ++rotulo;
            quantidade_locais = 0;
            abre_escopo_funcao();
        }
      parametros T_FECHA
        {
            int n = assinatura_atual.quantidade_parametros;
            for (int i = 0; i < n; i++)
                tabsimb[inicio_escopo + i].end = i - n - 2;

            /* A assinatura fica disponível antes de compilar o corpo. */
            funcao_ativa = registra_funcao(&assinatura_atual);
            fprintf(yyout,"L%d\tENSP\n",assinatura_atual.rotulo);
        }
      variaveis
        {
            if (quantidade_locais > 0)
                fprintf(yyout,"\tAMEM\t%d\n",quantidade_locais);
        }
      T_INICIO lista_comandos[corpo] T_FIMFN
        {
            if (!$corpo)
                yyerror("Função pode terminar sem retorne");
            fecha_escopo_funcao();
            funcao_ativa = -1;
            quantidade_locais = 0;
        }
    ;

parametros
    : /* vazio */
    | lista_parametros
    ;

lista_parametros
    : parametro
    | lista_parametros parametro
    ;

parametro
    : tipo T_IDENTIF
        {
            int n = assinatura_atual.quantidade_parametros;
            if (n >= MAX_PARAMETROS)
                yyerror("Quantidade de parâmetros excedida");

            assinatura_atual.tipos_parametros[n] = tipo;
            strcpy(elementab.nome, atomo);
            elementab.tipo = tipo;
            elementab.end = 0; /* Ajustado ao fechar a lista de parâmetros. */
            elementab.local = 1;
            inseresimbolos(elementab);
            assinatura_atual.quantidade_parametros++;
        }
    ;

/* O valor semântico indica se a sequência garante um retorno. */
lista_comandos
    : /* vazio */ { $$ = 0; }
    | comando lista_comandos
        { $$ = $1 || $2; }
    ;

comando
    : leitura    { $$ = 0; }
    | escrita    { $$ = 0; }
    | repeticao  { $$ = 0; }
    | selecao    { $$ = $1; }
    | atribuicao { $$ = 0; }
    | retorno    { $$ = 1; }
    ;

retorno
    : T_RETORNE
        {
            if (funcao_ativa == -1)
                yyerror("Retorne fora de função");
        }
      expressao
        {
            int tipo_expressao = desempilha('t');
            AssinaturaFuncao *fn = &assinaturas[funcao_ativa];
            if (tipo_expressao != fn->tipo_retorno)
                yyerror("Tipo de retorno incompatível");

            fprintf(yyout,"\tARZL\t%d\n",-(fn->quantidade_parametros + 3));
            if (quantidade_locais > 0)
                fprintf(yyout,"\tDMEM\t%d\n",quantidade_locais);
            fprintf(yyout,"\tRTSP\t%d\n",fn->quantidade_parametros);
        }
    ;

leitura
    : T_LEIA T_IDENTIF
        { 
            int pos = buscasimbolo(atomo);
            fprintf(yyout,"\tLEIA\n\t%s\t%d\n",
                    tabsimb[pos].local ? "ARZL" : "ARZG", tabsimb[pos].end);
        }
    ;

escrita
    : T_ESCREVA expressao
        { 
            int t = desempilha('t');
            fprintf(yyout,"\tESCR\n"); 
        }
    ;

repeticao
    : T_ENQTO
        { 
        
            fprintf(yyout,"L%d\tNADA\n",++rotulo); 
            empilha(rotulo, 'r');    
        } 
      expressao
      T_FACA 
        { 
            int t = desempilha('t');
            if (t != LOG)
                yyerror("Incompatibilidade de tipo na repetição");
            fprintf(yyout,"\tDSVF\tL%d\n",++rotulo); 
            empilha(rotulo, 'r');
        }
      lista_comandos 
      T_FIMENQTO
        { 
            int y = desempilha('r');
            int x = desempilha('r');
            fprintf(yyout,"\tDSVS\tL%d\n", x);
            fprintf(yyout,"L%d\tNADA\n", y);   
        }
    ;

selecao
    : T_SE expressao T_ENTAO 
        { 
            int t = desempilha('t');
            if (t != LOG)
                yyerror("Incompatibilidade de tipo na seleção");
            fprintf(yyout,"\tDSVF\tL%d\n", ++rotulo); 
            empilha(rotulo, 'r');
        }
      lista_comandos[entao] T_SENAO
        { 
            int x = desempilha('r');
            fprintf(yyout,"\tDSVS\tL%d\n", ++rotulo);
            fprintf(yyout,"L%d\tNADA\n",x);
            empilha(rotulo, 'r'); 
        }
      lista_comandos[senao] T_FIMSE
        { 
            int y = desempilha('r');
            fprintf(yyout,"L%d\tNADA\n",y);
            $$ = $entao && $senao;
        }
    ;

atribuicao
    : T_IDENTIF 
        {
            int pos = buscasimbolo(atomo);
            empilha(pos,'p');
        }
      T_ATRIB expressao
        { 
            int t = desempilha('t');
            int pos = desempilha('p');
            if (t != tabsimb[pos].tipo)
                yyerror("Imcompatibilidade de tipos na atribuição");
            fprintf(yyout,"\t%s\t%d\n",
                    tabsimb[pos].local ? "ARZL" : "ARZG", tabsimb[pos].end);
        }
    ;

expressao
    : expressao T_VEZES expressao
        { testatipo(INT, INT, INT); fprintf(yyout,"\tMULT\n"); }
    | expressao T_DIV expressao
        { testatipo(INT, INT, INT); fprintf(yyout,"\tDIVI\n"); }
    | expressao T_MAIS expressao
        { testatipo(INT, INT, INT); fprintf(yyout,"\tSOMA\n"); }
    | expressao T_MENOS expressao
        { testatipo(INT, INT, INT); fprintf(yyout,"\tSUBT\n"); }
    | expressao T_MAIOR expressao
        { testatipo(INT, INT, LOG); fprintf(yyout,"\tCMMA\n"); }
    | expressao T_MENOR expressao
        { testatipo(INT, INT, LOG); fprintf(yyout,"\tCMME\n"); }
    | expressao T_IGUAL expressao
        { testatipo(INT, INT, LOG); fprintf(yyout,"\tCMIG\n"); }
    | expressao T_E expressao
        { testatipo(LOG, LOG, LOG); fprintf(yyout,"\tCONJ\n"); }
    | expressao T_OU expressao
        { testatipo(LOG, LOG, LOG); fprintf(yyout,"\tDISJ\n"); }
    | termo
    ;

termo
    : T_IDENTIF
        { 
          int pos = buscasimbolo(atomo);
          fprintf(yyout,"\t%s\t%d\n",
                  tabsimb[pos].local ? "CRVL" : "CRVG", tabsimb[pos].end);
          empilha(tabsimb[pos].tipo,'t');
        }
    | T_NUMERO
        { 
            fprintf(yyout,"\tCRCT\t%s\n", atomo); 
            empilha(INT,'t');
        }
    | T_V
        { 
            fprintf(yyout,"\tCRCT\t1\n"); 
            empilha(LOG,'t');
        }
    | T_F
        { 
            fprintf(yyout,"\tCRCT\t0\n"); 
            empilha(LOG,'t');
        }
    | T_NAO termo
        {
            int t = desempilha('t');
            if (t != LOG)
                yyerror("O operador do NAO tem que ser logico");
            empilha(LOG, 't'); 
            fprintf(yyout,"\tNEGA\n");
        }
    | T_ABRE expressao T_FECHA
    | chamada
    ;

chamada
    : T_NOME_FN
        {
            int pos = busca_funcao(atomo);
            if (pos == -1)
                yyerror("Função não declarada");

            /* Cada chamada guarda seu contexto, inclusive nas aninhadas. */
            empilha(pos, 'f');
            empilha(0, 'a');
            fprintf(yyout,"\tAMEM\t1\n");
        }
      argumentos T_FECHA
        {
            int quantidade = desempilha('a');
            int pos = desempilha('f');
            AssinaturaFuncao *fn = &assinaturas[pos];
            if (quantidade != fn->quantidade_parametros)
                yyerror("Quantidade de argumentos incompatível");

            fprintf(yyout,"\tSVCP\n\tDSVS\tL%d\n",fn->rotulo);
            empilha(fn->tipo_retorno, 't');
        }
    ;

argumentos
    : /* vazio */
    | lista_argumentos
    ;

lista_argumentos
    : argumento
    | lista_argumentos argumento
    ;

argumento
    : expressao
        {
            int tipo_argumento = desempilha('t');
            int quantidade = desempilha('a');
            int pos = desempilha('f');
            AssinaturaFuncao *fn = &assinaturas[pos];
            if (quantidade >= fn->quantidade_parametros)
                yyerror("Quantidade de argumentos incompatível");
            if (tipo_argumento != fn->tipos_parametros[quantidade])
                yyerror("Tipo de argumento incompatível");

            empilha(pos, 'f');
            empilha(quantidade + 1, 'a');
        }
    ;

%%

void yyerror(const char *s)
{
    fprintf(stderr, "Erro na linha %d.\n", nlinha);
    fprintf(stderr, "%s\n\n", s);
    exit(10);
}

static const char *nome_token(yysymbol_kind_t token)
{
    static const char *nomes[] = {
        [YYSYMBOL_T_PROG]      = "programa",
        [YYSYMBOL_T_INICIO]    = "início",
        [YYSYMBOL_T_FIM]       = "fim",
        [YYSYMBOL_T_IDENTIF]   = "identificador",
        [YYSYMBOL_T_LEIA]      = "leia",
        [YYSYMBOL_T_ESCREVA]   = "escreva",
        [YYSYMBOL_T_ENQTO]     = "enquanto",
        [YYSYMBOL_T_FACA]      = "faça",
        [YYSYMBOL_T_FIMENQTO]  = "fim-enquanto",
        [YYSYMBOL_T_SE]        = "se",
        [YYSYMBOL_T_ENTAO]     = "então",
        [YYSYMBOL_T_SENAO]     = "senão",
        [YYSYMBOL_T_FIMSE]     = "fim-se",
        [YYSYMBOL_T_ATRIB]     = "atribuição",
        [YYSYMBOL_T_VEZES]     = "'*'",
        [YYSYMBOL_T_DIV]       = "'/'",
        [YYSYMBOL_T_MAIS]      = "'+'",
        [YYSYMBOL_T_MENOS]     = "'-'",
        [YYSYMBOL_T_MAIOR]     = "'>'",
        [YYSYMBOL_T_MENOR]     = "'<'",
        [YYSYMBOL_T_IGUAL]     = "'='",
        [YYSYMBOL_T_E]         = "e",
        [YYSYMBOL_T_OU]        = "ou",
        [YYSYMBOL_T_V]         = "verdadeiro",
        [YYSYMBOL_T_F]         = "falso",
        [YYSYMBOL_T_NUMERO]    = "número",
        [YYSYMBOL_T_NAO]       = "não",
        [YYSYMBOL_T_ABRE]      = "'('",
        [YYSYMBOL_T_FECHA]     = "')'",
        [YYSYMBOL_T_LOGICO]    = "lógico",
        [YYSYMBOL_T_INTEIRO]   = "inteiro",
        [YYSYMBOL_T_FN]        = "fn",
        [YYSYMBOL_T_FIMFN]     = "fimfn",
        [YYSYMBOL_T_RETORNE]   = "retorne",
        [YYSYMBOL_T_NOME_FN]   = "nome de função"
    };

    if (token >= 0 &&
        token < sizeof(nomes) / sizeof(nomes[0]) &&
        nomes[token] != NULL)
        return nomes[token];

    return "símbolo desconhecido";
}

static int yyreport_syntax_error(const yypcontext_t *ctx)
{
    yysymbol_kind_t token;
    yysymbol_kind_t expected[10];

    token = yypcontext_token(ctx);

    fprintf(stderr, "Erro de sintaxe na linha %d.\n",nlinha);
    fprintf(stderr, "  Símbolo encontrado: %s\n",
            nome_token(token));

    fprintf(stderr, "  Símbolos esperados: ");

    int n = yypcontext_expected_tokens(ctx, expected, 10);

    for (int i = 0; i < n; i++) {
        if (i > 0)
            fprintf(stderr, ", ");

        fprintf(stderr, "%s", nome_token(expected[i]));
    }
    fprintf(stderr, "\n\n");
    return 0;
}

int main(int argc, char *argv[]) {
    char nameIn[100], nameOut[100], *s;
    if (argc < 2) {
        printf("Uso:\n \t%s <nomeprog[.simples]>\n\n", argv[0]);
        exit(20);
    }
    strcpy(nameIn, argv[1]);
    s = strstr(nameIn, ".simples");
    if (s){
        *s = 0;
    }
    strcpy(nameOut, nameIn);
    strcat(nameOut, ".mvs");
    strcat(nameIn, ".simples");
    yyin = fopen(nameIn, "rt");
    if (yyin == NULL) {
        perror(nameIn);
        return 20;
    }
    yyout = fopen(nameOut, "wt");
    if (yyout == NULL) {
        perror(nameOut);
        fclose(yyin);
        return 20;
    }
    int resultado = yyparse();
    fclose(yyin);
    fclose(yyout);
    return resultado;
}

/* O makefile do enunciado compila somente sintatico.c. */
#include "lexico.c"
