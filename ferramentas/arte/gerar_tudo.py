"""Escreve toda a arte do jogo em res://arte/.

Uso: python -B ferramentas/arte/gerar_tudo.py
Rodar duas vezes produz os mesmos arquivos, byte a byte.
"""
import json
import os
import numpy as np
from PIL import Image

import cenas
import fases
import interface
import luz
import objetos as O
import objetos2 as P
import personagem
import terreno as T
from nucleo import R, U, CONTORNO1, CONTORNO2, Sprite, cola, desloca, dilata, rng

RAIZ = os.path.normpath(os.path.join(T.AQUI, '..', '..'))
ARTE = os.path.join(RAIZ, 'arte')
PEDACO = 128
MARGEM = 64          # área externa visível só na visão de mapa

IMPORTACAO = '''[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=0
mipmaps/generate=false
process/fix_alpha_border=false
detect_3d/compress_to=0
'''


def salvar(a, caminho):
    """Grava o PNG e, se ainda não houver, o .import (sem perdas, sem mipmaps)."""
    if isinstance(a, Sprite):
        a = a.a
    destino = os.path.join(ARTE, caminho)
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    Image.fromarray(a).save(destino)
    if not os.path.exists(destino + '.import'):
        with open(destino + '.import', 'w', encoding='utf8', newline='\n') as f:
            f.write(IMPORTACAO)


def texto(caminho, conteudo):
    destino = os.path.join(ARTE, caminho)
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    with open(destino, 'w', encoding='utf8', newline='\n') as f:
        f.write(conteudo)


def rgba(rgb):
    return np.dstack([rgb, np.full(rgb.shape[:2], 255, np.uint8)])


def retangulos_de(mascara):
    """Decompõe uma máscara em retângulos (x, y, w, h)."""
    resto = mascara.copy()
    saida = []
    h, w = resto.shape
    for y in range(h):
        x = 0
        while x < w:
            if not resto[y, x]:
                x += 1
                continue
            x1 = x
            while x1 < w and resto[y, x1]:
                x1 += 1
            y1 = y + 1
            while y1 < h and resto[y1, x:x1].all() and not (x > 0 and resto[y1, x - 1]) and not (x1 < w and resto[y1, x1]):
                y1 += 1
            resto[y:y1, x:x1] = False
            saida.append([int(x), int(y), int(x1 - x), int(y1 - y)])
            x = x1
    return saida


def abas(mapa, parede, pasta):
    """Uma faixa por borda norte contínua: o topo que avança sobre o chão ao norte."""
    aba = T.ABA[mapa.fase]
    s = mapa.solido
    norte = s & ~desloca(s, 0, 1, True)
    norte[0] = False
    lista = []
    for y in range(mapa.h):
        xs = np.flatnonzero(norte[y])
        if not len(xs):
            continue
        cortes = np.flatnonzero(np.diff(xs) > 1) + 1
        for grupo in np.split(xs, cortes):
            x0, x1 = max(grupo[0] - 1, 0), min(grupo[-1] + 2, mapa.w)
            y0 = max(y - aba - 1, 0)
            faixa = parede[y0:y, x0:x1].copy()
            faixa[s[y0:y, x0:x1]] = 0
            if not faixa[..., 3].any():
                continue
            nome = 'aba_%02d.png' % len(lista)
            salvar(faixa, pasta + nome)
            lista.append({'arquivo': nome, 'x': int(x0), 'y': int(y0), 'base': int(y)})
    return lista


