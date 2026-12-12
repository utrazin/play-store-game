"""Direção A: Prancheta do Professor.

UI feita de objetos reais da beira do campo: placar eletrônico de LED no topo,
placa de substituição para a lotação do campo e a prancheta tática (madeira,
presilha de metal e quadro verde com giz) como barra inferior.
"""
from lib import *

CH = "#f6f1e4"  # giz


def chalk_icon(kind, x, y):
    def S(w=7):
        return f'stroke="{CH}" stroke-width="{w}" fill="none" stroke-linecap="round" stroke-linejoin="round"'
    s = S()
    if kind == "album":
        return (f'<g transform="translate({x},{y})"><path d="M -34 -26 L -2 -32 L -2 30 L -34 36 Z M 2 -32 L 34 -26 L 34 36 L 2 30" {s}/>'
                f'<path d="M -24 -12 L -12 -14 M -24 2 L -12 0 M 12 -14 L 24 -12" {S(5)}/></g>')
    if kind == "upgrades":
        return (f'<g transform="translate({x},{y})"><path d="M -30 30 Q -10 -10 22 -22" {s}/>'
                f'<path d="M 8 -30 L 24 -22 L 14 -6" {s}/><path d="M -36 -30 L -22 -16 M -22 -30 L -36 -16" {S(6)}/>'
                f'<circle cx="26" cy="24" r="11" {S(6)}/></g>')
    if kind == "estagios":
        return (f'<g transform="translate({x},{y})"><path d="M -34 30 L -34 -10 L -12 -10 L -12 30 M -10 30 L -10 -22 L 12 -22 L 12 30 M 14 30 L 14 -34 L 36 -34 L 36 30" {s}/>'
                f'<path d="M 25 -34 L 25 -48 L 40 -42 L 25 -38" {S(5)}/></g>')
    if kind == "ajustes":
        return (f'<g transform="translate({x},{y})"><path d="M -30 -6 L 16 -6 Q 36 -6 36 14 Q 36 34 14 34 Q -6 34 -8 14 L -30 14 Z" {s}/>'
                f'<circle cx="14" cy="14" r="7" {S(5)}/><path d="M -30 -6 L -40 -6 L -40 14 L -30 14" {S(5)}/>'
                f'<path d="M 10 -18 Q 14 -40 34 -36" {S(5)}/></g>')
    if kind == "contratar":
        # prancheta de contrato com a caneta assinando
        return (f'<g transform="translate({x},{y})"><path d="M -30 -34 L 22 -34 L 22 36 L -30 36 Z" {s}/>'
                f'<path d="M -20 -18 L 10 -18 M -20 -4 L 10 -4 M -20 10 L -2 10" {S(5)}/>'
                f'<path d="M 8 30 L 40 -8 L 48 0 L 16 38 L 6 40 Z" {S(6)}/></g>')
    if kind == "mapa":
        # mapa dobrado com o caminho tracejado até o X
        return (f'<g transform="translate({x},{y})"><path d="M -40 -26 L -14 -34 L 14 -24 L 40 -32 L 40 30 L 14 38 L -14 28 L -40 36 Z" {s}/>'
                f'<path d="M -14 -34 L -14 28 M 14 -24 L 14 38" {S(4)}/>'
                f'<path d="M -30 22 Q -20 0 -4 8 Q 10 14 18 -6" {S(5)} stroke-dasharray="7 7"/>'
                f'<path d="M 20 -20 L 32 -8 M 32 -20 L 20 -8" {S(6)}/></g>')
    if kind == "racha":
        # bola com os gomos e a trave atrás
        return (f'<g transform="translate({x},{y})"><path d="M -36 34 L -36 -26 L 36 -26 L 36 34" {S(6)}/>'
                f'<circle cx="0" cy="10" r="24" {s}/>'
                f'<path d="M 0 -2 L 11 6 L 7 19 L -7 19 L -11 6 Z" {S(5)}/></g>')
    if kind == "vestiario":
        # camisa pendurada no cabide
        return (f'<g transform="translate({x},{y})"><path d="M -6 -40 Q -6 -48 2 -48 Q 10 -48 10 -40 Q 10 -34 2 -30" {S(5)}/>'
                f'<path d="M -16 -26 L -40 -12 L -32 6 L -22 0 L -22 38 L 22 38 L 22 0 L 32 6 L 40 -12 L 16 -26 Q 0 -16 -16 -26 Z" {s}/>'
                f'<path d="M -2 4 L -2 22" {S(6)}/></g>')
    return ""


