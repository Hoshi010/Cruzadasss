"""Gera o tileset original do sertão a lápis (64x64 px por tile) para o CapyQuest.

Estilo: papel envelhecido, traço tremido a grafite, hachura cruzada e pouca cor
(terra seca rachada, pedra, madeira de cerca, água, lama, mandacaru e xique-xique).

Uso (na pasta do projeto):
    python arte/tiles/gerar_tileset.py
"""

import math
import os
import random
from PIL import Image, ImageDraw

TILE = 64
COLS = 8
ROWS = 4
RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SAIDA_PNG = os.path.join(RAIZ, "arte", "tiles", "sertao_tiles.png")

# Paleta do sertão (cores suaves pensadas para combinar com o shader de lápis em manhã, pôr do sol e noite)
PAPEL = (228, 214, 186, 255)
TERRA_TOPO = (214, 184, 138, 255)
TERRA_MEIO = (176, 134, 92, 255)
TERRA_FUNDA = (138, 98, 66, 255)
TERRA_SOMBRA = (104, 72, 48, 255)
PEDRA_CLARA = (196, 186, 170, 255)
PEDRA_MEIO = (154, 144, 130, 255)
PEDRA_ESCURA = (112, 102, 92, 255)
MADEIRA_CLARA = (182, 140, 96, 255)
MADEIRA_ESCURA = (128, 88, 56, 255)
AGUA_CLARA = (166, 204, 218, 220)
AGUA_MEDIA = (118, 162, 184, 230)
LAMA_CLARA = (126, 98, 72, 240)
LAMA_ESCURA = (86, 64, 46, 245)
CACTO_CLARO = (146, 166, 114, 255)
CACTO_ESCURO = (96, 114, 74, 255)
GRAFITE = (36, 30, 28, 255)
GRAFITE_SUAVE = (84, 62, 46, 255)
GRAFITE_LEVE = (118, 86, 58, 255)


def linha_tremida(draw: ImageDraw.ImageDraw, p0, p1, cor=GRAFITE, larg=2, passos=8, amp=1.1, rng=None):
    if rng is None:
        rng = random.Random(1)
    pts = []
    for i in range(passos + 1):
        t = i / passos
        x = p0[0] + (p1[0] - p0[0]) * t
        y = p0[1] + (p1[1] - p0[1]) * t
        if 0 < i < passos:
            x += rng.uniform(-amp, amp)
            y += rng.uniform(-amp, amp)
        pts.append((x, y))
    draw.line(pts, fill=cor, width=larg)


def hachura(draw: ImageDraw.ImageDraw, caixa, esp=7, ang_graus=42, cor=GRAFITE_LEVE, larg=1, rng=None):
    if rng is None:
        rng = random.Random(2)
    x0, y0, x1, y1 = caixa
    ang = math.radians(ang_graus)
    dx, dy = math.cos(ang), math.sin(ang)
    nx, ny = -dy, dx
    cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
    raio = math.hypot(x1 - x0, y1 - y0) * 0.65
    d = -raio
    while d <= raio:
        px, py = cx + nx * d, cy + ny * d
        p0 = (px - dx * raio, py - dy * raio)
        p1 = (px + dx * raio, py + dy * raio)
        # Recorta por amostragem simples dentro da caixa
        segs = 10
        dentro = []
        for i in range(segs + 1):
            t = i / segs
            x = p0[0] + (p1[0] - p0[0]) * t + rng.uniform(-0.5, 0.5)
            y = p0[1] + (p1[1] - p0[1]) * t + rng.uniform(-0.5, 0.5)
            if x0 <= x <= x1 and y0 <= y <= y1:
                dentro.append((x, y))
        if len(dentro) >= 2:
            draw.line(dentro, fill=cor, width=larg)
        d += esp


def rachaduras(draw: ImageDraw.ImageDraw, x0, y0, w, h, qtd, rng, cor=GRAFITE_SUAVE):
    for _ in range(qtd):
        x = x0 + rng.uniform(6, w - 6)
        y = y0 + rng.uniform(6, h - 6)
        pts = [(x, y)]
        ang = rng.uniform(0, math.tau)
        for _ in range(rng.randint(3, 5)):
            ang += rng.uniform(-0.9, 0.9)
            comp = rng.uniform(6, 13)
            x = max(x0 + 3, min(x0 + w - 3, x + math.cos(ang) * comp))
            y = max(y0 + 3, min(y0 + h - 3, y + math.sin(ang) * comp))
            pts.append((x, y))
        draw.line(pts, fill=cor, width=1)
        # Ramificação curta
        if len(pts) >= 3 and rng.random() < 0.7:
            bx, by = pts[1]
            ang2 = ang + rng.choice([-1.1, 1.1])
            p2 = (max(x0 + 3, min(x0 + w - 3, bx + math.cos(ang2) * 8)),
                  max(y0 + 3, min(y0 + h - 3, by + math.sin(ang2) * 8)))
            draw.line([(bx, by), p2], fill=cor, width=1)


