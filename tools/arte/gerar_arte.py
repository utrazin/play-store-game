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
import estadio  # noqa: E402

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
    # estágio 2
    "taffarel": "taffarel", "adriano": "adriano", "thiago_silva": "thiago_silva", "roberto_carlos": "roberto_carlos",
    "cafu": "cafu", "rivaldo": "rivaldo", "romario": "romario", "kaka": "kaka", "ronaldinho": "ronaldinho",
    "zico": "zico",
    # estágios 3 e 4 (ainda sem PNG: precisam rodar este script com o renderizador)
    "yashin": "yashin", "maldini": "maldini", "zidane": "zidane", "beckenbauer": "beckenbauer",
    "cruyff": "cruyff", "ronaldo": "ronaldo", "maradona": "maradona", "cristiano_ronaldo": "cristiano_ronaldo",
    "messi": "messi", "pele": "pele",
}
# pose de cada um parado (a mesma da folha de personagens aprovada)
POSE_PARADO = {"leo": "stand", "obina": "stand", "walter": "hips", "deyverson": "stand", "diego": "cross",
               "cassio": "gk", "felipe": "point", "fred": "stand", "gabigol": "hips", "hulk": "flex",
               "taffarel": "gk", "adriano": "flex", "thiago_silva": "cross", "roberto_carlos": "hips",
               "cafu": "point", "rivaldo": "stand", "romario": "hips", "kaka": "stand", "ronaldinho": "stand",
               "zico": "stand", "yashin": "gk", "maldini": "cross", "zidane": "stand", "beckenbauer": "cross",
               "cruyff": "point", "ronaldo": "point", "maradona": "hips", "cristiano_ronaldo": "flex",
               "messi": "point", "pele": "flex"}

manifesto = {}
cortes = {}  # nome -> caixa de corte usada (para a máscara do uniforme cair no mesmo lugar)


def _rasterizar(svg, png):
    """SVG para PNG: resvg (node tools/mockups/render.js) quando está instalado; sem ele,
    o rasterizador em Python de tools/arte/svg_pil.py (Pillow + numpy, quase igual)."""
    if not os.environ.get("ARTE_SEM_RESVG") and shutil.which("node") and \
            os.path.isdir(os.path.join(MOCK, "node_modules", "@resvg")):
        subprocess.run(["node", os.path.join(MOCK, "render.js"), svg, png], check=True)
        return
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import svg_pil
    svg_pil.main(svg, png)


def render(nome, corpo, w, h, ancora=(0, 0), cortar=True, defs=DEFS):
    """Renderiza um SVG w x h, corta as bordas transparentes e guarda o ponto de apoio."""
    svg = os.path.join(TMP, nome.replace("/", "_") + ".svg")
    png = os.path.join(SAIDA, nome + ".png")
    os.makedirs(os.path.dirname(png), exist_ok=True)
    with open(svg, "w") as f:
        f.write(svg_doc(corpo, defs, w, h))
    _rasterizar(svg, png)
    ax, ay = ancora
    if cortar:
        im = Image.open(png)
        bb = im.getchannel("A").getbbox()
        if bb:
            pad = 2
            bb = (max(0, bb[0] - pad), max(0, bb[1] - pad), min(w, bb[2] + pad), min(h, bb[3] + pad))
            im.crop(bb).save(png, optimize=True)
            cortes[nome] = bb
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
                 + varzea_scene(sw=6, field_top=560, field_bot=fb, field=False, varal=False)
                 + main_v3.field_v3(560, fb))
        render(f"fundo_{altura}", corpo, 1080, altura, cortar=False)


# ------------------------------------------------------------------ jogadores
# O uniforme é o do time do jogador, escolhido no jogo. Por isso cada boleiro sai com o
# uniforme BRANCO (com as sombras) e o número = nível, e cada padrão de camisa ganha uma
# máscara: vermelho = cor 1, verde = cor 2, azul = número. O shader do Godot pinta por cima.
PADROES = {"lisa": "solid", "listras": "stripes", "aros": "hoops", "faixa": "sash", "metade": "halves",
           "finas": "pinstripes", "centro": "center", "quartos": "quarters", "ombros": "yoke", "v": "chevron"}
VERM, VERDE, AZUL = "#ff0000", "#00ff00", "#0000ff"


def _tiers():
    with open(os.path.join(RAIZ, "data", "players.json")) as f:
        return {j["id"]: j["tier"] for j in json.load(f)["jogadores"]}


def _kit_branco(chave, tier):
    p = dict(PLAYERS[chave])
    p.update(shirt="#ffffff", pattern=("solid", []), shorts="#ffffff", socks="#ffffff", trim="#ffffff",
             shorts_stripe="#ffffff", sock_band="#ffffff", num_color="#ffffff", num=str(tier))
    return p


def _kit_mascara(chave, tier, padrao):
    p = dict(PLAYERS[chave])
    cols = [] if padrao == "solid" else [VERM, VERDE]
    p.update(shirt=VERM, pattern=(padrao, cols), shorts=VERDE, socks=VERM, trim=VERDE,
             shorts_stripe=VERM, sock_band=VERDE, num_color=AZUL, num=str(tier), boots=INK)
    return p


