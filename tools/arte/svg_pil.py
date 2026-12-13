"""Renderizador de SVG simples, só com Pillow e numpy, para quando o resvg não está instalado.

Cobre o que os bonecos de tools/mockups/lib.py usam: path (M L H V C S Q T A Z), circle,
ellipse, rect, line, polyline, polygon, g com transform e opacity, clip-path, text e
herança de fill/stroke. Gradiente vira a cor da primeira parada e filtro é ignorado,
então serve para os jogadores e as máscaras, não para os fundos (que usam ruído).

Desenha em 4x e reduz, para a borda sair suave.

Uso: python3 tools/arte/svg_pil.py entrada.svg saida.png
"""
import math
import os
import re
import sys
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw, ImageFont

S = 4  # supersample
FONTES = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "art", "fontes"))
FONTE_ARQ = {"anton": "Anton-Regular.ttf", "luckiest guy": "LuckiestGuy-Regular.ttf",
             "bowlby one": "BowlbyOne-Regular.ttf", "kalam": "Kalam-Bold.ttf",
             "permanent marker": "PermanentMarker-Regular.ttf"}
NOMES_COR = {"black": "#000000", "white": "#ffffff", "red": "#ff0000", "none": None, "transparent": None}
HERDA = ("fill", "stroke", "stroke-width", "stroke-linecap", "stroke-linejoin", "fill-opacity",
         "stroke-opacity", "fill-rule", "font-family", "font-size", "font-weight", "text-anchor",
         "paint-order", "stroke-miterlimit", "letter-spacing")


def _tag(el):
    return el.tag.split("}")[-1]


# ------------------------------------------------------------------ matrizes
def mat_mul(a, b):
    a0, a1, a2, a3, a4, a5 = a
    b0, b1, b2, b3, b4, b5 = b
    return (a0 * b0 + a2 * b1, a1 * b0 + a3 * b1, a0 * b2 + a2 * b3, a1 * b2 + a3 * b3,
            a0 * b4 + a2 * b5 + a4, a1 * b4 + a3 * b5 + a5)


IDENT = (1.0, 0.0, 0.0, 1.0, 0.0, 0.0)


def parse_transform(t):
    m = IDENT
    for nome, args in re.findall(r"(\w+)\s*\(([^)]*)\)", t or ""):
        v = [float(x) for x in re.split(r"[\s,]+", args.strip()) if x]
        if nome == "translate":
            k = (1, 0, 0, 1, v[0], v[1] if len(v) > 1 else 0)
        elif nome == "scale":
            k = (v[0], 0, 0, v[1] if len(v) > 1 else v[0], 0, 0)
        elif nome == "rotate":
            a = math.radians(v[0])
            c, s = math.cos(a), math.sin(a)
            k = (c, s, -s, c, 0, 0)
            if len(v) == 3:
                k = mat_mul(mat_mul((1, 0, 0, 1, v[1], v[2]), k), (1, 0, 0, 1, -v[1], -v[2]))
        elif nome == "matrix":
            k = tuple(v)
        elif nome == "skewX":
            k = (1, 0, math.tan(math.radians(v[0])), 1, 0, 0)
        elif nome == "skewY":
            k = (1, math.tan(math.radians(v[0])), 0, 1, 0, 0)
        else:
            continue
        m = mat_mul(m, k)
    return m


def aplicar(m, x, y):
    return (m[0] * x + m[2] * y + m[4], m[1] * x + m[3] * y + m[5])


def escala(m):
    return math.sqrt(abs(m[0] * m[3] - m[1] * m[2]))


# ------------------------------------------------------------------ path
def _tokens(d):
    for cmd, args in re.findall(r"([MmLlHhVvCcSsQqTtAaZz])([^MmLlHhVvCcSsQqTtAaZz]*)", d):
        nums = [float(x) for x in re.findall(r"[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?", args)]
        yield cmd, nums


def _bezier(pts, m, out):
    """Achata uma curva (pontos no espaço local) e põe os pontos já no espaço do desenho."""
    dev = [aplicar(m, *p) for p in pts]
    comp = sum(math.dist(dev[i], dev[i + 1]) for i in range(len(dev) - 1))
    n = max(2, min(200, int(comp / 1.5)))
    for i in range(1, n + 1):
        t = i / n
        if len(dev) == 3:
            (x0, y0), (x1, y1), (x2, y2) = dev
            u = 1 - t
            out.append((u * u * x0 + 2 * u * t * x1 + t * t * x2, u * u * y0 + 2 * u * t * y1 + t * t * y2))
        else:
            (x0, y0), (x1, y1), (x2, y2), (x3, y3) = dev
            u = 1 - t
            out.append((u ** 3 * x0 + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t ** 3 * x3,
                        u ** 3 * y0 + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t ** 3 * y3))


