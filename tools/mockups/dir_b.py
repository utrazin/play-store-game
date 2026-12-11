"""Direção B: Figurinha Pop.

Visual de jogo mobile de sucesso: tudo gordinho, brilhante e com contorno grosso.
Contadores em pílulas com sombra dura, botões como placas de patrocínio de beira
de campo, cartão amarelo para avisos e a bolsa de bolas como botão principal.
"""
import math
from lib import *
from album import SLOTS, NEW, bust, halftone_defs, holo_defs, emblem

FONT = "Luckiest Guy"


def pill(x, y, w, h, fill, sw=7, shadow_dy=10):
    r = h / 2
    return (f'<rect x="{x}" y="{y+shadow_dy}" width="{w}" height="{h}" rx="{r}" fill="{INK}"/>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{INK}" stroke-width="{sw}"/>'
            f'<rect x="{x+r*0.6}" y="{y+h*0.14}" width="{w-r*1.2}" height="{h*0.22}" rx="{h*0.11}" fill="#fff" opacity="0.28"/>')


def hud():
    o = []
    # cachê
    o.append(pill(150, 64, 620, 124, "#3b2314"))
    o.append(text(470, 156, "48.720", 92, FONT, "#ffffff", "middle", INK, 12))
    o.append(coin(132, 124, 76, 7))
    # por segundo
    o.append(pill(430, 178, 330, 70, "#46c33b", sw=6, shadow_dy=7))
    o.append(text(595, 230, "+1.240/s", 46, FONT, "#ffffff", "middle", INK, 8))
    # estágio: figurinha do escudo
    o.append(f'<g transform="translate(930,150) rotate(8)">'
             f'<rect x="-104" y="-112" width="208" height="236" rx="22" fill="{INK}" transform="translate(6,10)"/>'
             f'<rect x="-104" y="-112" width="208" height="236" rx="22" fill="#ffffff" stroke="{INK}" stroke-width="7"/>'
             f'<rect x="-90" y="-98" width="180" height="208" rx="14" fill="url(#foil)"/>'
             + emblem(0, -4, 0.92) + '</g>')
    o.append(f'<g transform="translate(930,300) rotate(8)">' + pill(-80, -30, 160, 56, "#ff4d2e", sw=5, shadow_dy=6)
             + text(0, 12, "1 DE 3", 34, FONT, "#fff", "middle", INK, 6) + '</g>')
    return "".join(o)


def yellow_card_toast(x, y):
    o = [f'<g transform="translate({x},{y})">']
    o.append(pill(60, 10, 760, 112, "#fff8e1", sw=7))
    o.append(text(470, 60, "CAMPO QUASE CHEIO!", 44, FONT, "#e4002b", "middle", INK, 0))
    o.append(text(470, 102, "junte dois iguais pra abrir espaço", 30, "Rubik", "#3b2314", "middle", weight=700))
    # cartão amarelo levantado pela mão do juiz
    o.append(f'<g transform="translate(40,40) rotate(-14)">'
             f'<rect x="-46" y="-92" width="92" height="128" rx="10" fill="{INK}" transform="translate(6,8)"/>'
             f'<rect x="-46" y="-92" width="92" height="128" rx="10" fill="#ffd400" stroke="{INK}" stroke-width="7"/>'
             f'<rect x="-34" y="-80" width="22" height="80" rx="8" fill="#fff" opacity="0.45"/>'
             f'<path d="M -30 36 Q -38 70 -20 92 L 28 92 Q 44 64 30 30 Z" fill="#a8744c" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
             f'<path d="M -24 30 L -24 54 M -8 30 L -8 58 M 8 30 L 8 58" stroke="{INK}" stroke-width="4"/>'
             f'<rect x="-34" y="84" width="74" height="40" rx="8" fill="#111" stroke="{INK}" stroke-width="5"/>'
             '</g>')
    o.append('</g>')
    return "".join(o)


