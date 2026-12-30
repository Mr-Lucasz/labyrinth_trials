"""Núcleo do gerador de arte: rampas de cor, sprites, ruído e sombreamento.

Unidade: 1 pixel de arte = 5 unidades do mundo = 3 pixels de tela (zoom 0,6).
Nada aqui sorteia cor por pixel: toda variação é por bloco, mancha ou carimbo.
"""
import numpy as np
from PIL import Image

U = 5            # unidades do mundo por pixel de arte
TELA = 3         # pixels de tela por pixel de arte no zoom de jogo
VISTA = (384, 216)


def hexa(c):
    c = c.lstrip('#')
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def rampa(texto):
    return np.array([hexa(c) for c in texto.split()], dtype=np.uint8)


R = {
    # Fase 1: masmorra oliva
    'chao1':  rampa('13160d 212515 31351e 434728 555831 68693d 7f7d4d'),
    'topo1':  rampa('1f2010 383719 545128 706a38 8c854b a79f62 c6bd82'),
    'face1':  rampa('0c100b 171d12 232c1b 313c25 414e30 53623c 6a7a4c'),
    'musgo1': rampa('18270f 263e15 38591c 517826 719635 99b64c'),
    # Fase 2: ruínas
    'grama':  rampa('0f2a22 173d29 22532e 316a33 47833a 669d43 93b955'),
    'terra':  rampa('33251a 4d3824 6b5032 886a43 a48557 bfa273'),
    'topo2':  rampa('43352a 65523b 8b7350 af9468 ccb282 e2cf9f f4e8c4'),
    'face2':  rampa('1d1a1c 312a2a 49403b 63564b 7d6d5c 97866f b2a288'),
    'agua':   rampa('0a2433 0e3845 145058 1e6d6e 3b918a 74bda9 d0f0dc'),
    'folha':  rampa('0d2620 143a28 1f522c 317034 4f913c 7eb44a b5d46a'),
    # Materiais comuns
    'madeira': rampa('1d120c 33200f 4f3318 6e4a24 8f6533 b08449 cfa766'),
    'ferro':  rampa('101316 1e2428 313a3f 4a565a 69777a 93a09e c5cdc6'),
    'bronze': rampa('23170b 40290f 664416 8e6421 b88a34 dcb457 f6de93'),
    'pedra':  rampa('17181a 292b2d 3e4143 575b5b 737775 949891 b9bcb0'),
    'pele':   rampa('5c3020 8b4f30 b97845 d99c61 efc088'),
    'cabelo': rampa('0f0b0d 1b1416 2b1f1d 422f26 5f4634'),
    'roupa':  rampa('101417 1b2325 2a3633 3e4d43 586a57'),
    'cachecol': rampa('17304a 22507a 3679a6 62a9cc a6d9e6'),
    # Cores de jogo: saturadas e exclusivas de itens e pistas
    'vermelho': rampa('3f0b14 731420 ad2229 de4236 f87a58 ffc09a'),
    'amarelo':  rampa('4a2806 84500b c98613 f3b923 ffdf5a fff6b8'),
    'verde':    rampa('072f1e 0b5230 148047 2cb35c 6fdc7c c4f7b0'),
    'azul':     rampa('0c1d4d 173a86 2562c0 3f92e6 7cc2f8 cfeeff'),
    'laranja':  rampa('451a08 80340d bf5916 ea8428 ffb455 ffe3a4'),
    'osso':     rampa('3a3323 6b6146 a0956c cfc597 efe9c4 fffce4'),
    'fogo':     rampa('7a1c08 c8400c f4801a ffc03a fff08a fffbe0'),
}
CONTORNO1 = hexa('0a0c07')
CONTORNO2 = hexa('12181a')


def rng(*semente):
    return np.random.default_rng([abs(int(s)) for s in semente])


def ruido(w, h, celula, semente, oitavas=1):
    """Ruído suave em 0..1. Só é usado depois de passar por limiares."""
    total = np.zeros((h, w))
    peso = 0.0
    for o in range(oitavas):
        c = max(2, celula / 2 ** o)
        gw, gh = int(w / c) + 4, int(h / c) + 4
        g = rng(semente, o).random((gh, gw)).astype(np.float32)
        im = Image.fromarray(g).resize((int(gw * c), int(gh * c)), Image.BICUBIC)
        a = np.asarray(im)[int(c):int(c) + h, int(c):int(c) + w]
        total += a * 0.5 ** o
        peso += 0.5 ** o
    total /= peso
    lo, hi = np.percentile(total, [1, 99])
    return np.clip((total - lo) / (hi - lo), 0, 1)