def _arco(x1, y1, rx, ry, phi, fa, fs, x2, y2, m, out):
    if rx == 0 or ry == 0:
        out.append(aplicar(m, x2, y2))
        return
    rx, ry = abs(rx), abs(ry)
    p = math.radians(phi)
    cp, sp = math.cos(p), math.sin(p)
    dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
    x1p, y1p = cp * dx + sp * dy, -sp * dx + cp * dy
    lam = x1p ** 2 / rx ** 2 + y1p ** 2 / ry ** 2
    if lam > 1:
        rx, ry = rx * math.sqrt(lam), ry * math.sqrt(lam)
    num = rx ** 2 * ry ** 2 - rx ** 2 * y1p ** 2 - ry ** 2 * x1p ** 2
    den = rx ** 2 * y1p ** 2 + ry ** 2 * x1p ** 2
    co = math.sqrt(max(0, num / den)) if den else 0
    if fa == fs:
        co = -co
    cxp, cyp = co * rx * y1p / ry, -co * ry * x1p / rx
    cx, cy = cp * cxp - sp * cyp + (x1 + x2) / 2, sp * cxp + cp * cyp + (y1 + y2) / 2

    def ang(ux, uy, vx, vy):
        a = math.atan2(ux * vy - uy * vx, ux * vx + uy * vy)
        return a
    t1 = ang(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
    dt = ang((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry)
    if not fs and dt > 0:
        dt -= 2 * math.pi
    elif fs and dt < 0:
        dt += 2 * math.pi
    n = max(4, int(abs(dt) * max(rx, ry) * escala(m) / 2))
    for i in range(1, n + 1):
        t = t1 + dt * i / n
        x = cx + rx * math.cos(t) * cp - ry * math.sin(t) * sp
        y = cy + rx * math.cos(t) * sp + ry * math.sin(t) * cp
        out.append(aplicar(m, x, y))


def path_polys(d, m):
    """Lista de (pontos no espaço do desenho, fechado?)."""
    subs = []
    cur = None
    x = y = sx = sy = 0.0
    lcx = lcy = None  # último ponto de controle (para S e T)
    ultimo = ""
    for cmd, n in _tokens(d):
        rel = cmd.islower()
        c = cmd.upper()
        if c == "Z":
            if cur is not None:
                subs.append((cur, True))
                cur = None
            x, y = sx, sy
            lcx = lcy = None
            ultimo = "Z"
            continue
        passo = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "T": 2, "A": 7}[c]
        i = 0
        primeiro = True
        while i + passo <= len(n) or (passo == 0):
            a = n[i:i + passo]
            i += passo
            ox, oy = (x, y) if rel else (0.0, 0.0)
            if c == "M" and primeiro:
                if cur is not None and len(cur) > 1:
                    subs.append((cur, False))
                x, y = a[0] + ox, a[1] + oy
                sx, sy = x, y
                cur = [aplicar(m, x, y)]
                lcx = lcy = None
            elif c in ("M", "L"):
                x, y = a[0] + ox, a[1] + oy
                cur.append(aplicar(m, x, y))
                lcx = lcy = None
            elif c == "H":
                x = a[0] + (x if rel else 0)
                cur.append(aplicar(m, x, y))
                lcx = lcy = None
            elif c == "V":
                y = a[0] + (y if rel else 0)
                cur.append(aplicar(m, x, y))
                lcx = lcy = None
            elif c == "C":
                p1 = (a[0] + ox, a[1] + oy)
                p2 = (a[2] + ox, a[3] + oy)
                p3 = (a[4] + ox, a[5] + oy)
                _bezier([(x, y), p1, p2, p3], m, cur)
                lcx, lcy = p2
                x, y = p3
            elif c == "S":
                p1 = (2 * x - lcx, 2 * y - lcy) if ultimo in "CS" and lcx is not None else (x, y)
                p2 = (a[0] + ox, a[1] + oy)
                p3 = (a[2] + ox, a[3] + oy)
                _bezier([(x, y), p1, p2, p3], m, cur)
                lcx, lcy = p2
                x, y = p3
            elif c == "Q":
                p1 = (a[0] + ox, a[1] + oy)
                p2 = (a[2] + ox, a[3] + oy)
                _bezier([(x, y), p1, p2], m, cur)
                lcx, lcy = p1
                x, y = p2
            elif c == "T":
                p1 = (2 * x - lcx, 2 * y - lcy) if ultimo in "QT" and lcx is not None else (x, y)
                p2 = (a[0] + ox, a[1] + oy)
                _bezier([(x, y), p1, p2], m, cur)
                lcx, lcy = p1
                x, y = p2
            elif c == "A":
                x2, y2 = a[5] + ox, a[6] + oy
                _arco(x, y, a[0], a[1], a[2], int(a[3]), int(a[4]), x2, y2, m, cur)
                x, y = x2, y2
                lcx = lcy = None
            ultimo = c
            primeiro = False
            if i >= len(n):
                break
    if cur is not None and len(cur) > 0:
        subs.append((cur, False))
    return subs


def elipse_poly(cx, cy, rx, ry, m):
    n = max(24, int(2 * math.pi * max(rx, ry) * escala(m) / 1.5))
    return [aplicar(m, cx + rx * math.cos(2 * math.pi * i / n), cy + ry * math.sin(2 * math.pi * i / n))
            for i in range(n)]


def forma(el, m):
    """Geometria de um elemento como subcaminhos no espaço do desenho."""
    t = _tag(el)
    g = lambda k, p=0.0: float(el.get(k, p))  # noqa: E731
    if t == "path":
        return path_polys(el.get("d", ""), m)
    if t == "circle":
        return [(elipse_poly(g("cx"), g("cy"), g("r"), g("r"), m), True)]
    if t == "ellipse":
        return [(elipse_poly(g("cx"), g("cy"), g("rx"), g("ry"), m), True)]
    if t == "rect":
        x, y, w, h = g("x"), g("y"), g("width"), g("height")
        rx = el.get("rx")
        ry = el.get("ry")
        rx = float(rx) if rx is not None else (float(ry) if ry is not None else 0.0)
        ry = float(ry) if ry is not None else rx
        rx, ry = min(rx, w / 2), min(ry, h / 2)
        if rx <= 0:
            return [([aplicar(m, x, y), aplicar(m, x + w, y), aplicar(m, x + w, y + h), aplicar(m, x, y + h)], True)]
        d = (f"M {x + rx} {y} L {x + w - rx} {y} A {rx} {ry} 0 0 1 {x + w} {y + ry} L {x + w} {y + h - ry} "
             f"A {rx} {ry} 0 0 1 {x + w - rx} {y + h} L {x + rx} {y + h} A {rx} {ry} 0 0 1 {x} {y + h - ry} "
             f"L {x} {y + ry} A {rx} {ry} 0 0 1 {x + rx} {y} Z")
        return path_polys(d, m)
    if t == "line":
        return [([aplicar(m, g("x1"), g("y1")), aplicar(m, g("x2"), g("y2"))], False)]
    if t in ("polyline", "polygon"):
        v = [float(x) for x in re.split(r"[\s,]+", el.get("points", "").strip()) if x]
        pts = [aplicar(m, v[i], v[i + 1]) for i in range(0, len(v) - 1, 2)]
        return [(pts, t == "polygon")]
    return []


# ------------------------------------------------------------------ cor e estilo
def cor(v, defs):
    if v is None:
        return None
    v = v.strip()
    if v in NOMES_COR:
        v = NOMES_COR[v]
        if v is None:
            return None
    if v.startswith("url("):
        alvo = defs.get(v[5:-1].strip())
        if alvo is not None:
            stops = [s for s in alvo.iter() if _tag(s) == "stop"]
            if stops:
                c = stops[0].get("stop-color")
                if c is None:
                    st = _estilo_attr(stops[0]).get("stop-color")
                    c = st
                return cor(c or "#000", defs)
        return None
    if v.startswith("#"):
        h = v[1:]
        if len(h) == 3:
            h = "".join(ch * 2 for ch in h)
        return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    mt = re.match(r"rgba?\(([^)]*)\)", v)
    if mt:
        p = [float(x) for x in re.split(r"[\s,]+", mt.group(1).strip()) if x]
        return (p[0] / 255, p[1] / 255, p[2] / 255)
    return (0, 0, 0)


def _estilo_attr(el):
    st = {}
    for par in (el.get("style") or "").split(";"):
        if ":" in par:
            k, v = par.split(":", 1)
            st[k.strip()] = v.strip()
    return st


def estilo(el, pai):
    e = dict(pai)
    st = _estilo_attr(el)
    for k in HERDA:
        if k in st:
            e[k] = st[k]
        elif el.get(k) is not None:
            e[k] = el.get(k)
    return e


def num(v, p=0.0):
    try:
        return float(str(v).replace("px", ""))
    except (TypeError, ValueError):
        return p


# ------------------------------------------------------------------ camadas
class Camada:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = np.zeros((h, w, 4), np.float32)  # pré-multiplicado
        self.bb = None

    def _marca(self, x0, y0, x1, y1):
        self.bb = (x0, y0, x1, y1) if self.bb is None else (
            min(self.bb[0], x0), min(self.bb[1], y0), max(self.bb[2], x1), max(self.bb[3], y1))

    def pintar(self, mascara, x0, y0, rgb, alfa):
        """mascara: array float 0..1 do tamanho da caixa (x0,y0)."""
        h, w = mascara.shape
        x1, y1 = x0 + w, y0 + h
        cx0, cy0, cx1, cy1 = max(0, x0), max(0, y0), min(self.w, x1), min(self.h, y1)
        if cx0 >= cx1 or cy0 >= cy1:
            return
        a = mascara[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0] * alfa
        dst = self.px[cy0:cy1, cx0:cx1]
        inv = 1 - a
        for k in range(3):
            dst[..., k] = rgb[k] * a + dst[..., k] * inv
        dst[..., 3] = a + dst[..., 3] * inv
        self._marca(cx0, cy0, cx1, cy1)

    def compor(self, outra, alfa=1.0, clip=None):
        if outra.bb is None:
            return
        x0, y0, x1, y1 = outra.bb
        src = outra.px[y0:y1, x0:x1].copy()
        f = alfa
        if clip is not None:
            f = clip[y0:y1, x0:x1, None] * alfa
        src *= f
        dst = self.px[y0:y1, x0:x1]
        dst *= (1 - src[..., 3:4])
        dst += src
        self._marca(x0, y0, x1, y1)


def _mascara_polys(polys, regra="nonzero"):
    """Rasteriza subcaminhos fechados numa máscara (caixa justa). Devolve (array, x0, y0)."""
    todos = [p for pts, _ in polys for p in pts]
    if not todos:
        return None
    xs = [p[0] for p in todos]
    ys = [p[1] for p in todos]
    x0, y0 = int(math.floor(min(xs))) - 1, int(math.floor(min(ys))) - 1
    x1, y1 = int(math.ceil(max(xs))) + 2, int(math.ceil(max(ys))) + 2
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    if regra == "evenodd":
        acc = np.zeros((h, w), bool)
        for pts, _ in polys:
            if len(pts) < 3:
                continue
            im = Image.new("1", (w, h), 0)
            ImageDraw.Draw(im).polygon([(x - x0, y - y0) for x, y in pts], fill=1)
            acc ^= np.array(im, bool)
        return acc.astype(np.float32), x0, y0
    # nonzero aproximado: subcaminho com sentido oposto ao maior vira buraco
    def area(pts):
        return sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1]
                   for i in range(len(pts))) / 2
    validos = [pts for pts, _ in polys if len(pts) >= 3]
    if not validos:
        return None
    areas = [area(p) for p in validos]
    sinal = 1 if areas[max(range(len(areas)), key=lambda i: abs(areas[i]))] >= 0 else -1
    im = Image.new("L", (w, h), 0)
    dr = ImageDraw.Draw(im)
    ordem = sorted(range(len(validos)), key=lambda i: -abs(areas[i]))
    for i in ordem:
        buraco = len(validos) > 1 and areas[i] * sinal < 0
        dr.polygon([(x - x0, y - y0) for x, y in validos[i]], fill=0 if buraco else 255)
    return np.asarray(im, np.float32) / 255, x0, y0


