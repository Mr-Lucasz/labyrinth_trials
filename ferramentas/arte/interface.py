"""Painéis, ícones e texto do HUD. Molduras na densidade 3x; texto em múltiplos de 11."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import objetos as O
from nucleo import R, Sprite, cola, imagem

FONTE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'fonts',
                     'PixelifySans-VariableFont_wght.ttf')
CLARO = (239, 252, 189)
CONT = (16, 18, 10)


def moldura(w, h):
    """Nove-partes: madeira escura, filete de bronze e cantoneiras. Medidas em px de arte."""
    s = Sprite(w, h)
    s.pinta(s.ret(1, 0, w - 2, h) | s.ret(0, 1, w, h - 2), (12, 13, 9))
    s.relevo(s.ret(1, 1, w - 2, h - 2), R['bronze'], 2)
    s.pinta(s.ret(2, 2, w - 4, h - 4), (12, 13, 9))
    s.pinta(s.ret(3, 3, w - 6, h - 6), (27, 30, 20))
    s.pinta(s.ret(3, 3, w - 6, 1), (19, 21, 14))
    for x in (0, w - 4):
        for y in (0, h - 4):
            s.relevo(s.ret(x, y, 4, 4), R['bronze'], 4)
            s.pinta(s.ret(x + 1, y + 1, 1, 1), R['bronze'][6])
    s.a[..., 3] = np.where(s.a[..., 3] > 0, 242, 0)
    return s


def texto(im, xy, t, tam=22, cor=CLARO, ancora='lt', contorno=0):
    d = ImageDraw.Draw(im)
    d.fontmode = '1'
    f = ImageFont.truetype(FONTE, tam)
    d.multiline_text(xy, t, font=f, fill=cor, anchor=None if '\n' in t else ancora, align='center',
                     stroke_width=contorno, stroke_fill=CONT, spacing=6)


def icone(s, pendente=True, lado=16):
    q = Sprite(lado, lado)
    q.relevo(q.ret(0, 0, lado, lado), R['pedra'], 2, 1, -1)
    a = s.a if not isinstance(s, np.ndarray) else s
    im = Image.fromarray(a)
    im.thumbnail((lado - 2, lado - 2), Image.NEAREST)
    a = np.asarray(im).copy()
    if pendente:
        a[..., :3] = (a[..., :3] * .55 + 18).astype(np.uint8)
    q.cola(a, (lado - a.shape[1]) // 2, (lado - a.shape[0]) // 2)
    return q


def icones_fase(n):
    if n == 1:
        a = Sprite(16, 16)
        a.relevo(a.ret(2, 2, 12, 12), R['vermelho'], 3)
        b = Sprite(16, 16)
        m = O.mascara_letra(b, '1', 5, 3, 1)
        b.pinta(m, R['osso'][5])
        c = Sprite(16, 16)
        O._glifo_seta(c, 8, 8, 0, R['amarelo'], .6)
    else:
        a = Sprite(16, 16)
        a.bola(a.elipse(8, 8, 6, 6), R['azul'], 8, 8, 6, 6)
        b = Sprite(16, 16)
        for i, k in enumerate(('vermelho', 'amarelo', 'verde')):
            b.relevo(b.ret(1 + i * 5, 5, 4, 6), R[k], 3)
        c = Sprite(16, 16)
        for i, k in enumerate(('azul', 'laranja', 'verde', 'vermelho')):
            c.relevo(c.ret(2 + i % 2 * 6, 2 + i // 2 * 6, 6, 6), R[k], 3)
    return [a, b, c]


def hud(im, fase, tempo, mensagem='', dica=''):
    a = np.asarray(im).copy()

    def painel(x, y, w, h):
        cola(a, np.repeat(np.repeat(moldura(w, h).a, 3, 0), 3, 1), x, y)

    def largura(t):                     # o painel sempre acompanha o texto
        return int(ImageFont.truetype(FONTE, 22).getlength(t) // 3 + 16) // 2 * 2

    painel(12, 12, 58, 22)
    painel(1152 - 12 - 38 * 3, 12, 38, 18)
    for t, y in ((mensagem, 12), (dica, 648 - 63)):
        if t:
            painel(576 - largura(t) * 3 // 2, y, largura(t), 15)
    for i, s in enumerate(icones_fase(fase)):
        cola(a, np.repeat(np.repeat(icone(s).a, 3, 0), 3, 1), 21 + i * 54, 21)
    im = Image.fromarray(a)
    texto(im, (1152 - 12 - 57, 40), tempo, 33, ancora='mm')
    texto(im, (576, 34), mensagem, 22, ancora='mm')
    texto(im, (576, 648 - 41), dica, 22, ancora='mm')
    texto(im, (1152 - 16, 648 - 18), 'Tab mapa · H dica · Esc pausa', 22, ancora='rm', contorno=2)
    return im


def botao(estado):
    """Laje de pedra clara 24x24: normal, hover, pressionado ou desabilitado."""
    s = Sprite(24, 24)
    s.pinta(s.ret(1, 0, 22, 24) | s.ret(0, 1, 24, 22), (12, 13, 9))
    r = R['topo1']
    base = {'normal': 5, 'hover': 6, 'pressionado': 1, 'desabilitado': 2}[estado]
    s.pinta(s.ret(1, 1, 22, 22), r[base])
    if estado == 'pressionado':
        s.pinta(s.ret(1, 1, 22, 2), r[0])
        s.pinta(s.ret(1, 21, 22, 2), r[2])
    else:
        s.pinta(s.ret(1, 1, 22, 1), r[min(base + 1, 6)])
        s.pinta(s.ret(1, 1, 1, 21), r[min(base + 1, 6)])
        s.pinta(s.ret(1, 20, 22, 3), r[max(base - 2, 0)])
        s.pinta(s.ret(22, 2, 1, 21), r[max(base - 1, 0)])
    if estado == 'hover':
        s.pinta(s.ret(1, 1, 22, 22) & ~s.ret(2, 2, 20, 20), (255, 246, 184))
    return s


def campo():
    s = Sprite(24, 24)
    s.pinta(s.ret(0, 0, 24, 24), (12, 13, 9))
    s.pinta(s.ret(1, 1, 22, 22), R['topo1'][6])
    s.pinta(s.ret(1, 1, 22, 2), R['topo1'][4])
    return s


def foco():
    s = Sprite(24, 24)
    s.pinta(s.ret(0, 0, 24, 24) & ~s.ret(2, 2, 20, 20), R['amarelo'][3])
    return s


def visto():
    s = Sprite(16, 16)
    for x, y in ((8, 11), (9, 12), (10, 13), (11, 12), (12, 11), (13, 10), (14, 9)):
        for dy in (-1, 0, 1):
            s.px(x, y + dy, (10, 40, 22))
        s.px(x, y, (140, 240, 150))
        s.px(x, y - 1, (230, 255, 225))
    return s
