"""Gera a arte do jogo (PNG) a partir do mesmo desenho SVG dos mockups aprovados.

Nada vem de banco de imagem: cada peça é desenhada por código em tools/mockups/
(lib.py, faces.py, main_v3.py, dir_a.py) e convertida para PNG com o resvg.
O jogo usa as peças separadas (fundo, jogadores em cada pose, kombi, placar...),
e os números que mudam (cachê, por segundo, boleiros em campo) são escritos
pelo Godot por cima, com as mesmas fontes.

Uso (na raiz do repositório):
    cd tools/mockups && npm install   # uma vez, e baixe as fontes (README de lá)
    python3 tools/arte/gerar_arte.py

Saída: art/varzea/*.png e art/varzea/sprites.json (ponto de apoio de cada sprite).
"""
import json
import math
import os
import shutil
import subprocess
import sys
import tempfile

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MOCK = os.path.join(RAIZ, "tools", "mockups")
sys.path.insert(0, MOCK)

from PIL import Image  # noqa: E402

import lib  # noqa: E402
from lib import (INK, PLAYERS, ball, coin, dog, svg_doc, text, varzea_defs, led_defs,  # noqa: E402
                 chalk_defs, chalk, player, varzea_scene)
import main_v3  # noqa: E402
import dir_a  # noqa: E402

SAIDA = os.path.join(RAIZ, "art", "varzea")
TMP = tempfile.mkdtemp(prefix="arte_")
DEFS = varzea_defs() + led_defs() + chalk_defs()
CREAM = main_v3.CREAM
CH = getattr(dir_a, "CH", "#f4f1e6")

# id do jogo (data/players.json) -> chave do desenho (tools/mockups/lib.py)
CHAVES = {
    "leo_pele": "leo", "obina": "obina", "walter": "walter", "deyverson": "deyverson",
    "diego_souza": "diego", "cassio": "cassio", "felipe_melo": "felipe", "fred": "fred",
    "gabigol": "gabigol", "hulk": "hulk",
}
# pose de cada um parado (a mesma da folha de personagens aprovada)
POSE_PARADO = {"leo": "stand", "obina": "stand", "walter": "hips", "deyverson": "stand", "diego": "cross",
               "cassio": "gk", "felipe": "point", "fred": "stand", "gabigol": "hips", "hulk": "flex"}

manifesto = {}


def render(nome, corpo, w, h, ancora=(0, 0), cortar=True, defs=DEFS):
    """Renderiza um SVG w x h, corta as bordas transparentes e guarda o ponto de apoio."""
    svg = os.path.join(TMP, nome.replace("/", "_") + ".svg")
    png = os.path.join(SAIDA, nome + ".png")
    os.makedirs(os.path.dirname(png), exist_ok=True)
    with open(svg, "w") as f:
        f.write(svg_doc(corpo, defs, w, h))
    subprocess.run(["node", os.path.join(MOCK, "render.js"), svg, png], check=True)
    ax, ay = ancora
    if cortar:
        im = Image.open(png)
        bb = im.getchannel("A").getbbox()
        if bb:
            pad = 2
            bb = (max(0, bb[0] - pad), max(0, bb[1] - pad), min(w, bb[2] + pad), min(h, bb[3] + pad))
            im.crop(bb).save(png, optimize=True)
            ax, ay = ax - bb[0], ay - bb[1]
            w, h = bb[2] - bb[0], bb[3] - bb[1]
    manifesto[nome] = {"w": w, "h": h, "ax": round(ax, 1), "ay": round(ay, 1)}
    print(f"  {nome}: {w}x{h}")


# ------------------------------------------------------------------ fundo
def fundos():
    """Céu, casas, muro, varal e campo. Uma versão para cada altura de tela comum."""
    for altura in (1920, 2160, 2340, 2400):
        fb = altura - 280
        corpo = (f'<rect width="1080" height="{altura}" fill="#b65429"/>'
                 + varzea_scene(sw=6, field_top=560, field_bot=fb, field=False)
                 + main_v3.field_v3(560, fb))
        render(f"fundo_{altura}", corpo, 1080, altura, cortar=False)