def _contorno_polys(polys, larg, cap, join, miter=4.0):
    """Transforma o traço em polígonos (desenhados juntos numa máscara só)."""
    hw = larg / 2
    formas = []  # listas de pontos
    circulos = []
    for pts, fechado in polys:
        p = [pts[0]] if pts else []
        for q in pts[1:]:
            if math.dist(q, p[-1]) > 1e-6:
                p.append(q)
        if fechado and len(p) > 2 and math.dist(p[0], p[-1]) < 1e-6:
            p.pop()
        if len(p) == 1:
            if cap == "round":
                circulos.append((p[0], hw))
            elif cap == "square":
                x, y = p[0]
                formas.append([(x - hw, y - hw), (x + hw, y - hw), (x + hw, y + hw), (x - hw, y + hw)])
            continue
        segs = list(zip(p, p[1:] + ([p[0]] if fechado else [])))
        dirs = []
        for (ax, ay), (bx, by) in segs:
            L = math.hypot(bx - ax, by - ay)
            dirs.append(((bx - ax) / L, (by - ay) / L))
        for k, ((ax, ay), (bx, by)) in enumerate(segs):
            dx, dy = dirs[k]
            nx, ny = -dy * hw, dx * hw
            ex = ey = 0.0
            if not fechado and cap == "square":
                if k == 0:
                    ax, ay = ax - dx * hw, ay - dy * hw
                if k == len(segs) - 1:
                    ex, ey = dx * hw, dy * hw
            formas.append([(ax + nx, ay + ny), (bx + ex + nx, by + ey + ny),
                           (bx + ex - nx, by + ey - ny), (ax - nx, ay - ny)])
        # junções
        n = len(segs)
        juntas = range(n) if fechado else range(1, n)
        for k in juntas:
            d0 = dirs[k - 1]
            d1 = dirs[k]
            P = segs[k][0]
            if join == "round":
                circulos.append((P, hw))
                continue
            cruz = d0[0] * d1[1] - d0[1] * d1[0]
            if abs(cruz) < 1e-9:
                continue
            s = -1 if cruz > 0 else 1  # lado de fora
            n0 = (-d0[1] * hw * s, d0[0] * hw * s)
            n1 = (-d1[1] * hw * s, d1[0] * hw * s)
            A = (P[0] + n0[0], P[1] + n0[1])
            B = (P[0] + n1[0], P[1] + n1[1])
            cosang = d0[0] * d1[0] + d0[1] * d1[1]
            ratio = 1 / math.sqrt(max(1e-9, (1 + cosang) / 2))
            if join == "miter" and ratio <= miter:
                bx_, by_ = n0[0] + n1[0], n0[1] + n1[1]
                L = math.hypot(bx_, by_)
                M = (P[0] + bx_ / L * hw * ratio, P[1] + by_ / L * hw * ratio)
                formas.append([P, A, M, B])
            else:
                formas.append([P, A, B])
        if not fechado and cap == "round":
            circulos.append((p[0], hw))
            circulos.append((p[-1], hw))
    todos = [q for f in formas for q in f] + [(c[0] + r, c[1] + r) for c, r in circulos] + \
        [(c[0] - r, c[1] - r) for c, r in circulos]
    if not todos:
        return None
    x0 = int(math.floor(min(q[0] for q in todos))) - 1
    y0 = int(math.floor(min(q[1] for q in todos))) - 1
    x1 = int(math.ceil(max(q[0] for q in todos))) + 2
    y1 = int(math.ceil(max(q[1] for q in todos))) + 2
    im = Image.new("L", (max(1, x1 - x0), max(1, y1 - y0)), 0)
    dr = ImageDraw.Draw(im)
    for f in formas:
        dr.polygon([(x - x0, y - y0) for x, y in f], fill=255)
    for (cx, cy), r in circulos:
        dr.ellipse([cx - r - x0, cy - r - y0, cx + r - x0, cy + r - y0], fill=255)
    return np.asarray(im, np.float32) / 255, x0, y0


