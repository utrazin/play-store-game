"""Figurinhas e grade do álbum, com variações por direção de arte."""
from lib import *

SLOTS = [
    # (key, tier, ovr, pos, nome, dono)
    ("leo", 1, 60, "LE", "LÉO PELÉ", True),
    ("obina", 2, 62, "CA", "OBINA", True),
    ("walter", 3, 64, "CA", "WALTER", True),
    ("deyverson", 4, 66, "ATA", "DEYVERSON", True),
    ("diego", 5, 68, "MEI", "DIEGO SOUZA", True),
    ("cassio", 6, 71, "GOL", "CÁSSIO", True),
    ("felipe", 7, 73, "VOL", "FELIPE MELO", True),
    ("fred", 8, 75, "CA", "FRED", True),
    ("gabigol", 9, 77, "CA", "GABIGOL", False),
    ("hulk", 10, 79, "ATA", "HULK", False),
]
NEW = "fred"

# Escada real do jogo (data/players.json) tem Gabigol (77) e Hulk (79) no topo da Várzea.
GABIGOL = dict(nome="GABIGOL", skin="#9b6a45", hair="#e2b93b", hairstyle="crest")


def bust(key, px, py, pw, ph, sw=6, silhouette=None, pose="stand"):
    """Retrato do jogador (cabeça e ombros) recortado na janela."""
    s = pw * 0.29 / 54
    p = PLAYERS[key]
    leg = 1.12 if p["build"] == "tall" else 1.0
    head_off = 50 * leg + 28 + (62 if p["build"] == "muscle" else 50) + 44
    hx = px + pw / 2
    hy = py + ph * 0.52
    fy = hy + head_off * s
    cid = uid("bw")
    return (f'<clipPath id="{cid}"><rect x="{px}" y="{py}" width="{pw}" height="{ph}"/></clipPath>'
            f'<g clip-path="url(#{cid})">' + player(key, hx, fy, s, pose, sw=sw / s * 0.55, silhouette=silhouette) + '</g>')


def halftone_defs(col="#000", op=0.12, size=10, pid="ht"):
    return (f'<pattern id="{pid}" x="0" y="0" width="{size}" height="{size}" patternUnits="userSpaceOnUse" patternTransform="rotate(30)">'
            f'<circle cx="{size/2}" cy="{size/2}" r="{size*0.28}" fill="{col}" opacity="{op}"/></pattern>')


def holo_defs():
    return ('<linearGradient id="holo" x1="0" y1="0" x2="1" y2="1">'
            '<stop offset="0" stop-color="#ff4fd8"/><stop offset="0.2" stop-color="#ffe14d"/>'
            '<stop offset="0.4" stop-color="#6bff8a"/><stop offset="0.6" stop-color="#4fd5ff"/>'
            '<stop offset="0.8" stop-color="#a77bff"/><stop offset="1" stop-color="#ff4fd8"/></linearGradient>'
            '<linearGradient id="foil" x1="0" y1="0" x2="1" y2="1">'
            '<stop offset="0" stop-color="#fff3b0"/><stop offset="0.3" stop-color="#e0a92a"/>'
            '<stop offset="0.5" stop-color="#fff8d6"/><stop offset="0.7" stop-color="#c88a12"/><stop offset="1" stop-color="#ffe680"/></linearGradient>'
            '<linearGradient id="shine" x1="0" y1="0" x2="1" y2="0">'
            '<stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset="0.5" stop-color="#fff" stop-opacity="0.55"/>'
            '<stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>')


def emblem(cx, cy, s=1.0, label="VÁRZEA", sub="F.C.", font="Bowlby One"):
    """Escudo fictício do estágio (nada de escudo real)."""
    o = [f'<g transform="translate({cx},{cy}) scale({s})">']
    shield = 'M -70 -84 L 70 -84 L 70 10 Q 70 70 0 96 Q -70 70 -70 10 Z'
    o.append(f'<path d="{shield}" fill="url(#foil)" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>')
    o.append(f'<path d="M -54 -68 L 54 -68 L 54 8 Q 54 56 0 78 Q -54 56 -54 8 Z" fill="#c4622d" stroke="{INK}" stroke-width="4"/>')
    o.append(f'<path d="M -54 -20 L 54 -20 L 54 8 L -54 8 Z" fill="#f29e4c"/>')
    o.append(ball(0, -2, 26, 4))
    o.append(f'<path d="M -30 -50 L -18 -64 L 0 -52 L 18 -64 L 30 -50 L 26 -38 L -26 -38 Z" fill="#ffd23f" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    o.append(f'<rect x="-86" y="34" width="172" height="36" rx="6" fill="#2b1b10" stroke="{INK}" stroke-width="4" transform="rotate(-4)"/>')
    o.append(text(0, 62, label, 26, font, "#fff3dc", "middle", extra='transform="rotate(-4)"'))
    o.append('</g>')
    return "".join(o)