def desloca(m, dx, dy, fora=False):
    s = np.full_like(m, fora)
    h, w = m.shape[:2]
    s[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = \
        m[max(0, -dy):h + min(0, -dy), max(0, -dx):w + min(0, -dx)]
    return s


def dilata(m, n=1, diagonais=False):
    for _ in range(n):
        s = m | desloca(m, 1, 0) | desloca(m, -1, 0) | desloca(m, 0, 1) | desloca(m, 0, -1)
        if diagonais:
            s |= desloca(m, 1, 1) | desloca(m, -1, 1) | desloca(m, 1, -1) | desloca(m, -1, -1)
        m = s
    return m


class Sprite:
    """Tela RGBA pequena com primitivas de pixel art. Luz sempre do noroeste."""

    def __init__(self, w, h):
        self.a = np.zeros((h, w, 4), np.uint8)
        self.h, self.w = h, w
        self.yy, self.xx = np.mgrid[0:h, 0:w]

    # --- máscaras ---
    def ret(self, x, y, w, h):
        return (self.xx >= x) & (self.xx < x + w) & (self.yy >= y) & (self.yy < y + h)

    def elipse(self, cx, cy, rx, ry):
        m = ((self.xx + .5 - cx) / rx) ** 2 + ((self.yy + .5 - cy) / ry) ** 2 <= 1.0
        if min(rx, ry) < 4:
            return m
        # Tira o pixel solitário dos quatro extremos.
        return m & (desloca(m, 1, 0) | desloca(m, -1, 0)) & (desloca(m, 0, 1) | desloca(m, 0, -1))

    def poligono(self, pontos):
        from PIL import ImageDraw
        im = Image.new('1', (self.w, self.h))
        ImageDraw.Draw(im).polygon([tuple(p) for p in pontos], fill=1)
        return np.array(im)

    # --- pintura ---
    def pinta(self, m, cor):
        self.a[m] = (*[int(v) for v in cor[:3]], 255)

    def px(self, x, y, cor):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (*[int(v) for v in cor[:3]], 255)

    def linha(self, x0, y0, x1, y1, cor):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
        for i in range(n + 1):
            self.px(int(round(x0 + (x1 - x0) * i / n)), int(round(y0 + (y1 - y0) * i / n)), cor)

    def indices(self, m, r, idx):
        idx = np.clip(idx, 0, len(r) - 1).astype(int)
        self.a[m, :3] = r[idx[m]]
        self.a[m, 3] = 255

    def relevo(self, m, r, base=3, borda=1, forca=1):
        """Bloco com volume: borda clara a noroeste, escura a sudeste."""
        idx = np.full((self.h, self.w), base)
        for k in range(1, borda + 1):
            idx[m & (~desloca(m, 0, k) | ~desloca(m, k, 0))] = base + forca
            idx[m & (~desloca(m, 0, -k) | ~desloca(m, -k, 0))] = base - forca
        self.indices(m, r, idx)

    def bola(self, m, r, cx, cy, rx, ry, lo=1, hi=None):
        """Volume arredondado em faixas de cor (sem gradiente)."""
        hi = len(r) - 1 if hi is None else hi
        nx = (self.xx + .5 - cx) / rx
        ny = (self.yy + .5 - cy) / ry
        d = 1 - np.sqrt((nx + .38) ** 2 + (ny + .42) ** 2) / 1.5
        self.indices(m, r, lo + np.floor(np.clip(d, 0, .999) * (hi - lo + 1)))

    def cilindro(self, m, r, x0, x1, lo=1, hi=5):
        t = (self.xx + .5 - x0) / (x1 - x0)
        d = 1 - np.abs(t - .3) / .72
        self.indices(m, r, lo + np.floor(np.clip(d, 0, .999) * (hi - lo + 1)))

    def contorno(self, cor=CONTORNO1, diagonais=False):
        """Contorno de 1 px por fora; o sprite precisa de margem."""
        m = self.a[..., 3] > 0
        self.pinta(dilata(m, 1, diagonais) & ~m, cor)
        return self

    def cola(self, s, x, y):
        cola(self.a, s.a if isinstance(s, Sprite) else s, x, y)
        return self

    def espelho(self):
        s = Sprite(self.w, self.h)
        s.a = self.a[:, ::-1].copy()
        return s


def cola(dst, src, x, y, alfa=1.0):
    """Cola RGBA sobre RGB ou RGBA, com recorte."""
    h, w = src.shape[:2]
    H, W = dst.shape[:2]
    x, y = int(round(x)), int(round(y))
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, W), min(y + h, H)
    if x0 >= x1 or y0 >= y1:
        return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x]
    d = dst[y0:y1, x0:x1]
    a = s[..., 3:4] / 255.0 * alfa
    d[..., :3] = np.round(d[..., :3] * (1 - a) + s[..., :3] * a)
    if dst.shape[2] == 4:
        d[..., 3] = np.maximum(d[..., 3], s[..., 3] * alfa)


def imagem(a, fator=1):
    im = Image.fromarray(a)
    return im.resize((im.width * fator, im.height * fator), Image.NEAREST) if fator > 1 else im
