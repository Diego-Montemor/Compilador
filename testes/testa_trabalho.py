"""Verifica as traduções do enunciado e executa os programas na MVS."""

from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest


RAIZ = Path(__file__).resolve().parents[1]
FONTES = ("lexico.l", "sintatico.y", "utils.c", "makefile")

# Traduções do PDF; os números dos rótulos são normalizados na comparação.
TRADUCOES = (
    """INPP DSVS L0 L1 ENSP CRVL -4 CRVL -3 CMMA DSVF L2
    CRVL -4 ARZL -5 RTSP 2 DSVS L3 L2 NADA CRVL -3 ARZL -5 RTSP 2
    L3 NADA L0 NADA AMEM 1 CRCT 10 CRCT 20 SVCP DSVS L1 ESCR FIMP""",
    """INPP AMEM 2 DSVS L0 L1 ENSP AMEM 1 CRVL -4 CRVL -3 CMMA ARZL 0
    CRVL 0 DSVF L2 CRVL -4 ARZL -5 DMEM 1 RTSP 2 DSVS L3 L2 NADA
    CRVL -3 ARZL -5 DMEM 1 RTSP 2 L3 NADA L0 NADA LEIA ARZG 0 LEIA ARZG 1
    AMEM 1 CRVG 0 CRVG 1 SVCP DSVS L1 ESCR DMEM 2 FIMP""",
    """INPP AMEM 1 DSVS L0 L1 ENSP CRVL -3 CRVL -3 MULT ARZL -4 RTSP 1
    L0 NADA LEIA ARZG 0 AMEM 1 AMEM 1 CRVG 0 SVCP DSVS L1 SVCP DSVS L1
    ESCR DMEM 1 FIMP""",
    """INPP AMEM 1 DSVS L0 L1 ENSP CRVL -3 CRCT 0 CMMA DSVF L2 CRVL -3
    AMEM 1 CRVL -3 CRCT 1 SUBT SVCP DSVS L1 MULT ARZL -4 RTSP 1 DSVS L3
    L2 NADA CRCT 1 ARZL -4 RTSP 1 L3 NADA L0 NADA LEIA ARZG 0 AMEM 1
    CRVG 0 SVCP DSVS L1 ESCR DMEM 1 FIMP""",
)


def normaliza(codigo):
    rotulos = {}

    def renomeia(match):
        nome = match.group()
        if nome not in rotulos:
            rotulos[nome] = f"L{len(rotulos)}"
        return rotulos[nome]

    return re.sub(r"\bL\d+\b", renomeia, " ".join(codigo.split()))


