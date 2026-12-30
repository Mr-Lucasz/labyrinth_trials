"""Itens, pistas, puzzles e adereços. Cada função devolve um Sprite com contorno."""
import numpy as np
from nucleo import R, CONTORNO2, Sprite, cola, desloca, dilata, rng

ALGARISMOS = {
    '1': ["..##..", ".###..", "####..", "..##..", "..##..", "..##..", "..##..", "######", "######"],
    '2': [".####.", "######", "##..##", "....##", "..###.", ".###..", "###...", "######", "######"],
    '3': ["#####.", "######", "....##", ".####.", ".####.", "....##", "##..##", "######", ".####."],
    'A': [".####.", "######", "##..##", "##..##", "######", "######", "##..##", "##..##", "##..##"],
    'B': ["#####.", "######", "##..##", "#####.", "######", "##..##", "##..##", "######", "#####."],
    'C': [".####.", "######", "##..##", "##....", "##....", "##....", "##..##", "######", ".####."],
}


def mascara_letra(s, letra, x, y, f=2):
    m = np.zeros((s.h, s.w), bool)
    for j, l in enumerate(ALGARISMOS[letra]):
        for i, c in enumerate(l):
            if c == '#':
                m[y + j * f:y + j * f + f, x + i * f:x + i * f + f] = True
    return m


# ------------------------------------------------------------ itens da fase 1

def forma(tipo):
    s = Sprite(28, 28)
    if tipo == 'circulo':
        s.bola(s.elipse(14, 14, 11, 11), R['verde'], 14, 14, 11, 11, 1, 4)
        s.pinta(s.elipse(10, 9.5, 2.6, 1.7), R['verde'][5])
        aro = s.elipse(14, 14, 11, 11) & ~s.elipse(14, 14, 9.6, 9.6)
        s.a[aro & (s.yy > 14), :3] = R['verde'][1]
    elif tipo == 'quadrado':
        s.relevo(s.ret(3, 3, 22, 22), R['vermelho'], 3, 2)
        s.relevo(s.ret(8, 8, 12, 12), R['vermelho'], 3, 1, -1)
        s.pinta(s.ret(5, 5, 5, 1), R['vermelho'][5])
        s.pinta(s.ret(5, 5, 1, 4), R['vermelho'][5])
    else:
        m = s.poligono([(2, 14), (24, 2), (24, 25)])
        s.relevo(m, R['laranja'], 3, 2)
        s.relevo(s.poligono([(10, 14), (20, 8), (20, 19)]), R['laranja'], 4, 1, -1)
        s.linha(7, 11, 16, 6, R['laranja'][5])
    return s.contorno()


def numero(n):
    """Placa de pedra com o algarismo entalhado."""
    s = Sprite(38, 44)
    s.relevo(s.ret(1, 1, 36, 38), R['pedra'], 4, 2)
    s.relevo(s.ret(1, 39, 36, 4), R['pedra'], 2)
    s.relevo(s.ret(5, 5, 28, 30), R['pedra'], 3, 1, -1)
    m = mascara_letra(s, str(n), 13, 11, 2)
    s.pinta(desloca(m, 1, 1), R['pedra'][5])
    s.pinta(m, R['osso'][4])
    s.pinta(m & ~desloca(m, 0, 1), R['osso'][5])
    return s.contorno()


def seta(passos=0, certa=False):
    """Disco de pedra; a seta é redesenhada nos 4 sentidos, sem girar pixels."""
    s = Sprite(38, 39)
    s.bola(s.elipse(19, 21.5, 17, 16), R['pedra'], 19, 21, 17, 16, 0, 2)
    s.bola(s.elipse(19, 17.5, 17, 16), R['pedra'], 19, 17, 20, 19, 2, 5)
    s.pinta(s.elipse(19, 17.5, 13.5, 12.5), R['pedra'][1])
    s.pinta(s.elipse(19, 18.2, 12.5, 11.6), R['pedra'][2])
    _glifo_seta(s, 19, 17, passos, R['verde'] if certa else R['amarelo'], .92)
    return s.contorno()


def _glifo_seta(s, cx, cy, passos, r, k=1.0):
    p = np.array([(0, -9), (8, 0), (3, 0), (3, 9), (-3, 9), (-3, 0), (-8, 0)]) * k
    for _ in range(passos % 4):
        p = np.stack([-p[:, 1], p[:, 0]], 1)
    m = s.poligono([(cx + a, cy + b) for a, b in p])
    s.pinta(desloca(m, 0, 2) | desloca(m, 1, 1), r[1])
    s.relevo(m, r, 4)