## Os 5 botões da barra de baixo do plano novo (etapa 5): x do centro, tipo do ícone e nome.
BOTOES_5 = [(150, "upgrades", "Melhorias"), (345, "contratar", "Contratar"), (540, "mapa", "Mapa"),
            (735, "racha", "Racha"), (930, "vestiario", "Vestiário")]


def scoreboard(x, y, w, h):
    o = []
    # suportes
    o.append(f'<rect x="{x+60}" y="{y-40}" width="14" height="44" fill="#5c5f66" stroke="{INK}" stroke-width="4"/>')
    o.append(f'<rect x="{x+w-74}" y="{y-40}" width="14" height="44" fill="#5c5f66" stroke="{INK}" stroke-width="4"/>')
    o.append(f'<rect x="{x+4}" y="{y+10}" width="{w}" height="{h}" rx="22" fill="{INK}" opacity="0.4"/>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="22" fill="#3a3d44" stroke="{INK}" stroke-width="7"/>')
    o.append(f'<rect x="{x+16}" y="{y+16}" width="{w-32}" height="{h-32}" rx="12" fill="#120c0a" stroke="#000" stroke-width="3"/>')
    o.append(f'<rect x="{x+16}" y="{y+16}" width="{w-32}" height="{h-32}" rx="12" fill="url(#ledoff)"/>')
    # parafusos
    for (bx, by) in ((x + 14, y + 14), (x + w - 14, y + 14), (x + 14, y + h - 14), (x + w - 14, y + h - 14)):
        o.append(f'<circle cx="{bx}" cy="{by}" r="6" fill="#b8bcc4" stroke="{INK}" stroke-width="2.5"/>')
    # divisória
    dx = x + w * 0.64
    o.append(f'<rect x="{dx-3}" y="{y+26}" width="6" height="{h-52}" fill="#3a3d44"/>')
    o.append(led_text(x + 52, y + 58, "CACHÊ", 28, "#ffa23a", anchor="start", ls=4))
    o.append(led_text(x + 52, y + 140, "48.720", 84, "#ffc02a", anchor="start", ls=3))
    o.append(led_text(dx + 30, y + 58, "POR SEG", 28, "#ffa23a", anchor="start", ls=4))
    o.append(led_text(dx + 30, y + 132, "+1.240", 56, "#7dff6a", anchor="start", ls=2))
    # brilho de vidro
    o.append(f'<path d="M {x+24} {y+24} L {x+w*0.5} {y+24} L {x+w*0.38} {y+h*0.45} L {x+24} {y+h*0.45} Z" fill="#fff" opacity="0.05"/>')
    return "".join(o)


def sub_board(x, y):
    """Placa de substituição mostrando a lotação do campo."""
    o = [f'<g transform="translate({x},{y}) rotate(4)">']
    o.append(f'<path d="M -80 -60 L -60 -120 M 80 -60 L 60 -120" stroke="#666" stroke-width="5" stroke-dasharray="6 5"/>')
    o.append(f'<rect x="-120" y="-60" width="240" height="126" rx="16" fill="#26282e" stroke="{INK}" stroke-width="6"/>')
    o.append(f'<rect x="-106" y="-46" width="212" height="98" rx="8" fill="#0e0b0a"/>')
    o.append(f'<rect x="-106" y="-46" width="212" height="98" rx="8" fill="url(#ledoff)"/>')
    o.append(led_text(-50, 26, "10", 62, "#ff6a4a"))
    o.append(led_text(50, 26, "12", 62, "#3bff6e"))
    o.append(f'<path d="M -6 -16 L 6 0 L -6 16" stroke="#ffffff" stroke-width="5" fill="none" opacity="0.6"/>')
    o.append(text(0, 104, "", 1))
    o.append('</g>')
    o.append(text(x + 10, y + 110, "EM CAMPO", 30, "Anton", "#fff", "middle", INK, 7, ls=2))
    return "".join(o)


