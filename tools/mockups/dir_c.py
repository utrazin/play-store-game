"""Direção C: Transmissão de TV + Camisa.

Interface com cara de transmissão esportiva: placar no canto como na TV, faixa de
notícias correndo, tipografia de número de camisa. A barra de baixo é o varal da
várzea: cada botão é uma camisa pendurada, de costas, com nome e número.
"""
import math
from lib import *
from album import SLOTS, NEW, bust, halftone_defs, holo_defs, emblem

COND = "Saira Extra Condensed"
NAVY = "#14213d"


def jersey_num(x, y, s, size, fill="#ffffff", inner="#ff7a1a", outer=INK, anchor="middle", font="Anton"):
    """Número com contorno duplo, como número de camisa."""
    return (text(x, y, s, size, font, outer, anchor, outer, size * 0.2)
            + text(x, y, s, size, font, fill, anchor, inner, size * 0.09))


def slant(x, y, w, h, fill, k=18, stroke=INK, sw=5):
    return (f'<path d="M {x+k} {y} L {x+w} {y} L {x+w-k} {y+h} L {x} {y+h} Z" fill="{fill}" '
            f'stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"/>')


def scorebug():
    o = []
    y = 56
    o.append(f'<path d="M 30 {y+10} L 1050 {y+10} L 1030 {y+180} L 10 {y+180} Z" fill="{INK}" opacity="0.5"/>')
    o.append(slant(24, y, 1020, 166, NAVY, k=26, sw=7))
    # faixa do estágio
    o.append(slant(24, y, 300, 70, "#ff6a1a", k=26, sw=6))
    o.append(text(170, y + 56, "VÁRZEA", 56, COND, "#ffffff", "middle", weight=900, italic=True, ls=2))
    # ao vivo
    o.append(f'<circle cx="368" cy="{y+36}" r="12" fill="#ff2d2d"/><circle cx="368" cy="{y+36}" r="20" fill="#ff2d2d" opacity="0.3"/>')
    o.append(text(392, y + 50, "AO VIVO", 38, COND, "#ffffff", "start", weight=900, italic=True, ls=3))
    # em campo
    o.append(slant(770, y, 274, 70, "#22314f", k=26, sw=6))
    o.append(text(806, y + 50, "CAMPO", 34, COND, "#9fb3d9", "start", weight=800, italic=True, ls=2))
    o.append(text(1010, y + 52, "10/12", 44, COND, "#ffd23f", "end", weight=900, italic=True))
    # cachê grande em número de camisa
    o.append(coin(92, y + 118, 40, 6))
    o.append(jersey_num(150, y + 152, "48.720", 92, anchor="start"))
    o.append(slant(640, y + 82, 380, 72, "#1fa34a", k=20, sw=6))
    o.append(text(830, y + 136, "+1.240 POR SEG", 48, COND, "#ffffff", "middle", weight=900, italic=True, ls=1))
    return "".join(o)


def ticker(y):
    o = [f'<rect x="0" y="{y}" width="{W}" height="52" fill="#ffd23f" stroke="{INK}" stroke-width="5"/>']
    o.append(slant(-30, y, 230, 52, "#e4002b", k=18, sw=5))
    o.append(text(90, y + 39, "PLANTÃO", 36, COND, "#fff", "middle", weight=900, italic=True, ls=2))
    o.append(text(220, y + 39, "FRED ENTROU NO ÁLBUM  •  BOLA DE OURO ROLANDO NO CAMPO  •  OLHEIRO CHEGANDO", 34, COND, NAVY, "start", weight=900, italic=True, ls=1))
    return "".join(o)


