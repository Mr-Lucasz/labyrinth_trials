"""Chão, paredes, grama e água, a partir dos retângulos de colisão."""
import json
import os
from collections import deque
import numpy as np
from nucleo import R, U, CONTORNO1, CONTORNO2, Sprite, cola, desloca, dilata, rng, ruido

AQUI = os.path.dirname(os.path.abspath(__file__))
# Altura da face e quanto o topo avança para o norte (px de arte).
FACE = {'fase1': 48, 'fase2': 40}
ABA = {'fase1': 6, 'fase2': 5}


class Mapa:
    """Geometria de uma fase em pixels de arte. Fonte única: dados/<fase>.json."""

    def __init__(self, fase, d=None, altura_face=None):
        if d is None:
            with open(os.path.join(AQUI, 'dados', fase + '.json'), encoding='utf8') as f:
                d = json.load(f)
        self.fase = fase
        self.dados = d
        self.altura_face = altura_face or FACE[fase]
        self.esc = np.array(d['escala_px']) / U
        # Canto do mapa desenhado em múltiplo de 5, para cair na grade de arte.
        self.origem = np.round(np.array(d['origem_mundo']) / U) * U
        self.pocas = []
        self.w, self.h = [int(np.ceil(t * e)) for t, e in zip(d['tamanho_px'], self.esc)]
        self.ret = []
        self.solido = np.zeros((self.h, self.w), bool)
        for x, y, w, h in d['retangulos']:
            x0, y0 = np.round(np.array([x, y]) * self.esc).astype(int)
            x1, y1 = np.round(np.array([x + w, y + h]) * self.esc).astype(int)
            self.ret.append((x0, y0, x1, y1))
            self.solido[max(y0, 0):max(y1, 0), max(x0, 0):max(x1, 0)] = True
        self.agua = np.zeros_like(self.solido)
        for x, y, w, h in d['agua']:
            x0, y0 = np.round(np.array([x, y]) * self.esc).astype(int)
            x1, y1 = np.round(np.array([x + w, y + h]) * self.esc).astype(int)
            self.agua[y0:y1, x0:x1] = True
        self._separar()

    def px(self, x, y):
        """Pixel da imagem antiga -> pixel de arte."""
        return x * self.esc[0], y * self.esc[1]

    def mundo(self, x, y):
        """Mundo -> pixel de arte."""
        return (x - self.origem[0]) / U, (y - self.origem[1]) / U

    def _separar(self):
        """Em cada coluna, os últimos FACE px de um trecho sólido são a face."""
        H = self.altura_face
        self.face = np.zeros_like(self.solido)
        self.base = np.full(self.solido.shape, -1)   # y da base do trecho
        self.trechos = []
        for x in range(self.w):
            c = np.concatenate([[False], self.solido[:, x], [False]])
            ini = np.flatnonzero(c[1:] & ~c[:-1])
            fim = np.flatnonzero(~c[1:] & c[:-1])
            for a, b in zip(ini, fim):
                if b >= self.h:      # encosta no fim do mapa: só topo
                    continue
                t = max(b - H, a + 7)
                self.face[t:b, x] = True
                self.base[t:b, x] = b
                self.trechos.append((x, t, b))
        self.topo = self.solido & ~self.face


def segmentos(mapa):
    """Agrupa colunas vizinhas com a mesma base: cada grupo é um pano de parede."""
    por_base = {}
    for x, t, b in mapa.trechos:
        por_base.setdefault((b, t), []).append(x)
    for (b, t), xs in sorted(por_base.items()):
        ini = ant = xs[0]
        for x in xs[1:] + [None]:
            if x is None or x != ant + 1:
                yield ini, ant + 1, t, b
                ini = x
            ant = x


# ---------------------------------------------------------------- pedra