def _classificar(im):
    """Fica só o que é uniforme: cor bem saturada (vermelho, verde, azul e misturas na borda).
    Pele, cabelo, tinta e branco saem. Cada canal vira o peso da cor correspondente."""
    im = im.convert("RGBA")
    px = im.load()
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    po = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 128:
                continue
            mn, mx = min(r, g, b), max(r, g, b)
            if mn >= 50 or mx - mn <= 100:
                continue
            dr, dg, db = r - mn, g - mn, b - mn
            t = dr + dg + db
            po[x, y] = (round(255 * dr / t), round(255 * dg / t), round(255 * db / t), 255)
    return out


def _mascaras(nome, corpo_por_padrao, w, h):
    bb = cortes.get(nome, (0, 0, w, h))
    for pid, corpo in corpo_por_padrao.items():
        svg = os.path.join(TMP, "m_" + nome.replace("/", "_") + pid + ".svg")
        tmp_png = svg[:-4] + ".png"
        with open(svg, "w") as f:
            f.write(svg_doc(corpo, DEFS, w, h))
        _rasterizar(svg, tmp_png)
        dest = os.path.join(SAIDA, "racha_kit", pid, nome.split("/", 1)[1] + ".png")
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        _classificar(Image.open(tmp_png).crop(bb)).save(dest, optimize=True)


def jogadores():
    """No campo, cada boleiro com a camisa de sempre (a do clube dele)."""
    poses = ["parado", "stand", "run", "run2", "juggle", "celebrate"]
    tiers = _tiers()
    for gid, chave in CHAVES.items():
        # número da camisa = nível do boleiro (Léo Pelé 1, Obina 2...), o Enzo pediu assim
        kit = dict(PLAYERS[chave])
        kit["num"] = str(tiers[gid])
        trabalhos = []
        for pose in poses:
            real = POSE_PARADO[chave] if pose == "parado" else pose
            for lado, flip in (("d", False), ("e", True)):
                trabalhos.append((f"jogadores/{gid}_{pose}_{lado}", dict(pose=real, flip=flip, look=0.5)))
        trabalhos.append((f"jogadores/{gid}_lifted_d", dict(pose="lifted", flip=False, look=-0.6)))
        for nome, kw in trabalhos:
            corpo = player(kit, 300, 440, 1.0, kw["pose"], kw["flip"], sw=6, look=kw["look"])
            render(nome, corpo, 600, 520, ancora=(300, 440))


# poses do racha: (nome, pose do desenho)
POSES_RACHA = [("parado", None), ("run", "run"), ("run2", "run2"), ("chute", "kick"), ("passe", "pass"),
               ("cabeceio", "header"), ("comemora", "celebrate"), ("goleiro", "gk_ready"), ("mergulho", "dive")]
ESCALA_RACHA = 0.7


def racha():
    """No racha, todos com a camisa do time (branca aqui, o jogo pinta) e o número igual ao nível.
    Cada pose ganha uma máscara por padrão de camisa (racha_kit/<padrão>/...)."""
    tiers = _tiers()
    s = ESCALA_RACHA
    W, H, AX, AY = 460, 420, 230, 340
    for gid, chave in CHAVES.items():
        tier = tiers[gid]
        base = _kit_branco(chave, tier)
        mascs = {pid: _kit_mascara(chave, tier, k) for pid, k in PADROES.items()}
        for pose_nome, pose in POSES_RACHA:
            real = pose or POSE_PARADO[chave]
            if real in ("gk",) and pose is None:
                real = "stand"
            for lado, flip in (("d", False), ("e", True)):
                nome = f"racha/{gid}_{pose_nome}_{lado}"
                look = -0.4 if pose == "header" else 0.5
                corpo = player(base, AX, AY, s, real, flip, sw=6, look=look)
                render(nome, corpo, W, H, ancora=(AX, AY))
                _mascaras(nome, {pid: player(mp, AX, AY, s, real, flip, sw=6, look=look)
                                 for pid, mp in mascs.items()}, W, H)


# ------------------------------------------------------------------ objetos do campo
def cachorros():
    """Um vira-lata (ou raça brasileira) por pelagem, parado e no meio do passo."""
    for nome in lib.PELAGENS:
        render(f"cachorros/{nome}", dog(160, 140, 0.62, pelo=nome), 320, 180, ancora=(160, 140))
        render(f"cachorros/{nome}_passo", dog(160, 140, 0.62, pelo=nome, passo=True), 320, 180, ancora=(160, 140))


def objetos():
    render("bola", ball(40, 40, 20, 4), 80, 80, ancora=(40, 40))
    render("bola_ouro", ball(50, 50, 30, 5, gold=True), 100, 100, ancora=(50, 50))
    for i, t in enumerate((1.0, 0.72, 0.38, 0.12)):
        render(f"moeda_{i}", coin(40, 40, 22, 4, t), 80, 80, ancora=(40, 40))
    cachorros()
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
    colete_vazio()
    # prancheta de baixo, sem o cartão de contador (o jogo põe o número)
    render("prancheta", dir_a.clipboard(40, novo=False, contador=None, botoes=dir_a.BOTOES_5), 1080, 470, cortar=False)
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
    # sem texto: o jogo escreve "EM CAMPO" e o "7/12" no quadrinho escuro (etapa 5)
    return "".join(o)