class TestaTrabalho(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporario = tempfile.TemporaryDirectory(prefix="testa-compilador-")
        cls.addClassCleanup(cls.temporario.cleanup)
        cls.pasta = Path(cls.temporario.name)
        for nome in FONTES + ("mvs.c",):
            shutil.copy2(RAIZ / nome, cls.pasta / nome)
        cls.executa(["make"])
        cls.executa(["gcc", "mvs.c", "-o", "mvs"])

    @classmethod
    def executa(cls, comando, entrada="", codigo=0):
        r = subprocess.run(comando, cwd=cls.pasta, input=entrada, text=True,
                           capture_output=True, timeout=15)
        if r.returncode != codigo:
            raise AssertionError(f"{comando}: código {r.returncode}\n{r.stdout}{r.stderr}")
        return r

    def compila(self, fonte, argumento="caso.simples"):
        (self.pasta / "caso.simples").write_text(fonte, encoding="utf-8")
        r = self.executa(["./simples", argumento])
        self.assertEqual(r.stderr, "")
        return (self.pasta / "caso.mvs").read_text(encoding="utf-8")

    def saidas(self, fonte, entrada=""):
        self.compila(fonte)
        # O simulador existente usa código 1 também para execução bem-sucedida.
        r = self.executa(["./mvs", "caso.mvs"], entrada, codigo=1)
        self.assertIn("Fim do programa.", r.stdout)
        return [int(n) for n in re.findall(r"Saida = (-?\d+)", r.stdout)]

    def rejeita(self, fonte, mensagem):
        (self.pasta / "caso.simples").write_text(fonte, encoding="utf-8")
        r = subprocess.run(["./simples", "caso.simples"], cwd=self.pasta,
                           text=True, capture_output=True, timeout=15)
        self.assertGreater(r.returncode, 0, r.stderr)
        self.assertIn(mensagem, r.stderr)

    def test_quatro_exemplos_do_pdf(self):
        entradas = ("", "10\n20\n", "3\n", "5\n")
        esperados = ([20], [20], [81], [120])
        for i in range(4):
            with self.subTest(exemplo=i + 1):
                fonte = (RAIZ / f"testes/exemplo{i + 1}.simples").read_text(encoding="utf-8")
                codigo = self.compila(fonte)
                self.assertEqual(normaliza(codigo), normaliza(TRADUCOES[i]))
                r = self.executa(["./mvs", "caso.mvs"], entradas[i], codigo=1)
                self.assertEqual([int(n) for n in re.findall(r"Saida = (-?\d+)", r.stdout)], esperados[i])
                self.assertIn("Fim do programa.", r.stdout)

    def test_fatorial_zero_e_chamadas_sucessivas(self):
        fonte = (RAIZ / "testes/exemplo4.simples").read_text(encoding="utf-8")
        self.assertEqual(self.saidas(fonte, "0\n"), [1])
        fonte = fonte.replace("escreva fatorial(x)", "escreva fatorial(x)\nescreva fatorial(3)")
        self.assertEqual(self.saidas(fonte, "5\n"), [120, 6])

    def test_chamadas_aninhadas_com_diferentes_quantidades(self):
        fonte = """programa teste
fn inteiro soma(inteiro a inteiro b)
inicio retorne a + b fimfn
fn inteiro dobro(inteiro a)
inicio retorne soma(a a) fimfn
inicio escreva soma(dobro(3) soma(1 2)) fimprograma
"""
        self.assertEqual(self.saidas(fonte), [9])

    def test_chamada_em_expressao(self):
        fonte = (RAIZ / "testes/exemplo3.simples").read_text(encoding="utf-8")
        fonte = fonte.replace("escreva quadrado(quadrado(x))", "escreva 2 + quadrado(3) * quadrado(4)")
        self.assertEqual(self.saidas(fonte, "0\n"), [146])

    def test_tipos_logicos_e_ordem_dos_argumentos(self):
        fonte = """programa teste
fn logico positivo(inteiro a)
inicio retorne a > 0 fimfn
fn inteiro escolhe(logico c inteiro a inteiro b)
inicio se c entao retorne a senao retorne b fimse fimfn
inicio escreva escolhe(positivo(2) 7 9) fimprograma
"""
        self.assertEqual(self.saidas(fonte), [7])

    def test_passagem_por_valor_e_locais(self):
        fonte = """programa teste
inteiro x
fn inteiro muda(inteiro x)
inteiro y z
inicio
    leia y
    x <- x + y
    z <- x * 2
    retorne z
fimfn
inicio
    x <- 3
    escreva muda(x)
    escreva x
fimprograma
"""
        self.assertEqual(self.saidas(fonte, "4\n"), [14, 3])

    def test_retorno_antecipado_desaloca_locais(self):
        fonte = """programa teste
fn inteiro pega(logico c)
inteiro x
inicio
    x <- 10
    se c entao retorne x senao retorne 20 fimse
fimfn
inicio escreva pega(V) escreva pega(F) fimprograma
"""
        self.assertEqual(self.saidas(fonte), [10, 20])

    def test_chamada_sem_parametros(self):
        self.assertEqual(self.saidas("""programa teste
fn inteiro sete() inicio retorne 7 fimfn
inicio escreva sete() fimprograma
"""), [7])

    def test_chamada_dentro_de_laco(self):
        self.assertEqual(self.saidas("""programa teste
inteiro x
fn inteiro proximo(inteiro a) inicio retorne a + 1 fimfn
inicio
    x <- 0
    enquanto x < 3 faca x <- proximo(x) fimenquanto
    escreva x
fimprograma
"""), [3])

    def test_quantidade_e_tipos_incompativeis(self):
        cabecalho = "programa teste\nfn inteiro uma(inteiro a) inicio retorne a fimfn\ninicio\n"
        for chamada in ("uma()", "uma(1 2)", "uma(uma(1) 2)"):
            with self.subTest(chamada=chamada):
                self.rejeita(cabecalho + f"escreva {chamada}\nfimprograma", "Quantidade de argumentos incompatível")
        self.rejeita(cabecalho + "escreva uma(V) fimprograma", "Tipo de argumento incompatível")
        self.rejeita("""programa teste
fn inteiro uma(inteiro a logico b) inicio retorne a fimfn
inicio escreva uma(1 2) fimprograma
""", "Tipo de argumento incompatível")

    def test_funcao_nao_declarada(self):
        self.rejeita("programa teste inicio escreva ausente(1) fimprograma", "Função não declarada")

    def test_tipo_do_resultado_na_expressao(self):
        self.rejeita("""programa teste
inteiro x
fn logico sim() inicio retorne V fimfn
inicio x <- sim() fimprograma
""", "tipos na atribuição")

    def test_retorno_invalido(self):
        self.rejeita("programa teste inicio retorne 1 fimprograma", "Retorne fora de função")
        self.rejeita("""programa teste
fn inteiro uma() inicio retorne V fimfn
inicio escreva 0 fimprograma
""", "Tipo de retorno incompatível")
        self.rejeita("""programa teste
fn inteiro uma() inicio escreva 1 fimfn
inicio escreva 0 fimprograma
""", "Função pode terminar sem retorne")

    def test_erros_de_sintaxe_retornam_falha(self):
        self.rejeita("programa teste inicio escreva fimprograma", "Erro de sintaxe")
        self.rejeita("""programa teste
fn inteiro uma() retorne 1 fimfn
inicio escreva 0 fimprograma
""", "Erro de sintaxe")
    def test_nome_de_funcao_colado_ao_parentese(self):
        self.rejeita("""programa teste
fn inteiro uma () inicio retorne 1 fimfn
inicio escreva 0 fimprograma
""", "Erro de sintaxe")
        self.rejeita("""programa teste
fn inteiro uma() inicio retorne 1 fimfn
inicio escreva uma () fimprograma
""", "Identificador não encontrado")

    def test_escopo_e_nomes_duplicados(self):
        self.rejeita("""programa teste
fn inteiro uma(inteiro a) inicio retorne a fimfn
inicio escreva a fimprograma
""", "Identificador não encontrado")
        self.rejeita("""programa teste
fn inteiro uma(inteiro a)
inteiro a
inicio retorne a fimfn
inicio escreva 0 fimprograma
""", "Identificador duplicado")
        self.rejeita("""programa teste
fn inteiro uma() inicio retorne 1 fimfn
fn inteiro uma() inicio retorne 2 fimfn
inicio escreva 0 fimprograma
""", "Função duplicada")

    def test_limite_de_aninhamento(self):
        chamada = "uma(" * 60 + "1" + ")" * 60
        self.rejeita(f"""programa teste
fn inteiro uma(inteiro a) inicio retorne a fimfn
inicio escreva {chamada} fimprograma
""", "Pilha cheia")

    def test_execucao_com_e_sem_extensao(self):
        fonte = (RAIZ / "testes/quadrado.simples").read_text(encoding="utf-8")
        self.assertEqual(self.compila(fonte, "caso"), self.compila(fonte))
        r = self.executa(["./simples", "arquivo_inexistente"], codigo=20)
        self.assertIn("arquivo_inexistente.simples", r.stderr)

    def test_make_limpa_e_recompilacao_com_quatro_fontes(self):
        with tempfile.TemporaryDirectory(prefix="testa-entrega-") as pasta:
            for nome in FONTES:
                shutil.copy2(RAIZ / nome, Path(pasta) / nome)
            for comando in (["make"], ["make", "limpa"], ["make", "limpa"], ["make"], ["make", "limpar"]):
                r = subprocess.run(comando, cwd=pasta, text=True, capture_output=True, timeout=15)
                self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            self.assertEqual({p.name for p in Path(pasta).iterdir()}, set(FONTES))


if __name__ == "__main__":
    unittest.main(verbosity=2)
