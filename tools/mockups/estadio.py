"""Fundo do estágio 2 (Estádio brasileiro): mesmo desenho do campo da várzea (mesmas linhas,
mesma trave, mesmos postes onde a placa da Peneira fica pendurada), mas num estádio de tarde:
arquibancada lotada, bandeirão, placas de publicidade inventadas e gramado listrado.
Nada de marca, estádio ou escudo de verdade."""
import math
import random

from lib import INK, W, text, shade

CREAM = "#fff8ea"
# cores da torcida (de vários times inventados, para não virar a de um clube real)
TORCIDA = ["#c8102e", "#ffffff", "#111111", "#1d4f91", "#ffd23f", "#1f8a3a", "#7b1e2b", "#f28c28"]


def defs():
    return ('<linearGradient id="ceu_est" x1="0" y1="0" x2="0" y2="1">'
            '<stop offset="0" stop-color="#2f6fd0"/><stop offset="0.6" stop-color="#7cc3f2"/>'
            '<stop offset="1" stop-color="#d6f0ff"/></linearGradient>'
            '<linearGradient id="grama" x1="0" y1="0" x2="0" y2="1">'
            '<stop offset="0" stop-color="#3f9a3a"/><stop offset="1" stop-color="#2f8a34"/></linearGradient>'
            '<linearGradient id="pista" x1="0" y1="0" x2="0" y2="1">'
            '<stop offset="0" stop-color="#b2553a"/><stop offset="1" stop-color="#8e3f2b"/></linearGradient>'
            '<filter id="gramanoise" x="0" y="0" width="100%" height="100%">'
            '<feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="4"/>'
            '<feColorMatrix values="0 0 0 0 0.1  0 0 0 0 0.25  0 0 0 0 0.05  0 0 0 0.35 0"/></filter>')


def _torcida(y0, y1, x0, x1, seed, tam=13, perto=1.0):
    """Cabecinhas e camisas em fileiras; algumas com braço levantado."""
    rnd = random.Random(seed)
    o = []
    fileira = 0
    y = y0
    while y < y1:
        x = x0 + (tam * 0.9 if fileira % 2 else 0)
        while x < x1:
            c = rnd.choice(TORCIDA)
            pele = rnd.choice(["#f0cfae", "#c98d5f", "#8a5a3a", "#5e3620", "#e2b38e"])
            o.append(f'<rect x="{x-tam*0.8:.1f}" y="{y:.1f}" width="{tam*1.6:.1f}" height="{tam*1.4:.1f}" rx="{tam*0.5:.1f}" fill="{c}"/>')
            o.append(f'<circle cx="{x:.1f}" cy="{y-tam*0.35:.1f}" r="{tam*0.55:.1f}" fill="{pele}"/>')
            if rnd.random() < 0.12:
                lado = rnd.choice((-1, 1))
                o.append(f'<path d="M {x+lado*tam*0.7:.1f} {y+2:.1f} l {lado*tam*0.3:.1f} {-tam*1.2:.1f}" stroke="{pele}" stroke-width="{tam*0.38:.1f}" stroke-linecap="round"/>')
            x += tam * 1.8
        fileira += 1
        y += tam * 1.55 * perto
    return "".join(o)