def desenhar_tile_terra(img: Image.Image, col: int, row: int, top: bool, bottom: bool, left: bool, right: bool, seed: int):
    """Desenha um tile de terra rachada do sertão. top/bottom/left/right = True significa VIZINHO conectado."""
    rng = random.Random(seed)
    tile = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 0))
    d = ImageDraw.Draw(tile, "RGBA")

    # Fundo base de terra
    d.rectangle([0, 0, TILE - 1, TILE - 1], fill=TERRA_MEIO)

    # Faixa mais escura embaixo se não há topo aberto (subsolo)
    if top:
        d.rectangle([0, 0, TILE - 1, TILE - 1], fill=TERRA_FUNDA)
        hachura(d, (2, 2, TILE - 2, TILE - 2), esp=8, ang_graus=40, cor=GRAFITE_LEVE, rng=rng)
        hachura(d, (2, 2, TILE - 2, TILE - 2), esp=11, ang_graus=-38, cor=(110, 78, 54, 255), rng=rng)
        rachaduras(d, 0, 0, TILE, TILE, 4, rng)
    else:
        # Topo exposto ao sol: crosta clara de terra batida e cascalho
        d.rectangle([0, 0, TILE - 1, 16], fill=TERRA_TOPO)
        # Transição irregular da crosta para a terra média
        pts_crosta = []
        for x in range(0, TILE + 1, 8):
            pts_crosta.append((x, 15 + rng.uniform(-2.5, 3.0)))
        d.polygon([(0, 0), (TILE, 0)] + list(reversed(pts_crosta)), fill=TERRA_TOPO)
        d.line(pts_crosta, fill=GRAFITE_SUAVE, width=1)
        # Sombra sutil logo abaixo da crosta
        for x in range(2, TILE - 2, 5):
            y_base = 17 + rng.uniform(-1, 2)
            d.line([(x, y_base), (x - 2, y_base + rng.uniform(5, 11))], fill=GRAFITE_SUAVE, width=1)
        hachura(d, (2, 18, TILE - 2, TILE - 2), esp=8, ang_graus=44, cor=GRAFITE_LEVE, rng=rng)
        rachaduras(d, 0, 18, TILE, TILE - 18, 3, rng)
        # Pedrinhas no topo
        for _ in range(4):
            px = rng.uniform(6, TILE - 6)
            py = rng.uniform(5, 13)
            rx = rng.uniform(2, 4)
            ry = rng.uniform(1.2, 2.5)
            d.ellipse([px - rx, py - ry, px + rx, py + ry], fill=PEDRA_CLARA, outline=GRAFITE_SUAVE)
        # Tufinhos sutis de capim seco
        for _ in range(2):
            gx = rng.uniform(10, TILE - 10)
            d.line([(gx, 3), (gx - 2, 0)], fill=GRAFITE, width=1)
            d.line([(gx + 1, 3), (gx + 3, 0)], fill=GRAFITE, width=1)

    # Sombra interna nas bordas abertas (para dar volume)
    if not bottom:
        d.rectangle([0, TILE - 10, TILE - 1, TILE - 1], fill=TERRA_SOMBRA)
        hachura(d, (2, TILE - 12, TILE - 2, TILE - 2), esp=5, ang_graus=-45, cor=GRAFITE_SUAVE, rng=rng)
    if not left:
        hachura(d, (2, 4, 12, TILE - 4), esp=6, ang_graus=60, cor=GRAFITE_LEVE, rng=rng)
    if not right:
        hachura(d, (TILE - 12, 4, TILE - 2, TILE - 4), esp=6, ang_graus=-60, cor=GRAFITE_LEVE, rng=rng)

    # Pedrinhas encravadas na terra
    for _ in range(3):
        px = rng.uniform(10, TILE - 10)
        py = rng.uniform(22 if not top else 10, TILE - 10)
        rx = rng.uniform(3, 6)
        ry = rng.uniform(2, 4)
        d.ellipse([px - rx, py - ry, px + rx, py + ry], fill=PEDRA_MEIO, outline=GRAFITE_SUAVE)

    # Contornos a lápis tremido nas bordas expostas
    if not top:
        linha_tremida(d, (0, 2), (TILE - 1, 2), GRAFITE, larg=3, passos=8, amp=0.9, rng=rng)
        linha_tremida(d, (0, 4), (TILE - 1, 4), GRAFITE_SUAVE, larg=1, passos=8, amp=1.0, rng=rng)
    if not bottom:
        linha_tremida(d, (0, TILE - 2), (TILE - 1, TILE - 2), GRAFITE, larg=3, passos=8, amp=0.9, rng=rng)
    if not left:
        linha_tremida(d, (2, 0), (2, TILE - 1), GRAFITE, larg=3, passos=8, amp=0.9, rng=rng)
    if not right:
        linha_tremida(d, (TILE - 2, 0), (TILE - 2, TILE - 1), GRAFITE, larg=3, passos=8, amp=0.9, rng=rng)

    img.paste(tile, (col * TILE, row * TILE))


