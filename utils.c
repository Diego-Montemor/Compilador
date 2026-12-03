/*+−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−
 | UNIFAL − Universidade Federal de Alfenas.
 | BACHARELADO EM CIENCIA DA COMPUTACAO.
 | Trabalho..: Funcao com retorno
 | Disciplina: Teoria de Linguagens e Compiladores
 | Professor.: Luiz Eduardo da Silva
 | Aluno.....: Diego Vianna Leite Montemor (2025.1.08.023) && Pedro Ferreira Prado (2025.1.08.028)
 | Data......: 03/12/2026
 +−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−*/
#include <string.h>

extern int nlinha;
void yyerror(const char *);

enum {
    INT = 10,
    LOG = 20
};

#define TAMPILHA 100
struct
{
    int valor;
    char tipo;   
}Pilha[TAMPILHA];

int topo = -1;

void empilha (int valor, char tipo){
    if (topo + 1 >= TAMPILHA) yyerror("Pilha cheia");
    Pilha[++topo].valor = valor;
    Pilha[topo].tipo = tipo;
}

int desempilha (char tipo){
    if (topo == -1 ) yyerror("Pilha Vazia");
    if (Pilha[topo].tipo != tipo)
        yyerror("Tipo diferente no desempilha");
    return Pilha[topo--].valor;
}

void testatipo(int tipo1, int tipo2, int ret){
    int t1 = desempilha('t');
    int t2 = desempilha('t');
    if (t1 != tipo1 || t2 != tipo2)
        yyerror("Incompatibilidade de tipo!");

    empilha(ret,'t');
}

void mostrapilha(){
    printf("Pilha = [");
    for (int i = topo;i > 0; i--)
        printf("(%d,%c)", Pilha[i].valor,Pilha[i].tipo);
    printf("]\n");
}

#define MAX_FUNCOES 100
#define MAX_PARAMETROS 20

typedef struct {
    char nome[30];
    int tipo_retorno;
    int rotulo;
    int quantidade_parametros;
    int tipos_parametros[MAX_PARAMETROS];
} AssinaturaFuncao;

AssinaturaFuncao assinaturas[MAX_FUNCOES];
int quantidade_funcoes = 0;

/* Retorna o indice da assinatura, ou -1 quando o nome nao existe. */
int busca_funcao(const char *nome){
    for (int i = 0; i < quantidade_funcoes; i++) {
        if (strcmp(nome, assinaturas[i].nome) == 0)
            return i;
    }

    return -1;
}

/* Copia a assinatura e retorna seu indice; erros encerram via yyerror. */
int registra_funcao(const AssinaturaFuncao *assinatura){
    if (assinatura == NULL || assinatura->nome[0] == '\0' ||
        memchr(assinatura->nome, '\0', sizeof(assinatura->nome)) == NULL) {
        yyerror("Nome de função inválido");
        return -1;
    }
    if (busca_funcao(assinatura->nome) != -1) {
        yyerror("Função duplicada");
        return -1;
    }
    if (quantidade_funcoes >= MAX_FUNCOES) {
        yyerror("Tabela de funções cheia");
        return -1;
    }
    if (assinatura->tipo_retorno != INT && assinatura->tipo_retorno != LOG) {
        yyerror("Tipo de retorno inválido");
        return -1;
    }
    if (assinatura->quantidade_parametros < 0 ||
        assinatura->quantidade_parametros > MAX_PARAMETROS) {
        yyerror("Quantidade de parâmetros inválida");
        return -1;
    }
    for (int i = 0; i < assinatura->quantidade_parametros; i++) {
        int tipo_parametro = assinatura->tipos_parametros[i];
        if (tipo_parametro != INT && tipo_parametro != LOG) {
            yyerror("Tipo de parâmetro inválido");
            return -1;
        }
    }

    assinaturas[quantidade_funcoes] = *assinatura;
    return quantidade_funcoes++;
}

#define TAMTAB 100
typedef struct {
    char nome[30];
    int tipo;
    int end;
    int local;  /* 0: global; 1: parâmetro ou variável local */
} tiptab;

tiptab elementab, tabsimb[TAMTAB];
int topotab = -1;
int inicio_escopo = 0;

void abre_escopo_funcao(){
    inicio_escopo = topotab + 1;
}

void fecha_escopo_funcao(){
    topotab = inicio_escopo - 1;
    inicio_escopo = 0;
}

void inseresimbolos(tiptab elem){
    int i;
    for (i = inicio_escopo; i <= topotab; i++) {
        if (strcmp(elem.nome, tabsimb[i].nome) == 0) {
            yyerror("Identificador duplicado");
        }
    }

    if (topotab + 1 >= TAMTAB)
        yyerror("Tabela de símbolos cheia");
    tabsimb[++topotab] = elem;
}

int buscasimbolo(char *nome){
    int i;
    for (i = topotab; i >= 0; i--) {
        if (strcmp(nome, tabsimb[i].nome) == 0) {
            return i;
        }
    }

    yyerror("Identificador não encontrado");
    return -1;
}

void mostratabela(){
    printf("%10s %3s %3s\n","Nome", "Tipo", "End");
    for (int i = 0; i <= topotab; i++){
        printf("%10s %3d %3d\n",tabsimb[i].nome, tabsimb[i].tipo, tabsimb[i].end);
    }
}