def bloco(idx, m, x0, y0, x1, y1, base, r, quebra=0.35):
    """Uma pedra com aresta clara quebrada, aresta escura e cantos gastos."""
    H, W = idx.shape
    x0c, y0c, x1c, y1c = max(x0, 0), max(y0, 0), min(x1, W), min(y1, H)
    if x1c - x0c < 1 or y1c - y0c < 1:
        return
    w, h = x1 - x0, y1 - y0
    b = np.full((h, w), base)
    if w > 2 and h > 2:
        b[0, :] = base + 1
        b[:, 0] = base + 1
        b[-1, :] = base - 1
        b[:, -1] = base - 1
        # A luz não corre a aresta inteira: some num trecho contínuo.
        if w > 7 and r.random() < quebra * 2:
            c = int(w * r.uniform(.2, .5))
            i = int(r.integers(1, w - c))
            b[0, i:i + c] = base
        for cy, cx in ((0, 0), (0, -1), (-1, 0), (-1, -1)):
            if r.random() < .7:
                b[cy, cx] = -9      # canto gasto: vira junta
    s = b[y0c - y0:y1c - y0, x0c - x0:x1c - x0]
    alvo = idx[y0c:y1c, x0c:x1c]
    ok = m[y0c:y1c, x0c:x1c] & (s > -9)
    alvo[ok] = s[ok]


def rachadura(idx, m, x, y, n, r, escuro=1):
    dx = r.choice([-1, 1])
    for _ in range(n):
        if 0 <= y < idx.shape[0] and 0 <= x < idx.shape[1] - 1 and m[y, x]:
            idx[y, x] = escuro
        if r.random() < .6:
            x += dx
        if r.random() < .75:
            y += 1
        if r.random() < .15:
            dx = -dx


def pintar_faces(mapa, idx, sem):
    f2 = mapa.fase == 'fase2'
    curso = 6 if f2 else 8
    for x0, x1, t, b in segmentos(mapa):
        m = np.zeros_like(mapa.face)
        m[t:b, x0:x1] = True
        idx[t:b, x0:x1] = 1                       # juntas
        n = (b - t + curso - 1) // curso
        for k in range(n):
            # As fiadas contam a partir da base, para casar entre panos.
            yb = b - k * curso
            r = rng(sem, b, k)
            x = -int(r.integers(0, 14))
            while x < x1:
                w = int(r.integers(10, 21) if not f2 else r.integers(8, 17))
                if x + w > x0:
                    rb = rng(sem, b, k, x + 99)
                    v = rb.random()
                    base = 3 + (v > .84) - (v < .16)
                    bloco(idx, m, x, yb - curso + 1, x + w - 1, yb, base, rb)
                    if rb.random() < .09:
                        rachadura(idx, m, x + int(rb.integers(3, w - 2)), yb - curso + 1, curso - 1, rb)
                x += w
        # Sombra do beiral em degraus e base escurecida.
        idx[t:t + 2, x0:x1] = 0
        idx[t + 2:t + 5, x0:x1] -= 1
        idx[b - 2:b, x0:x1] -= 1
        idx[t:b, x1 - 1] -= 1                     # quina leste
        idx[t + 2:b, x0] += 1                     # quina oeste
        if x1 - x0 > 8:
            idx[t + 2:b, x1 - 3:x1 - 1] -= 1


def componentes(m):
    rot = np.zeros(m.shape, int)
    n = 0
    for y, x in zip(*np.nonzero(m)):
        if rot[y, x]:
            continue
        n += 1
        fila = deque([(y, x)])
        rot[y, x] = n
        pts = []
        while fila:
            a, c = fila.popleft()
            pts.append((a, c))
            for p, q in ((a + 1, c), (a - 1, c), (a, c + 1), (a, c - 1)):
                if 0 <= p < m.shape[0] and 0 <= q < m.shape[1] and m[p, q] and not rot[p, q]:
                    rot[p, q] = n
                    fila.append((p, q))
        ys, xs = zip(*pts)
        yield rot == n, min(xs), min(ys), max(xs) + 1, max(ys) + 1


def corridas(m, eixo):
    """Comprimento do trecho contínuo que contém cada pixel."""
    if eixo == 0:
        return corridas(m.T, 1).T
    out = np.zeros(m.shape, int)
    for y in range(m.shape[0]):
        c = np.concatenate([[False], m[y], [False]])
        for a, b in zip(np.flatnonzero(c[1:] & ~c[:-1]), np.flatnonzero(~c[1:] & c[:-1])):
            out[y, a:b] = b - a
    return out


