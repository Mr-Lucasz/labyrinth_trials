"""Personagem 32x58: 4 direções, parado (4 quadros), andar (8) e as mesmas poses carregando.

O corpo é montado por peças; a pose só muda deslocamentos. Pés na linha 56.
Ciclo de andar: 0 contato, 1 descida, 2 passagem, 3 impulso; 4..7 repetem com a
outra perna. Os passos soam nos quadros 0 e 4.
"""
import numpy as np
from nucleo import R, Sprite, desloca, dilata

W, H, PE = 32, 58, 56
PARADOS, ANDANDO = 4, 8
OLHO = (18, 13, 14)

# Tronco: sobe na passagem e no impulso, desce logo depois do contato.
BALANCO = [0, 1, -1, -1, 0, 1, -1, -1]
# De frente/costas: quanto a bota da perna A sai da linha do chão (+ é para a frente).
PERNA_FRENTE = [1, 0, 0, 0, -1, -3, -5, -2]
# De lado: (x do pé em relação ao quadril, pé levantado, dobra do joelho) da perna A.
PERNA_LADO = [(6, 0, 0), (3, 0, 1), (0, 0, 0), (-3, 0, 0), (-6, 1, 1), (-5, 4, 3), (0, 5, 4), (5, 2, 2)]
# Braço A: oposto à perna A (-1 atrás, +1 à frente).
BRACO = [-1.0, -.7, 0.0, .7, 1.0, .7, 0.0, -.7]


def _escuro(s, m, k=.72):
    s.a[m, :3] = (s.a[m, :3] * k).astype(np.uint8)


def _membro(s, pontos, larg, r, base=2):
    """Perna ou braço em segmentos grossos, com o lado oeste mais claro."""
    m = np.zeros((s.h, s.w), bool)
    for (x0, y0), (x1, y1) in zip(pontos, pontos[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1)) * 2
        for i in range(n + 1):
            x = x0 + (x1 - x0) * i / n
            y = y0 + (y1 - y0) * i / n
            m |= s.ret(int(round(x - larg / 2)), int(round(y)), larg, 2)
    s.pinta(m, r[base])
    s.pinta(m & ~desloca(m, 1, 0), r[base + 1])
    s.pinta(m & ~desloca(m, -1, 0), r[base - 1])
    return m


def _sombra_do_braco(s, pontos, larg=4):
    """Contorno escuro só sobre o que já está desenhado, para o braço se soltar do corpo."""
    antes = s.a.copy()
    m = _membro(s, pontos, larg, R['roupa'], 2)
    s.a = antes
    borda = dilata(m) & ~m & (s.a[..., 3] > 0)
    _escuro(s, borda, .5)


def _bota(s, x, y, larg=5, alto=5, bico=0):
    """y é a linha logo abaixo da sola."""
    s.relevo(s.ret(x, y - alto, larg, alto), R['madeira'], 3)
    if bico:
        s.relevo(s.ret(x + (larg if bico > 0 else -2), y - 3, 2, 3), R['madeira'], 3)
    s.pinta(s.ret(x - (2 if bico < 0 else 0), y - 1, larg + (2 if bico else 0), 1), R['madeira'][1])
    s.pinta(s.ret(x, y - alto, larg, 1), R['madeira'][4])


def _cabelo(s, m, cx, cy, raiz=0):
    """Cuia com mechas: riscos curvos que descem do topo."""
    c = R['cabelo']
    s.bola(m, c, cx, cy, 12, 11, 1, 3)
    for dx, y0, y1 in ((-8, -4, 5), (-5, -8, 2), (-2, -9, 0), (2, -9, 1), (5, -7, 3), (8, -4, 6)):
        for yy in range(y0, y1):
            curva = int(round(dx * (1 + (yy - y0) * .035))) + raiz
            x, y = int(cx + curva), int(cy + yy)
            if 0 <= y < s.h and 0 <= x < s.w and m[y, x]:
                s.px(x, y, c[0 if dx > 0 else 1])
    for x, y, n in ((-6, -6, 4), (-3, -7, 5), (0, -8, 3)):       # brilho em mechas
        for i in range(n):
            s.px(int(cx + x + raiz - i * .3), int(cy + y + i), c[4])