def pedacos(a, nome, pasta):
    lista = []
    for y in range(0, a.shape[0], PEDACO):
        for x in range(0, a.shape[1], PEDACO):
            p = a[y:y + PEDACO, x:x + PEDACO]
            if p.shape[2] == 4 and not p[..., 3].any():
                continue
            salvar(p, '%s%s_%d_%d.png' % (pasta, nome, x // PEDACO, y // PEDACO))
            lista.append([x // PEDACO, y // PEDACO])
    return lista


def area_externa(mapa, pasta):
    """Rocha (fase 1) ou mata (fase 2) além do mapa, para a visão geral não ter vazio."""
    w, h, m = mapa.w + 2 * MARGEM, mapa.h + 2 * MARGEM, MARGEM
    r = rng(77, w)
    if mapa.fase == 'fase1':
        idx = np.zeros((h, w), int)
        y = 0
        while y < h:
            alt = int(r.integers(14, 24))
            x = -int(r.integers(0, 20))
            while x < w:
                larg = int(r.integers(16, 34))
                T.bloco(idx, np.ones((h, w), bool), x, y, x + larg - 1, y + alt - 1, 1, r)
                x += larg
            y += alt
        cor = R['chao1'][np.clip(idx - 1, 0, 6)]
    else:
        cor = np.zeros((h, w, 3), np.uint8)
        cor[:] = R['folha'][0]
        copas = []
        for i, (x, y, rr) in enumerate(T.pontos_espacados(w, h, 17, 505)):
            copas.append((y, x, i))
        moldes = [O.arbusto(40 + k, int(30 + k * 3 % 17), int(22 + k * 5 % 11)) for k in range(9)]
        for y, x, i in sorted(copas):
            s = moldes[(i * 5 + i // 7) % len(moldes)]
            a = s.a[:, ::-1] if (i // 3) % 2 else s.a
            cola(cor, a, x - s.w / 2, y - s.h / 2)
        cor = (cor * np.array([.62, .7, .72])).astype(np.uint8)
    cortes = {'borda_n': (0, 0, w, m), 'borda_s': (0, h - m, w, m),
              'borda_o': (0, m, m, h - 2 * m), 'borda_l': (w - m, m, m, h - 2 * m)}
    saida = []
    for nome, (x, y, lw, lh) in cortes.items():
        salvar(cor[y:y + lh, x:x + lw], pasta + nome + '.png')
        saida.append({'arquivo': nome + '.png', 'x': x - m, 'y': y - m})
    return saida


def nivel_de_folhas(n):
    """Variantes de vegetação: (nome, sprite)."""
    saida = []
    if n == 'samambaia':
        for k, (sem, esc) in enumerate(((1, 1.0), (4, .9), (6, 1.1), (8, .8), (9, .7), (12, 1.0), (14, .9), (17, 1.15))):
            saida.append(O.samambaia(sem, esc))
    else:
        for sem, w, h, flor in ((1, 44, 30, False), (2, 30, 21, True), (3, 34, 24, False), (4, 32, 22, False),
                                (5, 38, 25, True), (6, 26, 19, False), (7, 48, 30, False), (9, 36, 28, False),
                                (11, 24, 17, True), (13, 42, 24, False)):
            saida.append(O.arbusto(sem, w, h, flor))
    return saida


def plantas(variantes):
    """Escolhe variante e espelho de cada planta sem repetir entre vizinhas."""
    postas = []
    for i, (tipo, x, base) in enumerate(fases.PLANTAS):
        perto = {p['variante'] for p in postas if p['tipo'] == tipo and np.hypot(p['x'] - x, p['base'] - base) < 90}
        n = len(variantes[tipo])
        v = (i * 3 + i // 4) % n
        while v in perto:
            v = (v + 1) % n
        postas.append({'tipo': tipo, 'x': x, 'base': base, 'variante': v, 'espelho': bool((i * 7 // 3) % 2)})
    return postas


# Centro da pista do vaso, em unidades do mundo (mesma posição da cena da fase 2).
VASO = (-94 + 2.09386 * 181, -166 + 2.10744 * -597)


def calcada(mapa, chao, cx, cy, rx, ry):
    """Roda de lajes claras sob o vaso: separa o vermelho do verde da mata."""
    idx = np.full((mapa.h, mapa.w), -9)
    todo = np.ones_like(mapa.solido)
    r = rng(5, 17)
    y = int(cy - ry)
    while y < cy + ry:
        alt = int(r.integers(8, 11))
        x = int(cx - rx) + int(r.integers(0, 6))
        while x < cx + rx:
            larg = int(r.integers(9, 15))
            if ((x + larg / 2 - cx) / rx) ** 2 + ((y + alt / 2 - cy) / ry) ** 2 < 1:
                T.bloco(idx, todo, x, y, x + larg, y + alt, 4, r)
            x += larg + 1
        y += alt + 1
    m = (idx > -9) & ~mapa.solido
    chao[T.dilata(m) & ~m & ~mapa.solido] = R['grama'][1]
    chao[m] = R['topo2'][np.clip(idx[m], 2, 6)]


def fase(nome):
    mapa = T.Mapa(nome)
    mapa.pocas = fases.POCAS if nome == 'fase1' else []
    chao, parede = getattr(T, nome)(mapa)
    pasta = nome + '/'
    agua_quadros = None

    # Sombras de coisas fixas, direto no chão.
    def sombra(x, y, w, h):
        o = O.sombra_oval(w, h)
        cola(chao, o.a, x - w / 2 + 2, y - h / 2)

    if nome == 'fase1':
        ox, oy = mapa.origem
        for wx, wy in ((2135, -1791), (2321, -1791), (2520, -1802)):
            sombra((wx - ox) / U, (wy - oy) / U + 17, 38, 12)

    if nome == 'fase2':
        calcada(mapa, chao, *mapa.mundo(*VASO), 34, 29)

    ax, ab = fases.ARCO[nome]
    arco = P.arco(1 if nome == 'fase1' else 2)
    cola(parede, arco.a, ax - arco.w / 2, ab - arco.h)

    if nome == 'fase2':
        ys, xs = np.nonzero(mapa.agua)
        x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        base = chao.copy()
        agua_quadros = []
        for q in range(4):
            c = base.copy()
            T.pintar_agua(mapa, c, mapa.agua, 57, q)
            T.beirada(mapa, c, 57)
            for fn, args, camada, x, y in fases.DETALHES[nome]:
                if camada == 'agua':
                    s = getattr(O, fn)(*args)
                    cola(c, s.a, x - s.w / 2 + (q == 2), y - s.h / 2 + (q in (1, 2)))
            rr = rng(57, q)
            for _ in range(5):                                        # faíscas
                x, y = int(rr.integers(x0 + 6, x1 - 8)), int(rr.integers(y0 + 12, y1 - 12))
                if not (c[y, x] - base[y, x]).any():
                    c[y, x - 1:x + 2] = R['agua'][5]
                    c[y - 1:y + 2, x] = R['agua'][5]
                    c[y, x] = R['agua'][6]
            agua_quadros.append(rgba(c[y0:y1, x0:x1]))
        salvar(np.concatenate(agua_quadros, 1), pasta + 'agua.png')

    for fn, args, camada, x, y in fases.DETALHES[nome]:
        if camada == 'agua':
            continue
        s = getattr(P, fn)(*args) if hasattr(P, fn) else getattr(O, fn)(*args)
        cola(chao if camada == 'chao' else parede, s.a, x - s.w / 2, y - s.h / 2)

    dados = {
        'origem': [float(mapa.origem[0]), float(mapa.origem[1])],
        'tamanho': [int(mapa.w), int(mapa.h)],
        'escala_px': mapa.dados['escala_px'],
        'tamanho_px': mapa.dados['tamanho_px'],
        'retangulos': mapa.dados['retangulos'],
        'agua': mapa.dados['agua'],
        'moldura': mapa.dados['moldura'],
        'chao': pedacos(rgba(chao), 'chao', pasta),
        'parede': pedacos(parede, 'parede', pasta),
        'abas': abas(mapa, parede, pasta),
        'oclusores': retangulos_de(mapa.topo),
        'faces': retangulos_de(mapa.face),
        'externa': area_externa(mapa, pasta),
        'tochas': fases.TOCHAS if nome == 'fase1' else [],
        'braseiros': fases.BRASEIROS if nome == 'fase2' else [],
        'aderecos': [{'tipo': t, 'x': x, 'base': b, 'colisao': list(fases.COLISAO[t])} for t, x, b in fases.ADERECOS[nome]],
        'arco': list(fases.ARCO[nome]),
    }
    if nome == 'fase1':
        for x, y in fases.TOCHAS:
            assert mapa.face[y, x], 'tocha fora de uma face: %s' % ((x, y),)
    else:
        dados['aderecos'] += [{'tipo': 'braseiro', 'x': x, 'base': b, 'colisao': list(fases.COLISAO['braseiro'])}
                              for x, b in fases.BRASEIROS]
        variantes = {t: nivel_de_folhas(t) for t in ('samambaia', 'arbusto')}
        dados['plantas'] = plantas(variantes)
        dados['vagalumes'] = fases.VAGALUMES
        ys, xs = np.nonzero(mapa.agua)
        dados['agua_canto'] = [int(xs.min()), int(ys.min())]
        # Sol entre as folhas: manchas em clareiras, só no chão aberto; somado em modo aditivo.
        clareira = T.ruido(mapa.w, mapa.h, 80, 71, 2)
        folha = T.ruido(mapa.w, mapa.h, 12, 72, 2)
        livre = ~mapa.solido & ~mapa.agua & ~T.sombra_projetada(mapa, 10)
        forca = np.zeros((mapa.h, mapa.w))
        for corte, f in ((.52, .12), (.60, .14)):
            forca[(folha > corte) & (clareira > .56) & livre] += f
        sol = np.zeros((mapa.h, mapa.w, 4), np.uint8)
        sol[..., :3] = np.clip(chao * forca[..., None] * np.array([1.0, .86, .35]), 0, 255).astype(np.uint8)
        sol[..., 3] = np.where(forca > 0, 255, 0)
        salvar(sol, pasta + 'sol.png')
    for o in dados['aderecos']:
        (cw, ch), x, b = o['colisao'], o['x'], o['base']
        assert not mapa.solido[b - ch:b, x - cw // 2:x + cw // 2].any(), 'adereco sobre parede: %s' % o
        for wx, wy in fases.OCUPADOS[nome]:
            px, py = mapa.mundo(wx, wy)
            # caixa do desenho (cerca de 32x36 sobre a base) com folga para o item
            assert abs(px - x) > 32 or not b - 52 < py < b + 18, \
                'adereco cobre um lugar do jogo: %s em %s' % (o, (wx, wy))
    texto(pasta + 'mapa.json', json.dumps(dados, separators=(',', ':')))
    return mapa, chao, parede


def sprites():
    for tipo in ('circulo', 'quadrado', 'triangulo'):
        s = P.com_margem(O.forma(tipo))
        salvar(s, 'itens/%s.png' % tipo)
        salvar(P.destaque(s), 'itens/%s_destaque.png' % tipo)
        salvar(P.slot_forma_destaque(tipo), 'itens/slot_%s_destaque.png' % tipo)
    for n in (1, 2, 3):
        s = P.com_margem(O.numero(n))
        salvar(s, 'itens/numero%d.png' % n)
        salvar(P.destaque(s), 'itens/numero%d_destaque.png' % n)
        salvar(P.numero_mao(n), 'itens/numero%d_mao.png' % n)
        salvar(O.pista_numero(n), 'itens/pista%d.png' % n)
    salvar(P.folha_setas(), 'itens/setas.png')
    salvar(O.gabarito(), 'itens/gabarito.png')
    salvar(P.painel_formas(), 'itens/painel_formas.png')
    for e in ('normal', 'destaque', 'erro'):
        salvar(P.slot_numero(e), 'itens/slot_numero_%s.png' % e)
    salvar(O.vaso(), 'itens/vaso.png')
    salvar(O.cristal(), 'itens/cristal.png')
    salvar(O.tapecaria(), 'itens/tapecaria.png')

    salvar(O.painel_cores(), 'puzzles/cores_painel.png')
    for cor in ('vermelho', 'amarelo', 'verde'):
        salvar(P.pino(cor), 'puzzles/pino_%s.png' % cor)
    salvar(P.marcas_cores(), 'puzzles/marcas_cores.png')
    salvar(P.moldura_formas(), 'puzzles/formas_moldura.png')
    salvar(P.folha_formas(), 'puzzles/formas.png')
    salvar(P.marca_casa(), 'puzzles/casa_certa.png')
    salvar(P.moldura_quebra(), 'puzzles/quebra_moldura.png')
    salvar(P.pecas_quebra(), 'puzzles/pecas.png')
    salvar(P.marcas_peca(), 'puzzles/marcas_peca.png')
    salvar(P.borda_pronto(), 'puzzles/quebra_pronto.png')

    for nome, s in (('barril', O.barril()), ('caixote', O.caixote()), ('coluna', O.coluna())):
        salvar(s, 'aderecos/%s.png' % nome)
    salvar(np.concatenate([P.braseiro(i).a for i in range(4)], 1), 'aderecos/braseiro.png')
    salvar(np.concatenate([O.tocha(i).a for i in range(4)], 1), 'aderecos/tocha.png')
    apagada = O.tocha(0)
    apagada.a[:12] = 0
    salvar(apagada, 'aderecos/tocha_apagada.png')
    for tipo in ('samambaia', 'arbusto'):
        for i, s in enumerate(nivel_de_folhas(tipo)):
            salvar(s, 'aderecos/%s_%d.png' % (tipo, i))
    for nome, w, h in (('jogador', 26, 10), ('item', 24, 9), ('barril', 28, 10), ('caixote', 32, 11),
                       ('coluna', 30, 10), ('braseiro', 18, 7), ('arbusto', 34, 11), ('samambaia', 28, 9),
                       ('pista', 22, 8)):
        salvar(O.sombra_oval(w, h), 'aderecos/sombra_%s.png' % nome)
    for n in (1, 2):
        salvar(np.concatenate([P.espiral(n, q).a for q in range(4)], 1), 'aderecos/portal_fase%d.png' % n)

    salvar(personagem.folha(), 'personagem.png')
    quadros()


def quadros():
    """SpriteFrames do personagem, apontando para a folha."""
    larg, alt = personagem.W, personagem.H
    direcoes = ('baixo', 'cima', 'esquerda', 'direita')
    subs, anims = [], []
    for c, carrega in enumerate(('', 'carregar_')):
        for i, d in enumerate(direcoes):
            linha = c * 4 + i
            for tipo, ini, n, vel in (('parado', 0, personagem.PARADOS, 3.0),
                                      ('andar', personagem.PARADOS, personagem.ANDANDO, 12.0)):
                lista = []
                for q in range(n):
                    ident = 'q%d_%d' % (linha, ini + q)
                    subs.append('[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("1")\n'
                                'region = Rect2(%d, %d, %d, %d)\n' % (ident, (ini + q) * larg, linha * alt, larg, alt))
                    lista.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % ident)
                anims.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s%s_%s",\n"speed": %s\n}'
                             % (', '.join(lista), carrega, tipo, d, vel))
    texto('personagem_quadros.tres',
          '[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n' % (len(subs) + 2)
          + '[ext_resource type="Texture2D" path="res://arte/personagem.png" id="1"]\n\n'
          + '\n'.join(subs) + '\n[resource]\nanimations = [' + ', '.join(anims) + ']\n')


def luzes():
    # Texturas já ampliadas 5x: a textura de luz não aceita filtro nearest.
    for raio in (56, 70, 74, 88, 92, 108):
        v = luz.textura_luz(raio)
        a = np.dstack([np.full((*v.shape, 3), 255, np.uint8), np.round(v * 255).astype(np.uint8)])
        a = np.repeat(np.repeat(a, U, 0), U, 1)
        salvar(a, 'luz/luz_%d.png' % raio)
    for raio in (7, 15, 20):
        v = luz.textura_luz(raio, 5)
        a = np.dstack([np.full((*v.shape, 3), 255, np.uint8), np.round(v * 255).astype(np.uint8)])
        salvar(a, 'luz/halo_%d.png' % raio)
    salvar(np.full((1, 1, 4), 255, np.uint8), 'luz/ponto.png')


def interface_ui():
    def x3(a):
        return np.repeat(np.repeat(a, 3, 0), 3, 1)
    salvar(x3(interface.moldura(24, 24).a), 'interface/moldura.png')
    for e in ('normal', 'hover', 'pressionado', 'desabilitado'):
        salvar(x3(interface.botao(e).a), 'interface/botao_%s.png' % e)
    salvar(x3(interface.campo().a), 'interface/campo.png')
    salvar(x3(interface.foco().a), 'interface/foco.png')
    visto = interface.visto()
    for n in (1, 2):
        for i, s in enumerate(interface.icones_fase(n)):
            salvar(x3(interface.icone(s, True).a), 'interface/icone_%d_%d.png' % (n, i))
            ok = interface.icone(s, False)
            ok.cola(visto.a, 0, 0)
            salvar(x3(ok.a), 'interface/icone_%d_%d_ok.png' % (n, i))


# Itens e pistas: (nome, sprite, mundo x, mundo y) para o teste de contraste.
def contraste(mapa, chao, itens, ambiente, luzes_):
    cor = luz.iluminar(chao.astype(float), ambiente, luzes_, mapa.topo)
    saida = []
    for nome, s, wx, wy in itens:
        x, y = mapa.mundo(wx, wy)
        yy, xx = np.mgrid[0:mapa.h, 0:mapa.w]
        d = np.hypot(xx - x, yy - y)
        m = s.a[..., 3] > 0
        raio_item = np.sqrt(m.sum() / np.pi)
        volta = (d > raio_item) & (d <= raio_item + 20) & ~mapa.solido
        base = cor[volta] if volta.sum() > 60 else cor[d <= raio_item + 20]
        miolo = s.a[m & (s.a[..., :3].sum(-1) > 90)][:, :3].astype(float)
        item = miolo.mean(0)
        fundo = base.astype(float).mean(0)
        lum = lambda c: float(np.dot(c, (.299, .587, .114)))
        sat = lambda c: float((c.max() - c.min()) / max(c.max(), 1))
        dl, ds = abs(lum(item) - lum(fundo)), abs(sat(item) - sat(fundo))
        saida.append((nome, dl, ds, dl >= 40 or ds >= .35))
    return saida


def conferir(m1, c1, m2, c2):
    q = (1.0, .62, .27)
    luzes1 = [(x, y + 14, 108, q, 1.05, True) for x, y in fases.TOCHAS]
    itens1 = [('bola', O.forma('circulo'), 1284, -1883), ('triangulo', O.forma('triangulo'), 342, -592),
              ('quadrado', O.forma('quadrado'), 3434, -1870), ('numero1', O.numero(1), 3141, -760),
              ('numero2', O.numero(2), 3381, -760), ('numero3', O.numero(3), 2874, -760),
              ('seta1', O.seta(0), 2135, -1791), ('seta2', O.seta(1), 2321, -1791), ('seta3', O.seta(3), 2520, -1802),
              ('pista3', O.pista_numero(3), 1240, -1521), ('pista1', O.pista_numero(1), 2936, -2060),
              ('pista2', O.pista_numero(2), 1580, -569)]
    mundo2 = lambda x, y: (-94 + 2.09386 * x, -166 + 2.10744 * y)
    itens2 = [('vaso', O.vaso(), *VASO), ('cristal', O.cristal(), *mundo2(611.3, -485.4)),
              ('tapecaria', O.tapecaria(), *mundo2(826.7, -913.9))]
    ruins = []
    for nome, dl, ds, ok in (contraste(m1, c1, itens1, (.64, .65, .57), luzes1)
                             + contraste(m2, c2, itens2, (.93, .97, 1.0), [])):
        print('contraste %-10s luminancia %5.1f  saturacao %.2f  %s' % (nome, dl, ds, 'ok' if ok else 'FRACO'))
        if not ok:
            ruins.append(nome)
    f = P.pecas_quebra()
    pc = [f[r * 22:r * 22 + 22, c * 22:c * 22 + 22, :3].astype(int) for r in range(3) for c in range(3)]
    menor = min(float((np.sqrt(((pc[i] - pc[j]) ** 2).sum(-1)) > 40).mean()) for i in range(9) for j in range(i))
    print('pecas do quebra-cabeca: menor diferenca %.2f' % menor)
    assert menor >= .45
    assert not ruins, 'pouco contraste: %s' % ruins


def main():
    sprites()
    luzes()
    interface_ui()
    m1, c1, _ = fase('fase1')
    m2, c2, _ = fase('fase2')
    cenas.gerar(salvar)
    conferir(m1, c1, m2, c2)


if __name__ == '__main__':
    main()