def colete_vazio():
    """Vaga livre na tábua: contorno tracejado de giz do colete, com o miolo escurinho."""
    from PIL import ImageChops, ImageFilter
    im = Image.open(os.path.join(SAIDA, "coletes", "colete_1.png")).convert("RGBA")
    a = im.split()[3].point(lambda v: 255 if v > 60 else 0)
    pad = 4
    alfa = Image.new("L", (im.width + pad * 2, im.height + pad * 2), 0)
    alfa.paste(a, (pad, pad))
    miolo = alfa.filter(ImageFilter.MinFilter(7))
    borda = ImageChops.subtract(alfa, miolo)
    bp = borda.load()
    for y in range(borda.height):
        for x in range(borda.width):
            if ((x + y) // 5) % 2 == 1:
                bp[x, y] = 0
    out = Image.new("RGBA", alfa.size, (0x1d, 0x0f, 0x07, 0))
    out.putalpha(miolo.point(lambda v: int(v * 0.18)))
    giz = Image.new("RGBA", alfa.size, (0xff, 0xf3, 0xdc, 0))
    giz.putalpha(borda.point(lambda v: int(v * 0.75)))
    out.alpha_composite(giz)
    out = out.filter(ImageFilter.SMOOTH)
    out.save(os.path.join(SAIDA, "coletes", "colete_vazio.png"))
    manifesto["coletes/colete_vazio"] = {"ax": 24, "ay": 12, "w": out.width, "h": out.height}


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
    "vaquinha": lambda: (  # lata da vaquinha transbordando
        '<path d="M -30 -20 L 30 -20 L 26 32 L -26 32 Z" {s}/><path d="M -30 -20 Q 0 -30 30 -20" {t}/>'
        '<circle cx="-10" cy="-36" r="9" {t}/><circle cx="12" cy="-42" r="9" {t}/>'
        '<path d="M -8 0 L 8 0 M -8 14 L 8 14 M 0 -6 L 0 20" {t}/>'),
    "toque": lambda: (  # pé fazendo embaixadinha
        '<circle cx="10" cy="-30" r="14" {s}/><path d="M -36 30 Q -30 6 -12 6 L 14 8 Q 26 12 22 24 L -36 30 Z" {s}/>'
        '<path d="M 10 -6 L 10 -2 M -2 -10 L 0 -6 M 22 -10 L 20 -6" {t}/>'),
    "olheiro_esperto": lambda: (  # binóculo com estrela
        '<circle cx="-18" cy="8" r="16" {s}/><circle cx="18" cy="8" r="16" {s}/><path d="M -6 -4 L 6 -4" {s}/>'
        '<path d="M 0 -46 L 5 -34 L 18 -34 L 8 -26 L 12 -14 L 0 -22 L -12 -14 L -8 -26 L -18 -34 L -5 -34 Z" {t}/>'),
    "olho_clinico": lambda: (  # olho com brilho
        '<path d="M -44 0 Q 0 -40 44 0 Q 0 40 -44 0 Z" {s}/><circle cx="0" cy="0" r="14" {s}/>'
        '<circle cx="0" cy="0" r="4" {t}/><path d="M 30 -38 L 34 -28 M 42 -32 L 34 -28 M 26 -26 L 34 -28" {t}/>'),
    "peneira": lambda: (  # peneira de cozinha com uma bola caindo
        '<ellipse cx="-6" cy="6" rx="36" ry="24" {s}/><path d="M 30 0 L 54 -10" {s}/>'
        '<path d="M -30 0 L 18 0 M -24 14 L 14 14 M -16 -12 L 4 -12 M -14 -14 L -14 26 M 0 -16 L 0 30 M 14 -12 L 14 26" {t}/>'
        '<circle cx="-4" cy="-42" r="11" {t}/>'),
    "massagista": lambda: (  # spray gelado do massagista
        '<rect x="-14" y="-14" width="30" height="50" rx="6" {s}/><path d="M -8 -14 L -8 -26 L 10 -26 L 10 -14" {s}/>'
        '<path d="M 10 -22 L 22 -22" {t}/><path d="M 30 -30 L 34 -30 M 32 -18 L 38 -18 M 30 -6 L 34 -6 M 42 -26 L 46 -26 M 42 -12 L 46 -12" {t}/>'
        '<path d="M -6 2 L 8 2 M -6 14 L 8 14" {t}/>'),
    "isotonico": lambda: (  # garrafinha de isotônico
        '<path d="M -18 -18 L 18 -18 L 22 36 Q 0 44 -22 36 Z" {s}/><path d="M -10 -18 L -10 -30 L 10 -30 L 10 -18" {s}/>'
        '<path d="M -4 -30 L -4 -42 L 4 -42 L 4 -30" {t}/><path d="M -18 6 Q 0 0 18 6" {t}/><path d="M -4 14 L 4 22 L -2 22 L 4 30" {t}/>'),
    "gandula": lambda: (  # moeda voando pra mão
        '<circle cx="-16" cy="10" r="20" {s}/><path d="M -22 4 L -10 4 M -16 -2 L -16 22 M -22 16 L -10 16" {t}/>'
        '<path d="M 6 -10 Q 26 -40 46 -16" {t}/><path d="M 38 -18 L 46 -16 L 44 -26" {t}/>'
        '<path d="M 28 20 Q 34 8 44 10 L 50 30 Q 40 40 28 34 Z" {s}/>'),
    "ima": lambda: (  # ímã em U juntando duas camisas
        '<path d="M -26 -30 L -26 4 Q -26 30 0 30 Q 26 30 26 4 L 26 -30" {s}/>'
        '<path d="M -36 -30 L -16 -30 M 16 -30 L 36 -30" {s}/><path d="M -44 -6 L -36 -6 M 36 -6 L 44 -6 M -46 10 L -38 10 M 38 10 L 46 10" {t}/>'),
    "treino_chute": lambda: (  # bola batendo no muro de tijolo
        '<path d="M 14 -44 L 14 44 M 14 -22 L 50 -22 M 14 0 L 50 0 M 14 22 L 50 22 M 32 -44 L 32 -22 M 32 0 L 32 22 M 42 -22 L 42 0 M 42 22 L 42 44" {t}/>'
        '<circle cx="-10" cy="0" r="16" {s}/><path d="M -36 -10 L -50 -14 M -38 6 L -54 8 M -32 20 L -44 28" {t}/>'),
    "treino_passe": lambda: (  # dois cones e a bola indo de um pé ao outro
        '<path d="M -44 34 L -34 6 L -24 34 Z" {s}/><path d="M 24 34 L 34 6 L 44 34 Z" {s}/>'
        '<path d="M -30 -10 Q 0 -44 30 -10" {t}/><path d="M 20 -14 L 30 -10 L 30 -22" {t}/><circle cx="-2" cy="-34" r="9" {s}/>'),
    "treino_goleiro": lambda: (  # luva de goleiro espalmando
        '<path d="M -26 40 L -26 0 Q -30 -12 -34 -22 Q -36 -30 -28 -30 Q -22 -28 -18 -16 L -18 -38 Q -18 -46 -10 -46 Q -2 -46 -2 -38 L -2 -42 Q -2 -50 6 -50 Q 14 -50 14 -42 L 14 -36 Q 14 -44 22 -44 Q 30 -44 30 -36 L 30 6 Q 30 24 22 40 Z" {s}/>'
        '<path d="M -26 24 L 26 24" {t}/><path d="M 40 -30 L 50 -36 M 42 -14 L 54 -14 M 40 2 L 50 8" {t}/>'),
    "peneira_calma": lambda: (  # cronômetro com o ponteiro devagar
        '<circle cx="0" cy="6" r="34" {s}/><path d="M -8 -34 L 8 -34 M 0 -34 L 0 -28" {s}/>'
        '<path d="M 0 6 L 0 -16" {s}/><path d="M 0 6 L 14 16" {t}/><path d="M -20 -20 A 30 30 0 0 1 20 -20" {t}/>'
        '<path d="M 40 -40 L 52 -40 L 40 -28 L 52 -28" {t}/>'),
    "poste": lambda: (  # poste aceso
        '<path d="M -6 44 L -6 -24 Q -6 -38 8 -38 L 26 -38" {s}/><path d="M 14 -38 L 38 -38 L 32 -26 L 20 -26 Z" {s}/>'
        '<path d="M 26 -18 L 26 -8 M 14 -16 L 8 -6 M 38 -16 L 44 -6" {t}/><path d="M -20 44 L 8 44" {s}/>'),
    # plano novo (etapa 5)
    "meio_fio": lambda: (  # meio-fio com três moleques sentados esperando
        '<path d="M -50 18 L 50 18 L 50 36 L -50 36 Z" {s}/>'
        '<circle cx="-30" cy="-22" r="8" {t}/><circle cx="0" cy="-26" r="8" {t}/><circle cx="30" cy="-22" r="8" {t}/>'
        '<path d="M -30 -12 L -30 14 M 0 -16 L 0 14 M 30 -12 L 30 14" {t}/>'),
    "fama": lambda: (  # megafone do bairro com estrela
        '<path d="M -40 -8 L -14 -8 L 22 -30 L 22 30 L -14 8 L -40 8 Z" {s}/><path d="M -30 8 L -24 32" {s}/>'
        '<path d="M 38 -46 L 42 -36 L 52 -36 L 44 -30 L 47 -20 L 38 -26 L 29 -20 L 32 -30 L 24 -36 L 34 -36 Z" {t}/>'
        '<path d="M 32 -4 L 46 -4 M 30 14 L 42 22" {t}/>'),
    "porteiro": lambda: (  # portão aberto com a seta pra dentro
        '<path d="M -34 40 L -34 -40 L 10 -40 L 10 40" {s}/><path d="M -34 40 L 10 40" {t}/>'
        '<circle cx="0" cy="2" r="4" {t}/><path d="M 20 0 L 50 0 M 38 -12 L 50 0 L 38 12" {s}/>'),
    "capitao": lambda: (  # braçadeira de capitão
        '<path d="M -44 -18 Q 0 -30 44 -18 L 44 18 Q 0 6 -44 18 Z" {s}/>'
        '<path d="M 12 -14 Q -12 -18 -12 0 Q -12 14 12 10" {s}/>'),
    "caseiro": lambda: (  # casinha do caseiro com a lua
        '<path d="M -40 40 L -40 2 L -6 -28 L 28 2 L 28 40 Z" {s}/><path d="M -18 40 L -18 16 L 6 16 L 6 40" {t}/>'
        '<path d="M 46 -46 Q 28 -42 30 -26 Q 34 -12 50 -18 Q 38 -24 46 -46 Z" {t}/>'),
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


# ------------------------------------------------------------------ rodada 5: árvore, caixote, poderes, racha
# Geometria da árvore no quadro (a mesma de scripts/jogo/painel_upgrades.gd).
ARV_COLUNAS = (150, 378, 606, 834)
ARV_LINHAS = (388, 566, 744, 922)
ARV_RAIO = 50
ARV_TOPO_RAMO = 300
ARV_DETALHE = (60, 1066, 880, 330)      # x, y, largura, altura do quadro de detalhe
CORES_RAMO = ("#9fd8ff", "#ffd23f", "#ffa3b5", "#9ff0c0")


def prancheta_arvore():
    """Prancheta com o quadro-negro da árvore de melhorias: quatro ramos a giz."""
    w, h = 1000, 1480
    x0, y0 = 0, 60
    o = [f'<rect x="{x0+8}" y="{y0+14}" width="{w-16}" height="{h-60}" rx="40" fill="{INK}" opacity="0.5"/>']
    o.append(f'<rect x="{x0}" y="{y0}" width="{w-16}" height="{h-70}" rx="40" fill="#b0743a" stroke="{INK}" stroke-width="7"/>')
    o.append(f'<rect x="{x0}" y="{y0}" width="{w-16}" height="{h-70}" rx="40" filter="url(#woodgrain)"/>')
    bx, by, bw, bh = x0 + 34, y0 + 70, w - 16 - 68, h - 70 - 104
    o.append(f'<rect x="{bx}" y="{by}" width="{bw}" height="{bh}" rx="16" fill="#1f3b2c" stroke="{INK}" stroke-width="6"/>')
    o.append(f'<rect x="{bx}" y="{by}" width="{bw}" height="{bh}" rx="16" filter="url(#boardnoise)"/>')
    # manchas de apagador
    for (ex, ey, erx, ery, op) in ((300, by + 420, 230, 46, 0.05), (720, by + 760, 260, 50, 0.05), (480, by + 1000, 300, 40, 0.04)):
        o.append(f'<ellipse cx="{ex}" cy="{ey}" rx="{erx}" ry="{ery}" fill="#fff" opacity="{op}"/>')
    giz = [text(bx + 40, by + 96, "Treino do Prof.", 64, "Kalam", CH, "start", weight=700),
           f'<path d="M {bx+40} {by+118} q 220 -16 420 4" stroke="#ffd23f" stroke-width="7" fill="none" stroke-linecap="round"/>',
           f'<path d="M {bx+440} {by+104} L {bx+464} {by+122} L {bx+438} {by+138}" stroke="#ffd23f" stroke-width="7" fill="none" stroke-linecap="round" stroke-linejoin="round"/>']
    nomes = ("Várzea", "Cachê", "Mundos", "Treinos")
    for i, (cx, nome, cor) in enumerate(zip(ARV_COLUNAS, nomes, CORES_RAMO)):
        giz.append(text(cx, ARV_TOPO_RAMO, nome, 40, "Kalam", cor, "middle", weight=700,
                        extra=f'transform="rotate({(-2, 1.5, -1, 2)[i]} {cx} {ARV_TOPO_RAMO})"'))
        giz.append(f'<path d="M {cx-70} {ARV_TOPO_RAMO+14} q 70 {(-8, 6, -6, 7)[i]} 140 0" stroke="{cor}" stroke-width="4" fill="none" stroke-linecap="round" opacity="0.8"/>')
        # ligações entre as bolinhas do ramo: arco pela esquerda, para não passar no nome
        for a, b in zip(ARV_LINHAS, ARV_LINHAS[1:]):
            giz.append(f'<path d="M {cx-38} {a+36} Q {cx-150} {(a+b)/2} {cx-38} {b-36}" stroke="{CH}" stroke-width="5" fill="none" stroke-linecap="round" stroke-dasharray="18 10" opacity="0.55"/>')
            giz.append(f'<path d="M {cx-52} {b-48} L {cx-38} {b-36} L {cx-56} {b-30}" stroke="{CH}" stroke-width="5" fill="none" stroke-linecap="round" stroke-linejoin="round" opacity="0.55"/>')
        # ligação do título do ramo até a primeira bolinha
        giz.append(f'<path d="M {cx} {ARV_TOPO_RAMO+24} L {cx} {ARV_LINHAS[0]-ARV_RAIO-8}" stroke="{cor}" stroke-width="4" stroke-dasharray="8 8" opacity="0.6"/>')
    # separadores dos ramos, tortinhos
    for xs in (264, 492, 720):
        giz.append(f'<path d="M {xs} {ARV_TOPO_RAMO-30} q 6 360 -4 700" stroke="{CH}" stroke-width="3" fill="none" stroke-dasharray="4 16" opacity="0.25"/>')
    # quadro do detalhe, desenhado a giz
    dx, dy, dw, dh = ARV_DETALHE
    giz.append(f'<path d="M {dx+10} {dy} L {dx+dw-6} {dy+3} Q {dx+dw} {dy+4} {dx+dw} {dy+12} L {dx+dw-3} {dy+dh-8} '
               f'Q {dx+dw-4} {dy+dh} {dx+dw-14} {dy+dh} L {dx+8} {dy+dh-2} Q {dx} {dy+dh-4} {dx+1} {dy+dh-14} L {dx+3} {dy+10} Q {dx+3} {dy} {dx+10} {dy} Z" '
               f'stroke="{CH}" stroke-width="5" fill="none" opacity="0.7"/>')
    o.append(chalk("".join(giz)))
    # base escura de cada bolinha (o jogo pinta o anel do estado por cima)
    for cx in ARV_COLUNAS:
        for cy in ARV_LINHAS:
            o.append(f'<circle cx="{cx}" cy="{cy}" r="{ARV_RAIO}" fill="#173024"/>')
            o.append(chalk(f'<circle cx="{cx}" cy="{cy}" r="{ARV_RAIO}" stroke="{CH}" stroke-width="5" fill="none" opacity="0.5"/>'))
    cxm = w / 2 - 8
    o.append(f'<path d="M {cxm-150} {y0+30} Q {cxm-150} {y0-26} {cxm-110} {y0-30} L {cxm+110} {y0-30} Q {cxm+150} {y0-26} {cxm+150} {y0+30} L {cxm+120} {y0+70} L {cxm-120} {y0+70} Z" '
             f'fill="#c9ced6" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>')
    o.append(f'<rect x="{cxm-60}" y="{y0-56}" width="120" height="40" rx="18" fill="none" stroke="{INK}" stroke-width="16"/>'
             f'<rect x="{cxm-60}" y="{y0-56}" width="120" height="40" rx="18" fill="none" stroke="#c9ced6" stroke-width="8"/>')
    o.append(text(cxm, y0 + 34, "MELHORIAS", 30, "Anton", "#5c5f66", "middle", ls=4))
    return "".join(o)


def cadeado_giz():
    s = f'stroke="{CH}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"'
    return chalk(f'<g transform="translate(40,44)"><rect x="-20" y="-6" width="40" height="32" rx="6" fill="#173024" {s}/>'
                 f'<path d="M -12 -6 L -12 -16 Q -12 -30 0 -30 Q 12 -30 12 -16 L 12 -6" fill="none" {s}/>'
                 f'<circle cx="0" cy="8" r="4" fill="{CH}"/></g>')


def caixote(tipo):
    """Caixote de feira que a Kombi solta. Ponto de apoio: o meio do fundo."""
    madeira = {"comum": "#c98f55", "sorte": "#c98f55", "dupla": "#ffcf3a", "peneira": "#f4f1e6"}[tipo]
    escura = {"comum": "#9b6530", "sorte": "#9b6530", "dupla": "#d99a12", "peneira": "#2f6fd1"}[tipo]
    o = [f'<g transform="translate(90,150)">']
    o.append('<ellipse cx="0" cy="0" rx="74" ry="14" fill="#2a1005" opacity="0.35"/>')
    w, hh = 136, 104
    x, y = -w / 2, -hh - 4
    # tampa de cima em perspectiva
    o.append(f'<path d="M {x} {y} L {x+18} {y-22} L {x+w+18} {y-22} L {x+w} {y} Z" fill="{escura}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    o.append(f'<path d="M {x+w} {y} L {x+w+18} {y-22} L {x+w+18} {y+hh-22} L {x+w} {y+hh} Z" fill="{escura}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    for i in range(3):
        yy = y + i * (hh / 3)
        o.append(f'<rect x="{x}" y="{yy}" width="{w}" height="{hh/3}" fill="{madeira}" stroke="{INK}" stroke-width="5"/>')
        o.append(f'<path d="M {x+10} {yy+10} L {x+w-30} {yy+10}" stroke="#fff" stroke-width="3" opacity="0.35"/>')
    if tipo == "peneira":
        # pintado de azul e branco, estrela e a palavra no estêncil
        o.append(f'<rect x="{x}" y="{y+hh/3}" width="{w}" height="{hh/3}" fill="#2f6fd1" stroke="{INK}" stroke-width="5"/>')
        o.append(text(0, y + hh / 3 + 27, "PENEIRA", 26, "Anton", "#fff", "middle", ls=2))
        o.append(f'<path d="M 0 {y-60} l 9 18 l 20 3 l -14 14 l 3 20 l -18 -9 l -18 9 l 3 -20 l -14 -14 l 20 -3 z" fill="#ffd23f" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    else:
        o.append(f'<path d="M {x+6} {y+6} L {x+w-6} {y+hh-6} M {x+w-6} {y+6} L {x+6} {y+hh-6}" stroke="{escura}" stroke-width="9" stroke-linecap="round" opacity="0.9"/>')
        o.append(f'<path d="M {x+6} {y+6} L {x+w-6} {y+hh-6} M {x+w-6} {y+6} L {x+6} {y+hh-6}" stroke="{INK}" stroke-width="2" opacity="0.5"/>')
    if tipo == "sorte":
        o.append(f'<path d="M {x+w*0.62} {y-22} L {x+w*0.62} {y+hh}" stroke="#2f9e4a" stroke-width="14"/>'
                 f'<path d="M {x+w*0.62} {y-22} L {x+w*0.62} {y+hh}" stroke="{INK}" stroke-width="2" opacity="0.4"/>'
                 f'<path d="M {x+w*0.62-24} {y-38} q 24 -10 24 12 q 0 -22 24 -12 q -6 22 -24 12 q -18 10 -24 -12 z" fill="#3fbf5f" stroke="{INK}" stroke-width="4"/>')
    if tipo == "dupla":
        for (sx, sy, r) in ((x + 30, y + 18, 12), (x + w - 34, y + hh - 22, 14), (x + w / 2, y + hh / 2, 18)):
            o.append(f'<path d="M {sx} {sy-r} L {sx+r*0.3} {sy-r*0.3} L {sx+r} {sy} L {sx+r*0.3} {sy+r*0.3} L {sx} {sy+r} L {sx-r*0.3} {sy+r*0.3} L {sx-r} {sy} L {sx-r*0.3} {sy-r*0.3} Z" fill="#fff8d0" stroke="{INK}" stroke-width="3"/>')
    o.append('</g>')
    return "".join(o)


def lasca():
    return (f'<g transform="translate(36,14)"><rect x="-30" y="-8" width="60" height="16" rx="3" fill="#c98f55" stroke="{INK}" stroke-width="4"/>'
            f'<path d="M -20 -2 L 16 -2" stroke="#fff" stroke-width="2" opacity="0.4"/></g>')


SIMBOLOS_PODER = {
    "dobro": lambda: text(0, 13, "x2", 36, "Anton", "#fff", "middle", INK, 5),
    "turbo": lambda: f'<path d="M 6 -24 L -14 4 L 0 4 L -6 24 L 14 -6 L 0 -6 Z" fill="#fff" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>',
    "ima": lambda: (f'<path d="M -14 -18 L -14 2 Q -14 16 0 16 Q 14 16 14 2 L 14 -18" stroke="{INK}" stroke-width="13" fill="none"/>'
                    f'<path d="M -14 -18 L -14 2 Q -14 16 0 16 Q 14 16 14 2 L 14 -18" stroke="#fff" stroke-width="7" fill="none"/>'
                    f'<path d="M -20 -18 L -8 -18 M 8 -18 L 20 -18" stroke="{INK}" stroke-width="4"/>'),
    "junta": lambda: (f'<path d="M -22 -10 L -6 0 L -22 10 M 22 -10 L 6 0 L 22 10" stroke="{INK}" stroke-width="12" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
                      f'<path d="M -22 -10 L -6 0 L -22 10 M 22 -10 L 6 0 L 22 10" stroke="#fff" stroke-width="6" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'),
}


def bolinha(tipo, cor):
    return (f'<g transform="translate(48,48)"><circle r="40" fill="{cor}" opacity="0.25"/>'
            f'<circle r="32" fill="{cor}" stroke="{INK}" stroke-width="5"/>'
            f'<path d="M -20 -12 A 22 22 0 0 1 -4 -24" stroke="#fff" stroke-width="6" fill="none" stroke-linecap="round" opacity="0.7"/>'
            + SIMBOLOS_PODER[tipo]() + '</g>')


def placa_peneira():
    """Tábua pendurada nos postes do antigo varal; o jogo pinta a barra."""
    o = ['<g transform="translate(16,10)">']
    o.append(f'<path d="M 8 0 L 22 40 M 214 0 L 200 40" stroke="{INK}" stroke-width="3"/>')
    o.append(f'<rect x="4" y="44" width="222" height="90" rx="10" fill="#000" opacity="0.35"/>')
    o.append(f'<rect x="0" y="38" width="222" height="90" rx="10" fill="#b0743a" stroke="{INK}" stroke-width="5"/>')
    o.append(f'<rect x="0" y="38" width="222" height="90" rx="10" filter="url(#woodgrain)"/>')
    for (nx, ny) in ((14, 50), (208, 50)):
        o.append(f'<circle cx="{nx}" cy="{ny}" r="4" fill="#cfd3d8" stroke="{INK}" stroke-width="2"/>')
    o.append(text(111, 76, "PENEIRA", 30, "Anton", CREAM, "middle", INK, 5, ls=2))
    o.append('</g>')
    return "".join(o)


def placa_racha():
    """Placa de madeira fincada no campo, com a faixa do racha. Ponto de apoio: o pé da estaca."""
    w, h = 380, 380
    o = [f'<g transform="translate(10,10)">']
    o.append(f'<rect x="{w/2-12}" y="{h-20}" width="24" height="96" fill="#7a4a24" stroke="{INK}" stroke-width="5"/>')
    o.append(f'<ellipse cx="{w/2}" cy="{h+74}" rx="60" ry="12" fill="#2a1005" opacity="0.35"/>')
    o.append(f'<rect x="8" y="12" width="{w}" height="{h}" rx="18" fill="#000" opacity="0.4"/>')
    o.append(f'<rect x="0" y="0" width="{w}" height="{h}" rx="18" fill="#b0743a" stroke="{INK}" stroke-width="6"/>')
    o.append(f'<rect x="0" y="0" width="{w}" height="{h}" rx="18" filter="url(#woodgrain)"/>')
    o.append(f'<rect x="16" y="78" width="{w-32}" height="{h-94}" rx="12" fill="#1f3b2c" stroke="{INK}" stroke-width="5"/>')
    o.append(f'<rect x="16" y="78" width="{w-32}" height="{h-94}" rx="12" filter="url(#boardnoise)"/>')
    o.append(f'<path d="M -14 16 L {w+14} 6 L {w+6} 66 L -6 72 Z" fill="#e4002b" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    o.append(text(w / 2, 54, "RACHA VALENDO", 40, "Anton", CREAM, "middle", INK, 5, ls=2,
                  extra=f'transform="rotate(-1.3 {w/2} 44)"'))
    o.append('</g>')
    return "".join(o)


def trofeu():
    return (f'<g transform="translate(36,40)"><path d="M -18 -28 L 18 -28 L 16 -6 Q 0 10 -16 -6 Z" fill="#ffd23f" stroke="{INK}" stroke-width="4"/>'
            f'<path d="M -18 -22 Q -32 -22 -28 -10 Q -24 -2 -14 -4 M 18 -22 Q 32 -22 28 -10 Q 24 -2 14 -4" stroke="{INK}" stroke-width="4" fill="none"/>'
            f'<path d="M -4 4 L 4 4 L 6 18 L -6 18 Z" fill="#ffd23f" stroke="{INK}" stroke-width="4"/>'
            f'<rect x="-14" y="18" width="28" height="10" rx="2" fill="#7a4a24" stroke="{INK}" stroke-width="4"/>'
            f'<path d="M -10 -22 L -8 -12" stroke="#fff" stroke-width="3" opacity="0.7"/></g>')


def rodada5():
    render("upgrades/prancheta_arvore", prancheta_arvore(), 1000, 1500, cortar=False)
    render("upgrades/cadeado", cadeado_giz(), 80, 90, ancora=(40, 44))
    for t in ("comum", "sorte", "dupla", "peneira"):
        render(f"caixote_{t}", caixote(t), 200, 190, ancora=(90, 150))
    render("lasca", lasca(), 72, 28, ancora=(36, 14))
    cores = {"dobro": "#ffd23f", "turbo": "#3aa0ff", "ima": "#3fbf5f", "junta": "#b45cff"}
    for t, c in cores.items():
        render(f"poder_{t}", bolinha(t, c), 96, 96, ancora=(48, 48))
    render("placa_peneira", placa_peneira(), 260, 150, ancora=(16, 10))
    render("placa_racha", placa_racha(), 400, 480, ancora=(200, 476))
    render("trofeu", trofeu(), 72, 80, ancora=(36, 40))


def arvore():
    render("upgrades/prancheta_arvore", prancheta_arvore(), 1000, 1500, cortar=False)
    for nome in ICONES:
        render(f"upgrades/icone_{nome}", icone_giz(nome), 120, 120, ancora=(60, 60))


# ------------------------------------------------------------------ estágio 2: estádio brasileiro
# Mesmas peças do estágio 1, com o mesmo tamanho e o mesmo ponto de apoio, para o jogo só
# trocar o prefixo "estadio/" no nome do sprite.
KOMBI_ESTADIO = {"cima": "#ffffff", "baixo": "#1f8a3a", "ferrugem": False, "placa": "OLHEIRO PRO",
                 "madeira": "#ffd23f", "letra": "#1f8a3a", "roda": "#dfe4ea", "nome_cor": "#ffd23f",
                 "desde": "do estádio", "fumaca": "#f4f4f4"}


def estadio_():
    d = DEFS + estadio.defs()
    for altura in (1920, 2160, 2340, 2400):
        render(f"estadio/fundo_{altura}", estadio.fundo(altura), 1080, altura, cortar=False, defs=d)
    render("estadio/kombi", main_v3.kombi.kombi_v4(300, 320, 0.8, tema=KOMBI_ESTADIO), 620, 380,
           ancora=(300, 320), defs=d)
    render("estadio/placar", estadio.placar_estadio(), 1080, 300, cortar=False, defs=d)
    render("estadio/plaquinha", estadio.placa_digito(20, 40), 140, 190, ancora=(20 + 48, 40 - 16), defs=d)
    render("estadio/placa_estagio", estadio.placa_estagio(220, 330), 480, 460, ancora=(0, 0), defs=d)


PARCIAIS = {"jogadores": "jogadores", "racha": "racha_kit", "cachorros": "cachorros", "arvore": None, "estadio_": "estadio"}

if __name__ == "__main__" and sys.argv[1:2] and sys.argv[1] in PARCIAIS:
    # só uma parte da arte (ex.: jogadores, cachorros), sem apagar o resto
    with open(os.path.join(SAIDA, "sprites.json")) as f:
        manifesto.update(json.load(f))
    for parte in sys.argv[1:]:
        pasta = os.path.join(SAIDA, PARCIAIS[parte] or "")
        if PARCIAIS[parte] and os.path.isdir(pasta):
            shutil.rmtree(pasta)
        print(parte); globals()[parte]()
    with open(os.path.join(SAIDA, "sprites.json"), "w") as f:
        json.dump(manifesto, f, ensure_ascii=False, indent=1, sort_keys=True)
    shutil.rmtree(TMP)
    print(f"{len(manifesto)} peças em {SAIDA}")
elif __name__ == "__main__":
    if os.path.isdir(SAIDA):
        shutil.rmtree(SAIDA)
    os.makedirs(SAIDA)
    print("Fundo"); fundos()
    print("Jogadores"); jogadores()
    print("Racha"); racha()
    print("Objetos"); objetos()
    print("HUD"); hud()
    print("Upgrades"); upgrades()
    print("Rodada 5"); rodada5()
    print("Estádio"); estadio_()
    with open(os.path.join(SAIDA, "sprites.json"), "w") as f:
        json.dump(manifesto, f, ensure_ascii=False, indent=1, sort_keys=True)
    shutil.rmtree(TMP)
    print(f"{len(manifesto)} peças em {SAIDA}")