def desenhar_pedra(img: Image.Image, col: int, row: int, modo: str, seed: int):
    rng = random.Random(seed)
    tile = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 0))
    d = ImageDraw.Draw(tile, "RGBA")
    d.rectangle([0, 0, TILE - 1, TILE - 1], fill=PEDRA_MEIO)

    # Blocos irregulares de pedra empilhada / lajedo do sertão
    blocos = [
        (2, 2, 34, 30, PEDRA_CLARA),
        (36, 2, 62, 26, PEDRA_MEIO),
        (2, 32, 24, 62, PEDRA_ESCURA),
        (26, 28, 62, 62, PEDRA_CLARA),
    ]
    for x0, y0, x1, y1, cor in blocos:
        d.rounded_rectangle([x0, y0, x1, y1], radius=4, fill=cor, outline=GRAFITE, width=2)
        hachura(d, (x0 + 3, y0 + 3, x1 - 3, y1 - 3), esp=7, ang_graus=35, cor=GRAFITE_LEVE, rng=rng)

    if modo == "teto_tunel":
        d.rectangle([0, TILE - 8, TILE - 1, TILE - 1], fill=PEDRA_ESCURA)
        linha_tremida(d, (0, TILE - 2), (TILE - 1, TILE - 2), GRAFITE, larg=3, rng=rng)
        linha_tremida(d, (0, 2), (TILE - 1, 2), GRAFITE, larg=3, rng=rng)
    else:
        linha_tremida(d, (0, 2), (TILE - 1, 2), GRAFITE, larg=3, rng=rng)
        if modo == "esq":
            linha_tremida(d, (2, 0), (2, TILE - 1), GRAFITE, larg=3, rng=rng)
        elif modo == "dir":
            linha_tremida(d, (TILE - 2, 0), (TILE - 2, TILE - 1), GRAFITE, larg=3, rng=rng)

    img.paste(tile, (col * TILE, row * TILE))


def desenhar_plataforma_madeira(img: Image.Image, col: int, row: int, lado: str, seed: int):
    """Plataforma rústica de madeira de cerca do sertão (metade superior do tile)."""
    rng = random.Random(seed)
    tile = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 0))
    d = ImageDraw.Draw(tile, "RGBA")
    x0 = 4 if lado == "esq" else 0
    x1 = TILE - 5 if lado == "dir" else TILE - 1
    y0, y1 = 2, 26

    d.rectangle([x0, y0, x1, y1], fill=MADEIRA_CLARA)
    d.rectangle([x0, 17, x1, y1], fill=MADEIRA_ESCURA)
    # Veios da madeira
    for vy in (7, 13, 21):
        linha_tremida(d, (x0 + 2, vy), (x1 - 2, vy), GRAFITE_SUAVE, larg=1, passos=6, amp=0.8, rng=rng)
    hachura(d, (x0 + 2, 16, x1 - 2, y1 - 2), esp=6, ang_graus=-30, cor=GRAFITE_LEVE, rng=rng)
    # Contorno
    linha_tremida(d, (x0, y0), (x1, y0), GRAFITE, larg=3, rng=rng)
    linha_tremida(d, (x0, y1), (x1, y1), GRAFITE, larg=3, rng=rng)
    if lado == "esq":
        linha_tremida(d, (x0, y0), (x0, y1), GRAFITE, larg=3, rng=rng)
        # Poste de apoio
        d.rectangle([10, y1, 22, TILE - 1], fill=MADEIRA_ESCURA, outline=GRAFITE, width=2)
    elif lado == "dir":
        linha_tremida(d, (x1, y0), (x1, y1), GRAFITE, larg=3, rng=rng)
        d.rectangle([TILE - 22, y1, TILE - 10, TILE - 1], fill=MADEIRA_ESCURA, outline=GRAFITE, width=2)
    else:
        # Pregos/amarras no meio
        d.ellipse([28, 9, 34, 15], fill=GRAFITE)

    img.paste(tile, (col * TILE, row * TILE))


