"""Kombi do Seu Zé, o olheiro (versão 4) e o cofrinho de vaca da vaquinha.

Kombi de lado, frente para a direita, chão em y=0. Saia e blusa (creme em cima,
azul embaixo), porta de correr aberta com a sacola de bolas, grade de ventilação
atrás, calota cromada, para-choque amassado, ferrugem, letreiro pintado à mão e o
Seu Zé na janela com o binóculo apontado para o campo.
"""
import math
from lib import INK, uid, shade, ball, shadow, text

CREAM = "#f6eedb"
BLUE = "#3f9cc4"
CHROME = "#dfe4ea"


def _blob(cx, cy, rx, ry, seed, n=12, j=0.35):
    import random
    r = random.Random(seed)
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        k = 1 + r.uniform(-j, j)
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    d = f"M {pts[0][0]:.1f} {pts[0][1]:.1f} "
    for i in range(n):
        p0, p1 = pts[i], pts[(i + 1) % n]
        mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2
        d += f"Q {p0[0]:.1f} {p0[1]:.1f} {mx:.1f} {my:.1f} "
    return d + "Z"


def seu_ze(x, y, sw=6):
    """Seu Zé de frente na janela: boné vermelho, cabelo grisalho, bigodão branco,
    binóculo nos olhos, regata branca e corrente de ouro. (x, y) = centro da cabeça."""
    skin, skd = "#b97a4e", "#93582f"
    o = []
    # ombros e regata (cortados pela janela depois)
    o.append(f'<path d="M {x-62} {y+90} Q {x-58} {y+40} {x-24} {y+36} L {x+24} {y+36} Q {x+58} {y+40} {x+62} {y+90} Z" fill="{skin}" stroke="{INK}" stroke-width="{sw}"/>')
    o.append(f'<path d="M {x-38} {y+90} L {x-30} {y+44} Q {x} {y+66} {x+30} {y+44} L {x+38} {y+90} Z" fill="#fbfbf6" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>')
    o.append(f'<path d="M {x-20} {y+48} Q {x} {y+70} {x+20} {y+48}" stroke="#ffd23f" stroke-width="5" fill="none" stroke-dasharray="5 3"/>'
             f'<circle cx="{x}" cy="{y+68}" r="6" fill="#ffd23f" stroke="{INK}" stroke-width="2.5"/>')
    # pescoço
    o.append(f'<rect x="{x-14}" y="{y+22}" width="28" height="20" fill="{skd}" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    # orelhas
    for s in (-1, 1):
        o.append(f'<ellipse cx="{x+s*36}" cy="{y+4}" rx="9" ry="13" fill="{skin}" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    # cabeça
    o.append(f'<path d="M {x-36} {y-10} Q {x-38} {y+30} {x} {y+36} Q {x+38} {y+30} {x+36} {y-10} Q {x+30} {y-40} {x} {y-40} Q {x-30} {y-40} {x-36} {y-10} Z" fill="{skin}" stroke="{INK}" stroke-width="{sw}"/>')
    # costeleta grisalha
    for s in (-1, 1):
        o.append(f'<path d="M {x+s*35} {y-16} L {x+s*33} {y+8} L {x+s*27} {y+6} L {x+s*28} {y-16} Z" fill="#d7d2c8" stroke="{INK}" stroke-width="2.5"/>')
    # rugas da testa
    o.append(f'<path d="M {x-14} {y-22} q 14 -5 28 0" stroke="{skd}" stroke-width="3" fill="none" stroke-linecap="round"/>')
    # binóculo nos olhos
    o.append(f'<rect x="{x-34}" y="{y-12}" width="68" height="16" rx="6" fill="#2e3138" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    for s in (-1, 1):
        o.append(f'<rect x="{x+s*17-14}" y="{y-16}" width="28" height="30" rx="9" fill="#3b3f47" stroke="{INK}" stroke-width="{sw*0.8}"/>'
                 f'<circle cx="{x+s*17}" cy="{y+1}" r="10" fill="#9fdcff" stroke="{INK}" stroke-width="4"/>'
                 f'<circle cx="{x+s*17}" cy="{y+1}" r="5" fill="#5bb6e8"/>'
                 f'<path d="M {x+s*17-5} {y-3} l 4 -3" stroke="#fff" stroke-width="3" stroke-linecap="round"/>')
    o.append(f'<rect x="{x-5}" y="{y-14}" width="10" height="10" rx="3" fill="#565b64" stroke="{INK}" stroke-width="2.5"/>')
    # nariz e bigodão branco
    o.append(f'<ellipse cx="{x}" cy="{y+16}" rx="8" ry="7" fill="{shade(skin,0.9)}" stroke="{INK}" stroke-width="3"/>')
    o.append(f'<path d="M {x-26} {y+28} Q {x-18} {y+16} {x} {y+22} Q {x+18} {y+16} {x+26} {y+28} Q {x+20} {y+34} {x+10} {y+30} Q {x} {y+36} {x-10} {y+30} Q {x-20} {y+34} {x-26} {y+28} Z" '
             f'fill="#f1ede4" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>'
             f'<path d="M {x-14} {y+25} q 6 -2 10 1 M {x+4} {y+26} q 6 -3 10 -1" stroke="#c9c1b2" stroke-width="2" fill="none"/>')
    o.append(f'<path d="M {x-7} {y+34} q 7 4 14 0" stroke="{INK}" stroke-width="3.5" fill="none" stroke-linecap="round"/>')
    # boné vermelho com aba pra frente
    o.append(f'<path d="M {x-38} {y-14} Q {x-40} {y-50} {x} {y-52} Q {x+40} {y-50} {x+38} {y-14} Z" fill="#d9262c" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
    o.append(f'<path d="M {x-40} {y-16} Q {x} {y-4} {x+40} {y-16} Q {x+44} {y-8} {x+40} {y-2} Q {x} {y+8} {x-40} {y-2} Q {x-44} {y-8} {x-40} {y-16} Z" fill="#a8141b" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>')
    o.append(f'<path d="M {x} {y-52} L {x} {y-16}" stroke="#a8141b" stroke-width="3"/>'
             f'<circle cx="{x}" cy="{y-51}" r="4" fill="#a8141b" stroke="{INK}" stroke-width="2.5"/>'
             f'<path d="M {x-26} {y-30} Q {x-22} {y-50} {x-6} {y-54}" stroke="#fff" stroke-width="4" fill="none" opacity="0.35" stroke-linecap="round"/>')
    o.append(f'<circle cx="{x+16}" cy="{y-31}" r="10" fill="#fff3dc" stroke="{INK}" stroke-width="2.5"/>'
             + text(x + 16, y - 25, "Z", 15, "Anton", "#d9262c", "middle"))
    return "".join(o)


def _wheel(cx, cy, sw, cap="#dfe4ea"):
    o = []
    o.append(f'<circle cx="{cx}" cy="{cy}" r="43" fill="#1f1d1c" stroke="{INK}" stroke-width="{sw}"/>')
    # banda branca do pneu (faixa branca clássica)
    o.append(f'<circle cx="{cx}" cy="{cy}" r="31" fill="none" stroke="#f1eee6" stroke-width="7"/>')
    o.append(f'<circle cx="{cx}" cy="{cy}" r="25" fill="#c9ced6" stroke="{INK}" stroke-width="3"/>')
    o.append(f'<circle cx="{cx}" cy="{cy}" r="17" fill="{cap}" stroke="{INK}" stroke-width="3"/>')
    for k in range(5):
        a = k * 2 * math.pi / 5
        o.append(f'<circle cx="{cx+math.cos(a)*21:.1f}" cy="{cy+math.sin(a)*21:.1f}" r="2.6" fill="{INK}"/>')
    o.append(f'<path d="M {cx-10} {cy-10} q 6 -5 14 -4" stroke="#fff" stroke-width="3.5" fill="none" stroke-linecap="round"/>')
    # sulco do pneu
    for k in range(10):
        a = math.pi * (0.95 + k * 0.11)
        o.append(f'<path d="M {cx+math.cos(a)*36:.1f} {cy+math.sin(a)*36:.1f} L {cx+math.cos(a)*42:.1f} {cy+math.sin(a)*42:.1f}" stroke="#3a3735" stroke-width="3"/>')
    return "".join(o)


def kombi_v4(x, y, s=0.8, sw=6, door_balls=True, tema=None):
    """tema: cores e enfeites de cada estágio (a Kombi evolui junto com o time)."""
    T = dict(cima=CREAM, baixo=BLUE, ferrugem=True, placa="OLHEIRO", madeira="#c48a4e", letra="#d9262c",
             roda="#e2b23a", nome_cor="#d9262c", nome="Seu Zé", desde="desde 1987", fumaca="#ece0cc")
    T.update(tema or {})
    o = [f'<g transform="translate({x},{y}) scale({s})">']
    o.append(shadow(4, 6, 262, 0.36, 22))
    # fumaça do escapamento
    for (px, py, r, op) in ((-268, -40, 20, 0.85), (-300, -58, 15, 0.7), (-326, -80, 10, 0.5)):
        o.append(f'<circle cx="{px}" cy="{py}" r="{r}" fill="{T["fumaca"]}" stroke="{INK}" stroke-width="3" opacity="{op}"/>')
    o.append(f'<rect x="-262" y="-46" width="30" height="11" rx="4" fill="#6e6e6e" stroke="{INK}" stroke-width="3"/>')

    body = ('M -238 -44 L -244 -196 Q -246 -250 -196 -254 L 168 -256 Q 214 -254 232 -220 '
            'Q 252 -178 252 -126 L 250 -60 Q 250 -42 232 -42 Z')
    bid = uid("kb")
    o.append(f'<clipPath id="{bid}"><path d="{body}"/></clipPath>')
    o.append(f'<path d="{body}" fill="{T["cima"]}"/>')
    split = 'M -260 -150 L 170 -150 Q 226 -150 242 -196 L 270 -196 L 270 10 L -270 10 Z'
    o.append(f'<g clip-path="url(#{bid})">'
             f'<path d="{split}" fill="{T["baixo"]}"/>'
             # filete cromado na divisão das cores
             f'<path d="M -260 -150 L 170 -150 Q 226 -150 242 -196" stroke="{INK}" stroke-width="9" fill="none"/>'
             f'<path d="M -260 -150 L 170 -150 Q 226 -150 242 -196" stroke="{CHROME}" stroke-width="4" fill="none"/>'
             # sombra embaixo e brilho no teto
             f'<rect x="-270" y="-74" width="540" height="40" fill="#000" opacity="0.16"/>'
             f'<path d="M -210 -244 L 150 -246" stroke="#fff" stroke-width="10" opacity="0.5" stroke-linecap="round"/>'
             # calha de chuva
             f'<path d="M -238 -240 Q -236 -248 -196 -248 L 170 -250" stroke="{shade(T["cima"],0.75)}" stroke-width="3" fill="none"/>'
             + ("".join(f'<path d="{_blob(bx, by, rx, ry, sd)}" fill="#a2521f" stroke="#5a2a10" stroke-width="2"/>'
                       f'<path d="{_blob(bx+2, by+1, rx*0.5, ry*0.45, sd+9)}" fill="#6e2f10" opacity="0.6"/>'
                       for (bx, by, rx, ry, sd) in ((-196, -62, 26, 12, 21), (198, -64, 18, 10, 22), (-60, -54, 12, 7, 23), (-232, -170, 8, 14, 24)))
             + "".join(f'<circle cx="{cx_}" cy="{cy_}" r="{r_}" fill="#9a4a1e" opacity="0.55"/>'
                       for (cx_, cy_, r_) in ((-240, -52, 10), (-220, -48, 6), (-120, -46, 8), (-96, -50, 5), (40, -48, 9), (110, -50, 6), (226, -50, 8))) if T['ferrugem'] else '')
             + '</g>')
    o.append(f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')

    # grade de ventilação atrás (a marca registrada da Kombi)
    for k in range(6):
        o.append(f'<rect x="{-232+k*8}" y="-224" width="4" height="40" rx="2" fill="{INK}" opacity="0.75"/>')

    # janela de trás
    o.append(f'<rect x="-206" y="-238" width="76" height="66" rx="12" fill="#8fd3ff" stroke="{INK}" stroke-width="{sw*0.8}"/>'
             f'<path d="M -196 -230 L -176 -230 L -198 -186 Z" fill="#fff" opacity="0.55"/>'
             f'<path d="M -150 -232 L -140 -232 L -158 -196 L -164 -196 Z" fill="#fff" opacity="0.4"/>')
    # cortina de chita na janela de trás
    o.append(f'<path d="M -202 -234 Q -188 -214 -196 -176 L -204 -176 Z" fill="#ff7a1f" stroke="{INK}" stroke-width="2.5"/>'
             f'<circle cx="-200" cy="-220" r="2.5" fill="#ffd23f"/><circle cx="-198" cy="-200" r="2.5" fill="#ffd23f"/>')

    # abertura da porta de correr: interior escuro com a sacola de bolas
    o.append(f'<rect x="-30" y="-242" width="104" height="198" rx="6" fill="#2b1a10" stroke="{INK}" stroke-width="{sw*0.8}"/>')
    o.append(f'<rect x="-30" y="-242" width="104" height="30" fill="#000" opacity="0.35"/>')
    o.append(f'<path d="M -24 -120 L 70 -120 L 70 -96 L -24 -96 Z" fill="#7a4a2e" stroke="{INK}" stroke-width="3"/>')  # banco
    if door_balls:
        o.append(f'<path d="M -12 -122 Q -20 -190 22 -196 Q 64 -190 58 -122 Z" fill="#e8d7b0" opacity="0.25"/>')
        for (bx, by) in ((6, -146), (36, -150), (20, -176), (50, -176)):
            o.append(ball(bx, by, 17, sw=3))
        o.append(f'<path d="M -12 -122 Q -20 -190 22 -196 Q 64 -190 58 -122" stroke="#d8c58f" stroke-width="2.5" fill="none" stroke-dasharray="3 6"/>'
                 f'<path d="M 0 -122 L 30 -192 M 20 -122 L 46 -188 M 40 -122 L 10 -190" stroke="#d8c58f" stroke-width="2" opacity="0.7"/>')
    o.append(f'<rect x="-30" y="-242" width="104" height="198" rx="6" fill="#000" opacity="0.2"/>')
    o.append(f'<path d="M -30 -60 L 74 -60" stroke="#8a8f96" stroke-width="5"/>')  # degrau
    # porta de correr aberta, deslizada pra trás por cima da lataria
    o.append(f'<path d="M -128 -246 L -26 -246 L -26 -48 L -128 -48 Z" fill="{T["cima"]}" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>')
    did = uid("kd")
    o.append(f'<clipPath id="{did}"><path d="M -128 -246 L -26 -246 L -26 -48 L -128 -48 Z"/></clipPath>'
             f'<g clip-path="url(#{did})"><rect x="-140" y="-150" width="130" height="110" fill="{T["baixo"]}"/>'
             f'<path d="M -140 -150 L -10 -150" stroke="{INK}" stroke-width="9"/><path d="M -140 -150 L -10 -150" stroke="{CHROME}" stroke-width="4"/>'
             f'<rect x="-140" y="-74" width="140" height="40" fill="#000" opacity="0.16"/></g>')
    o.append(f'<path d="M -128 -246 L -26 -246 L -26 -48 L -128 -48 Z" fill="none" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>')
    o.append(f'<rect x="-118" y="-236" width="82" height="62" rx="10" fill="#8fd3ff" stroke="{INK}" stroke-width="{sw*0.7}"/>'
             f'<path d="M -110 -228 L -92 -228 L -112 -190 Z" fill="#fff" opacity="0.55"/>')
    # vidro trincado com fita crepe
    o.append(f'<path d="M -60 -228 l -10 16 l 8 6 l -12 18" stroke="#fff" stroke-width="2.5" fill="none" opacity="0.9"/>'
             f'<rect x="-76" y="-214" width="30" height="10" fill="#efd9a0" stroke="{INK}" stroke-width="2" transform="rotate(-28 -61 -209)" opacity="0.95"/>')
    o.append(f'<rect x="-40" y="-150" width="8" height="22" rx="3" fill="{CHROME}" stroke="{INK}" stroke-width="2.5"/>')  # puxador
    # letreiro pintado à mão na porta de correr
    o.append(f'<g transform="rotate(-5 -77 -112)">'
             + text(-78, -104, T["nome"], 25, "Permanent Marker", T["nome_cor"], "middle", INK, 3)
             + '</g>')
    o.append(text(-77, -82, T["desde"], 15, "Kalam", "#fff3dc", "middle", INK, 3, weight=700))
    # cabine: porta do motorista com o Seu Zé
    o.append(f'<path d="M 84 -246 L 84 -48" stroke="{INK}" stroke-width="3" opacity="0.7"/>'
             f'<path d="M 206 -200 L 206 -48" stroke="{INK}" stroke-width="3" opacity="0.5"/>')
    win = 'M 92 -238 L 176 -240 Q 204 -238 212 -204 L 216 -162 L 92 -162 Z'
    wid = uid("kw")
    o.append(f'<path d="{win}" fill="#8fd3ff" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>')
    o.append(f'<clipPath id="{wid}"><path d="{win}"/></clipPath>')
    o.append(f'<g clip-path="url(#{wid})"><rect x="80" y="-250" width="150" height="90" fill="#4a3426" opacity="0.55"/>'
             + f'<g transform="translate(142,-190) scale(0.62)">' + seu_ze(0, 0, sw * 1.1) + '</g></g>')
    o.append(f'<path d="{win}" fill="none" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>')
    # braço do Seu Zé pra fora da janela: cotovelo no vão, mão batendo na porta
    arm = 'M 180 -168 L 198 -164 Q 206 -158 206 -146'
    o.append(f'<path d="{arm}" stroke="{INK}" stroke-width="28" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
             f'<path d="{arm}" stroke="#b97a4e" stroke-width="17" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
             f'')
    o.append(f'<path d="M 194 -150 Q 192 -128 206 -126 Q 220 -126 218 -146 Z" fill="#b97a4e" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
             f'<path d="M 200 -134 l 0 6 M 207 -132 l 0 6 M 214 -134 l 0 5" stroke="#93582f" stroke-width="2.5" stroke-linecap="round"/>')
    o.append(f'<rect x="195" y="-162" width="18" height="8" rx="3" fill="#ffd23f" stroke="{INK}" stroke-width="2.5"/>')  # relógio dourado
    # retrovisor
    o.append(f'<path d="M 214 -188 L 232 -206" stroke="{INK}" stroke-width="5"/>'
             f'<ellipse cx="236" cy="-214" rx="9" ry="13" fill="{CHROME}" stroke="{INK}" stroke-width="4"/>')
    o.append(f'<rect x="96" y="-118" width="22" height="7" rx="3" fill="{CHROME}" stroke="{INK}" stroke-width="2.5"/>')  # maçaneta

    # frente: farol, pisca e para-choque
    o.append(f'<path d="M 252 -132 A 22 22 0 0 0 252 -88 Z" fill="{CHROME}" stroke="{INK}" stroke-width="4"/>'
             f'<path d="M 252 -126 A 15 15 0 0 0 252 -94 Z" fill="#fff6b0"/>')
    o.append(f'<rect x="240" y="-178" width="14" height="10" rx="3" fill="#ff9a2e" stroke="{INK}" stroke-width="3"/>')
    o.append(f'<path d="M 196 -46 L 262 -46 Q 270 -46 270 -38 L 270 -30 Q 270 -24 262 -24 L 196 -24 Z" fill="{CHROME}" stroke="{INK}" stroke-width="{sw*0.7}" stroke-linejoin="round"/>'
             f'<path d="M 214 -44 q 8 6 16 0" stroke="{INK}" stroke-width="2.5" fill="none"/>')  # amassado
    o.append(f'<path d="M -254 -46 L -214 -46 L -214 -24 L -250 -24 Q -258 -24 -258 -32 L -258 -40 Q -258 -46 -254 -46 Z" fill="{CHROME}" stroke="{INK}" stroke-width="{sw*0.7}" stroke-linejoin="round"/>')
    o.append(f'<rect x="-246" y="-120" width="12" height="34" rx="4" fill="#e4002b" stroke="{INK}" stroke-width="3"/>'
             f'<rect x="-246" y="-96" width="12" height="10" rx="3" fill="#ff9a2e" stroke="{INK}" stroke-width="2.5"/>')

    # adesivos
    o.append(f'<g transform="rotate(5 -186 -124)"><rect x="-222" y="-138" width="72" height="28" rx="4" fill="#fff" stroke="{INK}" stroke-width="3"/>'
             + text(-186, -118, "FÉ NA BOLA", 14, "Anton", "#1d7f3a", "middle") + '</g>')
    o.append(f'<g transform="rotate(-8 140 -96)"><rect x="118" y="-112" width="44" height="30" rx="3" fill="#1d9a4a" stroke="{INK}" stroke-width="3"/>'
             f'<path d="M 140 -108 L 158 -97 L 140 -86 L 122 -97 Z" fill="#ffd23f"/><circle cx="140" cy="-97" r="6" fill="#2b5fb3"/></g>')

    # caixas de roda e rodas (uma calota dourada trocada)
    for wx in (-150, 160):
        o.append(f'<path d="M {wx-54} -42 A 54 54 0 0 1 {wx+54} -42 Z" fill="#140d09" stroke="{INK}" stroke-width="{sw*0.6}"/>')
    o.append(_wheel(-150, -18, sw))
    o.append(_wheel(160, -18, sw, cap=T["roda"]))
    # barro espirrado atrás da roda
    for (bx, by, r_) in ((-210, -60, 6), (-222, -74, 4), (-200, -84, 3), (96, -62, 5), (88, -76, 3)):
        o.append(f'<circle cx="{bx}" cy="{by}" r="{r_}" fill="#8a3a14" stroke="{INK}" stroke-width="1.5"/>')

    # bagageiro: sacola de bolas atrás, placa pintada à mão na frente e a corneta de carro de som
    o.append(f'<rect x="-214" y="-276" width="380" height="12" rx="6" fill="#70757d" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    for rx_ in (-196, -70, 60, 146):
        o.append(f'<rect x="{rx_}" y="-266" width="10" height="12" fill="#70757d" stroke="{INK}" stroke-width="2.5"/>')
    o.append(f'<path d="M -206 -276 Q -214 -344 -136 -350 Q -58 -344 -62 -276 Z" fill="#2f7d32" stroke="{INK}" stroke-width="{sw*0.8}"/>')
    for (bx, by) in ((-176, -300), (-134, -318), (-96, -298), (-156, -284), (-114, -284), (-78, -282)):
        o.append(ball(bx, by, 18, sw=3))
    o.append(f'<path d="M -206 -276 Q -214 -344 -136 -350 Q -58 -344 -62 -276" fill="none" stroke="#c9f0c0" stroke-width="2.5" stroke-dasharray="3 9"/>'
             f'<path d="M -200 -306 L -66 -298" stroke="#d8b878" stroke-width="5"/>'
             f'<path d="M -200 -306 L -66 -298" stroke="#8a6a3a" stroke-width="2" stroke-dasharray="4 4"/>')
    # placa de madeira presa no bagageiro
    o.append(f'<path d="M -30 -276 L -26 -298 M 124 -276 L 120 -298" stroke="{INK}" stroke-width="6"/>')
    o.append(f'<g transform="rotate(-2 48 -320)"><rect x="-46" y="-350" width="188" height="58" rx="8" fill="{T["madeira"]}" stroke="{INK}" stroke-width="{sw*0.8}"/>'
             f'<path d="M -40 -330 L 136 -332 M -40 -312 L 136 -314" stroke="#9a6532" stroke-width="2.5" opacity="0.8"/>'
             + text(49, -306, T["placa"], 44 if len(T["placa"]) <= 8 else 34, "Anton", T["letra"], "middle", INK, 8, ls=2)
             + text(48, -308, T["placa"], 44 if len(T["placa"]) <= 8 else 34, "Anton", "#ffd23f", "middle", INK, 3, ls=2)
             + f'<circle cx="-36" cy="-340" r="4" fill="#ddd" stroke="{INK}" stroke-width="2"/><circle cx="132" cy="-340" r="4" fill="#ddd" stroke="{INK}" stroke-width="2"/></g>')
    # corneta
    o.append(f'<g transform="translate(170,-290) rotate(-18)"><rect x="-6" y="0" width="12" height="18" fill="#70757d" stroke="{INK}" stroke-width="3"/>'
             f'<path d="M -20 -12 L 6 -12 L 60 -42 L 60 20 L 6 -4 L -20 -4 Z" fill="#c9ced6" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
             f'<ellipse cx="60" cy="-11" rx="10" ry="32" fill="#8a9099" stroke="{INK}" stroke-width="5"/>'
             f'<path d="M 16 -16 L 50 -34" stroke="#fff" stroke-width="4" opacity="0.6" stroke-linecap="round"/></g>')
    # antena com bandeirinha
    o.append(f'<path d="M -236 -236 L -250 -340" stroke="{INK}" stroke-width="3.5"/>'
             f'<path d="M -249 -338 L -216 -328 L -247 -316 Z" fill="#ffd23f" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>')
    o.append('</g>')
    return "".join(o)


def cofre_vaca(cx, cb, sw=5):
    """Cofrinho de cerâmica em forma de vaca (a vaquinha), em pé na prateleira.
    cx = centro do corpo, cb = linha da prateleira. A fita com o valor vai por cima do corpo."""
    o = []
    by = cb - 78   # centro do corpo
    # rabo
    o.append(f'<path d="M {cx+80} {by-10} Q {cx+108} {by-4} {cx+102} {by+28}" stroke="{INK}" stroke-width="9" fill="none" stroke-linecap="round"/>'
             f'<path d="M {cx+80} {by-10} Q {cx+108} {by-4} {cx+102} {by+28}" stroke="#f6f1e6" stroke-width="4" fill="none" stroke-linecap="round"/>'
             f'<path d="M {cx+96} {by+26} q 6 8 12 4 q -2 10 -10 8 Z" fill="#2a2522" stroke="{INK}" stroke-width="3"/>')
    # patas
    for lx in (-56, -26, 30, 58):
        o.append(f'<rect x="{cx+lx-12}" y="{by+32}" width="24" height="{cb-by-32}" rx="6" fill="#f6f1e6" stroke="{INK}" stroke-width="{sw}"/>'
                 f'<rect x="{cx+lx-12}" y="{cb-12}" width="24" height="12" rx="4" fill="#3a2e28" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    # úbere rosa
    o.append(f'<path d="M {cx+4} {by+40} Q {cx+20} {by+62} {cx+36} {by+40} Z" fill="#ff9fb5" stroke="{INK}" stroke-width="4"/>')
    # corpo
    body = f'M {cx-86} {by-6} Q {cx-88} {by-52} {cx-30} {by-56} L {cx+40} {by-56} Q {cx+92} {by-52} {cx+90} {by-2} Q {cx+90} {by+44} {cx+40} {by+46} L {cx-34} {by+46} Q {cx-86} {by+44} {cx-86} {by-6} Z'
    cid = uid("cv")
    o.append(f'<clipPath id="{cid}"><path d="{body}"/></clipPath>')
    o.append(f'<path d="{body}" fill="#f6f1e6"/>')
    o.append(f'<g clip-path="url(#{cid})">'
             f'<path d="{_blob(cx-50, by-34, 34, 22, 3)}" fill="#2a2522"/>'
             f'<path d="{_blob(cx+62, by+26, 30, 24, 5)}" fill="#2a2522"/>'
             f'<path d="{_blob(cx+30, by-48, 18, 12, 7)}" fill="#2a2522"/>'
             f'<path d="{_blob(cx-70, by+34, 18, 16, 9)}" fill="#2a2522"/>'
             f'<rect x="{cx-100}" y="{by+18}" width="200" height="40" fill="#000" opacity="0.12"/>'
             f'<path d="M {cx-60} {by-44} Q {cx} {by-54} {cx+60} {by-44}" stroke="#fff" stroke-width="9" opacity="0.6" fill="none" stroke-linecap="round"/>'
             f'</g>')
    o.append(f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="{sw}"/>')
    # trinca colada (cofre já caiu uma vez)
    o.append(f'<path d="M {cx+70} {by-40} l -8 14 l 6 8 l -10 16" stroke="{INK}" stroke-width="2.5" fill="none" opacity="0.7"/>')
    # fenda da moeda no lombo, com moeda entrando
    o.append(f'<rect x="{cx-26}" y="{by-61}" width="52" height="10" rx="5" fill="{INK}"/>')
    o.append(f'<g transform="rotate(-8 {cx+4} {by-70})"><rect x="{cx-14}" y="{by-88}" width="36" height="30" rx="4" fill="#f2b417" stroke="{INK}" stroke-width="3.5"/>'
             f'<path d="M {cx-8} {by-82} l 0 18" stroke="#fff3b0" stroke-width="4" stroke-linecap="round"/></g>')
    # cabeça (virada para os números)
    hx, hy = cx - 92, by - 26
    for s in (-1, 1):  # chifres
        o.append(f'<path d="M {hx+s*18} {hy-30} Q {hx+s*30} {hy-56} {hx+s*16} {hy-62}" stroke="{INK}" stroke-width="12" fill="none" stroke-linecap="round"/>'
                 f'<path d="M {hx+s*18} {hy-30} Q {hx+s*30} {hy-56} {hx+s*16} {hy-62}" stroke="#f3e2b8" stroke-width="6" fill="none" stroke-linecap="round"/>')
    for s in (-1, 1):  # orelhas
        o.append(f'<ellipse cx="{hx+s*40}" cy="{hy-20}" rx="18" ry="9" transform="rotate({s*24} {hx+s*40} {hy-20})" fill="#f6f1e6" stroke="{INK}" stroke-width="4"/>'
                 f'<ellipse cx="{hx+s*42}" cy="{hy-20}" rx="10" ry="4" transform="rotate({s*24} {hx+s*42} {hy-20})" fill="#ff9fb5"/>')
    o.append(f'<ellipse cx="{hx}" cy="{hy}" rx="38" ry="40" fill="#f6f1e6" stroke="{INK}" stroke-width="{sw}"/>')
    o.append(f'<path d="{_blob(hx+14, hy-18, 16, 14, 11)}" fill="#2a2522"/>')
    # topete
    o.append(f'<path d="M {hx-10} {hy-40} q 6 -14 12 -2 q 6 -12 10 2" fill="#2a2522" stroke="{INK}" stroke-width="2.5"/>')
    # olhos de cerâmica pintada, meio fechados de satisfeita
    for s in (-1, 1):
        o.append(f'<path d="M {hx+s*16-9} {hy-4} q 9 -9 18 0" stroke="{INK}" stroke-width="4.5" fill="none" stroke-linecap="round"/>'
                 f'<path d="M {hx+s*16-8} {hy-6} l -3 -5 M {hx+s*16} {hy-9} l 0 -6 M {hx+s*16+8} {hy-6} l 3 -5" stroke="{INK}" stroke-width="2.5" stroke-linecap="round"/>')
        o.append(f'<ellipse cx="{hx+s*26}" cy="{hy+10}" rx="7" ry="4" fill="#ff7a8a" opacity="0.45"/>')
    # focinho
    o.append(f'<ellipse cx="{hx}" cy="{hy+22}" rx="30" ry="20" fill="#ffb3c4" stroke="{INK}" stroke-width="{sw}"/>'
             f'<ellipse cx="{hx-10}" cy="{hy+20}" rx="5" ry="7" fill="{INK}"/><ellipse cx="{hx+10}" cy="{hy+20}" rx="5" ry="7" fill="{INK}"/>'
             f'<path d="M {hx-12} {hy+32} q 12 8 24 0" stroke="{INK}" stroke-width="3" fill="none" stroke-linecap="round"/>'
             f'<path d="M {hx-20} {hy+12} q 6 -4 12 0" stroke="#fff" stroke-width="3" opacity="0.7" fill="none" stroke-linecap="round"/>')
    # coleira com sininho
    o.append(f'<path d="M {hx-30} {hy+34} Q {hx} {hy+50} {hx+32} {hy+30}" stroke="{INK}" stroke-width="11" fill="none" stroke-linecap="round"/>'
             f'<path d="M {hx-30} {hy+34} Q {hx} {hy+50} {hx+32} {hy+30}" stroke="#d9262c" stroke-width="6" fill="none" stroke-linecap="round"/>'
             f'<path d="M {hx-8} {hy+44} Q {hx-10} {hy+64} {hx+2} {hy+64} Q {hx+14} {hy+64} {hx+10} {hy+44} Z" fill="#ffd23f" stroke="{INK}" stroke-width="3.5"/>'
             f'<circle cx="{hx+1}" cy="{hy+62}" r="3" fill="{INK}"/>')
    return "".join(o)
