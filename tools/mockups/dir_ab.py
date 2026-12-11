"""Direção final: A (prancheta do professor) com o álbum no estilo do B.

A tela de jogo é a da direção A. O álbum é um álbum de figurinhas de verdade, aberto
em cima da prancheta de madeira: as abas de estágio são abas de papel saindo da folha
(como no A), e a página é a do B (laranja com listras, figurinhas com raios de sol,
anel de progresso e o card aberto). Embaixo, a mesma prancheta com giz da tela de jogo.
"""
import math
from lib import *
from album import SLOTS, NEW, bust, halftone_defs, holo_defs, emblem
import dir_a
import dir_b
from dir_b import pill, sticker_b, FONT

PX, PY, PW, PH = 22, 108, 1036, 1430  # folha do álbum


def album_screen():
    defs = (led_defs() + chalk_defs() + holo_defs() + halftone_defs("#000", 0.13, 9, "htB")
            + halftone_defs("#fff", 0.16, 16, "htPage") + varzea_defs())
    b = []
    # mesa / prancheta de madeira
    b.append(f'<rect width="{W}" height="{H}" fill="#9c6230"/>')
    b.append(f'<rect width="{W}" height="{H}" filter="url(#woodgrain)"/>')
    # abas dos estágios saindo da folha (papel colorido, estilo A)
    tabs = [("VÁRZEA", "8/10", "#ffd23f", True), ("ESTÁDIO", "", "#5cc8ff", False), ("NOITE", "", "#8f7cff", False)]
    for i, (lab, cnt, col, on) in enumerate(tabs):
        tx = 60 + i * 320
        ty = 30 if on else 52
        fill = col if on else shade(col, 0.7)
        b.append(f'<path d="M {tx} {PY+6} L {tx+14} {ty+10} Q {tx+18} {ty} {tx+32} {ty} L {tx+268} {ty} Q {tx+282} {ty} {tx+286} {ty+10} L {tx+300} {PY+6} Z" '
                 f'fill="{fill}" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>')
        if on:
            b.append(text(tx + 128, ty + 56, lab, 40, FONT, INK, "middle"))
            b.append(text(tx + 248, ty + 54, cnt, 30, FONT, "#7a2f12", "middle"))
        else:
            b.append(text(tx + 166, ty + 50, lab, 34, FONT, "#ffffff", "middle", INK, 6))
            b.append(f'<g transform="translate({tx+52},{ty+30})"><rect x="-15" y="-5" width="30" height="24" rx="5" fill="#fff" stroke="{INK}" stroke-width="4"/>'
                     f'<path d="M -9 -5 L -9 -12 Q 0 -23 9 -12 L 9 -5" stroke="{INK}" stroke-width="4" fill="none"/></g>')
    # sombra e folha
    b.append(f'<rect x="{PX+8}" y="{PY+14}" width="{PW}" height="{PH}" rx="30" fill="{INK}" opacity="0.5"/>')
    cid = uid("pg")
    b.append(f'<clipPath id="{cid}"><rect x="{PX}" y="{PY}" width="{PW}" height="{PH}" rx="30"/></clipPath>')
    b.append(f'<g clip-path="url(#{cid})">')
    b.append(f'<rect x="{PX}" y="{PY}" width="{PW}" height="{PH}" fill="#ff7a3d"/>')
    for i in range(-10, 30):
        b.append(f'<path d="M {i*90} {PY} L {i*90+60} {PY} L {i*90-700} {PY+PH} L {i*90-760} {PY+PH} Z" fill="#ff8f4f"/>')
    b.append(f'<rect x="{PX}" y="{PY}" width="{PW}" height="{PH}" fill="url(#htPage)"/>')
    # dobra do papel e marca de uso
    b.append(f'<rect x="{PX}" y="{PY}" width="{PW}" height="14" fill="#fff" opacity="0.25"/>')
    b.append('</g>')
    b.append(f'<rect x="{PX}" y="{PY}" width="{PW}" height="{PH}" rx="30" fill="none" stroke="{INK}" stroke-width="7"/>')
    # cabeçalho da página
    b.append(text(60, 226, "ÁLBUM", 104, FONT, "#ffe14d", "start", INK, 14))
    b.append(text(66, 284, "da pelada ao rei", 38, "Rubik", "#fff", "start", INK, 7, weight=900))
    # selo do estágio
    b.append(f'<g transform="translate(560,216) rotate(-6)">' + pill(-130, -44, 260, 88, "#ffffff", 6, 8)
             + text(0, 2, "VÁRZEA", 44, FONT, "#c4622d", "middle") + text(0, 32, "8 de 10 coladas", 22, "Rubik", "#7a2f12", "middle", weight=900) + '</g>')
    # anel de progresso total
    cx, cy, r = 924, 212, 82
    frac = 8 / 30
    a = -math.pi / 2 + 2 * math.pi * frac
    b.append(f'<circle cx="{cx}" cy="{cy+8}" r="{r+14}" fill="{INK}"/>')
    b.append(f'<circle cx="{cx}" cy="{cy}" r="{r+14}" fill="#ffffff" stroke="{INK}" stroke-width="7"/>')
    b.append(f'<circle cx="{cx}" cy="{cy}" r="{r-6}" fill="none" stroke="#ffd9c2" stroke-width="20"/>')
    b.append(f'<path d="M {cx} {cy-r+6} A {r-6} {r-6} 0 0 1 {cx+(r-6)*math.cos(a):.1f} {cy+(r-6)*math.sin(a):.1f}" stroke="#46c33b" stroke-width="20" fill="none" stroke-linecap="round"/>')
    b.append(text(cx, cy + 14, "8/30", 48, FONT, INK, "middle"))
    b.append(text(cx, cy + 46, "NO TOTAL", 20, "Rubik", "#7a2f12", "middle", weight=900))
    # grade de figurinhas
    gx0, gy0, sw_, sh_, gap = 48, 336, 232, 272, 18
    slots = [("emblem",)] + SLOTS + [("team",)]
    for i, sl in enumerate(slots):
        x = gx0 + (i % 4) * (sw_ + gap)
        y = gy0 + (i // 4) * (sh_ + gap)
        if sl[0] == "emblem":
            b.append(f'<rect x="{x+4}" y="{y+12}" width="{sw_}" height="{sh_}" rx="20" fill="{INK}"/>')
            b.append(f'<rect x="{x}" y="{y}" width="{sw_}" height="{sh_}" rx="20" fill="url(#foil)" stroke="{INK}" stroke-width="7"/>')
            b.append(f'<rect x="{x}" y="{y}" width="{sw_}" height="{sh_}" rx="20" fill="url(#holo)" opacity="0.25"/>')
            b.append(emblem(x + sw_ / 2, y + sh_ / 2 - 8, 1.05))
            b.append(sparkle(x + 40, y + 40, 18) + sparkle(x + sw_ - 34, y + sh_ - 60, 14))
        elif sl[0] == "team":
            b.append(f'<rect x="{x}" y="{y+8}" width="{sw_}" height="{sh_}" rx="20" fill="#7a2f12" opacity="0.35"/>')
            b.append(f'<rect x="{x}" y="{y}" width="{sw_}" height="{sh_}" rx="20" fill="#ffe2c4" stroke="#c4622d" stroke-width="5" stroke-dasharray="14 9"/>')
            b.append(text(x + sw_ / 2, y + 122, "FOTO DO", 40, FONT, "#c4622d", "middle"))
            b.append(text(x + sw_ / 2, y + 166, "TIME", 40, FONT, "#c4622d", "middle"))
            b.append(text(x + sw_ / 2, y + 222, "complete a Várzea", 21, "Rubik", "#a5532a", "middle", weight=700))
        else:
            b.append(sticker_b(x, y, sw_, sh_, sl))
    # card aberto
    py0 = 1208
    b.append(f'<rect x="{48}" y="{py0+10}" width="984" height="290" rx="34" fill="{INK}"/>')
    b.append(f'<rect x="{48}" y="{py0}" width="984" height="290" rx="34" fill="#fff8e1" stroke="{INK}" stroke-width="7"/>')
    b.append(f'<g transform="translate(84,{py0+22})"><rect x="0" y="0" width="190" height="246" rx="16" fill="url(#holo)" stroke="{INK}" stroke-width="6"/>'
             + bust("fred", 12, 12, 166, 222, sw=7, zoom=1.45) + f'<rect x="12" y="12" width="166" height="222" rx="10" fill="none" stroke="{INK}" stroke-width="4"/></g>')
    b.append(text(310, py0 + 74, "FRED", 64, FONT, "#2f7ff2", "start"))
    b.append(text(505, py0 + 72, "OVR 75 · CA", 40, FONT, "#e8394d", "start"))
    for i, (lab, val) in enumerate((("JOGOS", "823"), ("GOLS", "413"), ("SELEÇÃO", "39/18"))):
        bx = 310 + i * 230
        b.append(f'<rect x="{bx}" y="{py0+96}" width="210" height="76" rx="14" fill="#ffe2c4" stroke="{INK}" stroke-width="4"/>')
        b.append(text(bx + 105, py0 + 128, lab, 22, "Rubik", "#a5532a", "middle", weight=900))
        b.append(text(bx + 105, py0 + 164, val, 38, FONT, INK, "middle"))
    b.append(text(310, py0 + 218, "Fez um gol 3,17 s depois do pontapé inicial,", 29, "Rubik", "#3b2314", "start", weight=700))
    b.append(text(310, py0 + 254, "um dos mais rápidos da história.", 29, "Rubik", "#3b2314", "start", weight=700))
    # prancheta de giz embaixo (mesma da tela de jogo)
    b.append(dir_a.clipboard_nav_a(1640, active=0))
    return svg_doc("".join(b), defs)


if __name__ == "__main__":
    open("out/ab_principal.svg", "w").write(dir_a.main_screen())
    open("out/ab_album.svg", "w").write(album_screen())
