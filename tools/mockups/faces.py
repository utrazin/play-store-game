"""Cabeças e rostos com identidade própria para cada jogador.

Cada jogador tem um dicionário "f" em PLAYERS com:
  head  formato da cabeça (round, long, square, pear, egg, bean)
  hs    tamanho da cabeça; wr largura relativa
  eyes  big, dots, sleepy, narrow, crazy, angry
  es    distância entre os olhos
  brows thin, thick, unibrow, raised, angry
  nose  button, wide, big, long
  mouth grin, toothy, laugh, smile, smirk, flat, shout, tongue, grit
  ear   tamanho da orelha
  hair  buzz, afro, curly, crest, slick, receding, shaved
  hl    altura da linha do cabelo; sd tamanho da costeleta
"""
import math

INK = "#1d0f07"

HEADS = {
    #        tw    th    jw    cw    bh
    "round": (1.00, 1.32, 1.00, 0.45, 1.00),
    "long": (0.95, 1.50, 0.90, 0.38, 1.32),
    "square": (1.14, 1.16, 1.16, 0.82, 0.98),
    "pear": (0.80, 1.16, 1.18, 0.78, 1.06),
    "egg": (1.14, 1.52, 0.80, 0.28, 0.92),
    "bean": (1.06, 1.18, 1.10, 0.66, 0.84),
}

_n = [0]


def _id(p):
    _n[0] += 1
    return f"{p}{_n[0]}"


def _shade(h, f):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    if f < 1:
        r, g, b = (int(c * f) for c in (r, g, b))
    else:
        r, g, b = (int(c + (255 - c) * (f - 1)) for c in (r, g, b))
    return "#%02x%02x%02x" % (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))


def head_path(cx, cy, rx, r, sh):
    tw, th, jw, cw, bh = sh
    return (f'M {cx-rx:.1f} {cy:.1f} C {cx-rx*tw:.1f} {cy-r*th:.1f} {cx+rx*tw:.1f} {cy-r*th:.1f} {cx+rx:.1f} {cy:.1f} '
            f'C {cx+rx*jw:.1f} {cy+r*bh*0.72:.1f} {cx+rx*cw:.1f} {cy+r*bh:.1f} {cx:.1f} {cy+r*bh:.1f} '
            f'C {cx-rx*cw:.1f} {cy+r*bh:.1f} {cx-rx*jw:.1f} {cy+r*bh*0.72:.1f} {cx-rx:.1f} {cy:.1f} Z')


def top_point(cx, cy, rx, r, sh, t):
    """Ponto e normal no arco de cima da cabeça (t de 0 a 1, esquerda para direita)."""
    tw, th = sh[0], sh[1]
    P = [(cx - rx, cy), (cx - rx * tw, cy - r * th), (cx + rx * tw, cy - r * th), (cx + rx, cy)]
    u = 1 - t
    x = u**3 * P[0][0] + 3 * u * u * t * P[1][0] + 3 * u * t * t * P[2][0] + t**3 * P[3][0]
    y = u**3 * P[0][1] + 3 * u * u * t * P[1][1] + 3 * u * t * t * P[2][1] + t**3 * P[3][1]
    dx = 3 * u * u * (P[1][0] - P[0][0]) + 6 * u * t * (P[2][0] - P[1][0]) + 3 * t * t * (P[3][0] - P[2][0])
    dy = 3 * u * u * (P[1][1] - P[0][1]) + 6 * u * t * (P[2][1] - P[1][1]) + 3 * t * t * (P[3][1] - P[2][1])
    L = math.hypot(dx, dy) or 1
    return x, y, dy / L, -dx / L  # normal para fora