def gabarito():
    """Placa de bronze com a sequência esquerda, cima, direita."""
    s = Sprite(108, 48)
    s.relevo(s.ret(1, 1, 106, 42), R['madeira'], 3, 2)
    s.relevo(s.ret(1, 43, 106, 4), R['madeira'], 1)
    s.relevo(s.ret(6, 6, 96, 32), R['madeira'], 2, 1, -1)
    for x in (15, 40, 70):
        s.linha(x, 9, x + 17, 9, R['madeira'][1])
        s.linha(x + 5, 34, x + 19, 34, R['madeira'][1])
    for x, y in ((3, 3), (102, 3), (3, 38), (102, 38)):
        s.relevo(s.ret(x, y, 3, 3), R['bronze'], 4)
    for i, p in enumerate((3, 0, 1)):
        _glifo_seta(s, 24 + i * 30, 22, p, R['osso'], 1.15)
    return s.contorno()


def pista_numero(n):
    """Número caiado na parede: tinta clara com falhas nas juntas."""
    s = Sprite(18, 24)
    m = mascara_letra(s, str(n), 2, 2, 2)
    s.pinta(m, R['osso'][4])
    s.pinta(m & (s.yy % 8 == 5), R['osso'][2])
    s.pinta(m & (s.xx > 11), R['osso'][3])
    return s


# ------------------------------------------------------------ pistas da fase 2

def vaso():
    """Pista do vermelho: corpo e flores só nos tons escuros e médios da rampa, sem branco."""
    s = Sprite(26, 50)
    r, v = R['folha'], R['vermelho']
    for x0, y0, x1, y1 in ((12, 24, 5, 9), (12, 24, 12, 5), (12, 24, 19, 10), (11, 24, 8, 17), (13, 24, 17, 18)):
        s.linha(x0 + 1, y0, x1 + 1, y1, r[3])
    for x, y in ((8, 17), (16, 16), (10, 13), (14, 19)):
        s.relevo(s.elipse(x + 1, y, 2.6, 1.6), r, 4)
    for x, y in ((5, 8), (12, 5), (19, 9)):               # flores de 5 pétalas, miolo escuro
        for dx, dy in ((0, -2), (2, 0), (-2, 0), (1, 2), (-1, 2)):
            s.relevo(s.ret(x + dx, y + dy - 1, 3, 3), v, 3)
        s.pinta(s.ret(x, y - 1, 3, 3), v[1])
        s.pinta(s.ret(x + 1, y, 1, 1), R['amarelo'][3])
    m = s.elipse(13, 32, 8, 7.5) | s.ret(10, 22, 6, 5) | s.ret(9, 37, 8, 4)
    s.bola(m, v, 13, 32, 9, 10, 1, 3)
    s.relevo(s.ret(8, 22, 10, 2), v, 3)
    s.pinta(s.ret(5, 31, 16, 2) & m, v[1])
    s.pinta(s.ret(8, 27, 2, 2), v[4])
    return s.contorno(CONTORNO2)


def cristal():
    s = Sprite(26, 50)
    r = R['amarelo']
    s.relevo(s.elipse(13, 44, 11, 4.5), R['pedra'], 3)
    s.relevo(s.ret(6, 39, 14, 4), R['pedra'], 4)
    s.pinta(s.poligono([(13, 1), (6, 11), (7, 39), (12, 41)]), r[4])        # facetas
    s.pinta(s.poligono([(13, 1), (13, 41), (17, 38), (16, 12)]), r[3])
    s.pinta(s.poligono([(13, 1), (16, 12), (17, 39), (20, 34), (20, 11)]), r[2])
    s.pinta(s.poligono([(13, 2), (7, 11), (13, 13)]), r[5])
    s.linha(13, 13, 13, 40, r[5])
    s.linha(16, 13, 17, 37, r[1])
    for x, t, b in ((3, 28, 41), (20, 25, 41)):
        s.pinta(s.poligono([(x + 1, t), (x - 1, t + 5), (x, b), (x + 3, b), (x + 4, t + 5)]), r[3])
        s.linha(x, t + 5, x + 1, b - 1, r[5])
        s.linha(x + 3, t + 5, x + 3, b, r[1])
    return s.contorno(CONTORNO2)


def tapecaria():
    s = Sprite(26, 40)
    r = R['verde']
    s.relevo(s.ret(1, 2, 24, 3), R['madeira'], 4)
    s.relevo(s.ret(4, 5, 18, 28), r, 2)
    s.pinta(s.ret(6, 7, 1, 24) | s.ret(19, 7, 1, 24), R['bronze'][5])
    s.relevo(s.poligono([(13, 9), (18, 18), (13, 27), (8, 18)]), r, 4)
    s.relevo(s.poligono([(13, 14), (15, 18), (13, 22), (11, 18)]), R['bronze'], 4)
    for x in range(4, 22, 3):
        s.linha(x, 33, x, 36, R['bronze'][4])
    return s.contorno(CONTORNO2)