# ------------------------------------------------------------------ texto
_fontes = {}


def _fonte(familia, tam):
    nome = (familia or "Anton").split(",")[0].strip().strip("'\"").lower()
    arq = os.path.join(FONTES, FONTE_ARQ.get(nome, "Anton-Regular.ttf"))
    k = (arq, tam)
    if k not in _fontes:
        _fontes[k] = ImageFont.truetype(arq, tam)
    return _fontes[k]


def _texto(el, est, m, cam, defs, opac):
    txt = "".join(el.itertext())
    if not txt.strip():
        return
    tam = num(est.get("font-size", 16), 16)
    k = 4.0 * S  # resolução local da imagem do texto
    f = _fonte(est.get("font-family"), max(1, int(round(tam * k))))
    ancora = {"middle": "ms", "end": "rs"}.get(est.get("text-anchor", "start"), "ls")
    sw = num(est.get("stroke-width", 1), 1) if cor(est.get("stroke"), defs) else 0
    tw = int(round(sw / 2 * k))
    x, y = num(el.get("x", 0)), num(el.get("y", 0))
    bb = ImageDraw.Draw(Image.new("L", (1, 1))).textbbox((0, 0), txt, font=f, anchor=ancora, stroke_width=tw)
    pad = 4
    W, H = bb[2] - bb[0] + 2 * pad, bb[3] - bb[1] + 2 * pad
    org = (-bb[0] + pad, -bb[1] + pad)
    fill = cor(est.get("fill", "#000"), defs)
    stroke = cor(est.get("stroke"), defs)
    fo = num(est.get("fill-opacity", 1), 1)
    so = num(est.get("stroke-opacity", 1), 1)
    # duas máscaras: traço e preenchimento
    mt = Image.new("L", (W, H), 0)
    mf = Image.new("L", (W, H), 0)
    if stroke and tw > 0:
        ImageDraw.Draw(mt).text(org, txt, font=f, anchor=ancora, fill=255, stroke_width=tw, stroke_fill=255)
    if fill:
        ImageDraw.Draw(mf).text(org, txt, font=f, anchor=ancora, fill=255)
    # local da imagem -> desenho: p_dev = m * ((p_img - org)/k + (x,y))
    base = mat_mul(m, (1 / k, 0, 0, 1 / k, x - org[0] / k, y - org[1] / k))
    cantos = [aplicar(base, a, b) for a, b in ((0, 0), (W, 0), (W, H), (0, H))]
    x0 = int(math.floor(min(c[0] for c in cantos)))
    y0 = int(math.floor(min(c[1] for c in cantos)))
    x1 = int(math.ceil(max(c[0] for c in cantos)))
    y1 = int(math.ceil(max(c[1] for c in cantos)))
    a, b, c, d, e, f2 = base
    det = a * d - b * c
    inv = (d / det, -c / det, (c * f2 - d * e) / det, -b / det, a / det, (b * e - a * f2) / det)
    # inv em linhas: x_src = ia*X + ib*Y + ic ; y_src = id*X + ie*Y + if (X,Y no desenho).
    # O PIL quer o mesmo, com X,Y contados a partir de (x0,y0).
    ia, ib, ic, id_, ie, if_ = inv
    coef = (ia, ib, ia * x0 + ib * y0 + ic, id_, ie, id_ * x0 + ie * y0 + if_)
    tam_dst = (max(1, x1 - x0), max(1, y1 - y0))
    for msk, col, op in ((mt, stroke, so), (mf, fill, fo)):
        if col is None or msk.getbbox() is None:
            continue
        w = msk.transform(tam_dst, Image.AFFINE, coef, resample=Image.BILINEAR)
        cam.pintar(np.asarray(w, np.float32) / 255, x0, y0, col, op * opac)