def stage_sign(x, y, label="VÁRZEA"):
    o = []
    o.append(f'<path d="M {x-90} {y-60} L {x-70} {y} M {x+90} {y-60} L {x+70} {y}" stroke="#666" stroke-width="5" stroke-dasharray="6 5"/>')
    o.append(f'<g transform="rotate(-3 {x} {y+40})"><rect x="{x-140}" y="{y}" width="280" height="86" rx="10" fill="#b0743a" stroke="{INK}" stroke-width="6"/>'
             f'<rect x="{x-140}" y="{y}" width="280" height="86" rx="10" filter="url(#woodgrain)" opacity="0.9"/>'
             + text(x, y + 66, label, 58, "Permanent Marker", "#fff3dc", "middle", INK, 4) +
             f'<circle cx="{x-122}" cy="{y+16}" r="5" fill="#ddd" stroke="{INK}" stroke-width="2"/><circle cx="{x+122}" cy="{y+16}" r="5" fill="#ddd" stroke="{INK}" stroke-width="2"/></g>')
    return "".join(o)


def clipboard(top, novo=True, contador="3", botoes=None):
    o = []
    x0, x1 = 18, 1062
    o.append(f'<rect x="{x0+6}" y="{top+12}" width="{x1-x0}" height="400" rx="40" fill="{INK}" opacity="0.45"/>')
    o.append(f'<rect x="{x0}" y="{top}" width="{x1-x0}" height="400" rx="40" fill="#b0743a" stroke="{INK}" stroke-width="7"/>')
    o.append(f'<rect x="{x0}" y="{top}" width="{x1-x0}" height="400" rx="40" filter="url(#woodgrain)"/>')
    bx0, by0 = 52, top + 50
    o.append(f'<rect x="{bx0}" y="{by0}" width="{1080-2*bx0}" height="300" rx="16" fill="#1f3b2c" stroke="{INK}" stroke-width="6"/>')
    o.append(f'<rect x="{bx0}" y="{by0}" width="{1080-2*bx0}" height="300" rx="16" filter="url(#boardnoise)"/>')
    # borrões de giz apagado
    o.append(f'<ellipse cx="300" cy="{by0+60}" rx="180" ry="30" fill="#fff" opacity="0.05"/>')
    o.append(f'<ellipse cx="800" cy="{by0+200}" rx="220" ry="40" fill="#fff" opacity="0.04"/>')
    # jogadas de fundo (giz fraco)
    faint = (f'<g opacity="0.22">'
             f'<path d="M 120 {by0+40} q 80 -10 120 20" stroke="{CH}" stroke-width="4" fill="none" stroke-dasharray="10 8"/>'
             + "".join(f'<path d="M {xx-10} {yy-10} L {xx+10} {yy+10} M {xx+10} {yy-10} L {xx-10} {yy+10}" stroke="{CH}" stroke-width="4"/>' for xx, yy in ((540, by0 + 34), (760, by0 + 40), (980, by0 + 262)))
             + "".join(f'<circle cx="{xx}" cy="{yy}" r="11" stroke="{CH}" stroke-width="4" fill="none"/>' for xx, yy in ((300, by0 + 262), (640, by0 + 270)))
             + '</g>')
    o.append(chalk(faint))
    centers = botoes or [(175, "album", "Álbum"), (415, "upgrades", "Upgrades"), (665, "estagios", "Estágios"), (905, "ajustes", "Ajustes")]
    cy = by0 + 118
    btns = []
    tam = 44 if len(centers) <= 4 else 37
    for i, (cx, kind, label) in enumerate(centers):
        wob = (3, -2, 4, -3, 2)[i % 5]
        btns.append(f'<path d="M {cx-70} {cy+wob} C {cx-72} {cy-74} {cx+66} {cy-80} {cx+72} {cy-4} C {cx+76} {cy+70} {cx-60} {cy+80} {cx-74} {cy+8} L {cx-66} {cy-14}" '
                    f'stroke="{CH}" stroke-width="7" fill="none" stroke-linecap="round"/>')
        btns.append(chalk_icon(kind, cx, cy))
        btns.append(text(cx, cy + 136, label, tam, "Kalam", CH, "middle", weight=700))
    if botoes:
        o.append(chalk("".join(btns)))
        btns = []
    # seta tática ligando álbum -> upgrades
    if not botoes:
        btns.append(f'<path d="M 255 {cy-60} Q 295 {cy-112} 340 {cy-74}" stroke="#ffd23f" stroke-width="6" fill="none" stroke-dasharray="14 10" stroke-linecap="round"/>'
                f'<path d="M 322 {cy-86} L 342 {cy-72} L 322 {cy-60}" stroke="#ffd23f" stroke-width="6" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
    # sublinhado no ativo (nenhum: está no jogo)
    o.append(chalk("".join(btns)))
    # cartões-aviso (badges)
    if novo:
        o.append(card_badge(225, cy - 64, "NOVO", "#ffd23f", -10, 36))
    if contador:
        o.append(card_badge(492, cy - 58, contador, "#ffd23f", 8, 44))
    # presilha de metal
    cxm = 540
    o.append(f'<path d="M {cxm-150} {top+30} Q {cxm-150} {top-26} {cxm-110} {top-30} L {cxm+110} {top-30} Q {cxm+150} {top-26} {cxm+150} {top+30} L {cxm+120} {top+70} L {cxm-120} {top+70} Z" '
             f'fill="#c9ced6" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>')
    o.append(f'<path d="M {cxm-130} {top-12} L {cxm+130} {top-12}" stroke="#fff" stroke-width="6" opacity="0.6" stroke-linecap="round"/>')
    o.append(f'<rect x="{cxm-60}" y="{top-70}" width="120" height="56" rx="26" fill="none" stroke="{INK}" stroke-width="20"/>')
    o.append(f'<rect x="{cxm-60}" y="{top-70}" width="120" height="56" rx="26" fill="none" stroke="#c9ced6" stroke-width="9"/>')
    for rx_ in (cxm - 100, cxm + 100):
        o.append(f'<circle cx="{rx_}" cy="{top+24}" r="9" fill="#8a9099" stroke="{INK}" stroke-width="3"/>')
    o.append(text(cxm, top + 40, "PROF. ENZO", 26, "Anton", "#4a4f57", "middle", ls=3))
    return "".join(o)


def card_badge(x, y, label, col, rot, size=38):
    w, h = (64, 84) if len(label) <= 2 else (104, 70)
    return (f'<g transform="translate({x},{y}) rotate({rot})">'
            f'<rect x="{-w/2+4}" y="{-h/2+6}" width="{w}" height="{h}" rx="8" fill="{INK}" opacity="0.5"/>'
            f'<rect x="{-w/2}" y="{-h/2}" width="{w}" height="{h}" rx="8" fill="{col}" stroke="{INK}" stroke-width="5"/>'
            f'<path d="M {-w/2+8} {-h/2+8} L {w/2-20} {-h/2+8}" stroke="#fff" stroke-width="5" opacity="0.6" stroke-linecap="round"/>'
            + text(0, size * 0.36, label, size, "Anton", INK, "middle") + '</g>')


def spawn_timer(x, y, frac):
    import math
    r = 46
    a = -math.pi / 2 + 2 * math.pi * frac
    ex, ey = x + r * math.cos(a), y + r * math.sin(a)
    large = 1 if frac > 0.5 else 0
    return (f'<circle cx="{x}" cy="{y}" r="{r+12}" fill="{INK}" opacity="0.35"/>'
            f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff3dc" stroke="{INK}" stroke-width="6"/>'
            f'<path d="M {x} {y-r} A {r} {r} 0 {large} 1 {ex:.1f} {ey:.1f}" stroke="#ff8a1f" stroke-width="14" fill="none" stroke-linecap="round"/>'
            f'<circle cx="{x}" cy="{y}" r="{r+7}" fill="none" stroke="{INK}" stroke-width="5"/>'
            + ball(x, y, 26, 4))


def main_screen():
    defs = varzea_defs() + led_defs() + chalk_defs()
    b = [varzea_scene(sw=6, field_top=560, field_bot=1640)]
    b.append(dog(140, 730, 0.62))
    b.append(field_cast(6))
    b.append(dragged_leo(430, 1150))
    # Bola de Ouro rolando
    b.append(f'<path d="M 1080 640 Q 1010 650 990 690" stroke="#ffe680" stroke-width="12" fill="none" opacity="0.5" stroke-linecap="round"/>')
    b.append(ball(975, 700, 30, 5, gold=True))
    # moedas voando para o placar
    for (cx_, cy_, r_, t) in ((300, 760, 22, 0.6), (370, 560, 20, 0.9), (420, 380, 18, 1.0)):
        b.append(coin(cx_, cy_, r_, 4, t))
    b.append(floater(330, 690, "+128", 58))
    b.append(floater(960, 640, "+64", 44, rot=5))
    b.append(f'<path d="M 270 790 Q 330 600 430 330" stroke="#ffe14d" stroke-width="5" fill="none" stroke-dasharray="4 16" stroke-linecap="round" opacity="0.8"/>')
    # kombi do olheiro + timer
    b.append(kombi(820, 1560, 0.78, label="OLHEIRO", label_font="Permanent Marker"))
    b.append(spawn_timer(965, 1250, 0.7))
    b.append(text(965, 1340, "toque pra", 30, "Kalam", "#fff", "middle", INK, 6, weight=700))
    b.append(text(965, 1374, "acelerar", 30, "Kalam", "#fff", "middle", INK, 6, weight=700))
    b.append(f'<rect width="{W}" height="{H}" fill="url(#vignette)"/>')
    # HUD
    b.append(scoreboard(60, 70, 960, 190))
    b.append(stage_sign(230, 300))
    b.append(sub_board(880, 380))
    b.append(clipboard(1590))
    return svg_doc("".join(b), defs)


if __name__ == "__main__":
    open("out/a_principal.svg", "w").write(main_screen())


# ==========================================================================
# Álbum (direção A): álbum retrô de papel preso na prancheta
# ==========================================================================
from album import SLOTS, NEW, bust, halftone_defs, holo_defs, emblem

PAPER = "#f3e6c8"


def sticker_a(x, y, w, h, slot, rot):
    key, tier, ovr, pos, nome, owned = slot
    o = []
    # espaço impresso no papel
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="#e6d3ab" stroke="#b89a66" stroke-width="3" stroke-dasharray="10 7"/>')
    o.append(text(x + w / 2, y + h - 16, f"{tier:02d}", 30, "Anton", "#b89a66", "middle"))
    if not owned:
        o.append(bust(key, x + 10, y + 10, w - 20, h - 70, sw=6, silhouette="#c9b48a"))
        o.append(text(x + w / 2, y + h * 0.5, "?", 110, "Bowlby One", "#fff8e6", "middle", "#b89a66", 6))
        return "".join(o)
    cx, cy = x + w / 2, y + h / 2
    g = [f'<g transform="rotate({rot} {cx} {cy})">']
    g.append(f'<rect x="{x+5}" y="{y+8}" width="{w}" height="{h}" rx="10" fill="#5a3a1a" opacity="0.3"/>')
    g.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="#fffaf0" stroke="{INK}" stroke-width="4"/>')
    px, py, pw, ph = x + 10, y + 10, w - 20, h - 76
    g.append(f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="4" fill="#e8743b"/>')
    g.append(f'<rect x="{px}" y="{py+ph*0.55}" width="{pw}" height="{ph*0.45}" fill="#c4622d"/>')
    g.append(f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" fill="url(#htA)"/>')
    g.append(bust(key, px, py, pw, ph, sw=6))
    if key == NEW:
        g.append(f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" fill="url(#holo)" opacity="0.2"/>')
        g.append(f'<path d="M {px} {py+ph*0.7} L {px+pw*0.5} {py} L {px+pw*0.8} {py} L {px} {py+ph}" fill="url(#shine)" opacity="0.7"/>')
    g.append(f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="4" fill="none" stroke="{INK}" stroke-width="3"/>')
    # faixa do nome
    g.append(f'<rect x="{x+10}" y="{y+h-62}" width="{w-20}" height="50" rx="4" fill="#2b1b10"/>')
    fs = 30 if len(nome) <= 9 else 24
    g.append(text(cx, y + h - 26, nome, fs, "Anton", "#fff3dc", "middle", ls=1))
    # OVR + posição
    g.append(f'<circle cx="{x+40}" cy="{y+40}" r="30" fill="#ffd23f" stroke="{INK}" stroke-width="4"/>')
    g.append(text(x + 40, y + 52, str(ovr), 32, "Anton", INK, "middle"))
    g.append(f'<rect x="{x+w-70}" y="{y+18}" width="56" height="30" rx="6" fill="#fffaf0" stroke="{INK}" stroke-width="3"/>')
    g.append(text(x + w - 42, y + 41, pos, 22, "Anton", INK, "middle"))
    if key == NEW:
        g.append(f'<g transform="translate({x+w-30},{y+h-90}) rotate(14)"><rect x="-58" y="-20" width="116" height="40" rx="6" fill="#e4002b" stroke="{INK}" stroke-width="4"/>'
                 + text(0, 12, "NOVA!", 30, "Anton", "#fff", "middle") + '</g>')
    g.append('</g>')
    # fita adesiva
    o.extend(g)
    o.append(f'<rect x="{cx-40}" y="{y-14}" width="80" height="28" fill="#fff6d8" opacity="0.75" transform="rotate({rot*3-4} {cx} {y})"/>')
    return "".join(o)


def album_screen():
    defs = (led_defs() + chalk_defs() + halftone_defs("#2b1b10", 0.18, 9, "htA") + halftone_defs("#7a5a2a", 0.08, 12, "htP") + holo_defs()
            + '<filter id="paper" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.6" numOctaves="2" seed="9" result="n"/>'
              '<feColorMatrix in="n" type="matrix" values="0 0 0 0 0.45  0 0 0 0 0.32  0 0 0 0 0.15  0 0 0 0.5 -0.15"/></filter>')
    b = []
    # fundo: madeira da prancheta
    b.append(f'<rect width="{W}" height="{H}" fill="#9c6230"/>')
    b.append(f'<rect width="{W}" height="{H}" filter="url(#woodgrain)"/>')
    # folha do álbum
    b.append(f'<rect x="30" y="120" width="1020" height="1500" rx="14" fill="#5a3a1a" opacity="0.4"/>')
    b.append(f'<rect x="22" y="108" width="1020" height="1500" rx="14" fill="{PAPER}" stroke="{INK}" stroke-width="6"/>')
    b.append(f'<rect x="22" y="108" width="1020" height="1500" rx="14" filter="url(#paper)"/>')
    b.append(f'<rect x="22" y="108" width="1020" height="1500" rx="14" fill="url(#htP)"/>')
    # cabeçalho impresso
    b.append(f'<path d="M 22 140 L 1042 140 L 1042 330 L 22 330 Z" fill="#c4622d"/>')
    for i in range(7):
        b.append(f'<rect x="22" y="{150+i*26}" width="1020" height="11" fill="#e8743b" opacity="0.7"/>')
    b.append(f'<path d="M 22 330 L 1042 330" stroke="{INK}" stroke-width="5"/>')
    b.append(text(70, 196, "ÁLBUM OFICIAL DA PELADA", 34, "Anton", "#fff3dc", "start", INK, 6, ls=2))
    b.append(text(64, 314, "VÁRZEA", 92, "Bowlby One", "#ffd23f", "start", INK, 10))
    # progresso: carimbo
    b.append(f'<g transform="translate(860,238) rotate(-8)"><circle r="92" fill="#fff3dc" stroke="#e4002b" stroke-width="8"/>'
             f'<circle r="76" fill="none" stroke="#e4002b" stroke-width="3" stroke-dasharray="6 6"/>'
             + text(0, -26, "COLADAS", 24, "Anton", "#e4002b", "middle", ls=2)
             + text(0, 36, "8/30", 64, "Anton", "#e4002b", "middle") + '</g>')
    # abas dos estágios (lado de cima)
    tabs = [("1 · VÁRZEA", "#ffd23f", True, 8, 10), ("2 · ESTÁDIO", "#4caf50", False, 0, 10), ("3 · NOITE", "#3a5bd7", False, 0, 10)]
    for i, (lab, col, on, got, tot) in enumerate(tabs):
        tx = 70 + i * 330
        ty = 46 if on else 62
        b.append(f'<path d="M {tx} 112 L {tx+14} {ty} Q {tx+18} {ty-10} {tx+30} {ty-10} L {tx+270} {ty-10} Q {tx+282} {ty-10} {tx+286} {ty} L {tx+300} 112 Z" '
                 f'fill="{col if on else shade(col,0.75)}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
        b.append(text(tx + 150, ty + 34, lab, 30, "Anton", INK if on else "#1d0f07", "middle", ls=1))
        if not on:
            b.append(f'<g transform="translate({tx+262},{ty+22})"><rect x="-12" y="-4" width="24" height="18" rx="3" fill="#fff3dc" stroke="{INK}" stroke-width="3"/>'
                     f'<path d="M -7 -4 L -7 -10 Q 0 -18 7 -10 L 7 -4" stroke="{INK}" stroke-width="3" fill="none"/></g>')
    # barra de progresso do estágio
    b.append(text(70, 384, "VÁRZEA: 8 DE 10", 32, "Anton", "#5a3a1a", "start", ls=1))
    b.append(f'<rect x="380" y="356" width="600" height="34" rx="17" fill="#e6d3ab" stroke="{INK}" stroke-width="4"/>')
    b.append(f'<rect x="384" y="360" width="{592*0.8}" height="26" rx="13" fill="#e8743b"/>')
    b.append(f'<rect x="384" y="362" width="{592*0.8}" height="8" rx="4" fill="#fff" opacity="0.35"/>')
    # grade 4x3
    gx0, gy0, sw_, sh_, gap = 58, 420, 228, 280, 18
    slots = [("emblem",)] + SLOTS + [("team",)]
    rots = [-2, 1.5, -1, 2, 1, -1.5, 2.5, -2, 0, 0, 0, 0]
    for i, sl in enumerate(slots):
        cx = gx0 + (i % 4) * (sw_ + gap)
        cy = gy0 + (i // 4) * (sh_ + gap)
        if sl[0] == "emblem":
            b.append(f'<rect x="{cx}" y="{cy}" width="{sw_}" height="{sh_}" rx="10" fill="url(#foil)" stroke="{INK}" stroke-width="4"/>')
            b.append(f'<rect x="{cx}" y="{cy}" width="{sw_}" height="{sh_}" rx="10" fill="url(#holo)" opacity="0.18"/>')
            b.append(emblem(cx + sw_ / 2, cy + sh_ / 2 - 6, 1.05))
            b.append(text(cx + sw_ / 2, cy + sh_ - 16, "BRILHANTE", 22, "Anton", INK, "middle", ls=2))
        elif sl[0] == "team":
            b.append(f'<rect x="{cx}" y="{cy}" width="{sw_}" height="{sh_}" rx="10" fill="#e6d3ab" stroke="#b89a66" stroke-width="3" stroke-dasharray="10 7"/>')
            b.append(text(cx + sw_ / 2, cy + 120, "FOTO", 44, "Anton", "#b89a66", "middle"))
            b.append(text(cx + sw_ / 2, cy + 164, "DO TIME", 44, "Anton", "#b89a66", "middle"))
            b.append(text(cx + sw_ / 2, cy + 216, "complete a", 24, "Kalam", "#9a7a46", "middle", weight=700))
            b.append(text(cx + sw_ / 2, cy + 244, "Várzea", 24, "Kalam", "#9a7a46", "middle", weight=700))
        else:
            b.append(sticker_a(cx, cy, sw_, sh_, sl, rots[i]))
    # card aberto (giz no quadro)
    py0 = 1316
    b.append(f'<rect x="58" y="{py0}" width="964" height="190" rx="16" fill="#1f3b2c" stroke="{INK}" stroke-width="6"/>')
    b.append(f'<rect x="58" y="{py0}" width="964" height="190" rx="16" filter="url(#boardnoise)"/>')
    from dir_a import CH
    info = []
    info.append(text(90, py0 + 54, "FRED", 48, "Bowlby One", "#ffd23f", "start"))
    info.append(text(280, py0 + 52, "CA · OVR 75 · 823 jogos · 413 gols", 32, "Kalam", CH, "start", weight=700))
    info.append(text(90, py0 + 110, "Fez um gol 3,17 segundos depois do pontapé", 31, "Kalam", "#ffe9a8", "start", weight=700))
    info.append(text(90, py0 + 150, "inicial, um dos mais rápidos da história.", 31, "Kalam", "#ffe9a8", "start", weight=700))
    info.append(f'<path d="M 880 {py0+120} q 40 -40 90 -10" stroke="{CH}" stroke-width="5" fill="none" stroke-dasharray="10 8"/>')
    b.append(chalk("".join(info)))
    b.append(clipboard_nav_a(1640, active=0))
    return svg_doc("".join(b), defs)


def clipboard_nav_a(top, active=None):
    """Mesma prancheta da tela de jogo, mais baixa, com o item ativo sublinhado a giz."""
    o = [clipboard(top - 50, novo=False)]
    if active is not None:
        cx = (175, 415, 665, 905)[active]
        o.append(chalk(f'<path d="M {cx-80} {top+212} q 80 -14 160 -2" stroke="#ffd23f" stroke-width="8" fill="none" stroke-linecap="round"/>'))
    return "".join(o)


if __name__ == "__main__":
    open("out/a_album.svg", "w").write(album_screen())