# ------------------------------------------------------------------ jogadores
def jogadores():
    poses = ["parado", "stand", "run", "run2", "juggle", "celebrate"]
    for gid, chave in CHAVES.items():
        for pose in poses:
            real = POSE_PARADO[chave] if pose == "parado" else pose
            for lado, flip in (("d", False), ("e", True)):
                corpo = player(chave, 300, 440, 1.0, real, flip, sw=6, look=0.5)
                render(f"jogadores/{gid}_{pose}_{lado}", corpo, 600, 520, ancora=(300, 440))
        corpo = player(chave, 300, 440, 1.0, "lifted", False, sw=6, look=-0.6)
        render(f"jogadores/{gid}_lifted_d", corpo, 600, 520, ancora=(300, 440))


# ------------------------------------------------------------------ objetos do campo
def objetos():
    render("bola", ball(40, 40, 20, 4), 80, 80, ancora=(40, 40))
    render("bola_ouro", ball(50, 50, 30, 5, gold=True), 100, 100, ancora=(50, 50))
    for i, t in enumerate((1.0, 0.72, 0.38, 0.12)):
        render(f"moeda_{i}", coin(40, 40, 22, 4, t), 80, 80, ancora=(40, 40))
    render("cachorro", dog(160, 140, 0.62), 320, 180, ancora=(160, 140))
    render("cachorro_passo", dog(160, 140, 0.62).replace('rotate(', 'rotate(').replace(
        'M -34 -28 L -40 0', 'M -34 -28 L -26 0'), 320, 180, ancora=(160, 140))
    # kombi sem a bola de fora (a bola sai no jogo)
    render("kombi", main_v3.kombi.kombi_v4(300, 320, 0.8), 620, 380, ancora=(300, 320))
    # balão BI-BI com 0 a 8 gomos cheios
    for n in range(9):
        corpo = (f'<g transform="translate(120,120) scale(0.74) translate(-120,-120)">'
                 + main_v3.buzina(120, 120, n / 8) + '</g>')
        render(f"bibi_{n}", corpo, 240, 260, ancora=(120, 120))


# ------------------------------------------------------------------ HUD
def hud():
    # placar de madeira sem os números (o jogo pendura as plaquinhas)
    corpo = placar_fixo()
    render("placar", corpo, 1080, 300, cortar=False)
    render("plaquinha", main_v3.plate(20, 40, "", 0, seed=0), 140, 190, ancora=(20 + 48, 40 - 16))
    render("placa_estagio", dir_a.stage_sign(220, 330), 480, 460, ancora=(0, 0))
    render("tabua", tabua_fixa(), 460, 190, ancora=(10, 10))
    cols = ["#ff7a1f", "#ffd23f"]
    for n in range(1, 21):
        i = n - 1
        render(f"coletes/colete_{n}", main_v3.colete(30, 12, cols[0] if i % 3 else cols[1], n, 0), 60, 64,
               ancora=(30, 12))
    # prancheta de baixo, sem o cartão de contador (o jogo põe o número)
    render("prancheta", dir_a.clipboard(40, novo=False, contador=None), 1080, 470, cortar=False)
    render("cartao_amarelo", dir_a.card_badge(50, 60, "", "#ffd23f", 0, 44), 100, 120, ancora=(50, 60))


def placar_fixo():
    """Mesmo placar de main_v3.placar_plaquinhas, sem plaquinhas e sem o valor da fita."""
    return main_v3.placar_plaquinhas(demo=False)


