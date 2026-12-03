# +−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−+
# | UNIFAL − Universidade Federal de Alfenas.
# | BACHARELADO EM CIENCIA DA COMPUTACAO.
# | Trabalho..: Funcao com retorno
# | Disciplina: Teoria de Linguagens e Compiladores
# | Professor.: Luiz Eduardo da Silva
# | Aluno.....: Diego Vianna Leite Montemor (2025.1.08.023) && Pedro Ferreira Prado (2025.1.08.028)
# | Data......: 03/12/2026
# +−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−−+

simples: utils.c lexico.l sintatico.y makefile
	flex -o lexico.c lexico.l
	bison -o sintatico.c sintatico.y -v -d
	gcc sintatico.c -o simples

.PHONY: limpa limpar

limpa:
	rm -f lexico.c sintatico.c sintatico.output *~ sintatico.h simples

limpar: limpa
