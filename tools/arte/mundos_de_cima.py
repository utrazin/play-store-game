#!/usr/bin/env python3
"""Arte da Noite europeia (noite/) e da Final da Copa (copa/) feita a partir do Estádio.

Enquanto a arte definitiva dos mundos de cima não chega (pergunta 8 do plano: "até lá eu
faço por código"), este script pinta por cima do Estádio: céu, luz dos refletores,
bandeirinhas e papel picado. Só usa Pillow. Rode da raiz do repositório:

    python3 tools/arte/mundos_de_cima.py

Gera art/varzea/noite/* e art/varzea/copa/* e atualiza art/varzea/sprites.json.
"""
import json
import math
import os
import random
import shutil

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

RAIZ = os.path.join(os.path.dirname(__file__), "..", "..")
ARTE = os.path.join(RAIZ, "art", "varzea")
FONTES = os.path.join(RAIZ, "art", "fontes")
ALTURAS = [1920, 2160, 2340, 2400]
# Topo igual em todas as alturas: céu até 168, arquibancada até 560. Os fundos mais
# altos só esticam o campo: a pista começa 268 px antes do fim.
TELHADO = 168
CAMPO = 560
PISTA_DO_FIM = 268
TORRES_X = [70, 1010]


def _grad(w, h, topo, base):
    g = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        g.putpixel((0, y), tuple(int(topo[i] + (base[i] - topo[i]) * t) for i in range(3)))
    return g.resize((w, h))


def _mascara_ceu(im, y_telhado):
    """Pixels do céu e das nuvens acima do telhado (sem as torres de luz)."""
    w, h = im.size
    m = Image.new("L", (w, h), 0)
    px = im.load()
    mp = m.load()
    for y in range(min(h, y_telhado)):
        for x in range(w):
            r, g, b = px[x, y][:3]
            ceu = b - r > 80 and b > 150
            nuvem = r > 222 and g > 228 and b > 236 and abs(r - b) < 30
            if ceu or nuvem:
                mp[x, y] = 255
    return m.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))


def _nuvens(im, y_telhado):
    w, h = im.size
    m = Image.new("L", (w, h), 0)
    px = im.load()
    mp = m.load()
    for y in range(min(h, y_telhado)):
        for x in range(w):
            r, g, b = px[x, y][:3]
            if r > 222 and g > 228 and b > 236 and abs(r - b) < 30:
                mp[x, y] = 255
    return m


def _multiplicar(im, cor, mascara=None):
    camada = Image.new("RGB", im.size, cor)
    mult = ImageChops.multiply(im, camada)
    if mascara is None:
        return mult
    return Image.composite(mult, im, mascara)