def tabua_fixa(x=10, y=10):
    w, h = 420, 150
    o = [f'<rect x="{x+6}" y="{y+10}" width="{w}" height="{h}" rx="10" fill="#000" opacity="0.4"/>']
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="#b0743a" stroke="{INK}" stroke-width="6"/>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" filter="url(#woodgrain)"/>')
    for (sx, sy) in ((x + 14, y + 14), (x + w - 14, y + 14), (x + 14, y + h - 14), (x + w - 14, y + h - 14)):
        o.append(f'<circle cx="{sx}" cy="{sy}" r="5" fill="#cfd3d8" stroke="{INK}" stroke-width="2"/>')
    o.append(text(x + 290, y + 34, "EM CAMPO", 26, "Anton", CREAM, "middle", INK, 4, ls=2))
    return "".join(o)


# ------------------------------------------------------------------ prancheta de upgrades
ICONES = {
    "olheiro_rapido": lambda: (  # kombi com risquinhos de velocidade
        '<path d="M -40 14 L -40 -14 Q -40 -26 -28 -26 L 22 -26 Q 36 -26 40 -10 L 42 14 Z" {s}/>'
        '<circle cx="-22" cy="18" r="9" {s}/><circle cx="24" cy="18" r="9" {s}/>'
        '<path d="M -30 -18 L -30 -4 L -6 -4 L -6 -18 M 6 -18 L 6 -4 L 30 -4" {t}/>'
        '<path d="M -62 -14 L -50 -14 M -66 0 L -50 0 M -60 14 L -52 14" {t}/>'),
    "campo_maior": lambda: (  # tábua com mais um prego
        '<path d="M -44 -26 L 44 -26 L 44 26 L -44 26 Z" {s}/>'
        '<circle cx="-24" cy="-6" r="4" {t}/><circle cx="0" cy="-6" r="4" {t}/><circle cx="24" cy="-6" r="4" {t}/>'
        '<path d="M 30 10 L 30 34 M 18 22 L 42 22" {s}/>'),
    "cache_mult": lambda: (  # lata da vaquinha transbordando
        '<path d="M -30 -20 L 30 -20 L 26 32 L -26 32 Z" {s}/><path d="M -30 -20 Q 0 -30 30 -20" {t}/>'
        '<circle cx="-10" cy="-36" r="9" {t}/><circle cx="12" cy="-42" r="9" {t}/>'
        '<path d="M -8 0 L 8 0 M -8 14 L 8 14 M 0 -6 L 0 20" {t}/>'),
    "toque": lambda: (  # pé fazendo embaixadinha
        '<circle cx="10" cy="-30" r="14" {s}/><path d="M -36 30 Q -30 6 -12 6 L 14 8 Q 26 12 22 24 L -36 30 Z" {s}/>'
        '<path d="M 10 -6 L 10 -2 M -2 -10 L 0 -6 M 22 -10 L 20 -6" {t}/>'),
    "olheiro_esperto": lambda: (  # binóculo com estrela
        '<circle cx="-18" cy="8" r="16" {s}/><circle cx="18" cy="8" r="16" {s}/><path d="M -6 -4 L 6 -4" {s}/>'
        '<path d="M 0 -46 L 5 -34 L 18 -34 L 8 -26 L 12 -14 L 0 -22 L -12 -14 L -8 -26 L -18 -34 L -5 -34 Z" {t}/>'),
}


def icone_giz(nome):
    s = f'stroke="{CH}" stroke-width="7" fill="none" stroke-linecap="round" stroke-linejoin="round"'
    t = f'stroke="{CH}" stroke-width="5" fill="none" stroke-linecap="round" stroke-linejoin="round"'
    return chalk('<g transform="translate(60,60)">' + ICONES[nome]().format(s=s, t=t) + '</g>')


def prancheta_upgrades():
    w, h = 1000, 1380
    x0, y0 = 0, 60
    o = [f'<rect x="{x0+8}" y="{y0+14}" width="{w-16}" height="{h-60}" rx="40" fill="{INK}" opacity="0.5"/>']
    o.append(f'<rect x="{x0}" y="{y0}" width="{w-16}" height="{h-70}" rx="40" fill="#b0743a" stroke="{INK}" stroke-width="7"/>')
    o.append(f'<rect x="{x0}" y="{y0}" width="{w-16}" height="{h-70}" rx="40" filter="url(#woodgrain)"/>')
    bx, by, bw, bh = x0 + 34, y0 + 70, w - 16 - 68, h - 70 - 104
    o.append(f'<rect x="{bx}" y="{by}" width="{bw}" height="{bh}" rx="16" fill="#1f3b2c" stroke="{INK}" stroke-width="6"/>')
    o.append(f'<rect x="{bx}" y="{by}" width="{bw}" height="{bh}" rx="16" filter="url(#boardnoise)"/>')
    o.append(f'<ellipse cx="300" cy="{by+300}" rx="220" ry="40" fill="#fff" opacity="0.04"/>')
    o.append(f'<ellipse cx="700" cy="{by+900}" rx="260" ry="50" fill="#fff" opacity="0.05"/>')
    # título a giz, sublinhado com seta tática
    giz = [text(bx + 40, by + 96, "Treino do Prof.", 64, "Kalam", CH, "start", weight=700),
           f'<path d="M {bx+40} {by+118} q 220 -16 420 4" stroke="#ffd23f" stroke-width="7" fill="none" stroke-linecap="round"/>',
           f'<path d="M {bx+440} {by+104} L {bx+464} {by+122} L {bx+438} {by+138}" stroke="#ffd23f" stroke-width="7" fill="none" stroke-linecap="round" stroke-linejoin="round"/>']
    # jogadas apagadas no fundo
    giz.append('<g opacity="0.16">' + "".join(
        f'<path d="M {xx-10} {yy-10} L {xx+10} {yy+10} M {xx+10} {yy-10} L {xx-10} {yy+10}" stroke="{CH}" stroke-width="4"/>'
        for xx, yy in ((700, by + 70), (820, by + 120), (760, by + 40))) +
        f'<circle cx="880" cy="{by+70}" r="14" stroke="{CH}" stroke-width="4" fill="none"/></g>')
    # 5 linhas separadas a giz
    for i in range(1, 5):
        yy = by + 170 + i * 205
        giz.append(f'<path d="M {bx+30} {yy} L {bx+bw-30} {yy+3}" stroke="{CH}" stroke-width="4" stroke-dasharray="26 14" opacity="0.35"/>')
    o.append(chalk("".join(giz)))
    # presilha de metal
    cxm = w / 2 - 8
    o.append(f'<path d="M {cxm-150} {y0+30} Q {cxm-150} {y0-26} {cxm-110} {y0-30} L {cxm+110} {y0-30} Q {cxm+150} {y0-26} {cxm+150} {y0+30} L {cxm+120} {y0+70} L {cxm-120} {y0+70} Z" '
             f'fill="#c9ced6" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>')
    o.append(f'<rect x="{cxm-60}" y="{y0-56}" width="120" height="40" rx="18" fill="none" stroke="{INK}" stroke-width="16"/>'
             f'<rect x="{cxm-60}" y="{y0-56}" width="120" height="40" rx="18" fill="none" stroke="#c9ced6" stroke-width="8"/>')
    o.append(text(cxm, y0 + 34, "UPGRADES", 30, "Anton", "#5c5f66", "middle", ls=4))
    return "".join(o)


def cartao(cor, w=230, h=104):
    """Placa de patrocínio de beira de campo, para o botão de comprar."""
    return (f'<g transform="translate(10,8)">'
            f'<rect x="5" y="9" width="{w}" height="{h}" rx="12" fill="{INK}" opacity="0.5"/>'
            f'<rect x="0" y="0" width="{w}" height="{h}" rx="12" fill="{cor}" stroke="{INK}" stroke-width="6"/>'
            f'<path d="M 12 12 L {w-40} 12" stroke="#fff" stroke-width="6" opacity="0.5" stroke-linecap="round"/>'
            f'</g>')


def upgrades():
    render("upgrades/prancheta", prancheta_upgrades(), 1000, 1400, cortar=False)
    for nome in ICONES:
        render(f"upgrades/icone_{nome}", icone_giz(nome), 120, 120, ancora=(60, 60))
    render("upgrades/placa_amarela", cartao("#ffd23f"), 260, 130, cortar=False)
    render("upgrades/placa_cinza", cartao("#8f948f"), 260, 130, cortar=False)
    render("upgrades/placa_verde", cartao("#3fbf5f"), 260, 130, cortar=False)
    render("cartao_vermelho",
           '<g transform="translate(60,70) rotate(10)"><rect x="-38" y="-50" width="80" height="108" rx="10" fill="#000" opacity="0.4" transform="translate(5,8)"/>'
           f'<rect x="-38" y="-50" width="80" height="108" rx="10" fill="#e4002b" stroke="{INK}" stroke-width="6"/>'
           '<path d="M -16 -16 L 20 22 M 20 -16 L -16 22" stroke="#fff" stroke-width="10" stroke-linecap="round"/></g>',
           120, 150, ancora=(60, 70))
    # fita crepe dos avisos (o texto é do jogo)
    render("fita", '<path d="M 6 10 L 594 4 L 590 92 L 10 98 L 16 54 Z" fill="#efd9a0" stroke="#1d0f07" stroke-width="4" stroke-linejoin="round"/>'
           '<path d="M 6 10 l 10 6 l -6 8 l 8 6 M 594 4 l -8 8 l 6 8 l -8 6" stroke="#1d0f07" stroke-width="3" fill="none"/>',
           600, 104, cortar=False)


if __name__ == "__main__":
    if os.path.isdir(SAIDA):
        shutil.rmtree(SAIDA)
    os.makedirs(SAIDA)
    print("Fundo"); fundos()
    print("Jogadores"); jogadores()
    print("Objetos"); objetos()
    print("HUD"); hud()
    print("Upgrades"); upgrades()
    with open(os.path.join(SAIDA, "sprites.json"), "w") as f:
        json.dump(manifesto, f, ensure_ascii=False, indent=1, sort_keys=True)
    shutil.rmtree(TMP)
    print(f"{len(manifesto)} peças em {SAIDA}")
