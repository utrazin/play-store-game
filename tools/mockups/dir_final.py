"""Álbum como janela aberta por cima do jogo (terceira rodada).

O jogo continua no fundo, escurecido e desfocado. Por cima abre um álbum de capa dura
grená, com cantoneiras de metal. A página é papel impresso em duas cores (terracota e
azul-marinho), com o campo de várzea riscado no fundo e a lista de "faltam" como nos
álbuns de banca. Cada figurinha tem um fundo de várzea próprio: muro pintado,
alambrado, tijolo, pipa no céu, arquibancada de madeira, rede do gol, muro descascado,
varal.
"""
import base64
import math
from lib import *
from album import SLOTS, NEW, bust, emblem, holo_defs
import dir_a
import main_v3

TERRA = "#c4622d"
NAVY = "#22314f"
PAPER = "#f3e7cc"
GRENA = "#6e1a26"

PX, PY, PW, PH = 50, 196, 980, 1478     # página
BX, BY, BW, BH = 26, 172, 1028, 1526    # capa


# ---------------------------------------------------------------- fundos das figurinhas
def backdrop(key, x, y, w, h):
    o = []
    g = y + h * 0.8  # chão
    if key == "leo":  # muro pintado amarelo e azul com estrela grafitada
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#f2c84b"/>')
        o.append(f'<rect x="{x}" y="{y+h*0.52}" width="{w}" height="{h*0.3}" fill="#2f6fd0"/>')
        o.append(f'<path d="M {x+w*0.2} {y+h*0.52} l 0 18 M {x+w*0.62} {y+h*0.52} l 0 26 M {x+w*0.85} {y+h*0.52} l 0 12" stroke="#2f6fd0" stroke-width="7" stroke-linecap="round"/>')
        pts = " ".join(f"{x+w*0.78+28*math.cos(math.radians(-90+i*36))*(1 if i%2==0 else 0.45):.1f},{y+h*0.2+28*math.sin(math.radians(-90+i*36))*(1 if i%2==0 else 0.45):.1f}" for i in range(10))
        o.append(f'<polygon points="{pts}" fill="none" stroke="#fff" stroke-width="5" stroke-linejoin="round"/>')
    elif key == "obina":  # alambrado com céu
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#8fd3ff"/>')
        o.append(f'<ellipse cx="{x+w*0.25}" cy="{y+h*0.18}" rx="36" ry="14" fill="#fff"/><ellipse cx="{x+w*0.36}" cy="{y+h*0.14}" rx="22" ry="14" fill="#fff"/>')
        for i in range(-10, 14):
            o.append(f'<path d="M {x+i*22} {y} l {h} {h}" stroke="#5b6670" stroke-width="2.5"/>'
                     f'<path d="M {x+i*22} {y} l {-h} {h}" stroke="#5b6670" stroke-width="2.5"/>')
        o.append(f'<rect x="{x+w*0.86}" y="{y}" width="10" height="{h}" fill="#7d8790" stroke="{INK}" stroke-width="2"/>')
    elif key == "walter":  # tijolo baiano
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#b5563a"/>')
        for r in range(0, int(h // 22) + 1):
            yy = y + r * 22
            o.append(f'<path d="M {x} {yy} L {x+w} {yy}" stroke="#e7c3a3" stroke-width="3"/>')
            off = 0 if r % 2 else 24
            for c in range(-1, int(w // 48) + 2):
                xx = x + c * 48 + off
                o.append(f'<path d="M {xx} {yy} L {xx} {yy+22}" stroke="#e7c3a3" stroke-width="3"/>')
        o.append(f'<rect x="{x+w*0.12}" y="{y+h*0.1}" width="40" height="22" fill="#8f3f28"/>')
    elif key == "deyverson":  # fim de tarde com pipa
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#ffb35c"/>')
        o.append(f'<circle cx="{x+w*0.22}" cy="{y+h*0.55}" r="46" fill="#ffd98a"/>')
        kx, ky = x + w * 0.78, y + h * 0.18
        o.append(f'<path d="M {kx} {ky-26} L {kx+20} {ky} L {kx} {ky+30} L {kx-20} {ky} Z" fill="#e4002b" stroke="{INK}" stroke-width="3"/>'
                 f'<path d="M {kx} {ky-26} L {kx} {ky+30} M {kx-20} {ky} L {kx+20} {ky}" stroke="{INK}" stroke-width="2"/>'
                 f'<path d="M {kx} {ky+30} q -10 20 4 34 q 12 14 -2 30" stroke="#2f6fd0" stroke-width="3" fill="none"/>'
                 f'<path d="M {kx} {ky+30} Q {x+w*0.4} {y+h*0.5} {x} {y+h*0.62}" stroke="{INK}" stroke-width="1.5" fill="none"/>')
    elif key == "diego":  # arquibancada de madeira
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#6b4226"/>')
        for r in range(0, 8):
            yy = y + r * 34
            o.append(f'<rect x="{x}" y="{yy}" width="{w}" height="26" fill="#a66d40"/>'
                     f'<path d="M {x} {yy+6} L {x+w} {yy+6}" stroke="#c48a55" stroke-width="3"/>')
            for c in range(3):
                o.append(f'<circle cx="{x+30+c*70+r*13 % 40}" cy="{yy+8}" r="3" fill="#4a2c18"/>')
    elif key == "cassio":  # rede do gol
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#2f6b3a"/>')
        for i in range(-12, 16):
            o.append(f'<path d="M {x+i*20} {y} q 10 {h*0.5} 0 {h}" stroke="#fff" stroke-width="2" opacity="0.6" fill="none"/>')
        for r in range(0, int(h // 20) + 1):
            o.append(f'<path d="M {x} {y+r*20} q {w*0.5} 6 {w} 0" stroke="#fff" stroke-width="2" opacity="0.6" fill="none"/>')
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="14" fill="#fff" stroke="{INK}" stroke-width="2"/>')
    elif key == "felipe":  # muro vermelho descascado
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#c8323a"/>')
        for (ax, ay, s) in ((0.15, 0.2, 1.0), (0.8, 0.35, 0.8), (0.55, 0.12, 0.6), (0.2, 0.62, 0.7)):
            px_, py_ = x + w * ax, y + h * ay
            o.append(f'<path d="M {px_-28*s} {py_} q {10*s} {-22*s} {30*s} {-14*s} q {18*s} {-4*s} {22*s} {14*s} q {8*s} {20*s} {-16*s} {22*s} q {-30*s} {6*s} {-36*s} {-22*s} Z" fill="#efd9b4" stroke="#8f1f26" stroke-width="2"/>')
        o.append(text(x + w * 0.66, y + h * 0.7, "RAÇA", 40, "Permanent Marker", "#fff", "middle", extra='transform="rotate(-8)"'))
    elif key == "fred":  # muro verde-água com varal
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#3aa39a"/>')
        o.append(f'<path d="M {x} {y+h*0.16} Q {x+w/2} {y+h*0.26} {x+w} {y+h*0.16}" stroke="#f3e7cc" stroke-width="3" fill="none"/>')
        for i, (cx_, col) in enumerate(((0.16, "#ffd23f"), (0.42, "#fff"), (0.84, "#e4002b"))):
            sx = x + w * cx_
            sy = y + h * 0.2 + (4 if i == 1 else 0)
            o.append(f'<path d="M {sx-16} {sy} L {sx+16} {sy} L {sx+22} {sy+10} L {sx+14} {sy+14} L {sx+14} {sy+36} L {sx-14} {sy+36} L {sx-14} {sy+14} L {sx-22} {sy+10} Z" fill="{col}" stroke="{INK}" stroke-width="2.5" stroke-linejoin="round"/>')
    else:
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#e9d3a8"/>')
    # chão de terra
    o.append(f'<path d="M {x} {g} Q {x+w*0.5} {g-10} {x+w} {g} L {x+w} {y+h} L {x} {y+h} Z" fill="#c4622d"/>'
             f'<path d="M {x+w*0.1} {g+14} l 14 0 M {x+w*0.6} {g+20} l 20 0" stroke="#8f3f1e" stroke-width="3" stroke-linecap="round"/>')
    return "".join(o)


# ---------------------------------------------------------------- figurinha e espaço vazio
def slot_print(x, y, w, h, num):
    """Espaço impresso na página, com registro de impressão levemente torto."""
    return (f'<rect x="{x+3}" y="{y+3}" width="{w}" height="{h}" rx="10" fill="none" stroke="{TERRA}" stroke-width="3" opacity="0.7"/>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="#ead9b6" stroke="{NAVY}" stroke-width="3"/>'
            + text(x + 16, y + h - 14, f"{num:02d}", 26, "Anton", NAVY, "start", extra='opacity="0.8"'))


def sticker(x, y, w, h, slot, rot):
    key, tier, ovr, pos, nome, owned = slot
    o = [slot_print(x, y, w, h, tier)]
    cx = x + w / 2
    if not owned:
        hid = uid("hz")
        o.append(f'<pattern id="{hid}" width="10" height="10" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="10" height="10" fill="#ead9b6"/>'
                 f'<path d="M 0 0 L 0 10" stroke="{TERRA}" stroke-width="3" opacity="0.35"/></pattern>')
        o.append(f'<rect x="{x+10}" y="{y+10}" width="{w-20}" height="{h-56}" rx="6" fill="url(#{hid})"/>')
        o.append(bust(key, x + 10, y + 10, w - 20, h - 56, sw=6, silhouette="#d9b58a"))
        o.append(text(cx, y + h * 0.5, "?", 110, "Bowlby One", NAVY, "middle"))
        o.append(text(x + w - 14, y + h - 14, "FALTA", 24, "Anton", TERRA, "end", ls=2))
        return "".join(o)
    new = key == NEW
    p = PLAYERS[key]
    o.append(f'<g transform="rotate({rot} {cx} {y+h/2})">')
    o.append(f'<rect x="{x+3}" y="{y+6}" width="{w}" height="{h}" rx="10" fill="#000" opacity="0.25"/>')
    border = "#e8b830" if new else "#fbf7ee"
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="{border}" stroke="{INK}" stroke-width="3"/>')
    if new:  # dourado: listras chapadas, sem degradê
        cid0 = uid("gd")
        o.append(f'<clipPath id="{cid0}"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10"/></clipPath><g clip-path="url(#{cid0})">'
                 + "".join(f'<path d="M {x+i*34} {y} l 16 0 l {-h*0.6} {h} l -16 0 Z" fill="#ffe680"/>' for i in range(0, 14))
                 + '</g>')
    px, py, pw, ph = x + 10, y + 10, w - 20, h - 64
    cid = uid("fg")
    o.append(f'<clipPath id="{cid}"><rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="4"/></clipPath>')
    o.append(f'<g clip-path="url(#{cid})">' + backdrop(key, px, py, pw, ph) + '</g>')
    o.append(bust(key, px, py, pw, ph, sw=6))
    o.append(f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="4" fill="none" stroke="{INK}" stroke-width="3"/>')
    # faixa do nome na cor do time
    team = p["shirt"] if p["shirt"] not in ("#111111", "#3a3a3a") else NAVY
    o.append(f'<rect x="{px}" y="{py+ph+6}" width="{pw}" height="40" rx="4" fill="{team}" stroke="{INK}" stroke-width="3"/>')
    fs = 30 if len(nome) <= 9 else 24
    o.append(text(cx, py + ph + 37, nome, fs, "Anton", "#fff", "middle", INK, 4, ls=1))
    # selo do OVR e posição
    o.append(f'<circle cx="{x+36}" cy="{y+36}" r="27" fill="{NAVY}" stroke="#fff" stroke-width="4"/>'
             + text(x + 36, y + 47, str(ovr), 30, "Anton", "#ffd23f", "middle"))
    o.append(f'<rect x="{x+w-66}" y="{y+18}" width="52" height="30" rx="4" fill="#fff" stroke="{INK}" stroke-width="3"/>'
             + text(x + w - 40, y + 41, pos, 22, "Anton", INK, "middle"))
    o.append('</g>')
    if new:  # carimbo de borracha
        o.append(f'<g transform="translate({x+w-58},{y+h-104}) rotate(-14)" opacity="0.92">'
                 f'<rect x="-52" y="-24" width="104" height="48" rx="6" fill="none" stroke="#d61f2c" stroke-width="5"/>'
                 + text(0, 13, "NOVA", 34, "Anton", "#d61f2c", "middle", ls=3) + '</g>')
    return "".join(o)


# ---------------------------------------------------------------- tela
def album_modal():
    bg = base64.b64encode(open("out/v3_principal.png", "rb").read()).decode()
    defs = (holo_defs() + led_defs() + chalk_defs()
            + '<filter id="blurbg" x="-5%" y="-5%" width="110%" height="110%"><feGaussianBlur stdDeviation="7"/></filter>'
            + '<filter id="fiber" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="4" result="n"/>'
              '<feColorMatrix in="n" type="matrix" values="0 0 0 0 0.55  0 0 0 0 0.42  0 0 0 0 0.25  0 0 0 0.35 -0.1"/></filter>'
            + '<filter id="leather" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.35" numOctaves="3" seed="2" result="n"/>'
              '<feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 0.35 -0.08"/></filter>')
    b = []
    # jogo no fundo
    b.append(f'<image href="data:image/png;base64,{bg}" x="0" y="0" width="{W}" height="{H}" filter="url(#blurbg)"/>')
    b.append(f'<rect width="{W}" height="{H}" fill="#140904" opacity="0.62"/>')
    # abas de estágio atrás da capa
    tabs = [("VÁRZEA", "#ffd23f", True), ("ESTÁDIO", "#9fc7e8", False), ("NOITE", "#b6a6e6", False)]
    for i, (lab, col, on) in enumerate(tabs):
        tx = 70 + i * 250
        ty = 104 if on else 120
        fill = col if on else shade(col, 0.72)
        b.append(f'<path d="M {tx} {BY+20} L {tx+10} {ty+8} Q {tx+14} {ty} {tx+26} {ty} L {tx+204} {ty} Q {tx+216} {ty} {tx+220} {ty+8} L {tx+230} {BY+20} Z" '
                 f'fill="{fill}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
        b.append(text(tx + 115 + (0 if on else 14), ty + 44, lab, 32, "Anton", INK, "middle", ls=2))
        if not on:
            b.append(f'<g transform="translate({tx+36},{ty+30})"><rect x="-12" y="-4" width="24" height="19" rx="4" fill="{INK}"/>'
                     f'<path d="M -7 -4 L -7 -10 Q 0 -19 7 -10 L 7 -4" stroke="{INK}" stroke-width="3.5" fill="none"/></g>')
    # capa dura
    b.append(f'<rect x="{BX+10}" y="{BY+16}" width="{BW}" height="{BH}" rx="26" fill="#000" opacity="0.55"/>')
    b.append(f'<rect x="{BX}" y="{BY}" width="{BW}" height="{BH}" rx="26" fill="{GRENA}" stroke="{INK}" stroke-width="7"/>')
    b.append(f'<rect x="{BX}" y="{BY}" width="{BW}" height="{BH}" rx="26" filter="url(#leather)"/>')
    b.append(f'<rect x="{BX+10}" y="{BY+10}" width="{BW-20}" height="{BH-20}" rx="18" fill="none" stroke="#e8b830" stroke-width="2.5" stroke-dasharray="10 7" opacity="0.8"/>')
    # página
    b.append(f'<rect x="{PX}" y="{PY}" width="{PW}" height="{PH}" rx="8" fill="{PAPER}" stroke="{INK}" stroke-width="4"/>')
    b.append(f'<rect x="{PX}" y="{PY}" width="{PW}" height="{PH}" rx="8" filter="url(#fiber)"/>')
    # campo de várzea riscado na página (impressão fraca)
    fc = "#d9a77d"
    gy0, gy1 = 404, 1278
    mid = (gy0 + gy1) / 2
    b.append(f'<g stroke="{fc}" stroke-width="4" fill="none" opacity="0.75">'
             f'<rect x="{PX+20}" y="{gy0-24}" width="{PW-40}" height="{gy1-gy0+48}" rx="4"/>'
             f'<path d="M {PX+20} {mid} L {PX+PW-20} {mid}"/><circle cx="{PX+PW/2}" cy="{mid}" r="120"/>'
             f'<rect x="{PX+PW/2-200}" y="{gy0-24}" width="400" height="120"/><rect x="{PX+PW/2-200}" y="{gy1-96}" width="400" height="120"/></g>')
    # cabeçalho impresso em duas cores
    b.append(text(PX + 34, PY + 92, "ÁLBUM DA VÁRZEA", 64, "Bowlby One", NAVY, "start"))
    b.append(text(PX + 30, PY + 88, "ÁLBUM DA VÁRZEA", 64, "Bowlby One", TERRA, "start"))
    b.append(text(PX + 34, PY + 134, "Da Pelada ao Rei · página 1 de 3", 26, "Rubik", NAVY, "start", weight=700))
    # lista de faltam (checklist de banca)
    b.append(f'<path d="M {PX+30} {PY+160} L {PX+PW-30} {PY+160}" stroke="{NAVY}" stroke-width="3" stroke-dasharray="2 8" stroke-linecap="round"/>')
    b.append(text(PX + 34, PY + 196, "COLADAS 8 DE 10", 28, "Anton", NAVY, "start", ls=1))
    for i in range(10):
        bx = PX + 290 + i * 46
        got = i < 8
        b.append(f'<rect x="{bx}" y="{PY+172}" width="36" height="32" rx="4" fill="{TERRA if got else PAPER}" stroke="{NAVY}" stroke-width="3"/>')
        b.append(text(bx + 18, PY + 197, f"{i+1}", 22, "Anton", "#fff" if got else NAVY, "middle"))
    b.append(text(PX + PW - 34, PY + 196, "faltam 9 e 10", 26, "Kalam", TERRA, "end", weight=700))
    # grade
    gx0, gyy, sw_, sh_, gap = PX + 26, gy0, 220, 278, 18
    slots = [("emblem",)] + SLOTS + [("team",)]
    rots = [-1.5, 1.2, -0.8, 1.8, 0.6, -1.6, 1.0, -0.4, 1.4, 0, 0, 0]
    for i, sl in enumerate(slots):
        x = gx0 + (i % 4) * (sw_ + 20)
        y = gyy + (i // 4) * (sh_ + gap)
        if sl[0] == "emblem":
            b.append(slot_print(x, y, sw_, sh_, 0))
            ec = uid("em")
            b.append(f'<clipPath id="{ec}"><rect x="{x}" y="{y}" width="{sw_}" height="{sh_}" rx="10"/></clipPath>')
            b.append(f'<g transform="rotate(-1.5 {x+sw_/2} {y+sh_/2})"><rect x="{x}" y="{y}" width="{sw_}" height="{sh_}" rx="10" fill="#e8b830" stroke="{INK}" stroke-width="3"/>'
                     + f'<g clip-path="url(#{ec})">' + "".join(f'<path d="M {x+i2*34} {y} l 16 0 l {-sh_*0.6} {sh_} l -16 0 Z" fill="#ffe680"/>' for i2 in range(0, 9)) + '</g>'
                     + f'<rect x="{x}" y="{y}" width="{sw_}" height="{sh_}" rx="10" fill="none" stroke="{INK}" stroke-width="3"/>'
                     + emblem(x + sw_ / 2, y + sh_ / 2 - 6, 1.0, font="Anton") + '</g>')
        elif sl[0] == "team":
            b.append(slot_print(x, y, sw_, sh_, 11))
            b.append(text(x + sw_ / 2, y + 118, "FOTO DO", 38, "Anton", NAVY, "middle", ls=2))
            b.append(text(x + sw_ / 2, y + 160, "TIME", 38, "Anton", NAVY, "middle", ls=2))
            b.append(text(x + sw_ / 2, y + 206, "complete a página", 24, "Kalam", TERRA, "middle", weight=700))
        else:
            b.append(sticker(x, y, sw_, sh_, sl, rots[i]))
    # ficha do jogador aberto
    fy = 1304
    b.append(f'<rect x="{PX+26}" y="{fy}" width="{PW-52}" height="344" rx="8" fill="#fbf7ee" stroke="{NAVY}" stroke-width="3"/>')
    for k in range(5):
        b.append(f'<path d="M {PX+300} {fy+150+k*40} L {PX+PW-50} {fy+150+k*40}" stroke="#9fc7e8" stroke-width="2"/>')
    b.append(f'<path d="M {PX+26} {fy+58} L {PX+PW-26} {fy+58}" stroke="{TERRA}" stroke-width="3"/>')
    b.append(text(PX + 50, fy + 44, "FICHA DO JOGADOR", 28, "Anton", TERRA, "start", ls=3))
    b.append(text(PX + PW - 50, fy + 44, "toque numa figurinha", 24, "Kalam", NAVY, "end", weight=700))
    fred = [s for s in SLOTS if s[0] == "fred"][0]
    b.append(sticker(PX + 48, fy + 76, 220, 252, fred, -2))
    b.append(text(PX + 300, fy + 124, "FRED", 56, "Bowlby One", NAVY, "start"))
    b.append(text(PX + 486, fy + 122, "CA · OVR 75", 34, "Anton", TERRA, "start", ls=1))
    for i, (lab, val) in enumerate((("JOGOS", "823"), ("GOLS", "413"), ("SELEÇÃO", "39 j · 18 g"))):
        bx = PX + 300 + i * 200
        b.append(text(bx, fy + 172, lab, 22, "Anton", TERRA, "start", ls=2))
        b.append(text(bx, fy + 212, val, 38, "Anton", NAVY, "start"))
    b.append(text(PX + 300, fy + 268, "Já fez gol 3,17 s depois do pontapé inicial,", 28, "Kalam", INK, "start", weight=700))
    b.append(text(PX + 300, fy + 306, "um dos mais rápidos da história.", 28, "Kalam", INK, "start", weight=700))
    # cantoneiras de metal
    for (cx_, cy_, r_) in ((BX, BY, 0), (BX + BW, BY, 90), (BX + BW, BY + BH, 180), (BX, BY + BH, 270)):
        b.append(f'<g transform="translate({cx_},{cy_}) rotate({r_})"><path d="M -6 -6 L 70 -6 L -6 70 Z" fill="#c9a24a" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
                 f'<circle cx="18" cy="18" r="6" fill="#8a6a22" stroke="{INK}" stroke-width="2.5"/><path d="M 6 4 L 50 4" stroke="#fff3c0" stroke-width="4" opacity="0.7"/></g>')
    # botão fechar: cartão vermelho
    b.append(f'<g transform="translate(990,150) rotate(10)"><rect x="-38" y="-50" width="80" height="108" rx="10" fill="#000" opacity="0.4" transform="translate(5,8)"/>'
             f'<rect x="-38" y="-50" width="80" height="108" rx="10" fill="#e4002b" stroke="{INK}" stroke-width="6"/>'
             f'<path d="M -16 -16 L 20 22 M 20 -16 L -16 22" stroke="#fff" stroke-width="10" stroke-linecap="round"/></g>')
    return svg_doc("".join(b), defs)


if __name__ == "__main__":
    open("out/v3_principal.svg", "w").write(main_v3.main_screen())
    import subprocess
    subprocess.run(["node", "render.js", "out/v3_principal.svg", "out/v3_principal.png", "1080"], check=True)
    open("out/final_album.svg", "w").write(album_modal())
