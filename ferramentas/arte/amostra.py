"""Gera as duas amostras (em tests/saida/amostras) a partir dos mapas inteiros.

Uso: python -B ferramentas/arte/amostra.py
"""
import os
import numpy as np
import interface
import luz
import objetos as O
import personagem
import terreno as T
from nucleo import R, U, VISTA, cola, imagem

# As amostras aprovadas ficam em docs/arte e não são regravadas. Saída nova em tests/saida.
SAIDA = os.environ.get('AMOSTRA_SAIDA') or os.path.join(T.AQUI, '..', '..', 'tests', 'saida', 'amostras')
QUENTE = (1.0, .62, .27)


class Cena:
    """Camadas na mesma ordem do jogo: chão, coisas planas, paredes, y-sort, luz, ar, HUD."""

    def __init__(self, fase, canto):
        self.m = T.Mapa(fase)
        self.chao, self.par = getattr(T, fase)(self.m)
        self.canto = canto
        self.luzes, self.ordenados, self.halos, self.motas, self.itens = [], [], [], [], []

    def plano(self, s, x, y):
        """Centro (x, y), no chão."""
        cola(self.chao, s.a, x - s.w / 2, y - s.h / 2)

    def parede(self, s, x, y):
        cola(self.par, s.a, x - s.w / 2, y - s.h / 2)

    def item(self, s, x, y, sombra=None):
        """Item, pista ou puzzle: por cima das paredes e sem escurecer."""
        self.itens.append((s, x - s.w / 2, y - s.h / 2))
        if sombra:
            o = O.sombra_oval(*sombra)
            cola(self.chao, o.a, x - o.w / 2 + 2, y + s.h / 2 - o.h / 2 - 3)

    def em_pe(self, s, x, base, sombra=None, claro=False):
        """Centro horizontal x e base em y; entra na ordenação em y."""
        if sombra:
            o = O.sombra_oval(*sombra)
            cola(self.chao, o.a, x - o.w / 2 + 3, base - o.h / 2 - 1)
        self.ordenados.append((base, s, x - s.w / 2, base - s.h, claro))

    def tocha(self, x, y, raio=108, energia=1.05, q=0):
        self.parede(O.tocha(q), x, y)
        # A luz nasce à frente da face, na altura do chão, para não ser tapada pela própria parede.
        self.luzes.append((x, y + 14, raio, QUENTE, energia, True))
        self.halos.append((x, y - 8, 15, (1.0, .5, .15), .34))

    def compor(self, ambiente, fatores=None):
        x0, y0 = self.canto
        w, h = VISTA
        mapa = self.chao.copy()
        cola(mapa, self.par, 0, 0)
        # Aba do topo: ordenada pela borda norte da parede, cobre os pés de quem está atrás.
        aba = self.par.copy()
        aba[self.m.solido] = 0
        claros = np.zeros(mapa.shape[:2], bool)

        def desenhar(s, x, y, claro):
            cola(mapa, s.a, x, y)
            m = np.zeros((*claros.shape, 4), np.uint8)
            cola(m, s.a, x, y)
            claros[m[..., 3] > 0] = claro

        for s, x, y in self.itens:
            desenhar(s, x, y, True)
        for base, s, x, y, claro in sorted(self.ordenados, key=lambda o: o[0]):
            desenhar(s, x, y, claro)
            f = aba.copy()
            f[:int(base) - 8] = 0
            f[int(base) + 8:] = 0
            f[:, :max(int(x), 0)] = 0
            f[:, int(x) + s.w:] = 0
            cola(mapa, f, 0, 0)
        cor = mapa[y0:y0 + h, x0:x0 + w].astype(float)
        if fatores is not None:
            cor = cor * fatores[y0:y0 + h, x0:x0 + w]
        cor = luz.iluminar(cor, ambiente, self.luzes, self.m.topo, self.canto,
                           claros[y0:y0 + h, x0:x0 + w])
        for x, y, r, c, e in self.halos:
            luz.brilho(cor, x - x0, y - y0, r, c, e)
        for x, y, c in self.motas:
            if 0 <= x - x0 < w and 0 <= y - y0 < h:
                cor[int(y - y0), int(x - x0)] = c
        return luz.vinheta(cor)


def poeira(c, sem, cor, n, area):
    r = np.random.default_rng(sem)
    for _ in range(n):
        c.motas.append((r.uniform(area[0], area[2]), r.uniform(area[1], area[3]), cor))


