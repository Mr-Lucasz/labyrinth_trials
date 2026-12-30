"""Monta docs/arte/antes_depois.png.

Uso: python -B antes_depois.py captura_antiga_fase1.png captura_antiga_fase2.png
As capturas são 1152x648 e usam a mesma câmera das amostras.
"""
import os
import sys
from PIL import Image
from amostra import SAIDA
from interface import texto

W, H, M, T = 1152, 648, 12, 48
im = Image.new('RGB', (W * 2 + M * 3, (H + T) * 2 + M), (18, 20, 14))
for i, antes in enumerate(sys.argv[1:3]):
    y = i * (H + T) + T
    im.paste(Image.open(antes).convert('RGB'), (M, y))
    im.paste(Image.open(os.path.join(SAIDA, f'amostra_fase{i + 1}.png')).convert('RGB'), (W + M * 2, y))
    texto(im, (M, y - 40), f'ANTES · fase {i + 1}', 33, (190, 180, 150))
    texto(im, (W + M * 2, y - 40), f'DEPOIS (amostra) · fase {i + 1}', 33)
im.save(os.path.join(SAIDA, 'antes_depois.png'))