def desenhar(direcao, quadro=0, andando=False, carregando=False):
    s = Sprite(W, H)
    piscar = False
    if andando:
        k = quadro % ANDANDO
        dy, cab = BALANCO[k], BALANCO[(k - 1) % ANDANDO]      # a cabeça atrasa um quadro
    else:
        k = None
        dy = [0, 0, 1, 1][quadro % PARADOS]                   # respiração
        cab = [0, 0, 0, 1][quadro % PARADOS]
        piscar = quadro % PARADOS == 3 and not carregando
    if direcao in ('esquerda', 'direita'):
        _lado(s, k, dy, cab, carregando, piscar)
        if direcao == 'esquerda':
            s = s.espelho()
    else:
        _frente(s, k, dy, cab, carregando, direcao == 'cima', piscar)
    return s.contorno((10, 10, 12))


def _frente(s, k, dy, cab, carrega, costas, piscar):
    oy = 8
    y = oy + dy
    sway = 0 if k is None else [0, 0, 1, 0, 0, 0, -1, 0][k]
    # Pernas: a que vai à frente desce e cresce; a que vai atrás sobe e escurece.
    pernas = []
    for lado, x in ((0, 10), (1, 17)):
        d = 0 if k is None else PERNA_FRENTE[(k + lado * 4) % ANDANDO]
        if costas and k is not None:
            d = PERNA_FRENTE[(k + (1 - lado) * 4) % ANDANDO]
        pernas.append((d, x))
    for d, x in sorted(pernas):
        base = PE - 1 + min(d, 0) + max(d, 0)
        base = min(base, PE - 1)
        joelho = 1 if d <= -3 else 0
        xx = x + (joelho if x < 14 else -joelho)
        if base - 5 > 36 + y:
            s.relevo(s.ret(x, 36 + y, 5, base - 5 - 36 - y + 1), R['roupa'], 2)
        _bota(s, xx, base, 5, 6 if d > 0 else 5 if d > -3 else 4)
        if d < 0:
            _escuro(s, s.ret(x - 1, 39 + y, 7, PE - 39 - y), .66 if d <= -3 else .82)
    # Túnica com barra, cinto e bolsa. A barra acompanha a perna que avança.
    barra = 0 if k is None else [1, 0, 0, 0, -1, 0, 0, 0][k]
    m = s.poligono([(10 + sway, 24 + y), (21 + sway, 24 + y), (23, 38 + y - min(barra, 0)), (8, 38 + y + max(barra, 0))])
    s.cilindro(m, R['roupa'], 8, 24, 1, 4)
    s.pinta(m & ~desloca(m, 0, -1), R['roupa'][1])
    s.relevo(s.ret(9, 33 + y, 14, 2), R['madeira'], 4)
    if not carrega:
        for lado, x in ((0, 5), (1, 23)):
            sw = 0.0 if k is None else BRACO[(k + lado * 4) % ANDANDO]
            if costas:
                sw = -sw
            dentro = 1 if lado == 0 else -1
            ombro = (x + 2 + sway, 25 + y)
            mao = (x + 2 + sway + (dentro * round(sw * 2) if sw > 0 else -dentro * (1 if sw < -.5 else 0)),
                   33 + y + round(sw * 3))
            cot = (ombro[0] - dentro * (1 if sw <= 0 else 0), (ombro[1] + mao[1]) // 2)
            _membro(s, [ombro, cot, mao], 4, R['roupa'], 3)
            s.relevo(s.ret(int(mao[0]) - 2, int(mao[1]) + 1, 4, 3), R['pele'], 3)
            if sw < -.5:
                _escuro(s, s.ret(x - 1, 27 + y, 7, 12), .78)
    if costas:
        s.linha(10 + sway, 25 + y, 21 + sway, 34 + y, R['madeira'][3])
        mx = 11 + sway
        s.relevo(s.ret(mx, 28 + y, 10, 8), R['madeira'], 3)       # mochila
        s.pinta(s.ret(mx, 31 + y, 10, 1), R['madeira'][1])
        s.pinta(s.ret(mx + 4, 31 + y, 2, 2), R['bronze'][4])
    else:
        s.linha(21 + sway, 25 + y, 11, 33 + y, R['madeira'][3])
        s.pinta(s.ret(15, 33 + y, 2, 2), R['bronze'][5])
    # Cabeça.
    cy = 12.5 + oy + cab
    hy = oy + cab
    topo = s.elipse(16 + sway, cy, 11.5, 11.5)
    _cabelo(s, topo, 16 + sway, cy)
    if costas:
        nuca = s.ret(6, 20 + hy, 20, 3) & topo
        s.pinta(nuca, R['cabelo'][1])
        s.pinta(s.ret(12 + sway, 23 + hy, 8, 1), R['pele'][1])
    else:
        x0 = sway
        rosto = s.ret(7 + x0, 12 + hy, 18, 11) & s.elipse(16 + x0, 13.5 + hy, 9.5, 10)
        s.relevo(rosto, R['pele'], 3)
        s.pinta(s.ret(7 + x0, 12 + hy, 18, 1) & rosto, R['pele'][1])         # sombra da franja
        for x in (7, 11, 12, 17, 21, 24):                                    # franja irregular
            s.pinta(s.ret(x + x0, 12 + hy, 1, 2) & topo, R['cabelo'][1])
        s.pinta(s.ret(7 + x0, 13 + hy, 1, 4) & topo, R['cabelo'][1])
        s.pinta(s.ret(24 + x0, 13 + hy, 1, 4) & topo, R['cabelo'][0])
        for x in (11, 19):
            if piscar:
                s.pinta(s.ret(x + x0, 17 + hy, 2, 1), OLHO)
            else:
                s.pinta(s.ret(x + x0, 15 + hy, 2, 4), OLHO)
                s.px(x + x0, 15 + hy, (240, 236, 214))
            s.pinta(s.ret(x + x0, 19 + hy, 2, 1), R['pele'][2])
        s.pinta(s.ret(9 + x0, 19 + hy, 2, 1), (214, 128, 88))
        s.pinta(s.ret(21 + x0, 19 + hy, 2, 1), (201, 112, 76))
        s.pinta(s.ret(14 + x0, 21 + hy, 4, 1), R['pele'][0])
    # Cachecol azul: cor exclusiva do personagem. A ponta balança com o passo.
    c = s.ret(9 + sway, 23 + y, 14, 4) & s.elipse(16 + sway, 23 + y, 7.5, 4.2)
    s.relevo(c, R['cachecol'], 3)
    voa = 0 if k is None else [0, 1, 1, 0, 0, 1, 1, 0][k]
    if costas:
        s.relevo(s.ret(18 + sway + voa, 26 + y, 4, 8 - voa), R['cachecol'], 2)
    else:
        s.relevo(s.ret(18 + sway + voa, 26 + y, 3, 6 - voa), R['cachecol'], 2)
    if carrega:
        # Braços por cima de tudo, por fora da cabeça, com as mãos sob o objeto.
        for lado, sx in ((0, 1), (1, -1)):
            bx = lambda v: v if lado == 0 else W - v
            ombro = (bx(8), 27 + y)
            cot = (bx(4), 24 + oy)
            pulso = (bx(5), 13)
            _membro(s, [ombro, cot], 4, R['roupa'], 3)
            _membro(s, [cot, pulso], 4, R['roupa'], 3)
            mx = 3 if lado == 0 else W - 9
            s.relevo(s.ret(mx, 9, 6, 4), R['pele'], 3)
            s.pinta(s.ret(mx + (4 if lado == 0 else 1), 8, 1, 2), R['pele'][3])   # polegar
            s.pinta(s.ret(mx + 1, 12, 4, 1), R['pele'][1])
            s.pinta(s.ret(mx, 13, 6, 1), R['roupa'][1])


def _lado(s, k, dy, cab, carrega, piscar):
    oy = 8
    y = oy + dy
    incl = 0 if k is None else 1
    quadril = 37 + y

    def perna(fase, x, atras):
        fx, ergue, joelho = (0, 0, 0) if k is None else PERNA_LADO[fase]
        if k is None:
            fx = -1 if atras else 2
        base = PE - 1 - ergue
        pe = (x + fx, base - 4)
        meio = ((x + pe[0]) / 2 + joelho, (quadril + pe[1]) / 2 - joelho * .4)
        m = _membro(s, [(x, quadril - 1), meio, pe], 4, R['roupa'], 2)
        _bota(s, int(pe[0]) - 2, base, 5, 5, 1)
        if atras:
            _escuro(s, m | s.ret(int(pe[0]) - 2, base - 5, 7, 5), .66)

    def braco(fase, x, atras):
        sw = 0.0 if k is None else BRACO[fase]
        ombro = (x, 26 + y)
        mao = (x + round(sw * 5), 34 + y - (2 if abs(sw) > .8 else 0))
        cot = (x + round(sw * 2) - 1, 31 + y)
        if not atras:
            _sombra_do_braco(s, [ombro, cot, mao])
        m = _membro(s, [ombro, cot, mao], 4, R['roupa'], 1 if atras else 3)
        s.relevo(s.ret(int(mao[0]) - 2, int(mao[1]) + 1, 4, 3), R['pele'], 2 if atras else 3)
        return m

    if carrega:
        # Braço de trás: só a mão aparece por cima da cabeça.
        _membro(s, [(17, 27 + y), (25, 22 + oy), (23, 13)], 4, R['roupa'], 1)
        s.relevo(s.ret(20, 9, 5, 4), R['pele'], 2)
    else:
        braco(0 if k is None else (k + 4) % ANDANDO, 16 + incl, True)
    perna(0 if k is None else (k + 4) % ANDANDO, 15, True)
    m = s.poligono([(11 + incl, 24 + y), (20 + incl, 24 + y), (21, 38 + y), (10, 38 + y)])
    s.cilindro(m, R['roupa'], 9, 23, 1, 4)
    s.pinta(m & ~desloca(m, 0, -1), R['roupa'][1])
    perna(0 if k is None else k, 16, False)
    s.relevo(s.ret(10, 33 + y, 11, 2), R['madeira'], 4)
    sacode = 0 if k is None else [0, 1, 0, 0, 0, 1, 0, 0][k]
    s.relevo(s.ret(6 + incl, 27 + y + sacode, 5, 9), R['madeira'], 3)          # mochila
    s.pinta(s.ret(6 + incl, 30 + y + sacode, 5, 1), R['madeira'][1])

    cy = 12.5 + oy + cab
    hy = oy + cab
    x0 = incl
    topo = s.elipse(15.5 + x0, cy, 11, 11.5)
    _cabelo(s, topo, 15.5 + x0, cy)
    rosto = s.ret(15 + x0, 12 + hy, 13, 11) & s.elipse(16 + x0, 13.5 + hy, 10, 10)
    s.relevo(rosto, R['pele'], 3)
    s.pinta(s.ret(15 + x0, 12 + hy, 13, 1) & rosto, R['pele'][1])
    s.pinta(s.ret(15 + x0, 12 + hy, 2, 6) & topo, R['cabelo'][1])
    s.pinta(s.ret(20 + x0, 12 + hy, 1, 2), R['cabelo'][1])
    s.relevo(s.ret(16 + x0, 17 + hy, 3, 3), R['pele'], 2)            # orelha
    if piscar:
        s.pinta(s.ret(22 + x0, 17 + hy, 2, 1), OLHO)
    else:
        s.pinta(s.ret(22 + x0, 15 + hy, 2, 4), OLHO)
        s.px(22 + x0, 15 + hy, (240, 236, 214))
    s.pinta(s.ret(22 + x0, 21 + hy, 3, 1), R['pele'][0])
    c = s.ret(9 + x0, 23 + y, 13, 4) & s.elipse(15.5 + x0, 23 + y, 7, 4.2)
    s.relevo(c, R['cachecol'], 3)
    if k is None:
        s.relevo(s.ret(7 + x0, 25 + y, 4, 5), R['cachecol'], 2)
    else:                                                            # ponta ao vento
        sobe = [1, 2, 2, 1, 1, 2, 2, 1][k]
        s.relevo(s.poligono([(10 + x0, 24 + y), (10 + x0, 28 + y), (3, 29 + y - sobe * 2), (3, 26 + y - sobe * 2)]),
                 R['cachecol'], 2)
    if carrega:
        caminho = [(14 + incl, 28 + y), (8, 23 + oy), (11, 13)]
        _sombra_do_braco(s, caminho, 3)
        _membro(s, caminho, 3, R['roupa'], 3)
        s.relevo(s.ret(10, 9, 6, 4), R['pele'], 3)
        s.pinta(s.ret(14, 8, 1, 2), R['pele'][3])
        s.pinta(s.ret(10, 13, 4, 1), R['roupa'][1])
    elif k is not None:
        braco(k, 14 + incl, False)
    else:
        braco(0, 14, False)


def folha():
    """Folha completa: linhas = direção x (parado, andar, carregar parado, carregar andar)."""
    linhas = []
    for carrega in (False, True):
        for d in ('baixo', 'cima', 'esquerda', 'direita'):
            q = [desenhar(d, i, False, carrega).a for i in range(PARADOS)]
            q += [desenhar(d, i, True, carrega).a for i in range(ANDANDO)]
            linhas.append(np.concatenate(q, 1))
    return np.concatenate(linhas, 0)