def fase1():
    c = Cena('fase1', (150, 10))
    m = c.m
    mundo = m.mundo
    # Pistas, painel e itens nas posições da cena atual.
    c.item(O.pista_numero(3), *mundo(1241, -1521))
    c.item(O.gabarito(), mundo(2333, 0)[0], 51)
    for x, y, p in ((2135, -1791, 0), (2321, -1791, 1), (2520, -1802, 3)):
        c.item(O.seta(p), *mundo(x, y), (38, 12))
    bx, by = mundo(1284, -1883)
    c.item(O.forma('circulo'), bx, by, (24, 9))
    # Adereços.
    c.parede(O.corrente(26), 366, 44)
    c.parede(O.corrente(17), 375, 40)
    c.parede(O.teia(), 238, 36)
    c.parede(O.teia(True), 199, 36)
    c.em_pe(O.barril(), 370, 105, (28, 10))
    c.em_pe(O.caixote(), 341, 101, (32, 11))
    c.plano(O.entulho(2), 326, 196)
    c.plano(O.entulho(5), 176, 84)
    c.plano(O.entulho(8, 22, 13), 516, 164)
    c.plano(O.poca(), 352, 176)
    c.plano(O.poca(24, 10), 256, 214)
    c.tocha(298, 166, 92, .95)
    c.tocha(306, 47, q=1)
    c.tocha(394, 122, 88, .9, q=2)
    # Personagem na mesma posição da captura do jogo atual.
    x, y = mundo(1722, -1701)
    c.em_pe(personagem.desenhar('baixo', 1), x, y + 23, (26, 10))
    c.luzes.append((x, y + 16, 74, (1.0, .84, .58), .42, False))
    poeira(c, 4, (150, 142, 92), 26, (150, 40, 534, 226))
    im = imagem(c.compor((.64, .65, .57)), 3)
    return interface.hud(im, 1, '00:42', 'Fase 1 — A Masmorra')


def fase2():
    c = Cena('fase2', (0, 140))
    m = c.m
    mundo = m.mundo
    loc = lambda x, y: mundo(-94 + 2.09386 * x, -166 + 2.10744 * y)
    x, y = loc(181, -597)
    c.em_pe(O.vaso(), x, y + 21, (20, 8), True)
    x, y = loc(611.3, -485.4)
    c.em_pe(O.cristal(), x, y + 25, (24, 9), True)
    c.luzes.append((x, y + 8, 56, (1.0, .78, .25), .34, False))
    c.halos.append((x, y - 6, 20, (1.0, .7, .15), .16))
    x, y = loc(341.95, -260.03)
    c.em_pe(O.painel_cores(), x, y + 44, None, True)
    for i, (px, py, s, k) in enumerate(((22, 172, 1, 1), (190, 226, 4, 1), (262, 306, 6, .9), (356, 176, 8, .8), (128, 268, 9, .7), (300, 356, 12, 1), (374, 346, 14, .9))):
        c.em_pe(O.samambaia(s, k), px, py, (int(30 * k), int(9 * k)))
    for px, py, s, w, h in ((214, 182, 1, 44, 30), (236, 185, 2, 30, 21), (24, 184, 3, 34, 24), (356, 262, 4, 32, 22)):
        c.em_pe(O.arbusto(s, w, h), px, py, (w - 4, 11))
    c.em_pe(O.coluna(), 300, 284, (28, 10))
    for px, py, k in ((30, 352, 1), (58, 346, 0)):
        c.plano(O.vitoria_regia(k), px, py)
    x, y = loc(87.9, -442)
    c.em_pe(personagem.desenhar('direita', 0), x, y + 23, (26, 10))
    # Sol entre folhas: manchas miúdas agrupadas em clareiras, só no chão.
    clareira = T.ruido(m.w, m.h, 80, 71, 2)
    folha = T.ruido(m.w, m.h, 12, 72, 2)
    sol = np.ones((m.h, m.w, 3))
    livre = ~m.solido & ~m.agua & ~T.sombra_projetada(m, 10)
    for corte, forca in ((.52, .13), (.60, .15)):
        sol[(folha > corte) & (clareira > .56) & livre] += forca * np.array([1.0, .86, .35])
    r = np.random.default_rng(9)
    for px, py in ((60, 205), (168, 176), (182, 292), (268, 236), (345, 300), (232, 330), (330, 214), (20, 300)):
        c.halos.append((px, py, 7, (.75, .95, .3), .30))
        c.motas.append((px, py, (244, 255, 170)))
    im = imagem(c.compor((.93, .97, 1.0), sol), 3)
    return interface.hud(im, 2, '04:38', 'Fase 2 — As Ruínas')


if __name__ == '__main__':
    os.makedirs(SAIDA, exist_ok=True)
    fase1().save(os.path.join(SAIDA, 'amostra_fase1.png'))
    fase2().save(os.path.join(SAIDA, 'amostra_fase2.png'))
