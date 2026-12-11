"""Tela de jogo, terceira rodada.

Tudo que era "tela de app" virou objeto de várzea:
- cachê: placar de plaquinhas penduradas em prego, pintado à mão;
- dinheiro por segundo: a lata da vaquinha, com fita crepe escrita a caneta;
- boleiros em campo: tábua de coletes com 12 pregos (10 coletes pendurados);
- olheiro: Kombi saia e blusa pintada à mão, com o Seu Zé de binóculo na janela,
  corneta de carro de som no teto e a próxima bola saindo pela porta;
- campo: cal jogada à mão, terra rachada, marca de pneu, balde de cal,
  bandeirinha de sacolinha, isopor e mato crescendo na lateral.
"""
import math
import random
from lib import *
import dir_a

CREAM = "#fff3dc"


# ---------------------------------------------------------------- utilidades
def wobble(points, amp, seed, step=18):
    """Polilinha tremida, como linha de cal jogada à mão."""
    rnd = random.Random(seed)
    out = []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        d = math.hypot(x1 - x0, y1 - y0)
        n = max(1, int(d // step))
        for i in range(n):
            t = i / n
            out.append((x0 + (x1 - x0) * t + rnd.uniform(-amp, amp) * 0.4,
                        y0 + (y1 - y0) * t + rnd.uniform(-amp, amp)))
    out.append(points[-1])
    return "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in out)


def ellipse_pts(cx, cy, rx, ry, n=48):
    return [(cx + rx * math.cos(2 * math.pi * i / n), cy + ry * math.sin(2 * math.pi * i / n)) for i in range(n + 1)]


def blob(cx, cy, rx, ry, seed, n=14, j=0.28):
    rnd = random.Random(seed)
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        k = 1 + rnd.uniform(-j, j)
        pts.append((cx + rx * k * math.cos(a), cy + ry * k * math.sin(a)))
    d = f"M {(pts[0][0]+pts[-1][0])/2:.1f} {(pts[0][1]+pts[-1][1])/2:.1f}"
    for i in range(n):
        p, q = pts[i], pts[(i + 1) % n]
        d += f" Q {p[0]:.1f} {p[1]:.1f} {(p[0]+q[0])/2:.1f} {(p[1]+q[1])/2:.1f}"
    return d + " Z"


def cal_line(points, seed, w=11, dash="140 16 70 24 220 12 90 30"):
    """Cal: traço grosso e irregular, com borda de pó."""
    d = wobble(points, 3.2, seed)
    return (f'<path d="{d}" stroke="{CREAM}" stroke-width="{w+8}" fill="none" opacity="0.18" stroke-linecap="round" stroke-dasharray="{dash}"/>'
            f'<path d="{d}" stroke="{CREAM}" stroke-width="{w}" fill="none" opacity="0.78" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="{dash}"/>'
            f'<path d="{wobble(points, 2, seed+9)}" stroke="#ffffff" stroke-width="{w*0.35}" fill="none" opacity="0.5" stroke-linecap="round" stroke-dasharray="{dash}"/>')


def cracks(cx, cy, r, seed, n=5):
    rnd = random.Random(seed)
    o = []
    for _ in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        x, y = cx + rnd.uniform(-r, r) * 0.5, cy + rnd.uniform(-r, r) * 0.3
        pts = [(x, y)]
        for k in range(4):
            a += rnd.uniform(-0.8, 0.8)
            L = rnd.uniform(14, 30)
            x, y = x + L * math.cos(a), y + L * math.sin(a) * 0.5
            pts.append((x, y))
        o.append(f'<path d="M ' + " L ".join(f"{p[0]:.1f} {p[1]:.1f}" for p in pts) + '" stroke="#6e2c10" stroke-width="2.6" fill="none" opacity="0.55" stroke-linecap="round"/>')
        bx, by = pts[2]
        o.append(f'<path d="M {bx:.1f} {by:.1f} l {rnd.uniform(-20,20):.1f} {rnd.uniform(6,14):.1f}" stroke="#6e2c10" stroke-width="2" opacity="0.45"/>')
    return "".join(o)


def footprints(x, y, rot, seed):
    rnd = random.Random(seed)
    o = [f'<g transform="translate({x},{y}) rotate({rot})" opacity="0.32">']
    for i in range(4):
        ox, oy = (i % 2) * 22 - 11, -i * 46
        o.append(f'<ellipse cx="{ox}" cy="{oy}" rx="9" ry="16" fill="#7a3414"/>')
        for k in range(3):
            o.append(f'<circle cx="{ox-5+k*5}" cy="{oy-8+rnd.uniform(-1,1):.1f}" r="2" fill="#5a240c"/>')
    o.append('</g>')
    return "".join(o)


# ---------------------------------------------------------------- campo
def field_v3(ft=560, fb=1640, sw=6):
    o = []
    field = f'M -40 {ft} L 1120 {ft} L 1120 {fb} L -40 {fb} Z'
    o.append(f'<path d="{field}" fill="url(#clay)"/>')
    o.append(f'<rect x="0" y="{ft}" width="{W}" height="{fb-ft}" filter="url(#claynoise)" opacity="0.9"/>')
    o.append(f'<rect x="0" y="{ft}" width="{W}" height="{fb-ft}" filter="url(#claygrain)" opacity="0.35"/>')
    # sombra do muro no fim de tarde
    o.append(f'<path d="M 0 {ft} L 1080 {ft} L 1080 {ft+70} Q 540 {ft+40} 0 {ft+110} Z" fill="#4a1a08" opacity="0.28"/>')
    # terra seca mais clara (com rachadura) e terra pisada mais escura
    for i, (cx_, cy_, rx_, ry_) in enumerate(((210, ft + 420, 170, 70), (880, ft + 640, 150, 60), (520, ft + 940, 220, 70))):
        o.append(f'<path d="{blob(cx_, cy_, rx_, ry_, 30+i)}" fill="#efb27a" opacity="0.32"/>')
        o.append(cracks(cx_, cy_, rx_ * 0.9, 50 + i, n=6))
    o.append(f'<path d="{blob(540, ft+170, 280, 90, 7)}" fill="#8a3412" opacity="0.32"/>')  # boca do gol
    o.append(f'<path d="{blob(540, ft+560, 230, 110, 8)}" fill="#8a3412" opacity="0.18"/>')  # meio de campo
    # mato crescendo nas laterais
    for side, x0 in (("l", 0), ("r", 1080)):
        rnd = random.Random(3 if side == "l" else 4)
        y = ft + 40
        pts = []
        while y < fb:
            depth = rnd.uniform(18, 70)
            pts.append((x0 + (depth if side == "l" else -depth), y))
            y += rnd.uniform(26, 60)
        poly = [(x0, ft + 40)] + pts + [(x0, fb)]
        d = "M " + " L ".join(f"{x:.0f} {y:.0f}" for x, y in poly) + " Z"
        o.append(f'<path d="{d}" fill="#5e8f2e" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
        o.append(f'<path d="{d}" fill="#7bb23f" transform="translate({-6 if side=="r" else 6},0)" opacity="0.7"/>')
    # marca de pneu da Kombi, entrando pelo canto
    for off in (0, 64):
        d = f"M {1120} {1460+off} C {900} {1380+off} {760} {1520+off} {560} {1500+off*0.4}"
        o.append(f'<path d="{d}" stroke="#7a3414" stroke-width="26" fill="none" opacity="0.35"/>'
                 f'<path d="{d}" stroke="#5a240c" stroke-width="20" fill="none" opacity="0.35" stroke-dasharray="6 10"/>')
    # pegadas
    for (x, y, r, s) in ((150, ft + 260, 20, 1), (700, ft + 820, -30, 2), (360, ft + 650, 60, 3), (900, ft + 380, -10, 4)):
        o.append(footprints(x, y, r, s))
    # cal jogada à mão
    o.append(cal_line([(70, ft + 60), (1010, ft + 60)], 1))
    o.append(cal_line([(290, ft + 60), (308, ft + 236), (772, ft + 230), (790, ft + 60)], 2))
    o.append(cal_line([(410, ft + 60), (418, ft + 130), (662, ft + 128), (670, ft + 60)], 3, w=9))
    o.append(f'<circle cx="540" cy="{ft+190}" r="9" fill="{CREAM}" opacity="0.8"/>')
    o.append(cal_line([(0, ft + 560), (1080, ft + 560)], 4))
    o.append(cal_line(ellipse_pts(540, ft + 560, 200, 92), 5, dash="160 22 120 30 90 18"))
    o.append(f'<circle cx="540" cy="{ft+560}" r="10" fill="{CREAM}" opacity="0.8"/>')
    o.append(cal_line([(70, ft + 60), (60, fb)], 6))
    o.append(cal_line([(1010, ft + 60), (1022, fb)], 7))
    # trave de madeira torta, com remendo de fita e rede rasgada
    gx, gy = 540, ft + 70
    post = f'M {gx-170} {gy-10} L {gx-150} {gy-150} L {gx+40} {gy-140} L {gx+168} {gy-160} L {gx+160} {gy-6}'
    for i in range(1, 9):
        xx = gx - 150 + i * 36
        o.append(f'<path d="M {xx} {gy-148-i} L {xx+8} {gy-30}" stroke="#ffffff" stroke-width="2.5" opacity="{0.6 if i not in (5,6) else 0.12}"/>')
    for j in range(1, 5):
        o.append(f'<path d="M {gx-148} {gy-150+j*26} L {gx+164} {gy-160+j*28}" stroke="#ffffff" stroke-width="2.5" opacity="0.55"/>')
    o.append(f'<path d="M {gx+20} {gy-40} q 14 26 -6 44 q 22 -6 30 20" stroke="#ffffff" stroke-width="2.5" fill="none" opacity="0.6"/>')
    o.append(f'<path d="{post}" fill="none" stroke="{INK}" stroke-width="22" stroke-linejoin="round" stroke-linecap="round"/>')
    o.append(f'<path d="{post}" fill="none" stroke="#c99a5b" stroke-width="12" stroke-linejoin="round" stroke-linecap="round"/>')
    o.append(f'<path d="M {gx-150} {gy-150} L {gx+168} {gy-160}" stroke="#8a5a2b" stroke-width="3" stroke-dasharray="10 14" opacity="0.6"/>')
    o.append(f'<rect x="{gx+30}" y="{gy-152}" width="22" height="22" fill="#cfd6dd" stroke="{INK}" stroke-width="3" transform="rotate(-4 {gx+41} {gy-141})"/>')
    # balde de cal com pó espalhado
    bx, by = 72, ft + 560
    o.append(f'<ellipse cx="{bx+40}" cy="{by+6}" rx="60" ry="12" fill="{CREAM}" opacity="0.55"/>'
             f'<path d="M {bx-28} {by-66} L {bx+28} {by-66} L {bx+22} {by} L {bx-22} {by} Z" fill="#3c8dd8" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
             f'<ellipse cx="{bx}" cy="{by-66}" rx="28" ry="9" fill="#f6f1e4" stroke="{INK}" stroke-width="4"/>'
             f'<path d="M {bx-28} {by-62} Q {bx} {by-112} {bx+28} {by-62}" stroke="{INK}" stroke-width="4" fill="none"/>'
             f'<path d="M {bx+6} {by-70} L {bx+40} {by-126}" stroke="{INK}" stroke-width="9" stroke-linecap="round"/><path d="M {bx+6} {by-70} L {bx+40} {by-126}" stroke="#c99a5b" stroke-width="4" stroke-linecap="round"/>'
             + text(bx, by - 24, "CAL", 22, "Anton", "#fff", "middle"))
    # isopor
    ix, iy = 82, ft + 380
    o.append(shadow(ix, iy + 4, 56, 0.3))
    o.append(f'<rect x="{ix-52}" y="{iy-66}" width="104" height="66" rx="8" fill="#f8f8f4" stroke="{INK}" stroke-width="5"/>'
             f'<rect x="{ix-58}" y="{iy-82}" width="116" height="22" rx="8" fill="#ffffff" stroke="{INK}" stroke-width="5"/>'
             f'<path d="M {ix-40} {iy-58} l 0 50 M {ix+40} {iy-58} l 0 50" stroke="#d8d8d0" stroke-width="3"/>'
             + text(ix, iy - 20, "GELADA", 24, "Permanent Marker", "#2f6fd0", "middle"))
    # chinelos marcando o gol de baixo
    for (cx_, rr) in ((360, -20), (720, 25)):
        o.append(chinelo(cx_, fb - 80, rr))
    # poça com o céu refletido
    o.append(f'<path d="{blob(860, ft+930, 118, 34, 11, j=0.18)}" fill="#6b4a3a" opacity="0.45"/>')
    o.append(f'<path d="{blob(856, ft+926, 102, 27, 12, j=0.16)}" fill="#c8507a"/>')
    o.append(f'<path d="{blob(850, ft+930, 80, 16, 13, j=0.2)}" fill="#ffb35c" opacity="0.8"/>')
    o.append(f'<path d="M 790 {ft+918} q 40 -10 80 -2" stroke="#fff" stroke-width="5" opacity="0.7" fill="none" stroke-linecap="round"/>')
    # tufos e pedrinhas
    for (tx, ty) in ((500, ft + 900), (260, ft + 1010), (820, ft + 220), (330, ft + 180)):
        o.append(tuft(tx, ty))
    for (sx_, sy_) in ((150, ft + 380), (930, ft + 520), (620, ft + 720), (300, ft + 980), (460, ft + 300)):
        o.append(f'<ellipse cx="{sx_}" cy="{sy_}" rx="9" ry="6" fill="#8d7765" stroke="{INK}" stroke-width="2.5"/>')
    # luz de fim de tarde
    o.append(f'<path d="M 1080 {ft-60} L 1080 {ft+120} L 200 {fb} L -40 {fb} Z" fill="#ffd38a" opacity="0.07"/>')
    o.append(f'<path d="M 1080 {ft+260} L 1080 {ft+380} L 620 {fb} L 460 {fb} Z" fill="#ffd38a" opacity="0.06"/>')
    return "".join(o)


# ---------------------------------------------------------------- cachê
def plate(x, y, ch, rot, seed, w=96, h=128):
    rnd = random.Random(seed)
    o = [f'<g transform="rotate({rot} {x+w/2} {y-14})">']
    o.append(f'<path d="M {x+w/2} {y-16} L {x+16} {y+6} M {x+w/2} {y-16} L {x+w-16} {y+6}" stroke="#5a5048" stroke-width="3"/>')
    o.append(f'<rect x="{x+5}" y="{y+8}" width="{w}" height="{h}" rx="7" fill="#000" opacity="0.35"/>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="#1d2a24" stroke="{INK}" stroke-width="5"/>')
    o.append(f'<path d="M {x+6} {y+h/2} L {x+w-6} {y+h/2}" stroke="#0e1512" stroke-width="3"/>')
    for _ in range(3):  # ferrugem
        rx_, ry_ = x + rnd.uniform(8, w - 8), y + rnd.uniform(8, h - 8)
        o.append(f'<circle cx="{rx_:.0f}" cy="{ry_:.0f}" r="{rnd.uniform(3,7):.1f}" fill="#8a4a22" opacity="0.7"/>')
    o.append(text(x + w / 2 + 2, y + h - 22, ch, 104, "Anton", CREAM, "middle"))
    o.append(f'<path d="M {x+10} {y+10} L {x+w-30} {y+10}" stroke="#fff" stroke-width="4" opacity="0.18" stroke-linecap="round"/>')
    o.append(f'<circle cx="{x+w/2}" cy="{y-16}" r="6" fill="#b8bcc4" stroke="{INK}" stroke-width="3"/>')
    o.append('</g>')
    return "".join(o)


def placar_plaquinhas(x=24, y=40, w=1032, h=232):
    o = []
    # cordas segurando a tábua
    for px in (x + 120, x + w - 120):
        o.append(f'<path d="M {px} -10 L {px} {y+10}" stroke="#7a5a3a" stroke-width="9"/><path d="M {px} -10 L {px} {y+10}" stroke="#c9a46a" stroke-width="4" stroke-dasharray="6 6"/>')
    o.append(f'<rect x="{x+6}" y="{y+14}" width="{w}" height="{h}" rx="14" fill="#000" opacity="0.4"/>')
    # tábuas
    for i in range(3):
        o.append(f'<rect x="{x}" y="{y+i*h/3}" width="{w}" height="{h/3+1}" fill="#2f6b4e" stroke="{INK}" stroke-width="5"/>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" filter="url(#woodgrain)" opacity="0.6"/>')
    # tinta descascada mostrando madeira
    for (bx, by, s, sd) in ((x + 40, y + 190, 1.0, 1), (x + 620, y + 30, 0.8, 2), (x + 980, y + 170, 0.9, 3), (x + 480, y + 205, 0.6, 4)):
        o.append(f'<path d="{blob(bx, by, 34*s, 14*s, sd, j=0.4)}" fill="#b0743a" stroke="#1d3a2a" stroke-width="2"/>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="none" stroke="{INK}" stroke-width="7"/>')
    # letreiro pintado à mão
    o.append(text(x + 36, y + 52, "CACHÊ DO TIME", 34, "Permanent Marker", "#ffd23f", "start", INK, 3))
    o.append(text(x + 40, y + 178, "R$", 56, "Bowlby One", CREAM, "start", INK, 4))
    digits = "48.720"
    px = x + 140
    rots = [-3, 2, 0, -2, 3, -1]
    for i, ch in enumerate(digits):
        if ch == ".":
            o.append(f'<circle cx="{px+10}" cy="{y+196}" r="9" fill="{CREAM}" stroke="{INK}" stroke-width="3"/>')
            px += 26
            continue
        o.append(plate(px, y + 82, ch, rots[i], seed=i))
        px += 104
    # lata da vaquinha, numa prateleirinha
    cx, cb = x + w - 140, y + h - 22
    o.append(f'<rect x="{cx-110}" y="{cb}" width="220" height="16" fill="#8a5a2b" stroke="{INK}" stroke-width="4"/>')
    o.append(text(cx - 10, y + 52, "VAQUINHA", 30, "Permanent Marker", "#ffd23f", "middle", INK, 3))
    can_w, can_h = 160, 140
    top = cb - can_h
    o.append(f'<rect x="{cx-can_w/2}" y="{top}" width="{can_w}" height="{can_h}" fill="#c3c9d0" stroke="{INK}" stroke-width="5"/>')
    for k in range(1, 6):
        o.append(f'<path d="M {cx-can_w/2} {top+k*can_h/6} L {cx+can_w/2} {top+k*can_h/6}" stroke="#9aa1aa" stroke-width="3"/>')
    o.append(f'<rect x="{cx-can_w/2+10}" y="{top}" width="16" height="{can_h}" fill="#fff" opacity="0.4"/>')
    o.append(f'<ellipse cx="{cx}" cy="{top}" rx="{can_w/2}" ry="12" fill="#8e959d" stroke="{INK}" stroke-width="5"/>')
    o.append(f'<rect x="{cx-30}" y="{top-4}" width="60" height="8" rx="4" fill="{INK}"/>')
    # fita crepe escrita a caneta
    o.append(f'<g transform="rotate(-4 {cx} {top+70})"><path d="M {cx-92} {top+40} L {cx+92} {top+36} L {cx+88} {top+104} L {cx-90} {top+108} Z" fill="#efd9a0" stroke="{INK}" stroke-width="3"/>'
             + text(cx, top + 84, "+1.240", 52, "Permanent Marker", "#1a6b2a", "middle")
             + text(cx, top + 102, "por segundo", 18, "Kalam", INK, "middle", weight=700) + '</g>')
    # moeda caindo na lata
    o.append(coin(cx + 104, top + 6, 20, 4, 0.5))
    o.append(f'<path d="M {cx+104} {top-26} l 0 -14 M {cx+84} {top-18} l -8 -10 M {cx+124} {top-18} l 8 -10" stroke="#ffe14d" stroke-width="5" stroke-linecap="round"/>')
    return "".join(o)


# ---------------------------------------------------------------- boleiros em campo
def colete(x, y, col, num, rot):
    return (f'<g transform="translate({x},{y}) rotate({rot})">'
            f'<path d="M -14 0 L -6 -4 Q 0 4 6 -4 L 14 0 L 16 40 L -16 40 Z" fill="{col}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>'
            f'<path d="M -10 14 L 10 14 M -11 26 L 11 26" stroke="#000" stroke-width="2" opacity="0.18"/>'
            + text(0, 33, str(num), 18, "Anton", INK, "middle") + '</g>')


def tabua_coletes(x=636, y=296, n_on=10, n_max=12):
    w, h = 420, 150
    o = [f'<rect x="{x+6}" y="{y+10}" width="{w}" height="{h}" rx="10" fill="#000" opacity="0.4"/>']
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="#b0743a" stroke="{INK}" stroke-width="6"/>')
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" filter="url(#woodgrain)"/>')
    for (sx, sy) in ((x + 14, y + 14), (x + w - 14, y + 14), (x + 14, y + h - 14), (x + w - 14, y + h - 14)):
        o.append(f'<circle cx="{sx}" cy="{sy}" r="5" fill="#cfd3d8" stroke="{INK}" stroke-width="2"/>')
    # número grande pintado
    o.append(text(x + 92, y + 96, f"{n_on}", 84, "Bowlby One", "#ffd23f", "middle", INK, 5))
    o.append(text(x + 92, y + 132, f"de {n_max}", 30, "Permanent Marker", CREAM, "middle", INK, 3))
    o.append(text(x + 290, y + 34, "EM CAMPO", 26, "Anton", CREAM, "middle", INK, 4, ls=2))
    # 12 pregos, 2 fileiras
    cols = ["#ff7a1f", "#ffd23f"]
    for i in range(n_max):
        r, c = divmod(i, 6)
        nx, ny = x + 186 + c * 38, y + 52 + r * 50
        o.append(f'<circle cx="{nx}" cy="{ny}" r="4" fill="#cfd3d8" stroke="{INK}" stroke-width="2"/>')
        if i < n_on:
            o.append(colete(nx, ny + 2, cols[0] if i % 3 else cols[1], i + 1, (-6, 4, -2, 5, -4, 2)[c]))
        else:
            o.append(f'<path d="M {nx-10} {ny+10} L {nx+10} {ny+30} M {nx+10} {ny+10} L {nx-10} {ny+30}" stroke="{CREAM}" stroke-width="3" opacity="0.6" stroke-linecap="round"/>')
    return "".join(o)


# ---------------------------------------------------------------- olheiro
def olheiro_head(x, y, sw):
    """Seu Zé de binóculo, boné e bigode, saindo pela janela."""
    skin, skd = "#c98d5f", "#a86e45"
    o = []
    # braço apoiado na porta
    o.append(f'<path d="M {x-40} {y+60} Q {x-10} {y+50} {x+30} {y+74}" stroke="{INK}" stroke-width="34" stroke-linecap="round" fill="none"/>'
             f'<path d="M {x-40} {y+60} Q {x-10} {y+50} {x+30} {y+74}" stroke="#f2f2f2" stroke-width="22" stroke-linecap="round" fill="none"/>'
             f'<path d="M {x+20} {y+70} Q {x+40} {y+80} {x+56} {y+82}" stroke="{INK}" stroke-width="26" stroke-linecap="round" fill="none"/>'
             f'<path d="M {x+20} {y+70} Q {x+40} {y+80} {x+56} {y+82}" stroke="{skin}" stroke-width="15" stroke-linecap="round" fill="none"/>')
    # cabeça
    o.append(f'<ellipse cx="{x}" cy="{y}" rx="40" ry="44" fill="{skin}" stroke="{INK}" stroke-width="{sw}"/>')
    o.append(f'<path d="M {x+8} {y+40} Q {x+34} {y+30} {x+38} {y+6}" stroke="{skd}" stroke-width="8" fill="none" opacity="0.6"/>')
    o.append(f'<ellipse cx="{x-36}" cy="{y+4}" rx="10" ry="13" fill="{skin}" stroke="{INK}" stroke-width="4"/>')
    # boné
    o.append(f'<path d="M {x-42} {y-12} Q {x-40} {y-60} {x+4} {y-58} Q {x+40} {y-56} {x+40} {y-14} Z" fill="#e4002b" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
             f'<path d="M {x+20} {y-18} Q {x+60} {y-24} {x+76} {y-10} Q {x+56} {y-4} {x+20} {y-8} Z" fill="#b8001f" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>'
             f'<circle cx="{x}" cy="{y-58}" r="5" fill="#b8001f" stroke="{INK}" stroke-width="3"/>'
             + text(x - 8, y - 24, "Z", 24, "Anton", "#fff", "middle"))
    # bigodão
    o.append(f'<path d="M {x+2} {y+20} Q {x+22} {y+12} {x+44} {y+26} Q {x+30} {y+34} {x+18} {y+28} Q {x+8} {y+36} {x-6} {y+28} Z" fill="#3a2214" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    o.append(f'<path d="M {x+14} {y+38} q 10 6 20 0" stroke="{INK}" stroke-width="4" fill="none" stroke-linecap="round"/>')
    # binóculo nos olhos + mãos segurando
    o.append(f'<g transform="rotate(-6 {x+40} {y+2})">'
             f'<rect x="{x+12}" y="{y-16}" width="58" height="22" rx="8" fill="#26282e" stroke="{INK}" stroke-width="5"/>'
             f'<rect x="{x+16}" y="{y+2}" width="62" height="22" rx="8" fill="#33363d" stroke="{INK}" stroke-width="5"/>'
             f'<ellipse cx="{x+72}" cy="{y-5}" rx="6" ry="11" fill="#8fd3ff" stroke="{INK}" stroke-width="4"/>'
             f'<ellipse cx="{x+80}" cy="{y+13}" rx="6" ry="11" fill="#8fd3ff" stroke="{INK}" stroke-width="4"/>'
             f'<path d="M {x+70} {y-11} l 2 -3" stroke="#fff" stroke-width="3"/>'
             f'<ellipse cx="{x+40}" cy="{y+26}" rx="14" ry="11" fill="{skin}" stroke="{INK}" stroke-width="4"/></g>')
    # corrente de ouro
    o.append(f'<path d="M {x-24} {y+42} Q {x} {y+60} {x+22} {y+44}" stroke="#ffd23f" stroke-width="5" fill="none" stroke-dasharray="5 3"/>')
    return "".join(o)


def kombi_v3(x, y, s=0.82, sw=6):
    top, low = "#f3ead2", "#2f8f8a"
    o = [f'<g transform="translate({x},{y}) scale({s})">']
    o.append(shadow(10, 6, 250, 0.34, 24))
    # fumacinha do escapamento
    for (px, py, r) in ((-262, -34, 22), (-294, -50, 16), (-318, -70, 11)):
        o.append(f'<circle cx="{px}" cy="{py}" r="{r}" fill="#efe2cf" stroke="{INK}" stroke-width="3" opacity="0.8"/>')
    o.append(f'<rect x="-246" y="-40" width="30" height="10" rx="4" fill="#777" stroke="{INK}" stroke-width="3"/>')
    body = 'M -226 -34 L -230 -196 Q -230 -246 -184 -248 L 150 -250 Q 212 -248 226 -186 L 238 -80 Q 242 -34 210 -32 Z'
    bid = uid("kb")
    o.append(f'<clipPath id="{bid}"><path d="{body}"/></clipPath>')
    o.append(f'<path d="{body}" fill="{top}"/>')
    o.append(f'<g clip-path="url(#{bid})">'
             f'<path d="M -260 -132 L 140 -132 Q 200 -134 222 -196 L 260 -196 L 260 0 L -260 0 Z" fill="{low}"/>'
             f'<path d="M -260 -132 L 140 -132 Q 200 -134 222 -196" stroke="#fff" stroke-width="6" fill="none" opacity="0.5"/>'
             f'<rect x="-260" y="-60" width="520" height="40" fill="#000" opacity="0.14"/>'
             # ferrugem
             + "".join(f'<path d="{blob(bx_, by_, rx_, ry_, sd, j=0.45)}" fill="#9a4a1e" stroke="#5a2a10" stroke-width="2"/>'
                       for (bx_, by_, rx_, ry_, sd) in ((-150, -52, 30, 14, 21), (180, -60, 22, 12, 22), (-40, -40, 14, 8, 23)))
             + '</g>')
    o.append(f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
    # porta de correr aberta, com a próxima bola saindo
    o.append(f'<rect x="-20" y="-160" width="86" height="130" rx="6" fill="#2a160c" stroke="{INK}" stroke-width="{sw*0.8}"/>')
    o.append(f'<path d="M -20 -160 L -20 -30" stroke="#8a8f96" stroke-width="5"/>')
    o.append(f'' + ball(30, -112, 18, 3) + ball(10, -72, 16, 3) + '<rect x="-20" y="-160" width="86" height="130" rx="6" fill="#000" opacity="0.25"/>')
    # janelas laterais
    for wx in (-206, -120):
        o.append(f'<rect x="{wx}" y="-230" width="76" height="62" rx="12" fill="#8fd3ff" stroke="{INK}" stroke-width="{sw*0.8}"/>'
                 f'<path d="M {wx+12} -222 L {wx+30} -222 L {wx+10} -186" fill="#fff" opacity="0.55"/>')
    # cabine com o Seu Zé
    o.append(f'<path d="M 76 -232 L 156 -232 Q 196 -230 204 -196 L 208 -166 L 76 -166 Z" fill="#8fd3ff" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>')
    o.append(f'<clipPath id="{bid}c"><path d="M 76 -232 L 156 -232 Q 196 -230 204 -196 L 208 -166 L 76 -166 Z"/></clipPath>')
    o.append(f'<path d="M 60 -166 L 230 -166" stroke="{INK}" stroke-width="{sw}"/>')
    o.append(olheiro_head(140, -196, sw))
    # letreiro pintado à mão na lataria (estilo abridor de letras)
    o.append(text(-82, -140, "SEU ZÉ", 24, "Anton", "#e4002b", "middle", ls=3))
    o.append(f'<g transform="rotate(-3 -122 -100)">'
             + text(-117, -86, "OLHEIRO", 48, "Anton", "#e4002b", "middle", INK, 8, ls=1)
             + text(-121, -90, "OLHEIRO", 48, "Anton", "#ffd23f", "middle", INK, 3, ls=1) + '</g>')
    # adesivo
    o.append(f'<g transform="rotate(5 -186 -150)"><rect x="-224" y="-162" width="86" height="30" rx="4" fill="#fff" stroke="{INK}" stroke-width="3"/>'
             + text(-181, -140, "FÉ NA BOLA", 16, "Anton", "#1d7f3a", "middle") + '</g>')
    # farol, pisca e para-choques
    o.append(f'<circle cx="222" cy="-112" r="18" fill="#fff6b0" stroke="{INK}" stroke-width="{sw*0.8}"/>'
             f'<circle cx="222" cy="-112" r="9" fill="#fff" opacity="0.7"/>'
             f'<rect x="214" y="-80" width="16" height="10" rx="3" fill="#ff9a2e" stroke="{INK}" stroke-width="3"/>')
    o.append(f'<rect x="-240" y="-48" width="30" height="18" rx="6" fill="#d9dde2" stroke="{INK}" stroke-width="{sw*0.7}"/>'
             f'<rect x="204" y="-50" width="44" height="20" rx="8" fill="#d9dde2" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    # rodas (uma calota trocada)
    for wx, cal in ((-148, "#d8d8d8"), (150, "#e2b23a")):
        o.append(f'<path d="M {wx-50} -32 A 50 50 0 0 1 {wx+50} -32 Z" fill="#1a1210" stroke="{INK}" stroke-width="{sw*0.6}"/>')
        o.append(f'<circle cx="{wx}" cy="-14" r="38" fill="#222" stroke="{INK}" stroke-width="{sw}"/>'
                 f'<circle cx="{wx}" cy="-14" r="24" fill="#f4f1e8" stroke="{INK}" stroke-width="3"/>'
                 f'<circle cx="{wx}" cy="-14" r="15" fill="{cal}" stroke="{INK}" stroke-width="3"/>'
                 f'<path d="M {wx-7} -22 l 6 -2" stroke="#fff" stroke-width="3"/>')
    # bagageiro com rede de bolas e corneta de carro de som
    o.append(f'<rect x="-200" y="-266" width="300" height="12" rx="6" fill="#6a6f77" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    for rx_ in (-180, -40, 80):
        o.append(f'<rect x="{rx_}" y="-256" width="10" height="10" fill="#6a6f77" stroke="{INK}" stroke-width="2"/>')
    o.append(f'<path d="M -186 -266 Q -196 -346 -86 -350 Q 24 -346 24 -266 Z" fill="#2f7d32" stroke="{INK}" stroke-width="{sw*0.8}"/>')
    for (bx, by) in ((-150, -298), (-108, -316), (-66, -302), (-24, -292), (-128, -276), (-84, -276), (-40, -276)):
        o.append(ball(bx, by, 19, sw=3))
    o.append(f'<path d="M -186 -266 Q -196 -346 -86 -350 Q 24 -346 24 -266" fill="none" stroke="#c9f0c0" stroke-width="2.5" stroke-dasharray="3 9"/>'
             f'<path d="M -170 -300 L 10 -290 M -150 -330 L -10 -320" stroke="#c9a46a" stroke-width="4" opacity="0.9"/>')
    o.append(f'<g transform="translate(60,-286) rotate(-12)"><rect x="-6" y="0" width="12" height="26" fill="#6a6f77" stroke="{INK}" stroke-width="3"/>'
             f'<path d="M -20 -12 L 10 -12 L 70 -44 L 70 22 L 10 -6 L -20 -6 Z" fill="#c9ced6" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
             f'<ellipse cx="70" cy="-11" rx="10" ry="33" fill="#8a9099" stroke="{INK}" stroke-width="5"/></g>')
    o.append('</g>')
    return "".join(o)


def buzina(x, y, frac):
    """Balão saindo da corneta: anel de 8 gomos que enche até a próxima bola."""
    o = []
    o.append(f'<path d="M {x-90} {y-74} Q {x-96} {y-96} {x-72} {y-98} L {x+72} {y-98} Q {x+96} {y-96} {x+92} {y-72} L {x+92} {y+62} Q {x+94} {y+84} {x+70} {y+86} L {x-34} {y+86} L {x-70} {y+122} L {x-56} {y+86} L {x-70} {y+86} Q {x-94} {y+84} {x-92} {y+62} Z" '
             f'fill="#fff3dc" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>')
    r1, r2, n = 54, 34, 8
    on = int(round(frac * n))
    for i in range(n):
        a0 = -math.pi / 2 + i * 2 * math.pi / n + 0.06
        a1 = a0 + 2 * math.pi / n - 0.12
        p = lambda r, a: f"{x + r*math.cos(a):.1f} {y - 6 + r*math.sin(a):.1f}"
        d = f"M {p(r1,a0)} A {r1} {r1} 0 0 1 {p(r1,a1)} L {p(r2,a1)} A {r2} {r2} 0 0 0 {p(r2,a0)} Z"
        o.append(f'<path d="{d}" fill="{"#ff7a1f" if i < on else "#e8d6b4"}" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>')
    o.append(ball(x, y - 6, 24, 4))
    o.append(text(x, y + 74, "BI-BI!", 28, "Luckiest Guy", "#e4002b", "middle", INK, 4))
    return "".join(o)


# ---------------------------------------------------------------- tela
def main_screen():
    defs = varzea_defs() + led_defs() + chalk_defs()
    b = [varzea_scene(sw=6, field_top=560, field_bot=1640, field=False)]
    b.append(field_v3(560, 1640))
    b.append(dog(170, 760, 0.62))
    items = [
        ("fred", 270, 930, 0.92, "celebrate", False),
        ("obina", 840, 860, 0.86, "stand", True),
        ("walter", 600, 1250, 0.88, "hips", True),
        ("leo", 330, 1300, 0.9, "stand", False),
        ("deyverson", 620, 1040, 0.86, "run", False),
        ("cassio", 540, 760, 0.8, "gk", False),
        ("felipe", 470, 1480, 0.92, "point", True),
        ("diego", 950, 1010, 0.84, "cross", True),
        ("leo", 180, 1500, 0.88, "juggle", False),
    ]
    b.append(field_cast(6, items))
    b.append(dragged_leo(430, 1150))
    # Bola de Ouro rolando
    b.append(f'<path d="M 1080 640 Q 1010 650 990 690" stroke="#ffe680" stroke-width="12" fill="none" opacity="0.5" stroke-linecap="round"/>')
    b.append(ball(975, 700, 30, 5, gold=True))
    for (cx_, cy_, r_, t) in ((300, 760, 22, 0.6), (370, 560, 20, 0.9), (420, 380, 18, 1.0)):
        b.append(coin(cx_, cy_, r_, 4, t))
    b.append(floater(330, 690, "+128", 58))
    b.append(floater(960, 640, "+64", 44, rot=5))
    b.append(f'<path d="M 270 790 Q 330 600 430 330" stroke="#ffe14d" stroke-width="5" fill="none" stroke-dasharray="4 16" stroke-linecap="round" opacity="0.8"/>')
    # Kombi do olheiro, com a próxima bola saindo pela porta
    kx, ky = 806, 1508
    b.append(kombi_v3(kx, ky, 0.8))
    b.append(f'<path d="M {kx+30} {ky+22} q 24 -12 50 -2" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round" opacity="0.8"/>'
             f'<path d="M {kx+26} {ky+40} q 26 -4 46 8" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round" opacity="0.6"/>')
    b.append(shadow(kx - 4, ky + 52, 22, 0.35))
    b.append(ball(kx - 4, ky + 32, 22, 4))
    b.append(f'<g transform="translate(975,1172) scale(0.74) translate(-975,-1172)">' + buzina(975, 1172, 0.7) + '</g>')
    b.append(text(892, 1150, "toque pra", 30, "Kalam", "#fff", "end", INK, 6, weight=700))
    b.append(text(892, 1184, "acelerar", 30, "Kalam", "#fff", "end", INK, 6, weight=700))
    b.append(f'<rect width="{W}" height="{H}" fill="url(#vignette)"/>')
    # HUD
    b.append(placar_plaquinhas())
    b.append(dir_a.stage_sign(220, 330))
    b.append(tabua_coletes())
    b.append(dir_a.clipboard(1590))
    return svg_doc("".join(b), defs)


if __name__ == "__main__":
    open("out/v3_principal.svg", "w").write(main_screen())
