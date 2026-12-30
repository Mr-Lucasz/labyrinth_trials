"""Peças acrescentadas na execução: adereços, arcos, portais, painéis, slots e puzzles."""
import numpy as np
from nucleo import R, CONTORNO1, CONTORNO2, Sprite, cola, desloca, dilata, rng
import objetos as O
import personagem

REALCE = (255, 246, 184)          # fff6b8


def destaque(s):
    """Mesmo sprite com contorno claro de 1 px (precisa de margem de 1 px)."""
    d = Sprite(s.w, s.h)
    d.a = s.a.copy()
    m = s.a[..., 3] > 0
    escuro = m & (desloca(~m, 1, 0, True) | desloca(~m, -1, 0, True) | desloca(~m, 0, 1, True) | desloca(~m, 0, -1, True))
    d.pinta(dilata(m) & ~m, REALCE)
    d.pinta(escuro, REALCE)
    return d


def com_margem(s, m=1):
    d = Sprite(s.w + 2 * m, s.h + 2 * m)
    d.a[m:-m, m:-m] = s.a
    return d


def numero_mao(n):
    s = Sprite(22, 26)
    s.relevo(s.ret(1, 1, 20, 21), R['pedra'], 4, 2)
    s.relevo(s.ret(1, 22, 20, 3), R['pedra'], 2)
    m = O.mascara_letra(s, str(n), 5, 3, 2)
    s.pinta(desloca(m, 1, 1), R['pedra'][1])
    s.pinta(m, R['osso'][5])
    return s.contorno()


# ------------------------------------------------------------ slots e painel

def slot_numero(estado):
    """Rebaixo de pedra com cantoneiras. estado: normal, destaque ou erro."""
    s = Sprite(40, 46)
    s.relevo(s.ret(0, 0, 40, 46), R['pedra'], 3, 2)
    s.relevo(s.ret(3, 3, 34, 40), R['pedra'], 1, 2, -1)
    if estado == 'erro':
        s.pinta(s.ret(5, 5, 30, 36), R['vermelho'][1])
    cor = {'normal': R['bronze'][3], 'destaque': REALCE, 'erro': R['vermelho'][4]}[estado]
    for x, y, dx, dy in ((2, 2, 1, 1), (37, 2, -1, 1), (2, 43, 1, -1), (37, 43, -1, -1)):
        for i in range(8):
            s.px(x + dx * i, y, cor)
            s.px(x, y + dy * i, cor)
            s.px(x + dx * i, y + dy, cor)
            s.px(x + dx, y + dy * i, cor)
    if estado != 'normal':
        aro = s.ret(0, 0, 40, 46) & ~s.ret(1, 1, 38, 44)
        s.pinta(aro, cor)
    return s


def _mascara_forma(s, tipo, cx, cy):
    if tipo == 'circulo':
        return s.elipse(cx, cy, 12, 12)
    if tipo == 'quadrado':
        return s.ret(cx - 12, cy - 12, 24, 24)
    return s.poligono([(cx - 13, cy), (cx + 11, cy - 13), (cx + 11, cy + 13)])


CORES_FORMA = {'circulo': 'verde', 'quadrado': 'vermelho', 'triangulo': 'laranja'}
# Centro de cada rebaixo em relação ao centro do painel (px de arte), tirado dos Slot_* da cena.
REBAIXOS = {'quadrado': (-1, -26), 'circulo': (-1, 1), 'triangulo': (3, 26)}


def painel_formas():
    s = Sprite(44, 82)
    s.relevo(s.ret(1, 1, 42, 76), R['madeira'], 3, 2)
    s.relevo(s.ret(1, 77, 42, 4), R['madeira'], 1)
    for x in (8, 35):
        s.pinta(s.ret(x, 3, 1, 72), R['madeira'][2])
    for x, y in ((3, 3), (38, 3), (3, 72), (38, 72)):
        s.relevo(s.ret(x, y, 3, 3), R['bronze'], 4)
    for tipo, (dx, dy) in REBAIXOS.items():
        m = _mascara_forma(s, tipo, 22 + dx, 40 + dy)
        r = R[CORES_FORMA[tipo]]
        s.pinta(m, r[1])
        s.pinta(m & ~desloca(m, 0, 2), r[0])
        s.pinta(m & ~desloca(m, 0, -1), r[2])
        aro = dilata(m) & ~m
        s.pinta(aro, R['madeira'][1])
        s.pinta(desloca(aro, 0, 1) & ~aro & ~m, R['madeira'][5])
    return s.contorno()