def painel_cores(pinos=(None, None, None), marcas=(0, 0, 0)):
    """Bancada de madeira: três furos em cima, três botões embaixo."""
    s = Sprite(94, 88)
    s.relevo(s.ret(1, 1, 92, 80), R['madeira'], 3, 2)
    s.relevo(s.ret(1, 81, 92, 6), R['madeira'], 1)
    r = rng(5)
    for k in range(5):                                   # tábuas com veios longos
        y = 4 + k * 15
        s.pinta(s.ret(3, y + 14, 88, 1), R['madeira'][2])
        for _ in range(3):
            s.pinta(s.ret(int(r.integers(5, 66)), y + int(r.integers(3, 12)), int(r.integers(8, 22)), 1), R['madeira'][2])
    for x, y in ((4, 4), (86, 4), (4, 74), (86, 74)):
        s.relevo(s.ret(x, y, 4, 4), R['ferro'], 4)
    cores = ('vermelho', 'amarelo', 'verde')
    for i in range(3):
        cx = 19 + i * 28
        s.bola(s.elipse(cx, 21, 11, 10), R['ferro'], cx, 21, 14, 13, 2, 5)
        s.pinta(s.elipse(cx, 21, 8.5, 7.5), R['madeira'][0])
        s.pinta(s.elipse(cx, 22.5, 7, 5.5), (10, 7, 6))
        if pinos[i]:
            s.bola(s.elipse(cx, 19, 7, 6.5), R[pinos[i]], cx, 19, 7, 6.5, 1, 5)
        rr = R[cores[i]]
        s.relevo(s.ret(cx - 12, 45, 24, 26), R['ferro'], 1)
        s.relevo(s.ret(cx - 11, 45, 22, 21), rr, 3, 2)
        s.pinta(s.ret(cx - 11, 66, 22, 4), rr[1])
        m = mascara_letra(s, '123'[i], cx - 6, 47, 2)
        s.pinta(desloca(m, 0, 1), rr[1])
        s.pinta(m, R['osso'][5])
    s.relevo(s.ret(8, 37, 78, 2), R['madeira'], 1, 1, -1)
    return s.contorno(CONTORNO2)


# ------------------------------------------------------------ adereços

def tocha(quadro=0, suporte=True):
    s = Sprite(18, 34)
    if suporte:
        s.relevo(s.ret(7, 14, 4, 14), R['madeira'], 3)
        s.relevo(s.ret(5, 13, 8, 3), R['ferro'], 4)
        s.relevo(s.ret(6, 22, 6, 2), R['ferro'], 3)
        s.pinta(s.ret(8, 28, 2, 2), R['ferro'][2])
    f = R['fogo']
    d = [0, 1, 0, -1][quadro % 4]
    k = [0, 1, 2, 1][quadro % 4]
    s.pinta(s.poligono([(4, 11), (5, 6), (8 + d, 1 + k), (12, 6), (13, 11), (10, 14), (7, 14)]), f[1])
    s.pinta(s.poligono([(5, 11), (6, 7), (9 + d, 3 + k), (11, 7), (12, 11), (9, 13), (7, 13)]), f[2])
    s.pinta(s.poligono([(6, 11), (8 + d, 6 + k), (11, 11), (9, 13)]), f[3])
    s.pinta(s.ret(8, 10, 2, 3), f[5])
    s.px(11 + d, 2 + k, f[2])
    return s.contorno()


def barril():
    s = Sprite(26, 32)
    m = s.poligono([(4, 4), (21, 4), (24, 11), (24, 21), (21, 29), (4, 29), (1, 21), (1, 11)])
    s.cilindro(m, R['madeira'], 1, 25, 1, 5)
    for x in (6, 11, 15, 20):
        s.linha(x, 6, x, 29, R['madeira'][1])
    for y in (9, 23):
        s.cilindro(s.ret(1, y, 24, 3) & m, R['ferro'], 1, 25, 1, 5)
    s.pinta(s.elipse(13, 5, 9, 3.4), R['madeira'][1])
    s.pinta(s.elipse(13, 5.2, 7.6, 2.4), R['madeira'][3])
    s.linha(8, 5, 17, 5, R['madeira'][2])
    return s.contorno()