def ad_board(x, y, w, h, col, title, sponsor, icon, badge=None, active=False):
    o = []
    depth = 26
    # face de cima (perspectiva)
    o.append(f'<path d="M {x+10} {y} L {x+w-10} {y} L {x+w-2} {y+depth} L {x+2} {y+depth} Z" fill="{shade(col,1.35)}" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>')
    # sombra dura
    o.append(f'<rect x="{x}" y="{y+depth+12}" width="{w}" height="{h}" rx="14" fill="{INK}"/>')
    o.append(f'<rect x="{x}" y="{y+depth}" width="{w}" height="{h}" rx="14" fill="{col}" stroke="{INK}" stroke-width="7"/>')
    # faixa diagonal de patrocínio
    cid = uid("ad")
    o.append(f'<clipPath id="{cid}"><rect x="{x}" y="{y+depth}" width="{w}" height="{h}" rx="14"/></clipPath>')
    o.append(f'<g clip-path="url(#{cid})"><path d="M {x+w*0.55} {y+depth} L {x+w} {y+depth} L {x+w} {y+depth+h} L {x+w*0.3} {y+depth+h} Z" fill="{shade(col,0.82)}"/>'
             f'<rect x="{x}" y="{y+depth}" width="{w}" height="{h}" fill="url(#htB)"/>'
             f'<rect x="{x}" y="{y+depth+h-44}" width="{w}" height="44" fill="{INK}" opacity="0.82"/></g>')
    o.append(f'<rect x="{x}" y="{y+depth}" width="{w}" height="{h}" rx="14" fill="none" stroke="{INK}" stroke-width="7"/>')
    o.append(f'<rect x="{x+14}" y="{y+depth+10}" width="{w-28}" height="12" rx="6" fill="#fff" opacity="0.35"/>')
    o.append(icon(x + w / 2, y + depth + 70))
    o.append(text(x + w / 2, y + depth + 150, title, 38, FONT, "#fff", "middle", INK, 8))
    o.append(text(x + w / 2, y + depth + h - 13, sponsor, 22, "Rubik", "#ffe14d", "middle", weight=900, ls=1))
    if badge:
        o.append(f'<circle cx="{x+w-12}" cy="{y+depth+4}" r="30" fill="#ff2d2d" stroke="{INK}" stroke-width="6"/>'
                 + text(x + w - 12, y + depth + 18, badge, 38, FONT, "#fff", "middle"))
    return "".join(o)


def ic_album(x, y):
    return (f'<g transform="translate({x},{y})"><rect x="-44" y="-36" width="50" height="66" rx="8" fill="#fff" stroke="{INK}" stroke-width="6" transform="rotate(-12)"/>'
            f'<rect x="-14" y="-40" width="54" height="70" rx="8" fill="#ffd23f" stroke="{INK}" stroke-width="6" transform="rotate(8)"/>'
            f'<circle cx="14" cy="-8" r="13" fill="#a8744c" stroke="{INK}" stroke-width="5" transform="rotate(8)"/>'
            f'<path d="M -2 22 Q 14 6 32 22" fill="#e4002b" stroke="{INK}" stroke-width="5" transform="rotate(8)"/></g>')


def ic_up(x, y):
    return (f'<g transform="translate({x},{y})"><path d="M 0 -46 L 38 0 L 16 0 L 16 38 L -16 38 L -16 0 L -38 0 Z" fill="#46c33b" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
            f'<path d="M -6 -30 L -24 -8" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity="0.6"/></g>')


def ic_map(x, y):
    return (f'<g transform="translate({x},{y})"><path d="M -32 38 L -32 -10 L -6 -10 L -6 38 Z M -4 38 L -4 -26 L 22 -26 L 22 38 Z" fill="#fff" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
            f'<path d="M 26 38 L 26 -40 L 50 -40 L 50 38 Z" fill="#ffd23f" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
            f'<path d="M -40 38 L 56 38" stroke="{INK}" stroke-width="7" stroke-linecap="round"/></g>')


def ic_whistle(x, y):
    return (f'<g transform="translate({x},{y})"><path d="M -40 -12 L 10 -12 Q 40 -12 40 14 Q 40 40 12 40 Q -14 40 -16 14 L -40 14 Z" fill="#d8dde4" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
            f'<circle cx="12" cy="14" r="10" fill="{INK}"/><path d="M -2 -12 Q 2 -40 34 -36" stroke="#ffd23f" stroke-width="7" fill="none" stroke-linecap="round"/></g>')