def slot_forma_destaque(tipo):
    s = Sprite(32, 32)
    m = _mascara_forma(s, tipo, 16, 16)
    s.pinta(dilata(m, 2) & ~m, REALCE)
    return s


# ------------------------------------------------------------ setas e pistas

def folha_setas():
    """4 colunas (passos) x 4 linhas (normal, certa, destaque, certa em destaque)."""
    linhas = []
    for dest in (False, True):
        for certa in (False, True):
            q = []
            for p in range(4):
                s = com_margem(O.seta(p, certa))
                q.append((destaque(s) if dest else s).a)
            linhas.append(np.concatenate(q, 1))
    return np.concatenate(linhas, 0)


# ------------------------------------------------------------ adereços

def braseiro(quadro=0):
    s = Sprite(20, 30)
    f = R['fogo']
    d = [0, 1, 0, -1][quadro % 4]
    k = [0, 1, 2, 1][quadro % 4]
    for x in (4, 14):
        s.linha(x + (2 if x < 10 else -2), 18, x, 27, R['ferro'][3])
        s.linha(x + (3 if x < 10 else -3), 18, x + 1, 27, R['ferro'][2])
    s.relevo(s.ret(8, 17, 4, 10), R['ferro'], 3)
    s.relevo(s.ret(5, 26, 10, 3), R['ferro'], 3)
    s.relevo(s.poligono([(2, 12), (17, 12), (15, 18), (4, 18)]), R['ferro'], 3)
    s.relevo(s.ret(1, 11, 18, 3), R['bronze'], 3)
    s.pinta(s.poligono([(4, 10), (6, 5), (9 + d, 1 + k), (13, 5), (15, 10)]), f[1])
    s.pinta(s.poligono([(5, 10), (7, 6), (10 + d, 3 + k), (12, 7), (13, 10)]), f[2])
    s.pinta(s.poligono([(7, 10), (9 + d, 5 + k), (12, 10)]), f[3])
    s.pinta(s.ret(9, 9, 2, 2), f[5])
    for x in (4, 8, 12, 15):
        s.px(x, 10, f[3])
    s.px(5 + d, 3 + k, f[2])
    return s.contorno()


def ossos(sem=1):
    s = Sprite(24, 14)
    r = rng(sem, 93)
    o = R['osso']
    for _ in range(3):
        x, y = int(r.integers(3, 14)), int(r.integers(3, 10))
        dx, dy = int(r.integers(5, 9)), int(r.integers(-2, 3))
        y1 = min(max(y + dy, 2), 10)
        s.linha(x, y, x + dx, y1, o[3])
        s.linha(x, y + 1, x + dx, y1 + 1, o[2])
        for px, py in ((x, y), (x + dx, y1)):
            s.relevo(s.ret(px - 1, py - 1, 2, 2), o, 3)
            s.relevo(s.ret(px - 1, py + 1, 2, 2), o, 3)
    cr = s.elipse(17, 7, 4.5, 4)
    s.bola(cr, o, 17, 7, 5, 5, 2, 4)
    s.relevo(s.ret(15, 10, 5, 2), o, 3)
    for x in (15, 18):
        s.pinta(s.ret(x, 7, 2, 2), o[0])
    return s.contorno()


def lirio_flor(sem=0):
    s = Sprite(9, 7)
    for dx, dy in ((-2, 0), (2, 0), (0, -2), (-1, -1), (1, -1), (0, 1)):
        s.relevo(s.ret(3 + dx, 2 + dy, 3, 2), R['topo2'], 5)
    s.px(4, 2, R['bronze'][5])
    return s.contorno(CONTORNO2)