def desenhar_agua_lama(img: Image.Image, col: int, row: int, tipo: str, seed: int):
    rng = random.Random(seed)
    tile = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 0))
    d = ImageDraw.Draw(tile, "RGBA")
    if tipo == "agua_topo":
        pts = [(0, TILE), (TILE, TILE)]
        onda = []
        for x in range(0, TILE + 1, 4):
            y = 14 + math.sin(x / TILE * math.tau) * 4.0
            onda.append((x, y))
        d.polygon(onda + [(TILE, TILE), (0, TILE)], fill=AGUA_CLARA)
        d.line(onda, fill=GRAFITE, width=2)
        for vy in (26, 40, 54):
            linha_tremida(d, (4, vy), (TILE - 4, vy), GRAFITE_LEVE, larg=1, rng=rng)
    elif tipo == "agua_fundo":
        d.rectangle([0, 0, TILE - 1, TILE - 1], fill=AGUA_MEDIA)
        for vy in (12, 28, 44, 58):
            linha_tremida(d, (2, vy), (TILE - 2, vy), GRAFITE_LEVE, larg=1, rng=rng)
    elif tipo == "lama_topo":
        onda = [(x, 12 + math.sin(x / TILE * math.tau * 2) * 3.0) for x in range(0, TILE + 1, 4)]
        d.polygon(onda + [(TILE, TILE), (0, TILE)], fill=LAMA_CLARA)
        d.line(onda, fill=GRAFITE, width=2)
        hachura(d, (2, 16, TILE - 2, TILE - 2), esp=7, ang_graus=25, cor=GRAFITE_SUAVE, rng=rng)
        d.ellipse([16, 22, 26, 30], fill=LAMA_ESCURA, outline=GRAFITE, width=1)
        d.ellipse([42, 34, 50, 40], fill=LAMA_ESCURA, outline=GRAFITE, width=1)
    elif tipo == "lama_fundo":
        d.rectangle([0, 0, TILE - 1, TILE - 1], fill=LAMA_ESCURA)
        hachura(d, (2, 2, TILE - 2, TILE - 2), esp=6, ang_graus=30, cor=GRAFITE_SUAVE, rng=rng)
        hachura(d, (2, 2, TILE - 2, TILE - 2), esp=9, ang_graus=-30, cor=GRAFITE_LEVE, rng=rng)
    img.paste(tile, (col * TILE, row * TILE))