def noite(im, alt):
    random.seed(16 + alt)
    w, h = im.size
    yt, yc, yp = TELHADO, CAMPO, alt - PISTA_DO_FIM
    base = im.convert("RGB")
    ceu = _mascara_ceu(base, yt)
    nuv = _nuvens(base, yt)
    # tudo fica azul de noite
    escuro = _multiplicar(base, (112, 124, 178))
    # o campo e a arquibancada de baixo ficam acesos pelos refletores
    luz_campo = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(luz_campo)
    d.rectangle([0, yc - 60, w, yp], fill=150)
    d.ellipse([-200, yc + 40, w + 200, yp + 260], fill=235)
    luz_campo = luz_campo.filter(ImageFilter.GaussianBlur(90))
    aceso = _multiplicar(base, (214, 222, 240))
    img = Image.composite(aceso, escuro, luz_campo)
    # céu de noite com estrelas
    ceu_noite = _grad(w, yt, (8, 14, 38), (30, 46, 92))
    dc = ImageDraw.Draw(ceu_noite)
    for _ in range(int(w * yt / 2600)):
        x, y = random.randrange(w), random.randrange(max(1, yt - 20))
        r = random.choice([1, 1, 1, 2])
        a = random.randint(150, 255)
        dc.ellipse([x - r, y - r, x + r, y + r], fill=(a, a, min(255, a + 10)))
    lua_x, lua_y = int(w * 0.62), max(40, yt - 120)
    dc.ellipse([lua_x - 34, lua_y - 34, lua_x + 34, lua_y + 34], fill=(246, 240, 214))
    dc.ellipse([lua_x - 18, lua_y - 40, lua_x + 46, lua_y + 24], fill=(14, 22, 52))
    ceu_full = Image.new("RGB", (w, h))
    ceu_full.paste(ceu_noite, (0, 0))
    img = Image.composite(ceu_full, img, ceu)
    # nuvens viram nuvens de noite (azul acinzentado)
    nuvem_cor = Image.new("RGB", (w, h), (52, 66, 108))
    img = Image.composite(nuvem_cor, img, nuv.filter(ImageFilter.GaussianBlur(1)))
    # brilho dos refletores (cabeça das torres) e o facho até o campo
    brilho = Image.new("RGB", (w, h), (0, 0, 0))
    db = ImageDraw.Draw(brilho)
    for tx in TORRES_X:
        cy = 30
        db.ellipse([tx - 70, cy - 55, tx + 70, cy + 55], fill=(255, 244, 196))
    brilho = brilho.filter(ImageFilter.GaussianBlur(28))
    facho = Image.new("RGB", (w, h), (0, 0, 0))
    df = ImageDraw.Draw(facho)
    for tx in TORRES_X:
        cy = 30
        meio = w * 0.5 + (tx - w * 0.5) * 0.15
        df.polygon([(tx - 30, cy), (tx + 30, cy), (meio + 420, yp - 200), (meio - 420, yp - 200)], fill=(42, 42, 34))
    facho = facho.filter(ImageFilter.GaussianBlur(60))
    img = ImageChops.add(img, facho)
    img = ImageChops.screen(img, brilho)
    # as lâmpadas em si, bem brancas
    dl = ImageDraw.Draw(img)
    for tx in TORRES_X:
        cy = 30
        for i in range(3):
            for k in range(2):
                x = tx - 24 + i * 24
                y = cy - 12 + k * 18
                dl.ellipse([x - 7, y - 6, x + 7, y + 6], fill=(255, 252, 230))
    return _devolver_alfa(img, im)


def copa(im, alt):
    random.seed(24 + alt)
    w, h = im.size
    yt, yc, yp = TELHADO, CAMPO, alt - PISTA_DO_FIM
    base = im.convert("RGB")
    ceu = _mascara_ceu(base, yt)
    nuv = _nuvens(base, yt)
    # fim de tarde dourado em tudo
    img = _multiplicar(base, (255, 236, 206))
    # pôr do sol no céu
    ceu_tarde = _grad(w, yt, (74, 52, 140), (255, 160, 84))
    ceu_full = Image.new("RGB", (w, h))
    ceu_full.paste(ceu_tarde, (0, 0))
    img = Image.composite(ceu_full, img, ceu)
    nuvem_cor = Image.new("RGB", (w, h), (255, 196, 168))
    img = Image.composite(nuvem_cor, img, nuv.filter(ImageFilter.GaussianBlur(1)))
    # sol baixo atrás do telhado
    sol = Image.new("RGB", (w, h), (0, 0, 0))
    ImageDraw.Draw(sol).ellipse([int(w * 0.2) - 90, yt - 120, int(w * 0.2) + 90, yt + 60], fill=(255, 214, 120))
    img = ImageChops.screen(img, sol.filter(ImageFilter.GaussianBlur(26)))
    d = ImageDraw.Draw(img)
    # bandeirinhas verde, amarela, azul e branca de um lado a outro, em cima da arquibancada
    cores = [(0, 155, 58), (254, 223, 0), (0, 39, 118), (255, 255, 255)]
    for fio in range(2):
        y0 = yt + 40 + fio * 150
        pts = [(x, y0 + 26 * math.sin(math.pi * x / w)) for x in range(-20, w + 40, 40)]
        d.line(pts, fill=(43, 30, 20), width=4)
        for i, (x, y) in enumerate(pts[:-1]):
            c = cores[(i + fio) % 4]
            d.polygon([(x + 4, y), (x + 36, y + 2), (x + 20, y + 40)], fill=c, outline=(43, 30, 20))
    # papel picado caindo sobre a arquibancada e na beira do campo
    for _ in range(int(w * h / 9000)):
        x = random.randrange(w)
        y = random.choice([random.randrange(yt, yc), random.randrange(yc, yc + 120), random.randrange(yp - 140, yp)])
        c = random.choice(cores + [(255, 120, 60)])
        a = random.random() * math.pi
        s = random.randint(5, 9)
        p = [(x + math.cos(a) * s, y + math.sin(a) * s), (x + math.cos(a + 2) * s * 0.6, y + math.sin(a + 2) * s * 0.6),
             (x - math.cos(a) * s, y - math.sin(a) * s), (x - math.cos(a + 2) * s * 0.6, y - math.sin(a + 2) * s * 0.6)]
        d.polygon(p, fill=c)
    return _devolver_alfa(img, im)