def shirt(cx, top, w, col, name, num, rot=0, num_icon=None, active=False, badge=None, trim="#ffffff", stripes=None):
    h = w * 0.92
    o = [f'<g transform="rotate({rot} {cx} {top})">']
    x0 = cx - w / 2
    body = (f'M {cx-w*0.2} {top} Q {cx} {top+w*0.08} {cx+w*0.2} {top} L {cx+w*0.5} {top+w*0.1} L {cx+w*0.58} {top+w*0.36} '
            f'L {cx+w*0.4} {top+w*0.42} L {cx+w*0.38} {top+h} L {cx-w*0.38} {top+h} L {cx-w*0.4} {top+w*0.42} '
            f'L {cx-w*0.58} {top+w*0.36} L {cx-w*0.5} {top+w*0.1} Z')
    o.append(f'<path d="{body}" fill="{INK}" transform="translate(6,10)" opacity="0.6"/>')
    cid = uid("sh")
    o.append(f'<clipPath id="{cid}"><path d="{body}"/></clipPath>')
    o.append(f'<path d="{body}" fill="{col}"/>')
    o.append(f'<g clip-path="url(#{cid})">')
    if stripes:
        for i, xx in enumerate(range(int(x0 - 20), int(x0 + w + 20), 26)):
            if i % 2:
                o.append(f'<rect x="{xx}" y="{top}" width="13" height="{h+20}" fill="{stripes}"/>')
    o.append(f'<rect x="{cx+w*0.1}" y="{top}" width="{w}" height="{h+20}" fill="#000" opacity="0.12"/>')
    # dobras de varal
    o.append(f'<path d="M {cx-w*0.3} {top+h*0.3} Q {cx-w*0.25} {top+h*0.6} {cx-w*0.32} {top+h}" stroke="#000" stroke-width="4" opacity="0.12" fill="none"/>')
    o.append('</g>')
    o.append(f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>')
    # punhos
    for s_ in (-1, 1):
        o.append(f'<path d="M {cx+s_*w*0.5} {top+w*0.1} L {cx+s_*w*0.58} {top+w*0.36}" stroke="{trim}" stroke-width="8"/>')
    # nome e número nas costas
    o.append(text(cx, top + w * 0.3, name, w * 0.15, COND, trim, "middle", INK, 6, weight=900, ls=2))
    if num_icon:
        o.append(num_icon(cx, top + w * 0.6))
    else:
        o.append(jersey_num(cx, top + w * 0.78, num, w * 0.42, fill=trim, inner=shade(col, 0.6)))
    # pregador
    for s_ in (-1, 1):
        px = cx + s_ * w * 0.3
        o.append(f'<rect x="{px-9}" y="{top-34}" width="18" height="52" rx="5" fill="#d9a25f" stroke="{INK}" stroke-width="4"/>'
                 f'<circle cx="{px}" cy="{top-12}" r="4" fill="#888" stroke="{INK}" stroke-width="2"/>')
    if badge:
        o.append(f'<circle cx="{cx+w*0.42}" cy="{top+w*0.12}" r="28" fill="#ff2d2d" stroke="{INK}" stroke-width="6"/>'
                 + text(cx + w * 0.42, top + w * 0.12 + 13, badge, 36, "Anton", "#fff", "middle"))
    o.append('</g>')
    if active:
        o.append(f'<path d="M {cx-60} {top+h+30} L {cx+60} {top+h+30}" stroke="#ffd23f" stroke-width="10" stroke-linecap="round"/>')
    return "".join(o)


def whistle_icon(x, y):
    return (f'<g transform="translate({x},{y+40}) rotate(-15)">'
            f'<rect x="-62" y="-16" width="56" height="26" rx="6" fill="#d8dde4" stroke="{INK}" stroke-width="6"/>'
            f'<circle cx="14" cy="4" r="34" fill="#d8dde4" stroke="{INK}" stroke-width="6"/>'
            f'<rect x="-10" y="-34" width="34" height="16" rx="4" fill="#d8dde4" stroke="{INK}" stroke-width="5"/>'
            f'<ellipse cx="4" cy="-8" rx="12" ry="6" fill="#fff" opacity="0.8"/>'
            f'<circle cx="46" cy="-22" r="10" fill="none" stroke="#ffd23f" stroke-width="5"/>'
            f'<path d="M 54 -16 Q 80 10 70 50" stroke="#ffd23f" stroke-width="5" fill="none"/></g>')


def varal_nav(y, active=None, novo=True):
    o = []
    o.append(f'<rect x="0" y="{y-40}" width="{W}" height="{H-y+40}" fill="url(#navfade)"/>')
    o.append(f'<path d="M -20 {y} Q 540 {y+60} 1100 {y}" stroke="{INK}" stroke-width="10" fill="none"/>')
    o.append(f'<path d="M -20 {y} Q 540 {y+60} 1100 {y}" stroke="#e8d5b0" stroke-width="4" fill="none"/>')
    items = [("ÁLBUM", "8", "#ffd23f", "#1d7f3a", None, "NOVA"),
             ("MELHORIAS", "3", "#ff6a1a", "#ffffff", None, None),
             ("ESTÁGIOS", "1", "#2f7ff2", "#ffffff", None, None),
             ("AJUSTES", "", "#e8394d", "#ffffff", whistle_icon, None)]
    xs = (140, 405, 675, 940)
    rots = (-4, 3, -2, 4)
    for i, (nm, num, col, trim, ic, bd) in enumerate(items):
        cx = xs[i]
        t = y + 60 * (1 - ((cx - 540) / 560) ** 2) * 0.98 + 4
        o.append(shirt(cx, t, 232, col, nm, num, rots[i], num_icon=ic, active=(active == i), trim=trim if i == 0 else "#ffffff",
                       stripes=("#ffe680" if i == 0 else None)))
    if novo:
        o.append(f'<g transform="translate(70,{y+40}) rotate(-12)">' + slant(-70, -26, 140, 52, "#e4002b", 14, sw=5)
                 + text(0, 14, "NOVA", 36, COND, "#fff", "middle", weight=900, italic=True, ls=2) + '</g>')
    return "".join(o)


def lower_float(x, y, s, size=56, col="#ffd23f"):
    return f'<g transform="skewX(-8)">' + text(x + y * 0.14, y, s, size, COND, col, "middle", INK, size * 0.16, weight=900, italic=False) + '</g>'


def main_screen():
    defs = (varzea_defs() + holo_defs()
            + '<linearGradient id="navfade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1a0b05" stop-opacity="0"/>'
              '<stop offset="0.35" stop-color="#1a0b05" stop-opacity="0.55"/><stop offset="1" stop-color="#1a0b05" stop-opacity="0.85"/></linearGradient>')
    b = [varzea_scene(sw=6, field_top=560, field_bot=1920)]
    b.append(dog(140, 730, 0.62))
    b.append(field_cast(6))
    b.append(dragged_leo(430, 1150))
    b.append(f'<path d="M 1080 640 Q 1010 650 990 690" stroke="#ffe680" stroke-width="12" fill="none" opacity="0.5" stroke-linecap="round"/>')
    b.append(ball(975, 700, 30, 5, gold=True))
    for (cx_, cy_, r_, t) in ((290, 760, 22, 0.6), (240, 560, 20, 0.9), (170, 380, 18, 1.0)):
        b.append(coin(cx_, cy_, r_, 4, t))
    b.append(lower_float(250, 720, "+128", 64))
    b.append(lower_float(860, 690, "+64", 48))
    # kombi com barra de progresso de LED
    b.append(kombi(840, 1560, 0.78, top="#f4efe2", bottom="#ff6a1a", label="OLHEIRO", label_font=COND))
    b.append(f'<g transform="translate(720,1236)">' + slant(0, 0, 260, 56, NAVY, 16, sw=5)
             + f'<rect x="22" y="14" width="{216*0.7}" height="28" fill="#1fa34a"/><rect x="22" y="14" width="216" height="28" fill="none" stroke="#9fb3d9" stroke-width="3"/>'
             + text(130, 40, "PRÓXIMO 0:03", 28, COND, "#fff", "middle", INK, 4, weight=900, italic=True) + '</g>')
    b.append(text(870, 1330, "toque pra acelerar", 30, COND, "#fff", "middle", INK, 6, weight=800, italic=True))
    b.append(f'<rect width="{W}" height="{H}" fill="url(#vignette)"/>')
    b.append(scorebug())
    b.append(ticker(236))
    b.append(varal_nav(1632))
    return svg_doc("".join(b), defs)


# ==========================================================================
# Álbum (direção C): coleção de cards de transmissão, moldura de bronze
# ==========================================================================

def card_c(x, y, w, h, slot):
    key, tier, ovr, pos, nome, owned = slot
    k = 26
    shape = f'M {x+k} {y} L {x+w} {y} L {x+w} {y+h-k} L {x+w-k} {y+h} L {x} {y+h} L {x} {y+k} Z'
    o = [f'<path d="{shape}" fill="#000" opacity="0.45" transform="translate(6,10)"/>']
    cid = uid("cc")
    o.append(f'<clipPath id="{cid}"><path d="{shape}"/></clipPath>')
    if not owned:
        o.append(f'<path d="{shape}" fill="#24130c" stroke="#5a3a26" stroke-width="5" stroke-dasharray="12 8"/>')
        o.append(bust(key, x + 10, y + 10, w - 20, h - 80, sw=6, silhouette="#3d2418"))
        o.append(text(x + w / 2, y + h * 0.48, "?", 110, "Anton", "#ff8a3d", "middle", INK, 8))
        o.append(text(x + w / 2, y + h - 26, f"#{tier:02d}", 40, COND, "#8a5a3c", "middle", weight=900, italic=True))
        return "".join(o)
    new = key == NEW
    o.append(f'<path d="{shape}" fill="url(#bronze)"/>')
    o.append(f'<g clip-path="url(#{cid})">')
    o.append(f'<rect x="{x+10}" y="{y+10}" width="{w-20}" height="{h-20}" fill="#2a160d"/>')
    o.append(f'<path d="M {x} {y+h*0.15} L {x+w} {y-h*0.2} L {x+w} {y+h*0.3} L {x} {y+h*0.65} Z" fill="#ff6a1a" opacity="0.35"/>')
    o.append(f'<path d="M {x} {y+h*0.7} L {x+w} {y+h*0.35} L {x+w} {y+h*0.45} L {x} {y+h*0.8} Z" fill="#ffd23f" opacity="0.18"/>')
    if new:
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="url(#holo)" opacity="0.35"/>')
    o.append(bust(key, x + 34, y + 34, w - 44, h - 104, sw=6))
    o.append(f'<rect x="{x}" y="{y+h-78}" width="{w}" height="78" fill="{NAVY}"/>')
    o.append(f'<rect x="{x}" y="{y+h-82}" width="{w}" height="6" fill="#ff6a1a"/>')
    o.append('</g>')
    o.append(f'<path d="{shape}" fill="none" stroke="{INK}" stroke-width="5"/>')
    fs = 36 if len(nome) <= 9 else 30
    o.append(text(x + w / 2, y + h - 30, nome, fs, COND, "#ffffff", "middle", weight=900, italic=True, ls=1))
    o.append(f'<path d="M {x+5} {y+28} L {x+28} {y+5} L {x+92} {y+5} L {x+92} {y+118} L {x+5} {y+118} Z" fill="{NAVY}" opacity="0.92"/>')
    o.append(jersey_num(x + 18, y + 74, str(ovr), 58, anchor="start"))
    o.append(text(x + 20, y + 106, pos, 30, COND, "#ffd23f", "start", INK, 5, weight=900, italic=True))
    if new:
        o.append(f'<g transform="translate({x+w-8},{y+30})">' + slant(-108, -22, 110, 44, "#e4002b", 12, sw=4)
                 + text(-53, 12, "NOVO", 32, COND, "#fff", "middle", weight=900, italic=True, ls=2) + '</g>')
    return "".join(o)


def album_screen():
    defs = (holo_defs() + halftone_defs("#fff", 0.05, 14, "htC")
            + '<linearGradient id="bronze" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f0b27a"/>'
              '<stop offset="0.4" stop-color="#b8693a"/><stop offset="0.6" stop-color="#ffd2a6"/><stop offset="1" stop-color="#8a4a24"/></linearGradient>'
            + '<linearGradient id="bgC" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3a1a0e"/><stop offset="1" stop-color="#120804"/></linearGradient>'
            + '<linearGradient id="navfade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#120804" stop-opacity="0"/>'
              '<stop offset="0.35" stop-color="#120804" stop-opacity="0.7"/><stop offset="1" stop-color="#120804" stop-opacity="0.95"/></linearGradient>'
            + varzea_defs())
    b = [f'<rect width="{W}" height="{H}" fill="url(#bgC)"/>']
    for i in range(-6, 20):
        b.append(f'<path d="M {i*120} 0 L {i*120+50} 0 L {i*120-450} {H} L {i*120-500} {H} Z" fill="#ff6a1a" opacity="0.05"/>')
    b.append(f'<rect width="{W}" height="{H}" fill="url(#htC)"/>')
    # cabeçalho estilo TV
    b.append(slant(24, 60, 600, 84, "#ff6a1a", 30, sw=7))
    b.append(text(60, 126, "COLEÇÃO", 72, COND, "#ffffff", "start", weight=900, italic=True, ls=3))
    b.append(slant(24, 150, 470, 64, NAVY, 24, sw=6))
    b.append(text(60, 198, "DA PELADA AO REI", 40, COND, "#9fb3d9", "start", weight=900, italic=True, ls=3))
    b.append(jersey_num(1040, 190, "8/30", 132, anchor="end"))
    b.append(text(1036, 230, "FIGURINHAS", 34, COND, "#ffd23f", "end", weight=900, italic=True, ls=3))
    # abas de estágio
    tabs = [("1 · VÁRZEA", "8/10", "#ff6a1a", True), ("2 · ESTÁDIO", "", "#22314f", False), ("3 · NOITE", "", "#22314f", False)]
    for i, (lab, cnt, col, on) in enumerate(tabs):
        tx = 24 + i * 345
        b.append(slant(tx, 262, 330, 70, col, 22, sw=6))
        b.append(text(tx + 40, 312, lab, 40, COND, "#ffffff" if on else "#7f8fb0", "start", weight=900, italic=True, ls=1))
        if cnt:
            b.append(text(tx + 300, 312, cnt, 36, COND, NAVY, "end", weight=900, italic=True))
        else:
            b.append(f'<g transform="translate({tx+288},{290})"><rect x="-14" y="-4" width="28" height="22" rx="4" fill="#7f8fb0"/>'
                     f'<path d="M -8 -4 L -8 -11 Q 0 -21 8 -11 L 8 -4" stroke="#7f8fb0" stroke-width="4" fill="none"/></g>')
    # barra de progresso do estágio
    b.append(f'<rect x="24" y="352" width="1032" height="16" fill="#2a160d" stroke="{INK}" stroke-width="3"/>')
    b.append(f'<rect x="24" y="352" width="{1032*0.8}" height="16" fill="#ffd23f"/>')
    # grade
    gx0, gy0, cw, chh, gap = 30, 400, 238, 292, 16
    slots = [("emblem",)] + SLOTS + [("team",)]
    for i, sl in enumerate(slots):
        x = gx0 + (i % 4) * (cw + gap)
        y = gy0 + (i // 4) * (chh + gap)
        if sl[0] == "emblem":
            k = 26
            shape = f'M {x+k} {y} L {x+cw} {y} L {x+cw} {y+chh-k} L {x+cw-k} {y+chh} L {x} {y+chh} L {x} {y+k} Z'
            b.append(f'<path d="{shape}" fill="url(#foil)" stroke="{INK}" stroke-width="5"/>')
            b.append(f'<path d="{shape}" fill="url(#holo)" opacity="0.2"/>')
            b.append(emblem(x + cw / 2, y + chh / 2 - 8, 1.1, font=COND))
        elif sl[0] == "team":
            k = 26
            shape = f'M {x+k} {y} L {x+cw} {y} L {x+cw} {y+chh-k} L {x+cw-k} {y+chh} L {x} {y+chh} L {x} {y+k} Z'
            b.append(f'<path d="{shape}" fill="#24130c" stroke="#5a3a26" stroke-width="5" stroke-dasharray="12 8"/>')
            b.append(text(x + cw / 2, y + 126, "FOTO DO", 46, COND, "#8a5a3c", "middle", weight=900, italic=True))
            b.append(text(x + cw / 2, y + 172, "TIME", 46, COND, "#8a5a3c", "middle", weight=900, italic=True))
            b.append(text(x + cw / 2, y + 224, "complete a Várzea", 26, COND, "#8a5a3c", "middle", weight=800))
        else:
            b.append(card_c(x, y, cw, chh, sl))
    # lower third com o card aberto
    py0 = 1336
    b.append(slant(24, py0, 1032, 230, NAVY, 30, sw=7))
    b.append(slant(24, py0 - 6, 330, 62, "#ff6a1a", 22, sw=6))
    b.append(text(60, py0 + 40, "FRED · CA", 48, COND, "#ffffff", "start", weight=900, italic=True, ls=2))
    b.append(jersey_num(1020, py0 + 92, "75", 96, anchor="end"))
    for i, (lab, val) in enumerate((("JOGOS", "823"), ("GOLS", "413"), ("SELEÇÃO", "39/18"))):
        bx = 70 + i * 210
        b.append(text(bx, py0 + 104, lab, 28, COND, "#9fb3d9", "start", weight=800, ls=2))
        b.append(text(bx, py0 + 150, val, 52, COND, "#ffffff", "start", weight=900, italic=True))
    b.append(text(70, py0 + 200, "Fez um gol 3,17 s depois do pontapé inicial, um dos mais rápidos da história.", 30, COND, "#ffd23f", "start", weight=800))
    b.append(varal_nav(1632, active=0, novo=False))
    return svg_doc("".join(b), defs)


if __name__ == "__main__":
    open("out/c_principal.svg", "w").write(main_screen())
    open("out/c_album.svg", "w").write(album_screen())