def caixote():
    s = Sprite(30, 32)
    s.relevo(s.ret(1, 1, 28, 9), R['madeira'], 5)
    s.pinta(s.ret(2, 5, 26, 1), R['madeira'][3])
    s.relevo(s.ret(1, 10, 28, 21), R['madeira'], 3)
    for x in (8, 15, 22):
        s.pinta(s.ret(x, 11, 1, 19), R['madeira'][1])
    for k in range(3):
        s.linha(4 + k, 28, 23 + k, 12, R['madeira'][4 if k < 2 else 1])
    for m in (s.ret(1, 10, 28, 3), s.ret(1, 28, 28, 3), s.ret(1, 10, 3, 21), s.ret(26, 10, 3, 21)):
        s.relevo(m, R['madeira'], 4)
    return s.contorno()


def entulho(sem=1, w=30, h=17):
    """Pedras soltas, cada uma com contorno próprio, das do fundo para as da frente."""
    s = Sprite(w, h)
    r = rng(sem, 88)
    pedras = [(w * .5 + r.normal(0, w * .17), h * .55 + r.normal(0, h * .13), r.uniform(2.4, 5.6)) for _ in range(8)]
    for x, y, a in sorted(pedras, key=lambda p: p[1]):
        x, y = np.clip(x, a + 2, w - a - 2), np.clip(y, a * .8 + 2, h - a * .8 - 2)
        t0 = r.uniform(0, 1)
        p = [(x + a * np.cos(t) * r.uniform(.8, 1.1), y + a * .8 * np.sin(t) * r.uniform(.8, 1.1))
             for t in t0 + np.arange(0, 6.2, 1.05)]
        m = s.poligono(p)
        s.pinta(desloca(m, 0, 1) | desloca(m, 1, 1), R['chao1'][0])
        s.relevo(m, R['topo1'], int(r.integers(2, 4)))
    return s


def corrente(n=22):
    s = Sprite(8, n + 8)
    for k in range(0, n, 5):
        s.relevo(s.elipse(4, 3 + k, 2.4, 3), R['ferro'], 4)
        s.px(3, 2 + k, R['ferro'][1])
    s.relevo(s.elipse(4, n + 3, 3.2, 3.2), R['ferro'], 5)
    s.pinta(s.elipse(4, n + 3, 1.4, 1.4), (12, 14, 10))
    return s.contorno()


def poca(w=34, h=14):
    s = Sprite(w, h)
    m = s.elipse(w * .42, h * .5, w * .38, h * .42) | s.elipse(w * .7, h * .6, w * .26, h * .3)
    s.pinta(m, (30, 42, 32))
    s.pinta(m & ~desloca(m, 0, 1), (14, 20, 12))
    s.pinta(m & ~desloca(m, 0, -1), (74, 92, 58))
    s.pinta(s.ret(int(w * .25), int(h * .42), 8, 1) | s.ret(int(w * .5), int(h * .62), 6, 1), (112, 134, 88))
    return s


def samambaia(sem=1, k=1.0):
    """Frondes arqueadas com folíolos. Número, abertura e altura variam com a semente."""
    w, h = int(38 * k), int(28 * k)
    s = Sprite(w, h)
    r = rng(sem, 90)
    f = R['folha']
    n_frondes = int(r.integers(6, 12))
    abertura = r.uniform(.8, 1.25)
    puxa = r.uniform(-.18, .18)
    queda = r.uniform(.3, .55)
    claro = int(r.integers(0, 2))
    ordem = sorted(np.linspace(-1.05, 1.05, n_frondes) + r.uniform(-.14, .14, n_frondes), key=lambda a: -abs(a))
    for j, a in enumerate(ordem):
        a = a * abertura + puxa
        tom = min(3 + claro + int(j > n_frondes * .6), 5)
        n = int(h * r.uniform(.66, 1.08))
        for i in range(n):
            t = i / n
            x = w / 2 + np.sin(a) * i * .95
            y = h - 3 - np.cos(a) * i * .95 + t * t * h * queda * (1 + abs(a) * .4)
            lar = int(round((1 - abs(t - .35) * 1.35) * 3 * k))
            if i % 2 == 0:
                for d in range(1, lar + 1):
                    s.px(int(x - d), int(y + d * .5), f[max(tom - 1, 1)])
                    s.px(int(x + d), int(y + d * .5), f[max(tom - 1, 1)])
                    if d == lar:
                        s.px(int(x - d), int(y + d * .5), f[tom])
            s.px(int(x), int(y), f[tom])
    return s.contorno(tuple(f[1]))


