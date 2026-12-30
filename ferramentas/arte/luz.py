"""Simula a luz do Godot: CanvasModulate + PointLight2D aditivas em degraus.

cor final = albedo x (ambiente + soma das luzes). É a mesma conta do jogo; as
texturas de luz geradas aqui são as mesmas que o jogo vai usar.
"""
import numpy as np

DEGRAUS = 9


def textura_luz(raio, degraus=DEGRAUS):
    """Queda radial em degraus, com anéis levemente irregulares para não ler como alvo."""
    n = raio * 2
    yy, xx = np.mgrid[0:n, 0:n] + .5
    dx, dy = xx - raio, (yy - raio) * 1.18             # achatada: chão visto em 3/4
    d = np.hypot(dx, dy) / raio
    a = np.arctan2(dy, dx)
    d = d * (1 + .018 * np.sin(a * 7 + 1) + .014 * np.sin(a * 11 + 4))
    v = np.clip(1 - d, 0, 1) ** 1.35
    return np.round(v * degraus) / degraus


def ocluir(topo, lx, ly, raio, x0, y0, h, w, passos=34):
    """Sombra dura: o segmento luz-pixel cruza um topo de parede?"""
    yy, xx = np.mgrid[0:h, 0:w]
    vis = np.ones((h, w), bool)
    H, W = topo.shape
    for i in range(2, passos):
        t = i / passos
        px = np.clip((lx + (xx + x0 - lx) * t).astype(int), 0, W - 1)
        py = np.clip((ly + (yy + y0 - ly) * t).astype(int), 0, H - 1)
        vis &= ~topo[py, px]
    return vis


def iluminar(cor, ambiente, luzes, topo=None, canto=(0, 0), claros=None, piso=1.0):
    """luzes: (x, y, raio, cor, energia, sombra) em pixels de arte do mapa."""
    h, w = cor.shape[:2]
    soma = np.ones((h, w, 3)) * np.array(ambiente)
    for x, y, raio, c, energia, sombra in luzes:
        t = textura_luz(raio)
        x0, y0 = int(x - raio), int(y - raio)
        ax, ay = max(x0, canto[0]), max(y0, canto[1])
        bx, by = min(x0 + 2 * raio, canto[0] + w), min(y0 + 2 * raio, canto[1] + h)
        if ax >= bx or ay >= by:
            continue
        v = t[ay - y0:by - y0, ax - x0:bx - x0]
        if sombra and topo is not None:
            vis = ocluir(topo, x, y, raio, ax, ay, by - ay, bx - ax)
            # Como no Godot: o oclusor também escurece o próprio topo.
            v = np.where(vis, v, v * .12)
        soma[ay - canto[1]:by - canto[1], ax - canto[0]:bx - canto[0]] += v[..., None] * np.array(c) * energia
    if claros is not None:             # itens e pistas nunca escurecem abaixo do piso
        soma[claros] = np.maximum(soma[claros], piso)
    return np.clip(cor * soma, 0, 255).astype(np.uint8)


def vinheta(cor, forca=.42, degraus=6):
    h, w = cor.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot((xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2)) / 1.414
    v = np.round(np.clip((d - .55) / .45, 0, 1) * degraus) / degraus
    return (cor * (1 - v[..., None] * forca)).astype(np.uint8)


def brilho(cor, x, y, raio, c, energia):
    """Halo aditivo pequeno (chama, vaga-lume, cristal), por cima da luz."""
    h, w = cor.shape[:2]
    t = textura_luz(raio, 5)
    x0, y0 = int(x - raio), int(y - raio)
    ax, ay, bx, by = max(x0, 0), max(y0, 0), min(x0 + 2 * raio, w), min(y0 + 2 * raio, h)
    if ax >= bx or ay >= by:
        return
    v = t[ay - y0:by - y0, ax - x0:bx - x0, None] * np.array(c) * 255 * energia
    cor[ay:by, ax:bx] = np.clip(cor[ay:by, ax:bx] + v, 0, 255).astype(np.uint8)