def nav_boards(y, active=None, badges=(None, "3", None, None), novo=True):
    o = []
    # faixa de grama da beira do campo
    o.append(f'<rect x="0" y="{y+70}" width="{W}" height="{H-y}" fill="#3f9b3a"/>')
    for i in range(0, W, 60):
        o.append(f'<rect x="{i}" y="{y+70}" width="30" height="{H-y}" fill="#4fb048"/>')
    o.append(f'<rect x="0" y="{y+66}" width="{W}" height="10" fill="#fff" opacity="0.9"/>')
    boards = [("ÁLBUM", "#27b05a", "FIGURINHAS DO ZÉ", ic_album), ("MELHORIAS", "#ff8a1f", "OFICINA DO JUCA", ic_up),
              ("ESTÁGIOS", "#2f7ff2", "VIAÇÃO OLHEIRO", ic_map), ("AJUSTES", "#e8394d", "APITO DE OURO", ic_whistle)]
    bw, gap = 238, 16
    x0 = (W - 4 * bw - 3 * gap) / 2
    for i, (t, c, sp, ic) in enumerate(boards):
        bx = x0 + i * (bw + gap)
        by = y + (-18 if active == i else 0)
        o.append(ad_board(bx, by, bw, 210, c, t, sp, ic, badges[i]))
        if active == i:
            o.append(f'<path d="M {bx+bw/2-18} {by-10} L {bx+bw/2+18} {by-10} L {bx+bw/2} {by+14} Z" fill="#ffd23f" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    if novo:
        o.append(f'<g transform="translate({x0+40},{y+20}) rotate(-12)">' + pill(-62, -26, 124, 50, "#ffd23f", 5, 5)
                 + text(0, 12, "NOVA!", 32, FONT, INK, "middle") + '</g>')
    return "".join(o)


def ball_bag(x, y, frac):
    o = [shadow(x, y + 100, 120, 0.35)]
    r = 104
    a = -math.pi / 2 + 2 * math.pi * frac
    ex, ey = x + r * math.cos(a), y + r * math.sin(a)
    o.append(f'<circle cx="{x}" cy="{y+8}" r="{r+14}" fill="{INK}"/>')
    o.append(f'<circle cx="{x}" cy="{y}" r="{r+14}" fill="#ffffff" stroke="{INK}" stroke-width="7"/>')
    o.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#2f7d32"/>')
    o.append(f'<path d="M {x} {y-r} A {r} {r} 0 {1 if frac>0.5 else 0} 1 {ex:.1f} {ey:.1f}" stroke="#ffd23f" stroke-width="20" fill="none" stroke-linecap="round"/>')
    # saco de rede com bolas
    o.append(f'<path d="M {x-70} {y-10} Q {x-80} {y+70} {x} {y+78} Q {x+80} {y+70} {x+70} {y-10} Z" fill="#1b4d1d" stroke="{INK}" stroke-width="6"/>')
    for (bx, by) in ((x - 38, y + 4), (x + 2, y - 8), (x + 40, y + 6), (x - 18, y + 40), (x + 22, y + 42)):
        o.append(ball(bx, by, 25, 4))
    o.append(f'<path d="M {x-70} {y-10} Q {x-80} {y+70} {x} {y+78} Q {x+80} {y+70} {x+70} {y-10}" fill="none" stroke="#d8f0c8" stroke-width="3" stroke-dasharray="9 7"/>')
    o.append(f'<path d="M {x-74} {y-12} Q {x} {y-40} {x+74} {y-12}" stroke="#c99a5b" stroke-width="10" fill="none" stroke-linecap="round"/>')
    o.append(f'<g transform="translate({x+92},{y-80}) rotate(14)">' + pill(-46, -24, 92, 48, "#ff4d2e", 5, 5)
             + text(0, 12, "TOQUE", 26, FONT, "#fff", "middle", INK, 5) + '</g>')
    return "".join(o)


def capacity(x, y):
    o = [f'<g transform="translate({x},{y})">' + pill(0, 0, 220, 76, "#3b2314", 6, 7)]
    o.append(f'<g transform="translate(46,58) scale(0.32)">' + player("leo", 0, 0, 1, "stand", sw=10) + '</g>')
    o.append(text(140, 54, "10/12", 44, FONT, "#ffe14d", "middle", INK, 7))
    o.append('</g>')
    return "".join(o)


def main_screen():
    defs = varzea_defs() + holo_defs() + halftone_defs("#000", 0.16, 9, "htB") + halftone_defs("#fff", 0.10, 14, "htSky")
    b = [varzea_scene(sw=7, field_top=560, field_bot=1720)]
    b.append(f'<rect width="{W}" height="560" fill="url(#htSky)"/>')
    b.append(dog(140, 730, 0.62))
    b.append(field_cast(7))
    b.append(dragged_leo(430, 1150, sw=7))
    b.append(f'<path d="M 1080 640 Q 1010 650 990 690" stroke="#ffe680" stroke-width="12" fill="none" opacity="0.5" stroke-linecap="round"/>')
    b.append(ball(975, 700, 30, 5, gold=True))
    for (cx_, cy_, r_, t) in ((300, 760, 24, 0.6), (330, 560, 22, 0.9), (320, 330, 22, 1.0)):
        b.append(coin(cx_, cy_, r_, 5, t))
    b.append(floater(250, 720, "+128", 64))
    b.append(floater(860, 690, "+64", 48, rot=5))
    b.append(f'<rect width="{W}" height="{H}" fill="url(#vignette)"/>')
    b.append(hud())
    b.append(yellow_card_toast(110, 340))
    b.append(capacity(40, 1560))
    b.append(nav_boards(1662))
    b.append(ball_bag(900, 1540, 0.62))
    return svg_doc("".join(b), defs)


# ==========================================================================
# Álbum (direção B): álbum da Copa moderno, brilhante
# ==========================================================================

def sunburst(cx, cy, r, c1, c2, n=18):
    o = [f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{c1}"/>']
    for i in range(n):
        a0 = 2 * math.pi * i / n
        a1 = a0 + math.pi / n
        o.append(f'<path d="M {cx} {cy} L {cx+r*math.cos(a0):.1f} {cy+r*math.sin(a0):.1f} L {cx+r*math.cos(a1):.1f} {cy+r*math.sin(a1):.1f} Z" fill="{c2}"/>')
    return "".join(o)


def sticker_b(x, y, w, h, slot):
    key, tier, ovr, pos, nome, owned = slot
    o = []
    cx = x + w / 2
    if not owned:
        o.append(f'<rect x="{x}" y="{y+8}" width="{w}" height="{h}" rx="20" fill="#7a2f12" opacity="0.35"/>')
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="#ffe2c4" stroke="#c4622d" stroke-width="5" stroke-dasharray="14 9"/>')
        o.append(bust(key, x + 14, y + 14, w - 28, h - 84, sw=7, silhouette="#3b2a5c"))
        o.append(text(cx, y + h * 0.46, "?", 120, FONT, "#ffffff", "middle", INK, 10))
        o.append(text(cx, y + h - 24, f"Nº {tier}", 34, FONT, "#c4622d", "middle"))
        return "".join(o)
    new = key == NEW
    o.append(f'<rect x="{x+4}" y="{y+12}" width="{w}" height="{h}" rx="20" fill="{INK}"/>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="20" fill="{"url(#holo)" if new else "#ffffff"}" stroke="{INK}" stroke-width="7"/>')
    px, py, pw, ph = x + 12, y + 12, w - 24, h - 82
    cid = uid("sb")
    o.append(f'<clipPath id="{cid}"><rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="12"/></clipPath>')
    o.append(f'<g clip-path="url(#{cid})">' + sunburst(px + pw / 2, py + ph * 0.55, 260, "#ff8a3d", "#ffb347") +
             f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" fill="url(#htB)"/>' + '</g>')
    if new:
        o.append(f'<g clip-path="url(#{cid})"><rect x="{px}" y="{py}" width="{pw}" height="{ph}" fill="url(#holo)" opacity="0.45"/>'
                 f'<path d="M {px-20} {py+ph} L {px+pw*0.55} {py} L {px+pw*0.85} {py} L {px+pw*0.1} {py+ph}" fill="#fff" opacity="0.2"/></g>')
    o.append(bust(key, px, py, pw, ph, sw=7))
    o.append(f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="12" fill="none" stroke="{INK}" stroke-width="5"/>')
    # fita do nome
    o.append(f'<path d="M {x+4} {y+h-74} L {x+w-4} {y+h-74} L {x+w-14} {y+h-14} L {x+14} {y+h-14} Z" fill="#2f7ff2" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    fs = 32 if len(nome) <= 9 else 25
    o.append(text(cx, y + h - 31, nome, fs, FONT, "#ffffff", "middle", INK, 6))
    # OVR em escudo
    o.append(f'<g transform="translate({x+42},{y+46})"><path d="M -32 -34 L 32 -34 L 32 8 Q 32 30 0 42 Q -32 30 -32 8 Z" fill="#ffd23f" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
             + text(0, 14, str(ovr), 38, FONT, INK, "middle") + '</g>')
    o.append(f'<g transform="translate({x+w-46},{y+36})">' + pill(-34, -20, 68, 40, "#e8394d", 4, 4) + text(0, 12, pos, 26, FONT, "#fff", "middle", INK, 4) + '</g>')
    if new:
        o.append(starburst(x + w - 16, y + h - 108, 46, "#e4002b", "NOVA!"))
    return "".join(o)


def starburst(x, y, r, col, label):
    pts = []
    for i in range(24):
        rr = r if i % 2 == 0 else r * 0.74
        a = math.pi * 2 * i / 24
        pts.append(f"{x+rr*math.cos(a):.1f},{y+rr*math.sin(a):.1f}")
    return (f'<g transform="rotate(-12 {x} {y})"><polygon points="{" ".join(pts)}" fill="{col}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
            + text(x, y + 10, label, 28, FONT, "#fff", "middle", INK, 5) + '</g>')


def album_screen():
    defs = holo_defs() + halftone_defs("#000", 0.13, 9, "htB") + halftone_defs("#fff", 0.16, 16, "htPage") + varzea_defs()
    b = []
    b.append(f'<rect width="{W}" height="{H}" fill="#ff7a3d"/>')
    for i in range(-10, 30):
        b.append(f'<path d="M {i*90} 0 L {i*90+60} 0 L {i*90-700} {H} L {i*90-760} {H} Z" fill="#ff8f4f"/>')
    b.append(f'<rect width="{W}" height="{H}" fill="url(#htPage)"/>')
    # cabeçalho
    b.append(text(60, 132, "ÁLBUM", 110, FONT, "#ffe14d", "start", INK, 14))
    b.append(text(64, 196, "da pelada ao rei", 40, "Rubik", "#fff", "start", INK, 7, weight=900))
    # anel de progresso
    cx, cy, r = 920, 140, 92
    frac = 8 / 30
    a = -math.pi / 2 + 2 * math.pi * frac
    b.append(f'<circle cx="{cx}" cy="{cy+8}" r="{r+14}" fill="{INK}"/>')
    b.append(f'<circle cx="{cx}" cy="{cy}" r="{r+14}" fill="#ffffff" stroke="{INK}" stroke-width="7"/>')
    b.append(f'<circle cx="{cx}" cy="{cy}" r="{r-6}" fill="none" stroke="#ffd9c2" stroke-width="22"/>')
    b.append(f'<path d="M {cx} {cy-r+6} A {r-6} {r-6} 0 0 1 {cx+(r-6)*math.cos(a):.1f} {cy+(r-6)*math.sin(a):.1f}" stroke="#46c33b" stroke-width="22" fill="none" stroke-linecap="round"/>')
    b.append(text(cx, cy + 16, "8/30", 52, FONT, INK, "middle"))
    b.append(text(cx, cy + 52, "COLADAS", 22, "Rubik", "#7a2f12", "middle", weight=900))
    # abas de estágio em pílula
    tabs = [("VÁRZEA 8/10", "#ffd23f", True), ("ESTÁDIO", "#9b9b9b", False), ("NOITE", "#9b9b9b", False)]
    tx = 50
    for lab, col, on in tabs:
        tw = 300 if on else 250
        b.append(pill(tx, 250, tw, 78, col, 6, 8))
        b.append(text(tx + tw / 2 + (0 if on else 30), 304, lab, 40, FONT, INK if on else "#ffffff", "middle", None if on else INK, 0 if on else 6))
        if not on:
            b.append(f'<g transform="translate({tx+40},{290})"><rect x="-16" y="-6" width="32" height="26" rx="5" fill="#fff" stroke="{INK}" stroke-width="4"/>'
                     f'<path d="M -10 -6 L -10 -14 Q 0 -26 10 -14 L 10 -6" stroke="{INK}" stroke-width="4" fill="none"/></g>')
        tx += tw + 22
    # grade
    gx0, gy0, sw_, sh_, gap = 46, 366, 232, 290, 18
    slots = [("emblem",)] + SLOTS + [("team",)]
    for i, sl in enumerate(slots):
        x = gx0 + (i % 4) * (sw_ + gap)
        y = gy0 + (i // 4) * (sh_ + gap)
        if sl[0] == "emblem":
            b.append(f'<rect x="{x+4}" y="{y+12}" width="{sw_}" height="{sh_}" rx="20" fill="{INK}"/>')
            b.append(f'<rect x="{x}" y="{y}" width="{sw_}" height="{sh_}" rx="20" fill="url(#foil)" stroke="{INK}" stroke-width="7"/>')
            b.append(f'<rect x="{x}" y="{y}" width="{sw_}" height="{sh_}" rx="20" fill="url(#holo)" opacity="0.25"/>')
            b.append(emblem(x + sw_ / 2, y + sh_ / 2 - 8, 1.1))
            b.append(sparkle(x + 40, y + 40, 18) + sparkle(x + sw_ - 34, y + sh_ - 60, 14))
        elif sl[0] == "team":
            b.append(f'<rect x="{x}" y="{y+8}" width="{sw_}" height="{sh_}" rx="20" fill="#7a2f12" opacity="0.35"/>')
            b.append(f'<rect x="{x}" y="{y}" width="{sw_}" height="{sh_}" rx="20" fill="#ffe2c4" stroke="#c4622d" stroke-width="5" stroke-dasharray="14 9"/>')
            b.append(text(x + sw_ / 2, y + 128, "FOTO DO", 40, FONT, "#c4622d", "middle"))
            b.append(text(x + sw_ / 2, y + 172, "TIME", 40, FONT, "#c4622d", "middle"))
            b.append(text(x + sw_ / 2, y + 230, "complete a Várzea", 21, "Rubik", "#a5532a", "middle", weight=700))
        else:
            b.append(sticker_b(x, y, sw_, sh_, sl))
    # card aberto
    py0 = 1310
    b.append(pill(46, py0, 988, 300, "#fff8e1", 7, 12).replace(f'rx="150.0"', 'rx="34"'))
    b.append(f'<g transform="translate(104,{py0+24})"><rect x="0" y="0" width="190" height="250" rx="16" fill="url(#holo)" stroke="{INK}" stroke-width="6"/>'
             + bust("fred", 12, 12, 166, 226, sw=7) + f'<rect x="12" y="12" width="166" height="226" rx="10" fill="none" stroke="{INK}" stroke-width="4"/></g>')
    b.append(text(330, py0 + 78, "FRED", 64, FONT, "#2f7ff2", "start", INK, 0))
    b.append(text(520, py0 + 76, "OVR 75 · CA", 40, FONT, "#e8394d", "start"))
    for i, (lab, val) in enumerate((("JOGOS", "823"), ("GOLS", "413"), ("SELEÇÃO", "39/18"))):
        bx = 330 + i * 225
        b.append(f'<rect x="{bx}" y="{py0+100}" width="205" height="76" rx="14" fill="#ffe2c4" stroke="{INK}" stroke-width="4"/>')
        b.append(text(bx + 102, py0 + 132, lab, 22, "Rubik", "#a5532a", "middle", weight=900))
        b.append(text(bx + 102, py0 + 168, val, 38, FONT, INK, "middle"))
    b.append(text(330, py0 + 222, "Fez um gol 3,17 s depois do pontapé inicial,", 29, "Rubik", "#3b2314", "start", weight=700))
    b.append(text(330, py0 + 258, "um dos mais rápidos da história.", 29, "Rubik", "#3b2314", "start", weight=700))
    b.append(nav_boards(1640, active=0, novo=False))
    return svg_doc("".join(b), defs)


if __name__ == "__main__":
    open("out/b_principal.svg", "w").write(main_screen())
    open("out/b_album.svg", "w").write(album_screen())
