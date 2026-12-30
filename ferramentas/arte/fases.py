"""Composição de cada fase: o que o código não inventa (tochas, adereços, arcos) é posto à mão aqui.

Coordenadas em pixels de arte do mapa (mundo = canto + 5 x posição).
"""

# Canto, em múltiplo de 5: fase 1 (10, -2290), fase 2 (-70, -2350).
TOCHAS = [(120, 47), (306, 47), (660, 47), (394, 122), (298, 166), (121, 178), (455, 254),
          (537, 274), (268, 288), (121, 314), (572, 392), (685, 392)]
BRASEIROS = [(505, 94), (593, 94), (560, 362)]

# (tipo, x do centro, y da base). Barril, caixote, coluna e braseiro têm colisão na base.
ADERECOS = {
    'fase1': [
        ('caixote', 620, 89), ('barril', 250, 383), ('caixote', 42, 92), ('barril', 69, 93),
        ('caixote', 186, 383),
    ],
    'fase2': [
        ('coluna', 300, 290), ('coluna', 56, 111), ('coluna', 627, 302),
    ],
}
COLISAO = {'barril': (22, 8), 'caixote': (28, 10), 'coluna': (24, 8), 'braseiro': (14, 6)}

# Vegetação sem colisão: (tipo, x, base). A variante e o espelho saem de gerar_tudo, sem repetir vizinho.
PLANTAS = [
    ('samambaia', 22, 172), ('samambaia', 193, 228), ('samambaia', 262, 306), ('samambaia', 356, 176),
    ('samambaia', 128, 268), ('samambaia', 300, 356), ('samambaia', 374, 346), ('samambaia', 466, 160),
    ('samambaia', 622, 160), ('samambaia', 420, 420), ('samambaia', 92, 136), ('samambaia', 500, 252),
    ('arbusto', 214, 182), ('arbusto', 240, 186), ('arbusto', 24, 184), ('arbusto', 356, 262),
    # mata junto à moldura
    ('arbusto', 14, 26), ('arbusto', 44, 20), ('arbusto', 112, 18), ('arbusto', 190, 22),
    ('arbusto', 262, 19), ('arbusto', 336, 23), ('arbusto', 404, 18), ('arbusto', 612, 21),
    ('arbusto', 630, 120), ('arbusto', 626, 232), ('arbusto', 631, 340), ('arbusto', 618, 424),
    ('arbusto', 520, 430), ('arbusto', 488, 424), ('arbusto', 300, 428), ('arbusto', 256, 430),
    ('arbusto', 18, 100), ('arbusto', 120, 429), ('arbusto', 14, 250),
]

# Detalhes sem colisão, gravados direto no cenário: (função, argumentos, camada, x do centro, y do centro)
DETALHES = {
    'fase1': [
        ('corrente', (26,), 'parede', 366, 44), ('corrente', (17,), 'parede', 375, 40),
        ('corrente', (22,), 'parede', 60, 224), ('corrente', (30,), 'parede', 700, 44),
        ('corrente', (20,), 'parede', 562, 392),
        ('teia', (False,), 'parede', 238, 36), ('teia', (True,), 'parede', 199, 36),
        ('teia', (False,), 'parede', 37, 36), ('teia', (True,), 'parede', 694, 36),
        ('teia', (False,), 'parede', 394, 260),
        ('entulho', (2,), 'chao', 326, 196), ('entulho', (5,), 'chao', 176, 84),
        ('entulho', (8, 22, 13), 'chao', 516, 164), ('entulho', (11,), 'chao', 90, 430),
        ('entulho', (14, 24, 14), 'chao', 640, 232), ('entulho', (3, 26, 15), 'chao', 405, 300),
        ('poca', (), 'chao', 352, 176), ('poca', (24, 10), 'chao', 256, 214),
        ('poca', (28, 12), 'chao', 90, 92), ('poca', (), 'chao', 470, 420),
        ('ossos', (1,), 'chao', 60, 260), ('ossos', (4,), 'chao', 672, 130), ('ossos', (7,), 'chao', 330, 404),
    ],
    'fase2': [
        ('vitoria_regia', (1,), 'agua', 30, 394), ('vitoria_regia', (0,), 'agua', 58, 408),
        ('vitoria_regia', (0,), 'agua', 36, 420),
    ],
}

# Lugares do jogo (mundo) que nenhum adereço pode cobrir: itens, slots, setas, spawn e portal.
OCUPADOS = {
    'fase1': [(342, -592), (1284, -1883), (3434, -1870), (3141, -760), (3381, -760), (2874, -760),
              (2840, -1041), (3057, -1046), (3289, -1043), (2135, -1791), (2321, -1791), (2520, -1802),
              (249, -1149), (249, -1277), (249, -1405), (2319, -91), (3154, -342)],
    'fase2': [(285, -1425), (1186, -1190), (1637, -2092), (2675, -1930), (90, -1100)],
}

# Poças atraem musgo (mesmas posições dos detalhes).
POCAS = [(352, 176, 30), (256, 214, 24), (90, 92, 28), (470, 420, 30)]

# Arco da saída: (x do centro, y da base).
ARCO = {'fase1': (628, 384), 'fase2': (549, 84)}

# Vaga-lumes da fase 2.
VAGALUMES = [(60, 205), (168, 176), (182, 292), (268, 236), (345, 300), (232, 330), (330, 214),
             (20, 300), (420, 120), (480, 330), (600, 190), (110, 130), (400, 396), (560, 236)]