def _devolver_alfa(rgb, original):
    if original.mode == "RGBA":
        rgb = rgb.convert("RGBA")
        rgb.putalpha(original.getchannel("A"))
    return rgb


def placa(texto, fundo, borda, cor_txt, tam):
    """Plaquinha pendurada do estágio, no molde da do Estádio (mesmo tamanho e corrente)."""
    base = Image.open(os.path.join(ARTE, "estadio", "placa_estagio.png")).convert("RGBA")
    w, h = base.size
    px = base.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 10:
                continue
            if g > r + 40 and g > b + 20:              # verde da placa
                k = g / 140.0
                px[x, y] = (min(255, int(fundo[0] * k)), min(255, int(fundo[1] * k)), min(255, int(fundo[2] * k)), a)
            elif r > 200 and g > 170 and b < 120:      # amarelo (letras e filete)
                px[x, y] = borda + (a,)
    # apaga o texto antigo pintando o miolo e escreve o novo
    d = ImageDraw.Draw(base)
    miolo = (26, 70, w - 30, h - 34)
    d.rounded_rectangle(miolo, radius=8, fill=fundo + (255,))
    f = ImageFont.truetype(os.path.join(FONTES, "LuckiestGuy-Regular.ttf"), tam)
    cx, cy = (miolo[0] + miolo[2]) / 2, (miolo[1] + miolo[3]) / 2 + 4
    d.text((cx, cy), texto, font=f, fill=cor_txt, anchor="mm", stroke_width=5, stroke_fill=(30, 20, 14))
    return base


def main():
    sprites_p = os.path.join(ARTE, "sprites.json")
    sprites = json.load(open(sprites_p))
    for pasta, pintar, nome, fundo_placa, borda in [
        ("noite", noite, "NOITE EUROPEIA", (24, 44, 96), (120, 200, 255)),
        ("copa", copa, "FINAL DA COPA", (0, 120, 52), (254, 223, 0)),
    ]:
        dest = os.path.join(ARTE, pasta)
        os.makedirs(dest, exist_ok=True)
        for alt in ALTURAS:
            im = Image.open(os.path.join(ARTE, "estadio", "fundo_%d.png" % alt))
            pintar(im, alt).save(os.path.join(dest, "fundo_%d.png" % alt), optimize=True)
            sprites["%s/fundo_%d" % (pasta, alt)] = dict(sprites["estadio/fundo_%d" % alt])
            print("ok", pasta, alt)
        for coisa in ["kombi", "placar", "plaquinha"]:
            shutil.copy(os.path.join(ARTE, "estadio", coisa + ".png"), os.path.join(dest, coisa + ".png"))
            sprites["%s/%s" % (pasta, coisa)] = dict(sprites["estadio/" + coisa])
        placa(nome, fundo_placa, borda, (255, 216, 63) if pasta == "copa" else (255, 255, 255), 40).save(os.path.join(dest, "placa_estagio.png"))
        sprites["%s/placa_estagio" % pasta] = dict(sprites["estadio/placa_estagio"])
    with open(sprites_p, "w") as f:
        json.dump(sprites, f, ensure_ascii=False, indent=1, sort_keys=True)
        f.write("\n")


if __name__ == "__main__":
    main()