# ------------------------------------------------------------------ desenho
class Render:
    def __init__(self, raiz):
        self.raiz = raiz
        self.defs = {}
        for el in raiz.iter():
            if el.get("id"):
                self.defs[el.get("id")] = el
        self.w = int(num(raiz.get("width", 100)))
        self.h = int(num(raiz.get("height", 100)))
        vb = raiz.get("viewBox")
        self.base = (S, 0, 0, S, 0, 0)
        if vb:
            vx, vy, vw, vh = [float(x) for x in re.split(r"[\s,]+", vb.strip())]
            self.base = mat_mul(self.base, (self.w / vw, 0, 0, self.h / vh, -vx * self.w / vw, -vy * self.h / vh))

    def nova(self):
        return Camada(self.w * S, self.h * S)

    def clip_mascara(self, ref, m):
        alvo = self.defs.get(ref)
        if alvo is None:
            return None
        cam = self.nova()
        mm = mat_mul(m, parse_transform(alvo.get("transform")))
        est = {"fill": "#000"}
        for ch in alvo:
            self._no(ch, mm, cam, est, clip=True)
        return cam.px[..., 3].copy()

    def _no(self, el, m, cam, pai, clip=False):
        t = _tag(el)
        if t in ("defs", "clipPath", "mask", "pattern", "filter", "linearGradient", "radialGradient",
                 "title", "desc", "style", "metadata", "symbol"):
            return
        if el.get("display") == "none" or _estilo_attr(el).get("display") == "none":
            return
        est = estilo(el, pai)
        mm = mat_mul(m, parse_transform(el.get("transform")))
        opac = num(el.get("opacity", _estilo_attr(el).get("opacity", 1)), 1)
        ref = el.get("clip-path")
        precisa_grupo = (not clip) and (ref or (opac < 0.999 and (t in ("g", "svg") or (
            cor(est.get("fill", "#000"), self.defs) and cor(est.get("stroke"), self.defs)))))
        alvo = cam
        if precisa_grupo:
            alvo = self.nova()
        if t in ("g", "svg", "a", "switch"):
            for ch in el:
                self._no(ch, mm, alvo, est, clip)
        elif t == "use":
            href = el.get("{http://www.w3.org/1999/xlink}href") or el.get("href")
            ref_el = self.defs.get((href or "#")[1:])
            if ref_el is not None:
                m2 = mat_mul(mm, (1, 0, 0, 1, num(el.get("x", 0)), num(el.get("y", 0))))
                self._no(ref_el, m2, alvo, est, clip)
        elif t == "text":
            if not clip:
                _texto(el, est, mm, alvo, self.defs, 1.0 if precisa_grupo else opac)
        else:
            polys = forma(el, mm)
            if polys:
                self._pintar_forma(polys, est, mm, alvo, 1.0 if precisa_grupo else opac, clip)
        if precisa_grupo:
            cm = None
            if ref:
                cm = self.clip_mascara(ref[ref.index("#") + 1:].rstrip(")").strip(), mm if t != "g" else mm)
                if cm is None:
                    cm = np.zeros((self.h * S, self.w * S), np.float32)
            cam.compor(alvo, opac, cm)

    def _pintar_forma(self, polys, est, m, cam, opac, clip):
        fill = (0, 0, 0) if clip else cor(est.get("fill", "#000"), self.defs)
        stroke = None if clip else cor(est.get("stroke"), self.defs)
        ordem = ["fill", "stroke"]
        if (est.get("paint-order") or "").strip().startswith("stroke"):
            ordem = ["stroke", "fill"]
        for o in ordem:
            if o == "fill" and fill is not None:
                fechados = [(p, True) for p, _ in polys if len(p) >= 3]
                r = _mascara_polys(fechados, est.get("fill-rule", "nonzero"))
                if r:
                    cam.pintar(r[0], r[1], r[2], fill, opac * num(est.get("fill-opacity", 1), 1))
            if o == "stroke" and stroke is not None:
                larg = num(est.get("stroke-width", 1), 1) * escala(m)
                if larg <= 0:
                    continue
                r = _contorno_polys(polys, larg, est.get("stroke-linecap", "butt"),
                                    est.get("stroke-linejoin", "miter"),
                                    num(est.get("stroke-miterlimit", 4), 4))
                if r:
                    cam.pintar(r[0], r[1], r[2], stroke, opac * num(est.get("stroke-opacity", 1), 1))

    def imagem(self):
        cam = self.nova()
        est = {"fill": "#000"}
        for ch in self.raiz:
            self._no(ch, self.base, cam, est)
        px = cam.px
        a = px[..., 3:4]
        rgb = np.where(a > 1e-6, px[..., :3] / np.maximum(a, 1e-6), 0)
        out = np.concatenate([rgb, a], axis=2)
        # reduz 4x em média (com alfa pré-multiplicado para não escurecer a borda)
        h, w = self.h, self.w
        pm = px.reshape(h, S, w, S, 4).mean(axis=(1, 3))
        a = pm[..., 3:4]
        rgb = np.where(a > 1e-6, pm[..., :3] / np.maximum(a, 1e-6), 0)
        out = np.clip(np.concatenate([rgb, a], axis=2) * 255 + 0.5, 0, 255).astype(np.uint8)
        return Image.fromarray(out, "RGBA")


def renderizar(svg_txt):
    raiz = ET.fromstring(svg_txt)
    return Render(raiz).imagem()


def main(entrada, saida):
    with open(entrada) as f:
        renderizar(f.read()).save(saida)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