def arbusto(sem=1, w=40, h=28, flores=False):
    """Copa de 2 a 4 lóbulos sorteados, com folhas de dois desenhos em camadas."""
    s = Sprite(w, h)
    r = rng(sem, 91)
    f = R['folha']
    copa = s.elipse(w * .5, h * .62, w * .42, h * .34)
    for _ in range(int(r.integers(2, 5))):
        cx, cy = w * r.uniform(.24, .74), h * r.uniform(.3, .58)
        copa |= s.elipse(cx, cy, min(w * r.uniform(.14, .27), cx - 1.5, w - cx - 1.5),
                         min(h * r.uniform(.2, .32), cy - 1.5))
    s.pinta(copa, f[1])
    folhas = []
    passo = int(r.integers(3, 5))
    for y in range(2, h - 2, 3):
        for x in range(1, w - 3, passo):
            folhas.append((x + int(r.integers(-1, 2)) + (y // 3 % 2) * 2, y + int(r.integers(-1, 2))))
    formas = [((0, 0, 1), (1, 0, 0), (2, 0, 0), (0, 1, 0), (1, 1, 0), (-1, 1, -1), (1, 2, -1), (0, 2, -1)),
              ((0, 0, 1), (1, 1, 1), (0, 1, 0), (-1, 0, 0), (2, 2, -1), (1, 2, -1), (-1, 1, -1))]
    for x, y in sorted(folhas, key=lambda p: -p[1]):
        if not (0 <= y < h and 0 <= x < w and copa[y, x]):
            continue
        luz = 1 - (y / h) * 1.05 - (x / w - .4) * .5
        t = int(np.clip(2 + luz * 4.2 + r.uniform(-.6, .6), 1, 5))
        for dx, dy, c in formas[int(r.integers(2))]:
            if copa[min(y + dy, h - 1), min(max(x + dx, 0), w - 1)]:
                s.px(x + dx, y + dy, f[min(max(t + c, 0), 6)])
    if flores:
        for _ in range(int(r.integers(4, 8))):
            x, y = int(r.integers(4, w - 5)), int(r.integers(3, h - 7))
            if copa[y, x]:
                for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                    s.px(x + dx, y + dy, (232, 236, 222))
                s.px(x, y, (178, 196, 170))
    return s.contorno(tuple(f[0]))


def vitoria_regia(sem=0):
    s = Sprite(15, 10)
    m = s.elipse(7, 5, 6, 3.8) & ~s.poligono([(7, 5), (14, 1), (14, 5)])
    s.pinta(desloca(m, 0, 1), R['agua'][0])
    s.relevo(m, R['folha'], 4)
    s.linha(3, 5, 7, 5, R['folha'][3])
    if sem % 2:
        s.pinta(s.ret(5, 2, 3, 2), (240, 214, 220))
        s.px(6, 2, (255, 250, 240))
    return s


def coluna():
    """Coluna quebrada de arenito."""
    s = Sprite(28, 40)
    r = R['topo2']
    s.cilindro(s.ret(5, 8, 18, 25), r, 5, 23, 1, 5)
    for x in (9, 14, 18):
        s.linha(x, 9, x, 32, r[1])
        s.linha(x + 1, 9, x + 1, 32, r[5 if x < 14 else 3])
    s.a[:14][s.poligono([(5, 0), (23, 0), (23, 12), (17, 8), (13, 13), (9, 9), (5, 10)])[:14]] = 0
    topo = s.poligono([(5, 10), (9, 8), (13, 12), (17, 7), (22, 11), (22, 13), (17, 10), (13, 15), (9, 11), (5, 13)])
    s.pinta(topo, r[6])
    s.relevo(s.ret(2, 33, 24, 5), r, 4)
    for x, y in ((3, 31), (6, 33), (8, 30), (20, 34)):
        s.pinta(s.ret(x, y, 3, 2), R['folha'][4])
        s.px(x, y, R['folha'][5])
    return s.contorno(CONTORNO2)


def sombra_oval(w, h, cor=(8, 10, 8), a=105):
    s = Sprite(w, h)
    m = s.elipse(w / 2, h / 2, w / 2, h / 2)
    s.a[m] = (*cor, a)
    return s


def teia(espelho=False):
    s = Sprite(20, 18)
    c = R['pedra'][5]
    for x, y in ((19, 1), (15, 9), (8, 14), (1, 17)):
        s.linha(0, 0, x, y, c)
    for k in (.35, .62, .9):
        p = [(19 * k, k), (15 * k, 9 * k), (8 * k, 14 * k), (k, 17 * k)]
        for a, b in zip(p, p[1:]):
            s.linha(a[0], a[1], b[0], b[1], R['pedra'][4])
    s.a[..., 3] = np.where(s.a[..., 3] > 0, 150, 0)
    return s.espelho() if espelho else s