def mascara_topo(mapa):
    """Topo desenhado: sobe ABA px sobre o chão ao norte."""
    aba = ABA[mapa.fase]
    m = mapa.topo.copy()
    for k in range(1, aba + 1):
        m |= desloca(mapa.topo, 0, -k)
    return m & ~mapa.face


def pintar_topos(mapa, idx, sem):
    m = mascara_topo(mapa)
    idx[m] = 1
    lim = 24 if mapa.fase == 'fase1' else 16
    ch, cv = corridas(m, 1), corridas(m, 0)
    horizontal = (ch >= cv) | (ch > lim * 1.6)
    for orient in (True, False):
        for c, x0, y0, x1, y1 in componentes(m & (horizontal == orient)):
            r = rng(sem, x0, y0, 7)
            if orient:
                esp = y1 - y0
                filas = max(1, round(esp / 19))
                for f in range(filas):
                    ya, yb = y0 + esp * f // filas, y0 + esp * (f + 1) // filas
                    x = x0 - int(r.integers(0, 6))
                    while x < x1:
                        w = int(r.integers(13, 24))
                        if x1 - x - w < 7:
                            w = x1 - x
                        v = r.random()
                        bloco(idx, c, x, ya, x + w - 1, yb - (f < filas - 1), 3 + (v > .55) - (v < .12), r)
                        if r.random() < .16:
                            rachadura(idx, c, x + int(r.integers(3, max(4, w - 3))), ya, 7, r, 2)
                        x += w
            else:
                y = y0
                while y < y1:
                    h = int(r.integers(12, 20))
                    if y1 - y - h < 7:
                        h = y1 - y
                    v = r.random()
                    bloco(idx, c, x0, y, x1, y + h - 1, 3 + (v > .55) - (v < .12), r)
                    if r.random() < .16:
                        rachadura(idx, c, x0 + int(r.integers(3, max(4, x1 - x0 - 3))), y, 7, r, 2)
                    y += h
    # Arestas externas: noroeste acesa, sudeste em sombra, quina sul brilhante.
    idx[m & ~desloca(m, 1, 0)] = 5
    idx[m & ~desloca(m, -1, 0)] = 2
    idx[m & ~desloca(m, 0, 1)] = 5
    quina = m & desloca(mapa.face, 0, -1)
    idx[quina & (idx > 1)] = 6
    return m