# ------------------------------------------------------------ arcos e portal

def _vao(s, cx, topo, larg, base):
    """Vão em arco pleno."""
    rx = larg / 2
    return (s.ret(cx - larg // 2, topo + larg // 2, larg, base - topo - larg // 2)
            | (s.elipse(cx, topo + rx, rx, rx) & (s.yy < topo + rx + 1)))


def arco(fase):
    """Arco de entrada. Fase 1: 60x62 de pedra com degraus; fase 2: 52x48 de arenito com hera."""
    w, h = (60, 62) if fase == 1 else (52, 48)
    s = Sprite(w, h)
    pedra = R['topo1'] if fase == 1 else R['topo2']
    cont = CONTORNO1 if fase == 1 else CONTORNO2
    cx = w // 2
    lv = 36 if fase == 1 else 32
    fora = _vao(s, cx, 1, w - 2, h - 1)
    dentro = _vao(s, cx, 11, lv, h - 1)
    s.relevo(fora, pedra, 3, 2)
    # Aduelas: juntas radiais no arco e fiadas nas ombreiras.
    cy = 1 + (w - 2) / 2
    juntas = np.zeros((h, w), bool)
    for ang in np.linspace(np.pi, 2 * np.pi, 8):
        for d in np.arange(lv / 2 - 2, w / 2 + 2, .5):
            x, y = int(cx + np.cos(ang) * d), int(cy + np.sin(ang) * d)
            if 0 <= x < w and 0 <= y < cy:
                juntas[y, x] = True
    for y in range(int(cy), h - 3, 9):
        juntas |= s.ret(0, y, w, 1)
    s.pinta(juntas & fora & ~dentro, pedra[1])
    s.pinta(desloca(juntas, 0, 1) & fora & ~dentro & ~juntas, pedra[5])
    s.relevo(s.ret(cx - 5, 1, 10, 13) & ~dentro, pedra, 4, 2)                   # chave
    s.pinta(dentro, (8, 10, 9))
    anel = dilata(dentro, 2) & ~dentro & fora
    s.pinta(anel, pedra[1])
    if fase == 1:
        for i, (alt, tom) in enumerate(((4, 1), (5, 2), (6, 3))):
            y = h - 1 - sum((4, 5, 6)[::-1][:3 - i])
            m = s.ret(cx - lv // 2 + (2 - i) * 2, y, lv - (2 - i) * 4, alt + 1) & dentro
            s.pinta(m, R['chao1'][tom])
            s.pinta(m & ~desloca(m, 0, 1), R['chao1'][tom + 2])
    else:
        r = rng(7)
        for x in (5, 9, 42, 46, 14):
            y = int(r.integers(4, 10)) if x != 14 else 5
            for i in range(int(r.integers(12, 30) if x != 14 else 9)):
                if y + i < h - 3:
                    s.px(x, y + i, R['folha'][1])
                    if i % 3 == 0:
                        lado = 1 if i % 6 == 0 else -1
                        for dx, dy, c in ((1, 0, 5), (2, 0, 4), (1, 1, 3)):
                            s.px(x + lado * dx, y + i + dy, R['folha'][c])
    s.pinta(fora & ~desloca(fora, 0, -1), pedra[1])
    return s.contorno(cont)


def espiral(fase, quadro):
    """Portal aberto: braços verdes girando dentro do vão. Mesmo tamanho do arco."""
    w, h = (60, 62) if fase == 1 else (52, 48)
    s = Sprite(w, h)
    lv = 36 if fase == 1 else 32
    m = _vao(s, w // 2, 11, lv, h - (10 if fase == 1 else 2))
    cx, cy = w / 2, 11 + (h - 14 - (8 if fase == 1 else 0)) / 2 + 1
    dx, dy = (s.xx + .5 - cx) / (lv / 2), (s.yy + .5 - cy) / ((h - 12) / 2)
    d = np.hypot(dx, dy)
    a = np.arctan2(dy, dx)
    onda = np.sin(a * 3 + d * 8 - quadro * np.pi / 2)
    idx = 2 + (onda > -.3).astype(int) + (onda > .55).astype(int) - (d > .9).astype(int)
    idx[d < .34] = 4
    idx[d < .18] = 5
    s.indices(m, R['verde'], idx)
    s.pinta(dilata(~m) & m, R['verde'][1])
    return s


# ------------------------------------------------------------ puzzle de cores

def pino(cor):
    s = Sprite(16, 16)
    s.bola(s.elipse(8, 8, 7, 7), R[cor], 8, 8, 7, 7, 1, 5)
    s.pinta(s.ret(5, 4, 2, 2), R[cor][5])
    return s.contorno(CONTORNO2)


def marcas_cores():
    """2 quadros 10x10: visto verde e xis vermelho."""
    q = []
    for cor, pontos in (('verde', ((2, 5), (3, 6), (4, 7), (5, 6), (6, 5), (7, 4), (8, 3))),
                        ('vermelho', ((2, 2), (3, 3), (4, 4), (5, 5), (6, 6), (7, 7), (7, 2), (6, 3),
                                      (5, 4), (4, 5), (3, 6), (2, 7)))):
        s = Sprite(10, 10)
        s.bola(s.elipse(5, 5, 5, 5), R[cor], 5, 5, 5, 5, 1, 3)
        for x, y in pontos:
            s.px(x, y, (255, 255, 248))
            s.px(x, y + 1, (255, 255, 248) if cor == 'verde' else R[cor][0])
        q.append(s.contorno(CONTORNO2).a)
    return np.concatenate(q, 1)


# ------------------------------------------------------------ puzzle de formas

def _moldura_pedra(w, h):
    s = Sprite(w, h)
    s.relevo(s.ret(1, 1, w - 2, h - 7), R['topo2'], 3, 2)
    s.relevo(s.ret(1, h - 6, w - 2, 5), R['topo2'], 1)
    s.relevo(s.ret(5, 5, w - 10, h - 15), R['face2'], 1, 1, -1)
    for x, y in ((2, 2), (w - 5, 2), (2, h - 10), (w - 5, h - 10)):
        s.relevo(s.ret(x, y, 3, 3), R['bronze'], 4)
    r = rng(w, h)
    for _ in range(14):
        x, y = int(r.integers(3, w - 6)), int(r.choice([2, 3, h - 9, h - 8]))
        s.pinta(s.ret(x, y, int(r.integers(2, 5)), 1), R['topo2'][2])
    for x, y in ((4, h - 11), (w - 9, 3), (7, h - 9)):
        s.pinta(s.ret(x, y, 4, 2), R['folha'][3])
        s.pinta(s.ret(x + 1, y, 2, 1), R['folha'][5])
    return s


def moldura_formas():
    """84x72. Casas em (-26, 0, 26) x (-22, 0, 22) em relação ao centro (42, 36)."""
    s = _moldura_pedra(84, 72)
    for j in range(3):
        for i in range(3):
            cx, cy = 42 + (i - 1) * 26, 34 + (j - 1) * 21
            s.relevo(s.ret(cx - 11, cy - 10, 22, 20), R['pedra'], 1, 1, -1)
    return s.contorno(CONTORNO2)


def folha_formas():
    """3 quadros 20x20 na ordem do enum: círculo azul, quadrado vermelho, triângulo amarelo."""
    q = []
    for tipo in range(3):
        s = Sprite(20, 20)
        if tipo == 0:
            s.bola(s.elipse(10, 10, 9, 9), R['azul'], 10, 10, 9, 9, 1, 4)
            s.pinta(s.ret(5, 5, 3, 2), R['azul'][5])
        elif tipo == 1:
            s.relevo(s.ret(1, 1, 18, 18), R['vermelho'], 3, 2)
            s.pinta(s.ret(3, 3, 5, 1), R['vermelho'][5])
        else:
            s.relevo(s.poligono([(10, 1), (18, 17), (1, 17)]), R['amarelo'], 3, 2)
            s.linha(9, 5, 6, 11, R['amarelo'][5])
        q.append(s.contorno(CONTORNO2).a)
    return np.concatenate(q, 1)


def marca_casa():
    """Casa certa: filete verde e visto. 24x22."""
    s = Sprite(24, 22)
    s.pinta(s.ret(0, 0, 24, 22) & ~s.ret(1, 1, 22, 20), R['verde'][4])
    s.pinta(s.ret(16, 14, 7, 7), R['verde'][1])
    for x, y in ((17, 17), (18, 18), (19, 19), (20, 18), (21, 17), (22, 16)):
        s.px(x, y - 1, (255, 255, 248))
        s.px(x, y, R['verde'][5])
    return s


# ------------------------------------------------------------ quebra-cabeça

def moldura_quebra():
    """92x90. Peças 22x22 em colunas -24, 0, 24 e linhas -21, 2, 25 do centro (46, 43)."""
    s = _moldura_pedra(92, 90)
    s.pinta(s.ret(9, 9, 74, 72), R['face2'][0])
    for j, cy in enumerate((22, 45, 68)):
        for cx in (22, 46, 70):
            s.relevo(s.ret(cx - 11, cy - 11, 22, 22), R['pedra'], 0, 1, -1)
    return s.contorno(CONTORNO2)


def marcas_peca():
    """2 quadros 24x24: peça certa (selo pequeno no canto) e peça marcada (amarelo de 2 px)."""
    a = Sprite(24, 24)
    a.pinta(a.ret(16, 16, 7, 7), R['verde'][1])
    for x, y in ((17, 19), (18, 20), (19, 19), (20, 18), (21, 17)):
        a.px(x, y, (255, 255, 248))
    b = Sprite(24, 24)
    b.pinta(b.ret(0, 0, 24, 24) & ~b.ret(2, 2, 20, 20), R['amarelo'][3])
    b.pinta(b.ret(0, 0, 24, 1) | b.ret(0, 0, 1, 24), R['amarelo'][5])
    return np.concatenate([a.a, b.a], 1)


def borda_pronto():
    """Anel verde 70x70 em volta da figura completa."""
    s = Sprite(70, 70)
    s.pinta(s.ret(0, 0, 70, 70) & ~s.ret(2, 2, 66, 66), R['verde'][3])
    s.pinta(s.ret(0, 0, 70, 1) | s.ret(0, 0, 1, 70), R['verde'][4])
    return s


def figura_quebra():
    """Uma só paisagem de 66x66 atravessa as nove peças, do dia (esquerda) à noite (direita).

    Céu, colinas, muro, margem e trilha passam pelas bordas das peças: é por eles que se
    deduz a posição. O tom muda em faixas ao longo de x, igual dos dois lados de cada corte.
    """
    s = Sprite(66, 66)
    xx, yy = s.xx, s.yy

    def rgb(c):
        return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)])

    def horas(mascara, dia, meio, noite):
        """Pinta com o tom que varia com x, em degraus de 3 px."""
        paradas, cores = [4, 33, 62], [rgb(dia), rgb(meio), rgb(noite)]
        for x in range(66):
            xq = x // 3 * 3 + 1
            cor = [int(np.interp(xq, paradas, [c[k] for c in cores])) for k in range(3)]
            s.pinta(mascara & (xx == x), tuple(cor))

    def faixa(x0, y0, x1, y1):
        return s.ret(x0, y0, x1 - x0, y1 - y0)

    # ---- céu: três faixas que descem juntas pelas três colunas
    onda = np.round(2 * np.sin(xx / 9.0)).astype(int)
    horas(yy >= 0, '3f97e0', '7a5cb4', '0c1236')
    horas(yy >= 7 + onda, '6ab8ee', 'c8709c', '16204c')
    horas(yy >= 13 + onda, 'a8dcf6', 'f4a86c', '263470')
    s.pinta(s.elipse(15, 7, 5, 5), R['amarelo'][3])
    s.pinta(s.elipse(14, 6, 3.5, 3.5), R['amarelo'][4])
    s.pinta(s.elipse(13, 5, 2, 2), R['amarelo'][5])
    for x0, y0, x1, y1 in ((15, 0, 15, 1), (7, 7, 8, 7), (22, 7, 24, 7), (9, 1, 10, 2), (21, 1, 20, 2), (9, 13, 10, 12), (21, 13, 20, 12)):
        s.linha(x0, y0, x1, y1, R['amarelo'][4])
    s.pinta(s.elipse(56, 8, 6.5, 6.5), (238, 242, 255))
    s.pinta(s.elipse(59.5, 6.5, 5.5, 5.5), tuple(rgb('0e153c')))
    for x, y in ((45, 3), (64, 14), (48, 12), (63, 2), (41, 2), (47, 19)):
        s.px(x, y, (255, 255, 230))
    # ---- colinas
    colina = yy >= np.round(20 + 3.0 * np.sin(xx / 8.0 + 1.0)).astype(int)
    horas(colina, '4f9a54', '6a5a78', '142a44')
    # ---- muro: mesma altura e mesmas fiadas de ponta a ponta
    muro = faixa(0, 27, 66, 45)
    for x in range(2, 66, 10):
        muro |= faixa(x, 24, x + 6, 27)                      # ameias
    horas(muro, 'e4c890', 'a88a78', '3c4068')
    for y in (27, 33, 39):
        horas(faixa(0, y, 66, y + 1) & muro, '9c7e50', '685260', '1c2040')
    for j, y in enumerate((28, 34, 40)):
        for x in range(3 + (j % 2) * 5, 66, 11):
            horas(faixa(x, y, x + 1, y + 5), '9c7e50', '685260', '1c2040')
    horas(faixa(0, 43, 66, 45), '8a6c44', '544458', '161a34')
    # ---- gramado, com faixas inclinadas que continuam de uma peça à outra
    chao = faixa(0, 45, 66, 66)
    horas(chao, '8cc84c', '57883c', '17403a')
    horas(chao & (yy >= 54 + np.round(2 * np.sin(xx / 6.0)).astype(int)), '6caa3c', '44702f', '0f2e2e')
    for x, y in ((4, 47), (14, 46), (47, 49), (60, 52), (52, 63), (2, 64), (44, 57), (63, 46)):
        horas(faixa(x, y, x + 3, y + 1) | faixa(x + 1, y - 2, x + 2, y), 'b4e060', '7cac4c', '2c6450')
    # ---- lagoa à esquerda, entrando na peça do meio
    margem = s.elipse(8, 58, 20, 9.5)
    agua = s.elipse(8, 58, 18, 7.5)
    s.pinta(margem, R['topo2'][5])
    s.pinta(agua, tuple(rgb('1d84a8')))
    s.pinta(agua & (yy < 55), tuple(rgb('145f84')))
    for x, y, n in ((2, 54, 6), (14, 57, 8), (3, 62, 5), (18, 61, 4)):
        s.pinta(faixa(x, y, x + n, y + 1) & agua, tuple(rgb('8fd4d0')))
    s.relevo(s.elipse(8, 59, 4.5, 2.5), R['folha'], 5)
    s.pinta(s.ret(7, 57, 3, 2), (248, 232, 240))
    for x, alt in ((0, 9), (2, 12), (5, 8)):
        s.pinta(faixa(x, 52 - alt // 2, x + 1, 55), R['folha'][2])
        s.pinta(faixa(x, 52 - alt // 2, x + 1, 52 - alt // 2 + 3), R['madeira'][3])
    # ---- coluna com cristal (atravessa as duas primeiras linhas)
    s.cilindro(s.ret(4, 28, 8, 21), R['topo2'], 4, 11, 3, 6)
    s.relevo(s.ret(2, 25, 12, 3), R['topo2'], 6)
    s.relevo(s.ret(2, 48, 12, 3), R['topo2'], 4)
    s.pinta(s.ret(7, 29, 1, 19), R['topo2'][2])
    s.pinta(s.poligono([(8, 16), (11, 20), (10, 25), (6, 25), (5, 20)]), R['amarelo'][3])
    s.pinta(s.poligono([(8, 16), (8, 25), (6, 25), (5, 20)]), R['amarelo'][4])
    s.linha(8, 18, 8, 24, R['amarelo'][5])
    # ---- tocha no muro, à direita
    for r, c in ((8, '6a4a66'), (5, 'b86a3c')):
        s.pinta(s.elipse(55, 31, r, r) & muro, tuple(rgb(c)))
    s.pinta(s.poligono([(52, 32), (53, 27), (56, 22), (59, 28), (59, 32), (56, 34)]), R['fogo'][2])
    s.pinta(s.poligono([(54, 32), (56, 26), (58, 32)]), R['fogo'][4])
    s.relevo(s.ret(52, 34, 8, 2), R['ferro'], 4)
    s.relevo(s.ret(54, 36, 3, 9), R['madeira'], 4)
    # ---- arco no centro, alargando um pouco para as peças vizinhas
    fora = _vao(s, 33, 8, 28, 46)
    dentro = _vao(s, 33, 15, 18, 46)
    s.relevo(fora & ~dentro, R['topo2'], 5, 1)
    for y in (22, 29, 36):
        s.pinta(s.ret(19, y, 29, 1) & fora & ~dentro, R['topo2'][2])
    for x, y in ((25, 12), (33, 8), (41, 12)):
        s.linha(33, 20, x, y, R['topo2'][2])
    s.pinta(dentro, R['verde'][2])
    d = np.hypot((xx + .5 - 33) / 9, (yy + .5 - 33) / 15)
    s.pinta(dentro & (d < .8), R['verde'][3])
    s.pinta(dentro & (d < .55), R['verde'][4])
    s.pinta(dentro & (d < .28), R['verde'][5])
    s.relevo(s.ret(17, 44, 32, 3), R['topo2'], 4)
    # ---- trilha da borda de baixo até o portal
    trilha = s.poligono([(30, 47), (37, 47), (48, 66), (24, 66)])
    s.pinta(trilha, tuple(rgb('d0aa6c')))
    s.pinta(trilha & ~desloca(trilha, 1, 0), tuple(rgb('8a6a40')))
    for x, y in ((32, 49), (38, 57), (28, 64), (41, 63)):
        s.pinta(faixa(x, y, x + 2, y + 1) & trilha, tuple(rgb('a48557')))
    # personagem de costas
    s.pinta(faixa(30, 61, 33, 65), tuple(rgb('3a2412')))
    s.pinta(faixa(34, 61, 37, 65), tuple(rgb('3a2412')))
    s.pinta(s.poligono([(29, 54), (38, 54), (40, 62), (27, 62)]), tuple(rgb('2f4a3a')))
    s.pinta(faixa(31, 56, 36, 60), tuple(rgb('8f6533')))
    s.pinta(s.elipse(33.5, 50, 6, 5.5), R['cabelo'][2])
    s.pinta(s.elipse(32, 48.5, 3, 2.5), R['cabelo'][4])
    s.pinta(faixa(29, 54, 39, 56), tuple(rgb('62a9cc')))
    s.pinta(faixa(36, 56, 38, 60), tuple(rgb('3679a6')))
    # ---- flores à direita, subindo até o pé do muro
    for x, y in ((50, 50), (58, 46), (62, 58), (53, 60), (45, 64)):
        s.linha(x, y + 2, x, y + 7, R['folha'][4])
        for dx, dy in ((-2, 0), (2, 0), (0, -2), (0, 2)):
            s.pinta(s.ret(x + dx - 1, y + dy - 1, 3, 3), R['vermelho'][3])
        s.pinta(s.ret(x - 1, y - 1, 2, 2), R['amarelo'][4])
    return s


def pecas_quebra():
    """Folha 3x3 de peças 22x22, na ordem linha * 3 + coluna."""
    f = figura_quebra()
    return f.a.copy()