def desenhar_decoracao(img: Image.Image, col: int, row: int, tipo: str, seed: int):
    rng = random.Random(seed)
    tile = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 0))
    d = ImageDraw.Draw(tile, "RGBA")
    if tipo == "mandacaru":
        # Tronco central + 2 braços
        d.rounded_rectangle([25, 8, 39, 63], radius=6, fill=CACTO_CLARO, outline=GRAFITE, width=2)
        d.rounded_rectangle([10, 22, 25, 34], radius=5, fill=CACTO_ESCURO, outline=GRAFITE, width=2)
        d.rounded_rectangle([10, 14, 20, 32], radius=4, fill=CACTO_CLARO, outline=GRAFITE, width=2)
        d.rounded_rectangle([39, 30, 54, 42], radius=5, fill=CACTO_ESCURO, outline=GRAFITE, width=2)
        d.rounded_rectangle([44, 18, 54, 40], radius=4, fill=CACTO_CLARO, outline=GRAFITE, width=2)
        # Costelas a lápis
        linha_tremida(d, (32, 12), (32, 60), GRAFITE_SUAVE, larg=1, rng=rng)
    elif tipo == "xiquexique":
        # Moita baixa de cactos curvos
        for cx, cy, r in [(20, 48, 12), (34, 44, 15), (48, 50, 11)]:
            d.ellipse([cx - r, cy - r, cx + r, 63], fill=CACTO_CLARO, outline=GRAFITE, width=2)
        hachura(d, (12, 42, 54, 62), esp=6, ang_graus=45, cor=GRAFITE_LEVE, rng=rng)
    elif tipo == "cerca":
        # Estacas de cerca de arame do sertão
        d.rectangle([10, 16, 20, 63], fill=MADEIRA_CLARA, outline=GRAFITE, width=2)
        d.rectangle([44, 20, 54, 63], fill=MADEIRA_ESCURA, outline=GRAFITE, width=2)
        for fy in (28, 42, 54):
            linha_tremida(d, (0, fy), (TILE - 1, fy), GRAFITE, larg=1, passos=8, amp=1.2, rng=rng)
    elif tipo == "capim":
        # Pedrinhas e capim seco na base do tile
        d.ellipse([8, 52, 26, 63], fill=PEDRA_MEIO, outline=GRAFITE, width=2)
        d.ellipse([40, 55, 54, 63], fill=PEDRA_CLARA, outline=GRAFITE, width=2)
        for gx in (26, 30, 34, 37):
            h = rng.uniform(12, 24)
            dx = rng.uniform(-5, 5)
            d.line([(gx, 62), (gx + dx, 62 - h)], fill=GRAFITE, width=2)
    img.paste(tile, (col * TILE, row * TILE))


def main():
    os.makedirs(os.path.dirname(SAIDA_PNG), exist_ok=True)
    img = Image.new("RGBA", (TILE * COLS, TILE * ROWS), (0, 0, 0, 0))

    # 16 combinações de autotile 4-direções (top, bottom, left, right) = True se tem vizinho
    terrenos = [
        # Linha 0
        (0, 0, False, False, False, False),  # isolado
        (1, 0, False, False, False, True),   # ponta esquerda
        (2, 0, False, False, True, True),    # plataforma meio H
        (3, 0, False, False, True, False),   # ponta direita
        (4, 0, False, True, False, False),   # topo coluna
        (5, 0, True, True, False, False),    # meio coluna
        (6, 0, True, False, False, False),   # base coluna
        (7, 0, True, True, True, True),      # miolo preenchido
        # Linha 1 (bloco 3x3 completo)
        (0, 1, False, True, False, True),    # canto sup esq
        (1, 1, False, True, True, True),     # topo meio (chão principal!)
        (2, 1, False, True, True, False),    # canto sup dir
        (3, 1, True, True, False, True),     # borda esquerda
        (4, 1, True, True, True, False),     # borda direita
        (5, 1, True, False, False, True),    # canto inf esq
        (6, 1, True, False, True, True),     # borda inferior
        (7, 1, True, False, True, False),    # canto inf dir
    ]
    for idx, (c, r, t, b, l, ri) in enumerate(terrenos):
        desenhar_tile_terra(img, c, r, t, b, l, ri, seed=100 + idx * 17)

    # Linha 2: Pedra, plataformas de madeira e teto de túnel
    desenhar_pedra(img, 0, 2, "bloco", 301)
    desenhar_pedra(img, 1, 2, "esq", 302)
    desenhar_pedra(img, 2, 2, "meio", 303)
    desenhar_pedra(img, 3, 2, "dir", 304)
    desenhar_plataforma_madeira(img, 4, 2, "esq", 401)
    desenhar_plataforma_madeira(img, 5, 2, "meio", 402)
    desenhar_plataforma_madeira(img, 6, 2, "dir", 403)
    desenhar_pedra(img, 7, 2, "teto_tunel", 305)

    # Linha 3: Água, lama e decorações do sertão
    desenhar_agua_lama(img, 0, 3, "agua_topo", 501)
    desenhar_agua_lama(img, 1, 3, "agua_fundo", 502)
    desenhar_agua_lama(img, 2, 3, "lama_topo", 503)
    desenhar_agua_lama(img, 3, 3, "lama_fundo", 504)
    desenhar_decoracao(img, 4, 3, "mandacaru", 601)
    desenhar_decoracao(img, 5, 3, "xiquexique", 602)
    desenhar_decoracao(img, 6, 3, "cerca", 603)
    desenhar_decoracao(img, 7, 3, "capim", 604)

    img.save(SAIDA_PNG, optimize=True)
    print("Tileset salvo em:", SAIDA_PNG)


if __name__ == "__main__":
    main()
