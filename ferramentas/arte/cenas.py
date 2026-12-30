"""Fundos do menu e das telas finais (384x216): um corredor da masmorra com o arco da saída.

A luz vem pronta na imagem; chamas, portal e personagem são animados por cima, no jogo.
"""
import numpy as np

import interface
import luz
import objetos as O
import objetos2 as P
import terreno as T
from nucleo import cola

L, A = 384, 216
ARCO_X, ARCO_BASE = 270, 116
TOCHAS = [(226, 84), (314, 84)]          # centro da chama
PES = (270, 190)
CHAO_DO_ARCO = 62
TOCHAS_PAINEL = [(40, 84), (344, 84)]    # fundo dos painéis do menu: nada no meio


def cenario():
    """Corredor simétrico: parede ao fundo com o arco, um muro de cada lado."""
    dados = {'origem_mundo': [0, 0], 'tamanho_px': [L, A], 'escala_px': [5, 5], 'agua': [],
             'retangulos': [[0, -40, L, 152], [180, 112, 22, 110], [338, 112, 46, 110], [0, 112, 180, 110]]}
    mapa = T.Mapa('fase1', dados)
    mapa.pocas = [(222, 168, 24), (322, 200, 22)]
    chao, parede = T.fase1(mapa, 45)
    im = chao.copy()

    def poe(s, x, base):
        cola(im, s.a, x - s.w / 2, base - s.h)

    def centro(s, x, y):
        cola(im, s.a, x - s.w / 2, y - s.h / 2)

    def sombra(x, y, w, h):
        cola(im, O.sombra_oval(w, h).a, x - w / 2 + 2, y - h / 2)

    cola(im, parede, 0, 0)
    poe(P.arco(1), ARCO_X, ARCO_BASE + 6)
    for s, x, y in ((O.corrente(30), 208, 82), (O.corrente(22), 332, 78), (O.teia(False), 190, 74),
                    (O.teia(True), 350, 74), (O.poca(28, 12), 236, 200), (O.poca(), 322, 200),
                    (O.entulho(5), 312, 162), (O.entulho(9, 22, 13), 262, 210), (P.ossos(3), 318, 186)):
        centro(s, x, y)
    for s, x, base, lar in ((O.caixote(), 219, 148, 32), (O.barril(), 217, 176, 28),
                            (O.barril(), 325, 152, 28)):
        sombra(x, base - 2, lar, 10)
        poe(s, x, base)
    return mapa, im


def cenario_painel():
    """Fundo simétrico para quando um painel está aberto: arco no centro, luz e objetos nos lados."""
    dados = {'origem_mundo': [0, 0], 'tamanho_px': [L, A], 'escala_px': [5, 5], 'agua': [],
             'retangulos': [[0, -40, L, 152], [0, 112, 20, 110], [364, 112, 20, 110]]}
    mapa = T.Mapa('fase1', dados)
    mapa.pocas = [(70, 190, 22), (316, 196, 22)]
    chao, parede = T.fase1(mapa, 45)
    im = chao.copy()

    def poe(s, x, base):
        cola(im, s.a, x - s.w / 2, base - s.h)

    def centro(s, x, y):
        cola(im, s.a, x - s.w / 2, y - s.h / 2)

    cola(im, parede, 0, 0)
    poe(P.arco(1), L // 2, ARCO_BASE + 6)
    for s, x, y in ((O.corrente(30), 22, 82), (O.corrente(22), 362, 78), (O.teia(False), 12, 74),
                    (O.teia(True), 372, 74), (O.poca(28, 12), 72, 190), (O.poca(), 316, 196),
                    (O.entulho(5), 320, 160), (O.entulho(9, 22, 13), 80, 206), (P.ossos(3), 310, 204)):
        centro(s, x, y)
    for s, x, base, lar in ((O.caixote(), 40, 146, 32), (O.barril(), 36, 174, 28), (O.barril(), 346, 150, 28)):
        cola(im, O.sombra_oval(lar, 10).a, x - lar / 2 + 2, base - 7)
        poe(s, x, base)
    return mapa, im


def iluminada(mapa, im, ambiente, luzes):
    cor = luz.iluminar(im.astype(float), ambiente, luzes, mapa.topo)
    yy = np.arange(A)
    breu = 1 - np.round(np.clip((66 - yy) / 66, 0, 1) * 7) / 7 * .72
    cor = (cor * breu[:, None, None]).astype(np.uint8)
    return luz.vinheta(cor, .5)


def rgba(rgb):
    return np.dstack([rgb, np.full(rgb.shape[:2], 255, np.uint8)])


def gerar(salvar):
    mapa, base = cenario()
    fogo = [(x, y + 14, 108, (1.0, .62, .27), 1.05, True) for x, y in TOCHAS]
    boca = (ARCO_X, ARCO_BASE - 8, 56, (.3, 1.0, .6), .5, False)
    heroi = (PES[0], PES[1] - 20, 74, (1.0, .84, .58), .42, False)

    def com_pes(im):
        s = O.sombra_oval(26, 10)
        cola(im, s.a, PES[0] - 13 + 2, PES[1] - 5)
        return im

    menu = iluminada(mapa, com_pes(base.copy()), (.56, .58, .50), fogo + [boca, heroi])
    for x, y in TOCHAS:
        luz.brilho(menu, x, y, 15, (1.0, .6, .2), .35)
    # Coluna da esquerda escurecida em degraus e painel de madeira para título e botões.
    xx = np.arange(L)
    escuro = np.clip(1 - np.round(np.clip((192 - xx) / 40, 0, 1) * 6) / 6 * .55, 0, 1)
    menu = (menu * escuro[None, :, None]).astype(np.uint8)
    cola(menu, interface.moldura(146, 206).a, 14, 5)
    salvar(rgba(menu), 'interface/menu_fundo.png')

    mapa_p, base_p = cenario_painel()
    luzes_p = [(x, y + 14, 108, (1.0, .62, .27), 1.05, True) for x, y in TOCHAS_PAINEL]
    fundo_p = iluminada(mapa_p, base_p, (.52, .54, .46), luzes_p)
    for x, y in TOCHAS_PAINEL:
        luz.brilho(fundo_p, x, y, 15, (1.0, .6, .2), .35)
    salvar(rgba(fundo_p), 'interface/menu_painel_fundo.png')

    portal = (ARCO_X, ARCO_BASE - 6, 108, (.3, 1.0, .6), 1.1, False)
    vitoria = iluminada(mapa, com_pes(base.copy()), (.62, .66, .55), fogo + [portal, heroi])
    for x, y in TOCHAS:
        luz.brilho(vitoria, x, y, 15, (1.0, .6, .2), .35)
    salvar(rgba(vitoria), 'interface/vitoria_fundo.png')

    im = com_pes(base.copy())
    apagada = O.tocha(0)
    apagada.a[:12] = 0
    for x, y in TOCHAS:
        cola(im, apagada.a, x - apagada.w / 2, y - 10)
    derrota = iluminada(mapa, im, (.30, .34, .44), [(PES[0], PES[1] - 20, 74, (.5, .62, .9), .45, False)])
    salvar(rgba(derrota), 'interface/derrota_fundo.png')