def sombra_projetada(mapa, comp):
    """Sombra das paredes no chão, para sudeste, com borda reta."""
    s = np.zeros_like(mapa.solido)
    for i in range(1, comp + 1):
        s |= desloca(mapa.solido, i, (i + 1) // 2)
    return s & ~mapa.solido


def lajes(mapa, idx, sem):
    """Lajes em fiadas de altura variável, algumas partidas em duas."""
    m = np.ones_like(mapa.solido)
    tom = ruido(mapa.w, mapa.h, 70, sem + 1, 2)
    y, linha = 0, 0
    while y < mapa.h:
        r = rng(sem, linha, 3)
        h = int(r.integers(14, 21))
        x = -int(r.integers(0, 20))
        while x < mapa.w:
            w = int(r.integers(16, 33))
            cy, cx = min(y + h // 2, mapa.h - 1), int(np.clip(x + w // 2, 0, mapa.w - 1))
            v = r.random()
            base = 3 + int(tom[cy, cx] > .62) - int(v < .07)
            if h >= 17 and v > .82:
                k = h // 2
                bloco(idx, m, x, y, x + w - 1, y + k - 1, base, r)
                bloco(idx, m, x, y + k, x + w - 1, y + h - 1, base, r)
            else:
                bloco(idx, m, x, y, x + w - 1, y + h - 1, base, r)
            if r.random() < .05:
                rachadura(idx, m, x + int(r.integers(4, w - 3)), y, int(r.integers(12, 26)), r)
            if r.random() < .14:             # lasca: cunha escura num canto
                k = int(r.integers(2, 5))
                for i in range(k):
                    yy, xx = y + h - 2 - i, x + w - 2
                    if 0 <= yy < mapa.h and k - i <= xx < mapa.w:
                        idx[yy, xx - (k - i) + 1:xx + 1] = 1
            x += w
        y += h
        linha += 1


FOLHAS = [[".4.", "343", ".1."], ["43", "31"], [".5.", "443", "131"], ["4.", "34", "1."]]


def manchas(cor, onde, campo, limiar, r_cor, sem, juntas=None):
    """Musgo: manchas de borda miúda cobertas por tufinhos, não silhuetas lisas."""
    h, w = onde.shape
    campo = campo + (ruido(w, h, 5, sem + 40) - .5) * .22
    m = (campo > limiar) & onde
    if juntas is not None:
        m |= juntas & onde & (campo > limiar - .13)
    viz = sum(desloca(m, dx, dy).astype(int) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    m &= viz >= 2
    t = np.full(m.shape, 2)
    t[campo > limiar + .16] = 3
    t[m & ~desloca(m, 0, 1)] = 3
    t[m & ~desloca(m, 0, -1)] = 1
    cor[m] = r_cor[np.clip(t[m], 0, len(r_cor) - 1)]
    for x, y, r in pontos_espacados(w, h, 5, sem + 41):
        c = FOLHAS[int(r.integers(len(FOLHAS)))]
        if y + 3 < h and x + 3 < w and m[y:y + len(c), x:x + len(c[0])].all():
            carimbo(cor, c, x, y, r_cor, 0 if t[y + 1, x + 1] >= 3 else -1)
    return m


def umidade(mapa, sem):
    """Onde o musgo tem motivo para nascer: pé de parede, canto interno e perto de poça."""
    perto = np.clip((perto_da_parede(mapa, 14) - .25) / .75, 0, 1)
    lado = np.zeros_like(mapa.solido)
    topo = np.zeros_like(mapa.solido)
    for k in range(1, 15):
        lado |= desloca(mapa.solido, k, 0) | desloca(mapa.solido, -k, 0)
        topo |= desloca(mapa.solido, 0, k) | desloca(mapa.solido, 0, -k)
    canto = lado & topo
    yy, xx = np.mgrid[0:mapa.h, 0:mapa.w]
    agua = np.zeros((mapa.h, mapa.w))
    for x, y, raio in mapa.pocas:
        agua = np.maximum(agua, np.clip(1.6 - np.hypot(xx - x, (yy - y) * 1.5) / raio, 0, 1))
    return perto * .42 + canto * .30 + agua * .55 + (ruido(mapa.w, mapa.h, 26, sem, 2) - .5) * .55


def musgo_motivado(cor, onde, juntas, umid, r_cor, sem, limiar=.34):
    """Fios nas juntas úmidas e almofadas só onde a umidade é muita."""
    h, w = onde.shape
    miudo = ruido(w, h, 6, sem + 40)
    nas_juntas = juntas & onde & (umid + (miudo - .5) * .3 > limiar)
    borda_junta = dilata(nas_juntas) & onde & (miudo > .52) & (umid > limiar + .08)
    almofada = onde & (umid + (miudo - .5) * .42 > limiar + .30) & dilata(juntas, 3)
    m = nas_juntas | borda_junta | almofada
    viz = sum(desloca(m, dx, dy).astype(int) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    m &= viz >= 1
    cor[m] = r_cor[1]
    grosso = m & (borda_junta | almofada)
    cor[grosso] = r_cor[2]
    cor[grosso & ~desloca(m, 0, 1)] = r_cor[3]
    cor[grosso & ~desloca(m, 0, -1)] = r_cor[1]
    for x, y, r in pontos_espacados(w, h, 5, sem + 41):
        c = FOLHAS[int(r.integers(len(FOLHAS)))]
        if r.random() < .5:
            c = [l[::-1] for l in c]
        if y + 3 < h and x + 3 < w and almofada[y:y + len(c), x:x + len(c[0])].all():
            carimbo(cor, c, x, y, r_cor, -1)
    return m


def serrilhar(campo, sem, amp=4):
    """Desloca colunas para a borda das manchas parecer lâminas de grama."""
    h, w = campo.shape
    r = rng(sem, 5)
    jy = r.integers(0, amp + 1, w)
    jy[::2] //= 2
    ys = np.clip(np.arange(h)[:, None] + jy[None, :], 0, h - 1)
    return campo[ys, np.arange(w)[None, :]]


TUFOS = [
    ["..5..", "4.5.4", ".454.", "..3.."],
    [".5...", ".4.5.", "3.44.", ".333."],
    ["...5", "5.4.", ".44.", ".3.."],
    ["4..", ".5.", ".4.", "33."],
    ["5.5.5", ".444.", ".333."],
    ["..5", ".54", "54.", "4..", "3.."],
    ["5..4", ".54.", ".44.", "..3."],
    [".5..5.", ".4.54.", "..443.", "..33.."],
    ["6", "5", "4", "3"],
    ["5.....", ".4..5.", ".34.4.", "..333."],
]


def pontos_espacados(w, h, dist, sem):
    """Um ponto por célula, com folga: espalha sem amontoar."""
    r = rng(sem, 11)
    for gy in range(0, h, dist):
        for gx in range(0, w, dist):
            yield (gx + int(r.integers(0, dist)), gy + int(r.integers(0, dist)), r)


def carimbo(cor, linhas, x, y, r_cor, desvio=0):
    for j, l in enumerate(linhas):
        for i, c in enumerate(l):
            if c != '.' and 0 <= y + j < cor.shape[0] and 0 <= x + i < cor.shape[1]:
                cor[y + j, x + i] = r_cor[min(max(int(c) + desvio, 0), len(r_cor) - 1)]


# ---------------------------------------------------------------- fases

def perto_da_parede(mapa, n=26):
    d = np.zeros(mapa.solido.shape)
    m = mapa.solido.copy()
    for k in range(n):
        d[m] += 1
        m = dilata(m)
    return d / n


def fase1(mapa, sem=31):
    """Devolve (chao RGB, paredes RGBA)."""
    idx = np.full(mapa.solido.shape, 1)
    lajes(mapa, idx, sem)
    juntas = idx <= 1
    sombra = sombra_projetada(mapa, 11)
    contato = dilata(mapa.solido, 3) & ~mapa.solido
    idx = idx - sombra.astype(int)
    idx = idx - (contato & desloca(mapa.solido, 0, 3)).astype(int)
    chao = R['chao1'][np.clip(idx, 0, 6)]
    umid = umidade(mapa, sem + 2)
    mm = musgo_motivado(chao, ~mapa.solido, juntas, umid, R['musgo1'], sem, .28)
    escuro = mm & sombra
    chao[escuro] = (chao[escuro] * .72).astype(np.uint8)

    par = np.zeros((*mapa.solido.shape, 4), np.uint8)
    iF = np.zeros(mapa.solido.shape, int)
    pintar_faces(mapa, iF, sem)
    iT = np.zeros(mapa.solido.shape, int)
    mt = pintar_topos(mapa, iT, sem)
    par[mapa.face, :3] = R['face1'][np.clip(iF[mapa.face], 0, 6)]
    par[mt, :3] = R['topo1'][np.clip(iT[mt], 0, 6)]
    par[mapa.face | mt, 3] = 255
    # Umidade: musgo escorrendo do topo e subindo da base.
    v = np.where(mapa.face, mapa.base - np.arange(mapa.h)[:, None], 99)
    sub = ruido(mapa.w, mapa.h, 18, sem + 4, 2) + np.clip((7 - v) / 18, -.6, .35)
    cor = par[..., :3].copy()
    manchas(cor, mapa.face, sub, .92, (R['musgo1'] * np.array([.8, .86, .9])).astype(np.uint8), sem + 1)
    q = ruido(mapa.w, mapa.h, 26, sem + 6, 3)
    # No topo: só nas juntas e nas quinas que juntam água (noroeste das pedras).
    fresta = mt & (iT == 1) & desloca(mt, 0, 1) & desloca(mt, 1, 0)
    musgo_motivado(cor, mt, fresta, umid * .6 + (q - .5) * .9 + .10, R['musgo1'], sem + 2, .46)
    for x0, x1, t, b in segmentos(mapa):   # fios de musgo em grupos de tamanhos variados
        x = x0 + 2
        while x < x1 - 3:
            r = rng(sem, x, b, 5)
            if q[max(t - 3, 0), x] > .72:
                n = int(r.integers(2, 6)) if r.random() < .5 else int(r.integers(5, 15))
                larg = int(r.integers(1, 4))
                for i in range(larg):
                    k = max(1, n - abs(i - larg // 2) * int(r.integers(1, 5)))
                    cor[t:min(t + k, b), x + i] = R['musgo1'][2]
                    cor[min(t + k, b) - 1, x + i] = R['musgo1'][1]
                    cor[t:t + 2, x + i] = R['musgo1'][3]
                x += larg
            x += int(r.integers(1, 6))
    par[..., :3] = cor
    borda(par, CONTORNO1)
    return chao, par


def borda(par, cor):
    m = par[..., 3] > 0
    c = dilata(m) & ~m
    par[c] = (*cor, 255)


def pintar_agua(mapa, cor, m, sem, quadro=0):
    ys, xs = np.nonzero(m)
    y0 = ys.min()
    yy, xx = np.mgrid[0:mapa.h, 0:mapa.w]
    fundo = ruido(mapa.w, mapa.h, 30, sem + 20, 2)
    idx = 1 + (fundo > .35).astype(int) + (fundo > .75).astype(int)
    idx[(yy - y0) < 5] = 0                    # sombra da parede na água
    r = rng(sem, 21)
    for y in range(y0 + 6, ys.max(), 3):       # ondas: traços curtos que andam
        x = xs.min() + int(r.integers(0, 18))
        while x < xs.max():
            n = int(r.integers(3, 11))
            d = int(round(1.6 * np.sin(quadro * np.pi / 2 + y * .9)))
            a = slice(max(x + d, 0), x + d + n)
            idx[y, a] += 1
            if n > 7:
                idx[y + 1, max(x + d + 2, 0):x + d + n - 2] -= 1
            x += n + int(r.integers(9, 26))
    idx[(yy - y0 == 5)] = 5
    idx[(yy - y0 == 6) & ((xx + quadro) % 7 < 4)] = 4
    cor[m] = R['agua'][np.clip(idx[m], 0, 6)]


def fase2(mapa, sem=57):
    h, w = mapa.solido.shape
    base = ruido(w, h, 46, sem, 2) * .75 + ruido(w, h, 13, sem + 1) * .25
    base = serrilhar(base, sem)
    idx = np.full((h, w), 3)
    idx[base > .63] = 4
    idx[base < .33] = 2
    chao = R['grama'][idx]
    # Terra batida nos corredores, com grama avançando pela borda.
    t = ruido(w, h, 40, sem + 3, 3) - perto_da_parede(mapa, 16) * .16
    t = serrilhar(t, sem + 9, 3)
    terra = (t > .74) & ~mapa.solido
    it = np.full((h, w), 3)
    grao = ruido(w, h, 22, sem + 4, 3)
    it[grao > .60] = 4
    it[grao < .26] = 2
    it[terra & ~desloca(terra, 0, 1)] = 1
    it[terra & ~desloca(terra, 0, 2) & desloca(terra, 0, 1)] = 2
    it[terra & ~desloca(terra, 0, -1)] = 4
    chao[terra] = R['terra'][it[terra]]
    for x, y, r in pontos_espacados(w, h, 8, sem + 12):   # pedrinhas e torrões
        if terra[max(y - 2, 0):y + 4, max(x - 2, 0):x + 5].all() and r.random() < .5:
            carimbo(chao, [["54.", "431"], ["5", "1"], [".2.", "2.2"], ["454", "343", ".1."]][int(r.integers(4))], x, y, R['terra'])
    # Restos de calçamento engolidos pela grama.
    im = np.full((h, w), -9)
    for x, y, r in pontos_espacados(w, h, 30, sem + 5):
        if r.random() < .34 and not mapa.solido[max(y - 4, 0):y + 12, max(x - 6, 0):x + 16].any():
            for k in range(int(r.integers(1, 4))):
                bw, bh = int(r.integers(8, 14)), int(r.integers(6, 9))
                bx, by = x + int(k * 11 * r.uniform(.8, 1.1)), y + int(r.integers(-3, 4))
                bloco(im, np.ones((h, w), bool), bx, by, bx + bw, by + bh, 3, r)
    pedra = (im > -9) & ~mapa.solido & (base < .72)
    chao[desloca(pedra, 0, 1) & ~pedra] = R['grama'][1]
    chao[pedra] = (R['pedra'][np.clip(im[pedra] + 1, 0, 6)] * .55 + R['terra'][np.clip(im[pedra] + 1, 0, 5)] * .45).astype(np.uint8)
    # Tufos: mais densos nas manchas claras.
    usados = {}
    for x, y, r in pontos_espacados(w, h, 9, sem + 6):
        yy, xx = min(y + 3, h - 1), min(x + 2, w - 1)
        if terra[yy, xx] or pedra[yy, xx]:
            continue
        k = idx[yy, xx]
        if r.random() >= (.62 if k == 4 else .34):
            continue
        gx, gy = x // 9, y // 9
        perto = {usados.get(c) for c in ((gx - 1, gy), (gx, gy - 1), (gx - 1, gy - 1), (gx + 1, gy - 1))}
        v = int(r.integers(len(TUFOS) * 2))
        while v // 2 in {p // 2 for p in perto if p is not None}:
            v = (v + 2) % (len(TUFOS) * 2)
        usados[(gx, gy)] = v
        desenho = TUFOS[v // 2]
        if v % 2:
            desenho = [l[::-1] for l in desenho]
        carimbo(chao, desenho, x, y, R['grama'], k - 3)
    for x, y, r in pontos_espacados(w, h, 26, sem + 7):   # florzinhas brancas
        if r.random() < .22 and not terra[min(y, h - 1), min(x, w - 1)]:
            for k in range(int(r.integers(2, 5))):
                fx, fy = x + int(r.integers(-5, 6)), y + int(r.integers(-3, 4))
                carimbo(chao, [".6.", "656", ".2."], fx, fy, np.vstack([R['grama'][:5], R['bronze'][4:5], R['topo2'][6:7]]))
    # Sombra projetada: troca de rampa, não preto por cima.
    s = sombra_projetada(mapa, 10)
    chao[s] = (chao[s] * np.array([.56, .64, .78])).astype(np.uint8)
    c = desloca(mapa.solido, 0, 3) & ~mapa.solido
    chao[c] = (chao[c] * .7).astype(np.uint8)
    agua = mapa.agua
    pintar_agua(mapa, chao, agua, sem)
    beirada(mapa, chao, sem)

    par = np.zeros((h, w, 4), np.uint8)
    iF = np.zeros((h, w), int)
    pintar_faces(mapa, iF, sem)
    iT = np.zeros((h, w), int)
    mt = pintar_topos(mapa, iT, sem)
    par[mapa.face, :3] = R['face2'][np.clip(iF[mapa.face], 0, 6)]
    par[mt, :3] = R['topo2'][np.clip(iT[mt], 0, 6)]
    par[mapa.face | mt, 3] = 255
    cor = par[..., :3].copy()
    v = np.where(mapa.face, mapa.base - np.arange(h)[:, None], 99)
    q = ruido(w, h, 24, sem + 8, 3)
    sub = serrilhar(ruido(w, h, 15, sem + 9), sem, 3) + np.clip((6 - v) / 14, -.6, .45)
    manchas(cor, mapa.face, sub, .84, R['folha'], sem + 1)
    manchas(cor, mt, q, .80, R['folha'][1:], sem + 2)
    par[..., :3] = cor
    borda(par, CONTORNO2)
    hera(mapa, par, q, sem)
    return chao, par


def beirada(mapa, cor, sem):
    """Pedras a oeste, leste e sul da lagoa, com junco em quatro pontos."""
    ys, xs = np.nonzero(mapa.agua)
    if not len(ys):
        return
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    r = rng(sem, 61)
    idx = np.full((mapa.h, mapa.w), -9)
    todo = np.ones_like(mapa.solido)
    pontos = [(x, y1 - 3) for x in range(x0 - 3, x1 - 2, 7)]
    pontos += [(lado, y) for y in range(y0 + 6, y1 - 4, 7) for lado in (x0 - 3, x1 - 3)]
    for px, py in pontos:
        bw, bh = int(r.integers(5, 8)), int(r.integers(5, 7))
        bx, by = px + int(r.integers(-1, 2)), py + int(r.integers(-1, 2))
        sombra = np.zeros_like(todo)
        sombra[max(by + 1, 0):by + bh + 2, max(bx + 1, 0):bx + bw + 2] = True
        cor[sombra & ~mapa.solido] = (cor[sombra & ~mapa.solido] * .6).astype(np.uint8)
        bloco(idx, todo, bx, by, bx + bw, by + bh, int(r.integers(3, 5)), r)
    m = (idx > -9) & ~mapa.solido
    cor[dilata(m) & ~m & ~mapa.solido] = CONTORNO2
    cor[m] = R['pedra'][np.clip(idx[m], 0, 6)]
    cor[m & ~desloca(m, 0, 1) & (ruido(mapa.w, mapa.h, 5, sem + 62) > .55)] = R['folha'][4]
    for jx, jy, n in ((x0 + 6, y1 - 4, 5), (x1 - 8, y1 - 5, 3), (x0 + 3, y0 + 24, 4), (x1 - 4, y0 + 40, 3)):
        for k in range(n):
            x, alt = jx + k * 2 - n + int(r.integers(0, 2)), int(r.integers(8, 15))
            incl = int(r.integers(-2, 3))
            for i in range(alt):
                yy, xx = jy - i, x + int(round(incl * (i / alt) ** 2))
                if 0 <= yy < mapa.h and 0 <= xx < mapa.w:
                    cor[yy, xx] = R['folha'][3 if i < alt * .5 else 5]
                    if xx + 1 < mapa.w:
                        cor[yy, xx + 1] = R['folha'][1]
            if k % 2 == 0 and jy - alt > 1:
                cor[jy - alt - 1:jy - alt + 2, x + incl] = R['madeira'][3]


def hera(mapa, par, q, sem):
    """Cordões de hera pendurados do topo, com folhas em pares."""
    for x0, x1, t, b in segmentos(mapa):
        r = rng(sem, x0, b, 77)
        if b - t < 14:
            continue
        x = x0 + int(r.integers(3, 12))
        while x < x1 - 4:
            if q[max(t - 2, 0), x] > .60:
                for k in range(int(r.integers(2, 5))):
                    _cordao(par, x + k * 3 + int(r.integers(-1, 2)), t - int(r.integers(1, 6)),
                            int(r.integers(8, b - t - 2)), r, x0, x1)
                x += 16
            x += int(r.integers(6, 18))


def _cordao(par, x, y, n, r, x0, x1):
    f = R['folha']
    for i in range(n):
        yy = y + i
        if not (x0 + 1 <= x < x1 - 3 and 0 <= yy < par.shape[0] - 2):
            return
        par[yy, x] = (*f[1], 255)
        if i % 3 == 0:
            lado = 1 if (i // 3) % 2 else -1
            tom = 4 if i < n * .35 else 3
            for dx, dy, c in ((lado, 0, tom + 1), (2 * lado, 0, tom), (lado, 1, tom), (2 * lado, 1, 1), (0, 0, tom)):
                par[yy + dy, x + dx] = (*f[c], 255)
        if r.random() < .12:
            x += int(r.choice([-1, 1]))