def draw_head(p, cx, cy, hr, hrx, sw, look, sil, C):
    F = p["f"]
    sh = HEADS[F.get("head", "round")]
    skin, hair = p["skin"], p["hair"]
    skin_d = _shade(skin, 0.72)
    ex = p.get("extra", [])
    o = []
    hp = head_path(cx, cy, hrx, hr, sh)
    bh = sh[4]
    # cabelo comprido: a massa de trás vem antes das orelhas e da cabeça
    style0 = F.get("hair", "buzz")
    if hair and style0 in ("long", "locks"):
        lb = F.get("len", 1.0)
        yb = cy + hr * (0.55 + 0.5 * lb)
        L, R_ = cx - hrx * 1.12, cx + hrx * 1.12
        if style0 == "long":
            d = (f'M {cx-hrx*0.9:.1f} {cy-hr*0.9:.1f} C {L-8:.1f} {cy-hr*0.2:.1f} {L-6:.1f} {yb-hr*0.3:.1f} {L+6:.1f} {yb:.1f} '
                 f'Q {cx-hrx*0.55:.1f} {yb+10:.1f} {cx-hrx*0.3:.1f} {yb-8:.1f} Q {cx:.1f} {yb+6:.1f} {cx+hrx*0.3:.1f} {yb-8:.1f} '
                 f'Q {cx+hrx*0.55:.1f} {yb+10:.1f} {R_-6:.1f} {yb:.1f} C {R_+6:.1f} {yb-hr*0.3:.1f} {R_+8:.1f} {cy-hr*0.2:.1f} {cx+hrx*0.9:.1f} {cy-hr*0.9:.1f} Z')
            o.append(f'<path d="{d}" fill="{C(hair)}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
            if not sil:
                for k in (-1, 1):
                    o.append(f'<path d="M {cx+k*hrx*1.0:.1f} {cy-hr*0.1:.1f} Q {cx+k*hrx*1.08:.1f} {cy+hr*0.5:.1f} {cx+k*hrx*0.98:.1f} {yb-hr*0.15:.1f}" stroke="{_shade(hair,1.5)}" stroke-width="4" opacity="0.4" fill="none" stroke-linecap="round"/>')
        else:
            pts = []
            for i in range(9):
                t = i / 8.0
                yy = cy - hr * 0.6 + (yb - (cy - hr * 0.6)) * t
                pts.append((L + 4 - 6 * math.sin(t * 3.1), yy, 17))
                pts.append((R_ - 4 + 6 * math.sin(t * 3.1), yy, 17))
            for i in range(5):
                pts.append((cx - hrx * 0.8 + i * hrx * 0.4, yb + 2 - 6 * (i % 2), 17))
            for (xx, yy, rr) in pts:
                o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr+sw/2:.1f}" fill="{INK}"/>')
            o.append(f'<rect x="{L:.1f}" y="{cy-hr*0.6:.1f}" width="{R_-L:.1f}" height="{yb-cy+hr*0.6:.1f}" fill="{C(hair)}"/>')
            for (xx, yy, rr) in pts:
                o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr-sw/2:.1f}" fill="{C(hair)}"/>')
    # orelhas
    es_ = F.get("ear", 1.0)
    for side in (-1, 1):
        ecx = cx + side * (hrx - 2 + 4 * (es_ - 1))
        o.append(f'<ellipse cx="{ecx:.1f}" cy="{cy+4}" rx="{12*es_:.1f}" ry="{15*es_:.1f}" fill="{C(skin)}" stroke="{INK}" stroke-width="{sw}"/>')
        if not sil:
            o.append(f'<path d="M {ecx:.1f} {cy-2-4*(es_-1):.1f} q {side*6*es_:.1f} {6*es_:.1f} 0 {12*es_:.1f}" stroke="{skin_d}" stroke-width="3" fill="none"/>')
        if "earring" in ex and side == 1 and not sil:
            o.append(f'<circle cx="{ecx+2:.1f}" cy="{cy+18*es_:.1f}" r="5" fill="#ffd23f" stroke="{INK}" stroke-width="2.5"/>')
    hid = _id("hd")
    o.append(f'<clipPath id="{hid}"><path d="{hp}"/></clipPath>')
    if "double_chin" in ex:
        o.append(f'<path d="M {cx-hrx*0.55:.1f} {cy+hr*bh*0.86:.1f} Q {cx:.1f} {cy+hr*bh*1.22:.1f} {cx+hrx*0.55:.1f} {cy+hr*bh*0.86:.1f}" fill="{C(skin)}" stroke="{INK}" stroke-width="{sw}"/>')
    o.append(f'<path d="{hp}" fill="{C(skin)}"/>')
    if not sil:
        o.append(f'<g clip-path="url(#{hid})"><ellipse cx="{cx+hrx*0.95:.1f}" cy="{cy+10:.1f}" rx="{hrx*0.75:.1f}" ry="{hr*1.6:.1f}" fill="#000" opacity="0.15"/>'
                 f'<ellipse cx="{cx-hrx*0.45:.1f}" cy="{cy-hr*0.62:.1f}" rx="{hrx*0.4:.1f}" ry="{hr*0.26:.1f}" fill="#fff" opacity="0.15"/></g>')
        # barba
        my = cy + hr * 0.52 * bh + hr * 0.05
        if "beard" in ex or "stubble" in ex or "chinstrap" in ex:
            op = {"beard": 0.92, "stubble": 0.32, "chinstrap": 0.9}[next(k for k in ("beard", "chinstrap", "stubble") if k in ex)]
            if "chinstrap" in ex:
                d = (f'M {cx-hrx-4:.1f} {cy+2:.1f} Q {cx-hrx*0.8:.1f} {cy+hr*bh*0.9:.1f} {cx:.1f} {cy+hr*bh+4:.1f} '
                     f'Q {cx+hrx*0.8:.1f} {cy+hr*bh*0.9:.1f} {cx+hrx+4:.1f} {cy+2:.1f} L {cx+hrx*0.82:.1f} {cy+4:.1f} '
                     f'Q {cx+hrx*0.62:.1f} {cy+hr*bh*0.78:.1f} {cx:.1f} {cy+hr*bh*0.84:.1f} Q {cx-hrx*0.62:.1f} {cy+hr*bh*0.78:.1f} {cx-hrx*0.82:.1f} {cy+4:.1f} Z')
                o.append(f'<g clip-path="url(#{hid})"><path d="{d}" fill="{hair}" opacity="{op}"/></g>')
            else:
                o.append(f'<g clip-path="url(#{hid})"><path d="M {cx-hrx:.1f} {cy+4:.1f} Q {cx-hrx*0.6:.1f} {cy+hr*bh*0.95:.1f} {cx:.1f} {cy+hr*bh*1.05:.1f} '
                         f'Q {cx+hrx*0.6:.1f} {cy+hr*bh*0.95:.1f} {cx+hrx:.1f} {cy+4:.1f} L {cx+hrx:.1f} {cy+hr*2:.1f} L {cx-hrx:.1f} {cy+hr*2:.1f} Z" fill="{hair}" opacity="{op}"/>'
                         f'<ellipse cx="{cx:.1f}" cy="{my-2:.1f}" rx="{hrx*0.44:.1f}" ry="{hr*0.24:.1f}" fill="{skin}"/>'
                         f'<ellipse cx="{cx:.1f}" cy="{cy+hr*0.22:.1f}" rx="{hrx*0.62:.1f}" ry="{hr*0.3:.1f}" fill="{skin}"/></g>')
                if "beard" in ex:
                    # textura de barba
                    for i in range(7):
                        a = math.radians(200 + i * 20)
                        bx = cx + hrx * 0.72 * math.cos(a) * -1
                        by = cy + hr * bh * 0.6 + abs(math.sin(a)) * hr * 0.25
                        o.append(f'<path d="M {bx:.1f} {by:.1f} l 3 6" stroke="{_shade(hair,1.6)}" stroke-width="2.5" opacity="0.4" stroke-linecap="round"/>')
    # cabelo rente (cortado pelo formato da cabeça)
    style = F.get("hair", "buzz")
    hl = F.get("hl", 0.56)
    sd = F.get("sd", 0.0)
    if hair and style in ("buzz", "afro", "curly", "crest", "slick", "receding", "shaved", "cropped", "twotone", "long", "locks"):
        col = C("#2e2218" if style == "crest" else hair)
        if style == "receding":
            line = (f'M {cx-hrx-20:.1f} {cy+hr*sd:.1f} L {cx-hrx*0.9:.1f} {cy-hr*0.25:.1f} '
                    f'C {cx-hrx*0.7:.1f} {cy-hr*0.7:.1f} {cx-hrx*0.45:.1f} {cy-hr*0.95:.1f} {cx-hrx*0.25:.1f} {cy-hr*0.78:.1f} '
                    f'Q {cx:.1f} {cy-hr*0.72:.1f} {cx+hrx*0.25:.1f} {cy-hr*0.78:.1f} '
                    f'C {cx+hrx*0.45:.1f} {cy-hr*0.95:.1f} {cx+hrx*0.7:.1f} {cy-hr*0.7:.1f} {cx+hrx*0.9:.1f} {cy-hr*0.25:.1f} L {cx+hrx+20:.1f} {cy+hr*sd:.1f}')
        elif style == "slick":
            line = (f'M {cx-hrx-20:.1f} {cy+hr*sd:.1f} L {cx-hrx*0.88:.1f} {cy-hr*0.2:.1f} '
                    f'C {cx-hrx*0.6:.1f} {cy-hr*0.5:.1f} {cx-hrx*0.1:.1f} {cy-hr*0.62:.1f} {cx+hrx*0.3:.1f} {cy-hr*0.5:.1f} '
                    f'C {cx+hrx*0.6:.1f} {cy-hr*0.42:.1f} {cx+hrx*0.85:.1f} {cy-hr*0.3:.1f} {cx+hrx*0.9:.1f} {cy-hr*0.15:.1f} L {cx+hrx+20:.1f} {cy+hr*sd:.1f}')
        else:
            line = (f'M {cx-hrx-20:.1f} {cy+hr*sd:.1f} L {cx-hrx*0.86:.1f} {cy-hr*0.18:.1f} '
                    f'C {cx-hrx*0.55:.1f} {cy-hr*hl:.1f} {cx+hrx*0.55:.1f} {cy-hr*hl:.1f} {cx+hrx*0.86:.1f} {cy-hr*0.18:.1f} L {cx+hrx+20:.1f} {cy+hr*sd:.1f}')
        region = line + f' L {cx+hrx+20:.1f} {cy-hr*3:.1f} L {cx-hrx-20:.1f} {cy-hr*3:.1f} Z'
        op = 0.45 if style == "shaved" else (0.62 if style == "twotone" else 1)
        o.append(f'<g clip-path="url(#{hid})"><path d="{region}" fill="{col}" opacity="{op}"/>')
        if style == "cropped" and not sil:
            # cabelo bem rente, com textura de pontinhos (corte baixinho)
            for i in range(26):
                tx = cx - hrx * 0.8 + (i * 37 % 100) / 100 * hrx * 1.6
                ty = cy - hr * (hl + 0.08) - (i * 53 % 100) / 100 * hr * 0.55
                o.append(f'<circle cx="{tx:.1f}" cy="{ty:.1f}" r="2.6" fill="{_shade(hair, 1.5)}" opacity="0.35"/>')
        if style == "twotone":
            # laterais na máquina e o topo de outra cor (descolorido/platinado)
            hl2 = F.get("hl2", hl + 0.22)
            tcol = C(F.get("top_col", "#e8c766"))
            top_line = (f'M {cx-hrx*0.7:.1f} {cy-hr*0.3:.1f} '
                        f'C {cx-hrx*0.5:.1f} {cy-hr*hl2:.1f} {cx+hrx*0.5:.1f} {cy-hr*hl2:.1f} {cx+hrx*0.7:.1f} {cy-hr*0.3:.1f}')
            if not F.get("top_curls"):
                o.append(f'<path d="{top_line} L {cx+hrx*0.7:.1f} {cy-hr*3:.1f} L {cx-hrx*0.7:.1f} {cy-hr*3:.1f} Z" fill="{tcol}"/>')
            if not sil and not F.get("top_curls"):
                o.append(f'<path d="{top_line}" stroke="{_shade(F.get("top_col", "#e8c766"), 0.55)}" stroke-width="3" fill="none"/>')
                for i in range(18):
                    tx = cx - hrx * 0.55 + (i * 41 % 100) / 100 * hrx * 1.1
                    ty = cy - hr * (hl2 + 0.1) - (i * 29 % 100) / 100 * hr * 0.5
                    o.append(f'<circle cx="{tx:.1f}" cy="{ty:.1f}" r="2.4" fill="{hair}" opacity="0.25"/>')
        if not sil and style not in ("shaved", "twotone"):
            o.append(f'<path d="{line}" stroke="{INK}" stroke-width="{sw*0.6}" fill="none" stroke-linejoin="round"/>')
            o.append(f'<ellipse cx="{cx-hrx*0.3:.1f}" cy="{cy-hr*sh[1]*0.68:.1f}" rx="{hrx*0.35:.1f}" ry="{hr*0.1:.1f}" fill="#fff" opacity="0.14"/>')
        o.append('</g>')
    # contorno da cabeça
    o.append(f'<path d="{hp}" fill="none" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
    # volumes de cabelo por cima
    if style in ("afro", "curly"):
        R = 15 if style == "afro" else 19
        n = 11 if style == "afro" else 13
        pts = []
        for i in range(n):
            t = 0.04 + 0.92 * i / (n - 1)
            x, y, nx, ny = top_point(cx, cy, hrx, hr, sh, t)
            off = 5 if style == "afro" else 9 + 6 * ((i * 7) % 3)
            pts.append((x + nx * off, y + ny * off, R + (3 if style == "curly" and i % 2 else 0)))
        if style == "curly":
            x, y, _, _ = top_point(cx, cy, hrx, hr, sh, 0.5)
            for k in (-1, 0, 1):
                pts.append((x + k * hrx * 0.4, y - 22 - (8 if k == 0 else 0), 20))
        for (xx, yy, rr) in pts:
            o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr+sw/2:.1f}" fill="{INK}"/>')
        for (xx, yy, rr) in pts:
            o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr-sw/2:.1f}" fill="{C(hair)}"/>')
        if not sil:
            for (xx, yy, rr) in pts[::2]:
                o.append(f'<path d="M {xx-6:.1f} {yy-3:.1f} q 6 -6 12 0" stroke="#fff" stroke-width="3" opacity="0.18" fill="none"/>')
    if style == "locks":
        pts = []
        for i in range(9):
            t = 0.1 + 0.8 * i / 8
            x, y, nx, ny = top_point(cx, cy, hrx, hr, sh, t)
            pts.append((x + nx * 4, y + ny * 4 + hr * (1.0 - F.get("hl", 0.6)) * 0.0, 13 + 2 * (i % 2)))
        for (xx, yy, rr) in pts:
            o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr+sw/2:.1f}" fill="{INK}"/>')
        for (xx, yy, rr) in pts:
            o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr-sw/2:.1f}" fill="{C(hair)}"/>')
        if not sil:
            for (xx, yy, rr) in pts[::2]:
                o.append(f'<path d="M {xx-5:.1f} {yy-2:.1f} q 5 -5 10 0" stroke="#fff" stroke-width="3" opacity="0.18" fill="none"/>')
    if style == "bald" and not sil:
        o.append(f'<ellipse cx="{cx-hrx*0.25:.1f}" cy="{cy-hr*0.95:.1f}" rx="{hrx*0.28:.1f}" ry="{hr*0.12:.1f}" fill="#fff" opacity="0.35"/>')
    if style == "twotone" and F.get("top_curls"):
        tcol = C(F.get("top_col", "#e8c766"))
        pts = []
        small = F.get("top_curls") == "small"
        n = 11 if small else 9
        for i in range(n):
            t = (0.16 + 0.68 * i / (n - 1))
            x, y, nx, ny = top_point(cx, cy, hrx, hr, sh, t)
            off = (2 + 3 * ((i * 5) % 2)) if small else (6 + 8 * ((i * 5) % 3))
            pts.append((x + nx * off, y + ny * off, (9 + 2 * (i % 2)) if small else (15 + 3 * (i % 2))))
        x, y, _, _ = top_point(cx, cy, hrx, hr, sh, 0.5)
        if small:
            pts += [(x - hrx * 0.3, y + 4, 10), (x + hrx * 0.25, y + 2, 10), (x, y - 6, 11)]
        else:
            pts += [(x - hrx * 0.25, y - 20, 16), (x + hrx * 0.2, y - 26, 17), (x, y - 12, 16)]
        for (xx, yy, rr) in pts:
            o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr+sw/2:.1f}" fill="{INK}"/>')
        for (xx, yy, rr) in pts:
            o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr-sw/2:.1f}" fill="{tcol}"/>')
        if not sil:
            for (xx, yy, rr) in pts:
                o.append(f'<path d="M {xx-6:.1f} {yy+2:.1f} q 6 -8 12 -2" stroke="{_shade(F.get("top_col", "#e8c766"), 0.6)}" stroke-width="3" fill="none" stroke-linecap="round"/>')
            for (xx, yy, rr) in pts[::3]:
                o.append(f'<circle cx="{xx-4:.1f}" cy="{yy-6:.1f}" r="3" fill="#fff" opacity="0.55"/>')
    elif style == "twotone" and not sil:
        # topo curto platinado: risquinhos de textura e brilho
        x, y, _, _ = top_point(cx, cy, hrx, hr, sh, 0.5)
        o.append(f'<path d="M {cx-hrx*0.45:.1f} {y+18:.1f} Q {cx:.1f} {y+2:.1f} {cx+hrx*0.45:.1f} {y+18:.1f}" stroke="#fff" stroke-width="5" opacity="0.5" fill="none" stroke-linecap="round"/>')
    if style == "crest":
        x, y, _, _ = top_point(cx, cy, hrx, hr, sh, 0.5)
        w = hrx * 0.5
        d2 = (f'M {x-w:.1f} {y+14:.1f} C {x-w*1.1:.1f} {y-22:.1f} {x-w*0.4:.1f} {y-36:.1f} {x-w*0.1:.1f} {y-40:.1f} '
              f'L {x:.1f} {y-56:.1f} L {x+w*0.35:.1f} {y-40:.1f} L {x+w*0.7:.1f} {y-60:.1f} L {x+w*0.85:.1f} {y-34:.1f} '
              f'L {x+w*1.4:.1f} {y-44:.1f} C {x+w*1.2:.1f} {y-20:.1f} {x+w*1.1:.1f} {y:.1f} {x+w:.1f} {y+14:.1f} Q {x:.1f} {y+4:.1f} {x-w:.1f} {y+14:.1f} Z')
        o.append(f'<path d="{d2}" fill="{C(hair)}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
        if not sil:
            o.append(f'<path d="M {x-w*0.4:.1f} {y-14:.1f} Q {x:.1f} {y-48:.1f} {x+w*0.4:.1f} {y-52:.1f}" stroke="#fff6c0" stroke-width="5" fill="none" stroke-linecap="round" opacity="0.8"/>')
    if style == "slick" and not sil:
        x, y, _, _ = top_point(cx, cy, hrx, hr, sh, 0.35)
        o.append(f'<path d="M {cx-hrx*0.5:.1f} {cy-hr*0.62:.1f} Q {cx:.1f} {cy-hr*1.1:.1f} {cx+hrx*0.8:.1f} {cy-hr*0.55:.1f}" stroke="#fff" stroke-width="4" opacity="0.22" fill="none"/>')
    if "headband" in ex:
        y0 = cy - hr * hl - 2
        o.append(f'<g clip-path="url(#{hid})"><path d="M {cx-hrx-6:.1f} {y0+4:.1f} Q {cx:.1f} {y0-16:.1f} {cx+hrx+6:.1f} {y0+4:.1f} L {cx+hrx+6:.1f} {y0+20:.1f} Q {cx:.1f} {y0} {cx-hrx-6:.1f} {y0+20:.1f} Z" fill="{C("#ffffff")}" stroke="{INK}" stroke-width="{sw*0.7}"/></g>')
        o.append(f'<path d="M {cx+hrx-4:.1f} {y0+10:.1f} q 24 4 32 26 M {cx+hrx-4:.1f} {y0+14:.1f} q 14 14 14 34" stroke="{INK}" stroke-width="{sw*2.2}" fill="none" stroke-linecap="round"/>'
                 f'<path d="M {cx+hrx-4:.1f} {y0+10:.1f} q 24 4 32 26 M {cx+hrx-4:.1f} {y0+14:.1f} q 14 14 14 34" stroke="{C("#ffffff")}" stroke-width="{sw}" fill="none" stroke-linecap="round"/>')
    if not sil:
        o.append(face(F, cx, cy, hrx, hr, sh, skin, hair, sw, look, ex))
    return "".join(o)


def _eye(kind, x, y, rx, r, sw, look, side, skin):
    o = []
    lx = look * 5
    if kind == "dots":
        o.append(f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{r*0.12:.1f}" ry="{r*0.15:.1f}" fill="#fff" stroke="{INK}" stroke-width="{sw*0.5:.1f}"/>'
                 f'<ellipse cx="{x+lx:.1f}" cy="{y+1:.1f}" rx="{r*0.075:.1f}" ry="{r*0.11:.1f}" fill="{INK}"/>'
                 f'<circle cx="{x+lx-2:.1f}" cy="{y-3:.1f}" r="{r*0.03:.1f}" fill="#fff"/>')
        return "".join(o)
    ex_, ey_, pr = {
        "big": (rx * 0.23, r * 0.28, r * 0.12),
        "sleepy": (rx * 0.2, r * 0.2, r * 0.1),
        "narrow": (rx * 0.2, r * 0.1, r * 0.075),
        "angry": (rx * 0.2, r * 0.22, r * 0.1),
        "crazy": (rx * (0.26 if side < 0 else 0.18), r * (0.32 if side < 0 else 0.2), r * 0.07),
    }[kind]
    cid = _id("ey")
    o.append(f'<clipPath id="{cid}"><ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{ex_:.1f}" ry="{ey_:.1f}"/></clipPath>')
    o.append(f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{ex_:.1f}" ry="{ey_:.1f}" fill="#fff"/>')
    px = x + lx + (side * -3 if kind == "crazy" else side)
    py = y + (2 if kind != "crazy" else (-4 if side < 0 else 5))
    o.append(f'<g clip-path="url(#{cid})"><circle cx="{px:.1f}" cy="{py:.1f}" r="{pr:.1f}" fill="{INK}"/>'
             f'<circle cx="{px-2.5:.1f}" cy="{py-2.5:.1f}" r="{pr*0.35:.1f}" fill="#fff"/>')
    if kind == "sleepy":
        o.append(f'<rect x="{x-ex_-2:.1f}" y="{y-ey_-2:.1f}" width="{ex_*2+4:.1f}" height="{ey_*0.95+2:.1f}" fill="{skin}"/>'
                 f'<rect x="{x-ex_-2:.1f}" y="{y-ey_-2:.1f}" width="{ex_*2+4:.1f}" height="{ey_*0.95+2:.1f}" fill="#000" opacity="0.08"/>')
    if kind == "angry":
        o.append(f'<path d="M {x-ex_-2:.1f} {y-ey_-2:.1f} L {x+ex_+2:.1f} {y-ey_-2:.1f} L {x+side*(-ex_-2):.1f} {y-ey_*0.1:.1f} L {x+side*(ex_+2):.1f} {y-ey_*0.75:.1f} Z" fill="{skin}"/>')
    o.append('</g>')
    o.append(f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{ex_:.1f}" ry="{ey_:.1f}" fill="none" stroke="{INK}" stroke-width="{sw*0.7:.1f}"/>')
    if kind == "sleepy":
        o.append(f'<path d="M {x-ex_-1:.1f} {y-ey_*0.05:.1f} Q {x:.1f} {y-ey_*0.25:.1f} {x+ex_+1:.1f} {y-ey_*0.05:.1f}" stroke="{INK}" stroke-width="{sw*0.9:.1f}" fill="none" stroke-linecap="round"/>')
    if kind == "angry":
        o.append(f'<path d="M {x+side*(-ex_-3):.1f} {y-ey_*0.05:.1f} L {x+side*(ex_+3):.1f} {y-ey_*0.8:.1f}" stroke="{INK}" stroke-width="{sw*0.9:.1f}" stroke-linecap="round"/>')
    return "".join(o)


def face(F, cx, cy, rx, r, sh, skin, hair, sw, look, ex):
    o = []
    bh = sh[4]
    ey = cy - r * 0.06 + r * F.get("ey", 0.0)
    es = F.get("es", 0.36)
    eyes = F.get("eyes", "big")
    for side in (-1, 1):
        o.append(_eye(eyes, cx + side * rx * es, ey, rx, r, sw, look, side, skin))
        if "bags" in ex:
            o.append(f'<path d="M {cx+side*rx*es-rx*0.16:.1f} {ey+r*0.24:.1f} q {rx*0.16:.1f} {r*0.1:.1f} {rx*0.32:.1f} 0" stroke="{_shade(skin,0.6)}" stroke-width="3" fill="none" stroke-linecap="round"/>')
    # sobrancelhas
    brows = F.get("brows", "thin")
    bcol = INK if brows != "thin" else INK
    by = ey - r * (0.4 if eyes != "narrow" else 0.28)
    if brows == "unibrow":
        o.append(f'<path d="M {cx-rx*0.62:.1f} {by-6:.1f} L {cx-rx*0.12:.1f} {by+8:.1f} Q {cx:.1f} {by+4:.1f} {cx+rx*0.12:.1f} {by+8:.1f} L {cx+rx*0.62:.1f} {by-6:.1f}" '
                 f'stroke="{bcol}" stroke-width="{sw*2.6:.1f}" fill="none" stroke-linejoin="round" stroke-linecap="round"/>')
    else:
        for side in (-1, 1):
            x0, x1 = cx + side * rx * (es - 0.2), cx + side * rx * (es + 0.22)
            if brows == "thin":
                o.append(f'<path d="M {x0:.1f} {by:.1f} Q {(x0+x1)/2:.1f} {by-9:.1f} {x1:.1f} {by-2:.1f}" stroke="{bcol}" stroke-width="{sw*1.1:.1f}" fill="none" stroke-linecap="round"/>')
            elif brows == "thick":
                o.append(f'<path d="M {x0:.1f} {by+1:.1f} Q {(x0+x1)/2:.1f} {by-6:.1f} {x1:.1f} {by:.1f}" stroke="{bcol}" stroke-width="{sw*2.6:.1f}" fill="none" stroke-linecap="round"/>')
            elif brows == "angry":
                o.append(f'<path d="M {x0:.1f} {by+10:.1f} L {x1:.1f} {by-6:.1f}" stroke="{bcol}" stroke-width="{sw*2.4:.1f}" stroke-linecap="round"/>')
            elif brows == "raised":
                lift = 14 if side > 0 else 0
                o.append(f'<path d="M {x0:.1f} {by-lift+2:.1f} Q {(x0+x1)/2:.1f} {by-lift-12:.1f} {x1:.1f} {by-lift+2:.1f}" stroke="{bcol}" stroke-width="{sw*1.5:.1f}" fill="none" stroke-linecap="round"/>')
    if "brow_slit" in ex:
        # risquinho na sobrancelha (marca registrada)
        x0 = cx + rx * (es + 0.06)
        for k in (0, 1):
            o.append(f'<path d="M {x0+k*8:.1f} {by-30:.1f} L {x0+k*8-2:.1f} {by-14:.1f}" stroke="{skin}" stroke-width="3.5" stroke-linecap="round"/>')
    # nariz
    nose = F.get("nose", "button")
    ny = cy + r * 0.24
    nd = _shade(skin, 0.55)
    if nose == "button":
        o.append(f'<ellipse cx="{cx+2:.1f}" cy="{ny:.1f}" rx="{rx*0.13:.1f}" ry="{r*0.1:.1f}" fill="{_shade(skin,0.84)}" stroke="{nd}" stroke-width="2.5"/>')
    elif nose == "wide":
        o.append(f'<path d="M {cx-rx*0.24:.1f} {ny+2:.1f} Q {cx-rx*0.26:.1f} {ny-r*0.14:.1f} {cx:.1f} {ny-r*0.12:.1f} Q {cx+rx*0.26:.1f} {ny-r*0.14:.1f} {cx+rx*0.24:.1f} {ny+2:.1f} Q {cx:.1f} {ny+r*0.12:.1f} {cx-rx*0.24:.1f} {ny+2:.1f} Z" fill="{_shade(skin,0.86)}" stroke="{nd}" stroke-width="3"/>'
                 f'<circle cx="{cx-rx*0.1:.1f}" cy="{ny+2:.1f}" r="3.2" fill="{nd}"/><circle cx="{cx+rx*0.1:.1f}" cy="{ny+2:.1f}" r="3.2" fill="{nd}"/>')
    elif nose == "big":
        o.append(f'<ellipse cx="{cx+3:.1f}" cy="{ny+2:.1f}" rx="{rx*0.22:.1f}" ry="{r*0.18:.1f}" fill="{_shade(skin,0.9)}" stroke="{INK}" stroke-width="{sw*0.7:.1f}"/>'
                 f'<ellipse cx="{cx-3:.1f}" cy="{ny-4:.1f}" rx="{rx*0.07:.1f}" ry="{r*0.05:.1f}" fill="#fff" opacity="0.45"/>')
    elif nose == "long":
        o.append(f'<path d="M {cx-2:.1f} {ey+r*0.08:.1f} Q {cx+rx*0.04:.1f} {ny:.1f} {cx+rx*0.16:.1f} {ny+r*0.1:.1f} Q {cx+rx*0.06:.1f} {ny+r*0.16:.1f} {cx-rx*0.06:.1f} {ny+r*0.1:.1f}" '
                 f'fill="{_shade(skin,0.88)}" stroke="{nd}" stroke-width="3" stroke-linejoin="round"/>')
    my = cy + r * 0.54 * bh + r * 0.04
    if "mustache" in ex:
        o.append(f'<path d="M {cx-rx*0.32:.1f} {my-r*0.06:.1f} Q {cx-rx*0.1:.1f} {my-r*0.24:.1f} {cx:.1f} {my-r*0.14:.1f} Q {cx+rx*0.1:.1f} {my-r*0.24:.1f} {cx+rx*0.32:.1f} {my-r*0.06:.1f} Q {cx:.1f} {my-r*0.08:.1f} {cx-rx*0.32:.1f} {my-r*0.06:.1f} Z" fill="{hair}" stroke="{INK}" stroke-width="2.5"/>')
    o.append(_mouth(F.get("mouth", "smile"), cx, my, rx, r, sw, ex))
    if "goatee" in ex:
        o.append(f'<path d="M {cx-rx*0.13:.1f} {cy+r*bh*0.86:.1f} Q {cx:.1f} {cy+r*bh*1.16:.1f} {cx+rx*0.13:.1f} {cy+r*bh*0.86:.1f} Z" fill="{hair}" stroke="{INK}" stroke-width="3"/>')
    for side in (-1, 1):
        o.append(f'<ellipse cx="{cx+side*rx*0.62:.1f}" cy="{cy+r*0.36:.1f}" rx="{rx*0.14:.1f}" ry="{r*0.08:.1f}" fill="#ff6b5a" opacity="0.2"/>')
    if "freckles" in ex:
        for side in (-1, 1):
            for k in range(3):
                o.append(f'<circle cx="{cx+side*rx*(0.5+0.08*k):.1f}" cy="{cy+r*(0.28+0.05*(k%2)):.1f}" r="2" fill="#8a4a2a" opacity="0.6"/>')
    return "".join(o)


def _mouth(kind, cx, my, rx, r, sw, ex):
    o = []
    if kind in ("grin", "laugh", "shout", "tongue", "toothy"):
        wmo = rx * {"grin": 0.4, "laugh": 0.46, "shout": 0.28, "tongue": 0.36, "toothy": 0.52}[kind]
        depth = r * {"grin": 0.3, "laugh": 0.42, "shout": 0.5, "tongue": 0.36, "toothy": 0.34}[kind]
        if kind == "shout":
            d = f'M {cx-wmo:.1f} {my-6:.1f} Q {cx:.1f} {my-14:.1f} {cx+wmo:.1f} {my-6:.1f} Q {cx+wmo:.1f} {my+depth:.1f} {cx:.1f} {my+depth:.1f} Q {cx-wmo:.1f} {my+depth:.1f} {cx-wmo:.1f} {my-6:.1f} Z'
        else:
            d = f'M {cx-wmo:.1f} {my-8:.1f} Q {cx:.1f} {my:.1f} {cx+wmo:.1f} {my-8:.1f} Q {cx+wmo*0.7:.1f} {my+depth:.1f} {cx:.1f} {my+depth:.1f} Q {cx-wmo*0.7:.1f} {my+depth:.1f} {cx-wmo:.1f} {my-8:.1f} Z'
        mid = _id("m")
        o.append(f'<clipPath id="{mid}"><path d="{d}"/></clipPath>')
        o.append(f'<path d="{d}" fill="#5a0f12"/>')
        th = {"toothy": 22, "shout": 12}.get(kind, 15)
        o.append(f'<g clip-path="url(#{mid})"><rect x="{cx-wmo:.1f}" y="{my-22:.1f}" width="{wmo*2:.1f}" height="{th+12}" fill="#fff"/>')
        if kind == "toothy":
            for k in range(-3, 4):
                o.append(f'<path d="M {cx+k*wmo*0.26:.1f} {my-10:.1f} L {cx+k*wmo*0.26:.1f} {my+th-10:.1f}" stroke="#c9c2b8" stroke-width="2"/>')
            o.append(f'<rect x="{cx-3:.1f}" y="{my-10:.1f}" width="6" height="{th:.1f}" fill="#5a0f12"/>')  # janelinha
        o.append(f'<ellipse cx="{cx:.1f}" cy="{my+depth:.1f}" rx="{wmo*0.6:.1f}" ry="{depth*0.45:.1f}" fill="#e2566a"/></g>')
        if kind == "tongue":
            o.append(f'<path d="M {cx-12:.1f} {my+depth-10:.1f} Q {cx-6:.1f} {my+depth+30:.1f} {cx+14:.1f} {my+depth-8:.1f}" fill="#e2566a" stroke="{INK}" stroke-width="3"/>'
                     f'<path d="M {cx+1:.1f} {my+depth-4:.1f} L {cx+1:.1f} {my+depth+10:.1f}" stroke="#a8323f" stroke-width="2"/>')
        o.append(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{sw*0.8:.1f}" stroke-linejoin="round"/>')
    elif kind == "grit":
        w, h = rx * 0.44, r * 0.2
        o.append(f'<rect x="{cx-w:.1f}" y="{my-h/2-4:.1f}" width="{w*2:.1f}" height="{h:.1f}" rx="6" fill="#fff" stroke="{INK}" stroke-width="{sw*0.8:.1f}"/>'
                 f'<path d="M {cx-w:.1f} {my-4:.1f} L {cx+w:.1f} {my-4:.1f}" stroke="{INK}" stroke-width="2.5"/>')
        for k in range(-2, 3):
            o.append(f'<path d="M {cx+k*w*0.36:.1f} {my-h/2-4:.1f} L {cx+k*w*0.36:.1f} {my+h/2-4:.1f}" stroke="{INK}" stroke-width="2"/>')
    elif kind == "smirk":
        o.append(f'<path d="M {cx-rx*0.28:.1f} {my:.1f} Q {cx:.1f} {my+10:.1f} {cx+rx*0.36:.1f} {my-12:.1f}" stroke="{INK}" stroke-width="{sw:.1f}" fill="none" stroke-linecap="round"/>'
                 f'<path d="M {cx+rx*0.3:.1f} {my-16:.1f} q 6 4 4 10" stroke="{INK}" stroke-width="3" fill="none" stroke-linecap="round"/>')
    elif kind == "flat":
        o.append(f'<path d="M {cx-rx*0.26:.1f} {my-2:.1f} Q {cx:.1f} {my+2:.1f} {cx+rx*0.26:.1f} {my-4:.1f}" stroke="{INK}" stroke-width="{sw:.1f}" fill="none" stroke-linecap="round"/>')
    else:  # smile
        o.append(f'<path d="M {cx-rx*0.3:.1f} {my-6:.1f} Q {cx:.1f} {my+16:.1f} {cx+rx*0.3:.1f} {my-6:.1f} Z" stroke="{INK}" stroke-width="{sw*0.8:.1f}" fill="#7a1a1e" stroke-linejoin="round"/>'
                 f'<path d="M {cx-rx*0.22:.1f} {my-4:.1f} L {cx+rx*0.22:.1f} {my-4:.1f}" stroke="#fff" stroke-width="5"/>')
    return "".join(o)