def _bandeirao(x, y, w, h, c1, c2, seed):
    rnd = random.Random(seed)
    o = []
    d = (f'M {x} {y} Q {x+w*0.3} {y-14} {x+w*0.55} {y+6} T {x+w} {y} L {x+w} {y+h} '
         f'Q {x+w*0.7} {y+h+12} {x+w*0.45} {y+h-6} T {x} {y+h} Z')
    o.append(f'<path d="{d}" fill="{c1}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    o.append(f'<path d="M {x+w*0.2} {y+h*0.15} L {x+w*0.8} {y+h*0.15} L {x+w*0.8} {y+h*0.85} L {x+w*0.2} {y+h*0.85} Z" fill="{c2}" opacity="0.9"/>')
    o.append(f'<circle cx="{x+w*0.5}" cy="{y+h*0.5}" r="{h*0.22}" fill="{c1}" stroke="{INK}" stroke-width="3"/>')
    o.append(f'<path d="M {x+w*0.5-h*0.1} {y+h*0.5} l {h*0.1} {-h*0.12} l {h*0.1} {h*0.12} l {-h*0.1} {h*0.12} Z" fill="{c2}"/>')
    for i in range(3):
        xx = x + w * (0.25 + 0.25 * i)
        o.append(f'<path d="M {xx} {y+6} q 6 {h*0.4} -2 {h-10}" stroke="#000" stroke-width="3" opacity="0.15" fill="none"/>')
    return "".join(o)


def _refletor(cx, top):
    o = [f'<rect x="{cx-7}" y="{top}" width="14" height="{430-top}" fill="#9aa4ad" stroke="{INK}" stroke-width="4"/>']
    o.append(f'<rect x="{cx-58}" y="{top-62}" width="116" height="70" rx="6" fill="#59636c" stroke="{INK}" stroke-width="5"/>')
    for i in range(3):
        for j in range(2):
            o.append(f'<circle cx="{cx-36+i*36}" cy="{top-44+j*30}" r="11" fill="#fff6c0" stroke="{INK}" stroke-width="3"/>')
    return "".join(o)


def _placa_pub(x, y, w, h, fundo, letra, nome, sub, fonte="Anton", tam=38):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="{fundo}" stroke="{INK}" stroke-width="5"/>']
    o.append(f'<rect x="{x+6}" y="{y+6}" width="{w-12}" height="{h-12}" rx="3" fill="none" stroke="{letra}" stroke-width="2.5" opacity="0.6"/>')
    o.append(text(x + w / 2, y + h / 2 + tam * 0.3, nome, tam, fonte, letra, "middle", INK if letra != INK else None, 4 if letra != INK else 0, ls=1))
    if sub:
        o.append(text(x + w / 2, y + h - 12, sub, 16, "Kalam", letra, "middle", weight=700))
    return "".join(o)


def estadio_scene(ft=560, fb=1640, sw=6):
    o = []
    alt_total = fb + 400
    # céu de tarde
    o.append(f'<rect width="{W}" height="{ft}" fill="url(#ceu_est)"/>')
    for (cx, cy, s) in ((180, 90, 1.0), (820, 60, 0.8), (520, 140, 0.6)):
        o.append(f'<g transform="translate({cx},{cy}) scale({s})" opacity="0.9">'
                 f'<ellipse cx="0" cy="0" rx="70" ry="26" fill="#fff"/><ellipse cx="-40" cy="8" rx="44" ry="20" fill="#fff"/>'
                 f'<ellipse cx="44" cy="10" rx="50" ry="18" fill="#fff"/></g>')
    # cobertura da arquibancada (marquise) e o anel de cima
    o.append(f'<path d="M -20 170 L 1100 150 L 1100 196 L -20 216 Z" fill="#d8dde2" stroke="{INK}" stroke-width="{sw}"/>')
    for i in range(12):
        x = 20 + i * 92
        o.append(f'<path d="M {x} {212-i*1.7:.1f} L {x+30} {252-i*1.7:.1f}" stroke="#8d969e" stroke-width="5"/>')
    # anel de cima: torcida mais longe (menor e mais clara)
    o.append(f'<rect x="-10" y="210" width="1100" height="110" fill="#6b7480"/>')
    o.append(f'<g opacity="0.85">{_torcida(226, 314, -10, 1100, 7, tam=9, perto=1.0)}</g>')
    o.append(f'<rect x="-10" y="210" width="1100" height="110" fill="#ffffff" opacity="0.12"/>')
    # faixa de concreto entre os anéis
    o.append(f'<rect x="-10" y="318" width="1100" height="20" fill="#c9ced3" stroke="{INK}" stroke-width="4"/>')
    # anel de baixo, mais perto
    o.append(f'<rect x="-10" y="336" width="1100" height="108" fill="#59616b"/>')
    o.append(_torcida(352, 440, -10, 1100, 11, tam=12, perto=1.0))
    # bandeirões na torcida (cores inventadas)
    o.append(_bandeirao(40, 236, 180, 70, "#1f8a3a", "#ffd23f", 1))
    o.append(_bandeirao(830, 228, 200, 76, "#c8102e", "#111111", 2))
    o.append(_bandeirao(500, 354, 150, 60, "#1d4f91", "#ffffff", 3))
    # refletores nos cantos de cima
    o.append(_refletor(70, 60) + _refletor(1010, 50))
    # mastros onde a placa da Peneira fica pendurada (mesmo x dos postes da várzea)
    for px in (384, 626):
        o.append(f'<rect x="{px-6}" y="300" width="12" height="148" fill="#b9c1c8" stroke="{INK}" stroke-width="4"/>')
        o.append(f'<circle cx="{px}" cy="298" r="10" fill="#ffd23f" stroke="{INK}" stroke-width="4"/>')
    # placas de publicidade na beira do campo (inventadas)
    wy = ft - 120
    o.append(f'<rect x="-10" y="{wy}" width="1100" height="124" fill="#2b3138" stroke="{INK}" stroke-width="{sw}"/>')
    o.append(_placa_pub(40, wy + 22, 300, 84, "#ffd23f", "#123a8a", "PASTEL DA TIA", "o mais sequinho do estádio", tam=40))
    o.append(_placa_pub(740, wy + 22, 300, 84, "#1f8a3a", "#ffffff", "GUARANÁ FOLIA", "", tam=42))
    # campo de grama listrada
    o.append(f'<rect x="-10" y="{ft}" width="1100" height="{fb-ft}" fill="url(#grama)"/>')
    listra = 92
    i = 0
    y = ft
    while y < fb:
        if i % 2 == 0:
            o.append(f'<rect x="-10" y="{y}" width="1100" height="{min(listra, fb-y)}" fill="#ffffff" opacity="0.07"/>')
        y += listra
        i += 1
    o.append(f'<rect x="0" y="{ft}" width="{W}" height="{fb-ft}" filter="url(#gramanoise)"/>')
    # sombra da arquibancada no gramado
    o.append(f'<path d="M 0 {ft} L 1080 {ft} L 1080 {ft+60} Q 540 {ft+30} 0 {ft+90} Z" fill="#0d3a14" opacity="0.25"/>')
    # linhas pintadas (mesmo desenho das de cal, retas e certinhas)
    lc = "#f6fbf2"
    lw = 9

    def linha(pts):
        d = "M " + " L ".join(f"{x:.0f} {y:.0f}" for x, y in pts)
        return f'<path d="{d}" stroke="{lc}" stroke-width="{lw}" fill="none" stroke-linejoin="round" stroke-linecap="round" opacity="0.92"/>'

    o.append(linha([(70, ft + 60), (1010, ft + 60)]))
    o.append(linha([(296, ft + 60), (296, ft + 234), (784, ft + 234), (784, ft + 60)]))
    o.append(linha([(414, ft + 60), (414, ft + 128), (666, ft + 128), (666, ft + 60)]))
    o.append(f'<circle cx="540" cy="{ft+190}" r="9" fill="{lc}"/>')
    o.append(f'<path d="M 440 {ft+234} Q 540 {ft+300} 640 {ft+234}" stroke="{lc}" stroke-width="{lw}" fill="none" opacity="0.92"/>')
    o.append(linha([(0, ft + 560), (1080, ft + 560)]))
    o.append(f'<ellipse cx="540" cy="{ft+560}" rx="200" ry="92" stroke="{lc}" stroke-width="{lw}" fill="none" opacity="0.92"/>')
    o.append(f'<circle cx="540" cy="{ft+560}" r="10" fill="{lc}"/>')
    o.append(linha([(66, ft + 60), (66, fb)]))
    o.append(linha([(1014, ft + 60), (1014, fb)]))
    # bandeirinhas de escanteio
    for (bx, lado) in ((66, -1), (1014, 1)):
        o.append(f'<path d="M {bx} {ft+60} l 0 -62" stroke="{INK}" stroke-width="5"/>'
                 f'<path d="M {bx} {ft-2} l {lado*30} 10 l {-lado*30} 10 Z" fill="#ffd23f" stroke="{INK}" stroke-width="3"/>')
    # trave de verdade, branca, com rede inteira
    gx, gy = 540, ft + 70
    l, r_, topo, base = gx - 166, gx + 166, gy - 156, gy - 8
    for i in range(1, 10):
        xx = l + i * (r_ - l) / 10
        o.append(f'<path d="M {xx:.0f} {topo} L {xx+6:.0f} {base-20}" stroke="#ffffff" stroke-width="2.5" opacity="0.7"/>')
    for j in range(1, 6):
        yy = topo + j * (base - topo) / 6
        o.append(f'<path d="M {l+2} {yy:.0f} L {r_-2} {yy:.0f}" stroke="#ffffff" stroke-width="2.5" opacity="0.6"/>')
    post = f'M {l} {base} L {l} {topo} L {r_} {topo} L {r_} {base}'
    o.append(f'<path d="{post}" fill="none" stroke="{INK}" stroke-width="22" stroke-linejoin="round" stroke-linecap="round"/>')
    o.append(f'<path d="{post}" fill="none" stroke="#ffffff" stroke-width="12" stroke-linejoin="round" stroke-linecap="round"/>')
    # banco de reservas no lugar do isopor e garrafinhas no lugar do balde de cal
    ix, iy = 84, ft + 380
    o.append(f'<ellipse cx="{ix}" cy="{iy+6}" rx="60" ry="12" fill="#000" opacity="0.2"/>')
    o.append(f'<rect x="{ix-54}" y="{iy-70}" width="108" height="72" rx="10" fill="#d6e4f0" opacity="0.85" stroke="{INK}" stroke-width="5"/>'
             f'<rect x="{ix-46}" y="{iy-30}" width="92" height="24" rx="5" fill="#1d4f91" stroke="{INK}" stroke-width="4"/>'
             + text(ix, iy - 38, "RESERVAS", 18, "Anton", INK, "middle"))
    bx, by = 72, ft + 560
    for k, c in enumerate(("#2f9be0", "#1f8a3a", "#2f9be0")):
        xx = bx - 22 + k * 22
        o.append(f'<rect x="{xx-8}" y="{by-46}" width="16" height="44" rx="5" fill="{c}" stroke="{INK}" stroke-width="3"/>'
                 f'<rect x="{xx-4}" y="{by-54}" width="8" height="10" fill="#ffffff" stroke="{INK}" stroke-width="2"/>')
    # cones de treino marcando o gol de baixo
    for cx_ in (360, 720):
        y0 = fb - 80
        o.append(f'<path d="M {cx_-22} {y0} L {cx_} {y0-50} L {cx_+22} {y0} Z" fill="#ff7a1f" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
                 f'<path d="M {cx_-12} {y0-20} L {cx_+12} {y0-20}" stroke="#ffffff" stroke-width="6"/>')
    # brilho de sol de tarde
    o.append(f'<path d="M 1080 {ft-60} L 1080 {ft+120} L 200 {fb} L -40 {fb} Z" fill="#fff6c0" opacity="0.05"/>')
    return "".join(o)


def fundo(altura):
    fb = altura - 280
    return (f'<rect width="1080" height="{altura}" fill="url(#pista)"/>'
            + f'<rect y="{fb}" width="1080" height="12" fill="#ffffff" opacity="0.5"/>'
            + estadio_scene(560, fb))


# ------------------------------------------------------------------ HUD do estádio
def placa_digito(x=20, y=40, w=96, h=128):
    """Plaquinha do placar eletrônico: quadro preto parafusado, sem corda (não balança)."""
    o = [f'<rect x="{x+4}" y="{y+6}" width="{w}" height="{h}" rx="8" fill="#000" opacity="0.35"/>']
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="#10151c" stroke="{INK}" stroke-width="5"/>')
    o.append(f'<rect x="{x+6}" y="{y+6}" width="{w-12}" height="{h-12}" rx="5" fill="none" stroke="#2b3a4a" stroke-width="3"/>')
    o.append(f'<path d="M {x+6} {y+h/2} L {x+w-6} {y+h/2}" stroke="#05080b" stroke-width="3"/>')
    o.append(f'<path d="M {x+10} {y+12} L {x+w-34} {y+12}" stroke="#fff" stroke-width="4" opacity="0.16" stroke-linecap="round"/>')
    for (bx, by) in ((x + 9, y + 9), (x + w - 9, y + 9), (x + 9, y + h - 9), (x + w - 9, y + h - 9)):
        o.append(f'<circle cx="{bx}" cy="{by}" r="3.5" fill="#8d969e" stroke="{INK}" stroke-width="1.5"/>')
    return "".join(o)


def cofre_aco(cx, cb, sw=5):
    """Cofre de aço com segredo de girar, no lugar do cofrinho de vaca."""
    w, h = 210, 150
    x0, y0 = cx - w / 2, cb - h
    o = [f'<ellipse cx="{cx}" cy="{cb+2}" rx="{w*0.55}" ry="10" fill="#000" opacity="0.3"/>']
    for px in (x0 + 24, x0 + w - 24):
        o.append(f'<rect x="{px-14}" y="{cb-4}" width="28" height="14" rx="3" fill="#3b434b" stroke="{INK}" stroke-width="3"/>')
    o.append(f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="14" fill="#7c8994" stroke="{INK}" stroke-width="{sw}"/>')
    o.append(f'<rect x="{x0+12}" y="{y0+12}" width="{w-24}" height="{h-24}" rx="8" fill="#93a1ac" stroke="{INK}" stroke-width="3"/>')
    o.append(f'<path d="M {x0+18} {y0+20} L {x0+w-40} {y0+20}" stroke="#fff" stroke-width="5" opacity="0.4" stroke-linecap="round"/>')
    # segredo de girar e a alavanca
    dx, dy = x0 + w - 44, y0 + h - 40
    o.append(f'<circle cx="{dx}" cy="{dy}" r="22" fill="#d9dee3" stroke="{INK}" stroke-width="4"/>')
    for k in range(12):
        a = math.radians(k * 30)
        o.append(f'<path d="M {dx+16*math.cos(a):.1f} {dy+16*math.sin(a):.1f} L {dx+20*math.cos(a):.1f} {dy+20*math.sin(a):.1f}" stroke="{INK}" stroke-width="2"/>')
    o.append(f'<circle cx="{dx}" cy="{dy}" r="7" fill="#4a535c" stroke="{INK}" stroke-width="3"/>')
    o.append(f'<path d="M {x0+30} {y0+h-40} l 28 0" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
             f'<path d="M {x0+30} {y0+h-40} l 28 0" stroke="#d9dee3" stroke-width="6" stroke-linecap="round"/>')
    # dobradiças
    for yy in (y0 + 26, y0 + h - 26):
        o.append(f'<rect x="{x0-6}" y="{yy-9}" width="14" height="18" rx="3" fill="#4a535c" stroke="{INK}" stroke-width="3"/>')
    return "".join(o)


def placar_estadio(x=24, y=40, w=1032, h=232):
    """Mesmo lugar do placar de madeira: placar eletrônico preso por cabos de aço."""
    o = []
    for px in (x + 120, x + w - 120):
        o.append(f'<path d="M {px} -10 L {px} {y+10}" stroke="{INK}" stroke-width="9"/><path d="M {px} -10 L {px} {y+10}" stroke="#b9c1c8" stroke-width="4"/>')
    o.append(f'<rect x="{x+6}" y="{y+14}" width="{w}" height="{h}" rx="16" fill="#000" opacity="0.4"/>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="16" fill="#1b2633" stroke="{INK}" stroke-width="7"/>')
    o.append(f'<rect x="{x+12}" y="{y+12}" width="{w-24}" height="{h-24}" rx="10" fill="#0f1720" stroke="#33465a" stroke-width="3"/>')
    # lampadinhas na moldura
    n = 34
    for i in range(n):
        xx = x + 24 + i * (w - 48) / (n - 1)
        for yy in (y + 6, y + h - 6):
            o.append(f'<circle cx="{xx:.1f}" cy="{yy}" r="4" fill="#ffd23f" stroke="{INK}" stroke-width="1.5"/>')
    o.append(text(x + 36, y + 56, "CACHÊ DO TIME", 34, "Anton", "#ffd23f", "start", INK, 3, ls=2))
    o.append(text(x + 40, y + 178, "R$", 56, "Bowlby One", CREAM, "start", INK, 4))
    # cofre de aço na prateleira, com o visor do valor por segundo
    cx, cb = x + w - 156, y + h - 22
    o.append(f'<rect x="{cx-128}" y="{cb}" width="276" height="14" fill="#59636c" stroke="{INK}" stroke-width="4"/>')
    o.append(text(cx - 30, y + 48, "COFRE", 30, "Anton", "#ffd23f", "end", INK, 3, ls=2))
    o.append(cofre_aco(cx, cb))
    # visor digital na porta do cofre (o jogo escreve o valor por segundo)
    o.append(f'<rect x="{cx-86}" y="{cb-114}" width="160" height="64" rx="8" fill="#0d2a14" stroke="{INK}" stroke-width="4"/>'
             f'<rect x="{cx-80}" y="{cb-108}" width="148" height="52" rx="5" fill="#123d1c"/>')
    o.append(text(cx - 6, cb - 54, "por segundo", 15, "Kalam", "#9ff0c0", "middle", weight=700))
    return "".join(o)


def placa_estagio(x=220, y=330):
    """Placa do estágio pendurada (mesmo tamanho da de madeira): ESTÁDIO em placa de aço."""
    return (f'<path d="M {x-160} 0 L {x-120} {y-268} M {x+120} 0 L {x+150} {y-266}" stroke="#59636c" stroke-width="5" stroke-dasharray="10 6"/>'
            f'<g transform="rotate(-3 {x} {y-220})">'
            f'<rect x="{x-208}" y="{y-276}" width="424" height="118" rx="14" fill="#000" opacity="0.3"/>'
            f'<rect x="{x-214}" y="{y-284}" width="424" height="118" rx="14" fill="#1f8a3a" stroke="{INK}" stroke-width="7"/>'
            f'<rect x="{x-202}" y="{y-272}" width="400" height="94" rx="8" fill="none" stroke="#ffd23f" stroke-width="4"/>'
            + text(x - 2, y - 196, "ESTÁDIO", 70, "Luckiest Guy", "#ffd23f", "middle", INK, 6, ls=2)
            + '</g>')
