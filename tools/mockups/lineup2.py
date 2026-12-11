"""Folha com os 10 jogadores do Estádio brasileiro (estágio 2)."""
import sys
from lib import *
ORDER = ["taffarel", "adriano", "thiago_silva", "roberto_carlos", "cafu", "rivaldo", "romario", "kaka", "ronaldinho", "zico"]
POSES = {"taffarel": "gk", "adriano": "flex", "thiago_silva": "cross", "roberto_carlos": "hips", "cafu": "celebrate",
         "rivaldo": "stand", "romario": "hips", "kaka": "stand", "ronaldinho": "juggle", "zico": "stand"}
def sheet():
    w, h = 2300, 1560
    b = [f'<rect width="{w}" height="{h}" fill="#f3e6cf"/>']
    b.append(text(w/2, 78, "ESTÁDIO · OS 10 JOGADORES", 64, "Bowlby One", INK, "middle"))
    for i, k in enumerate(ORDER):
        col, row = i % 5, i // 5
        cx = 230 + col * 460
        base = 700 + row * 700
        b.append(f'<ellipse cx="{cx}" cy="{base}" rx="110" ry="20" fill="#000" opacity="0.15"/>')
        b.append(player(k, cx, base, 1.75, pose=POSES[k], sw=6))
        if POSES[k] == "juggle":
            b.append(ball(cx + 70, base - 150, 26, 5))
        b.append(text(cx, base + 70, PLAYERS[k]["nome"], 40, "Anton", INK, "middle"))
    return svg_doc("".join(b), "", w, h)
if __name__ == "__main__":
    open("out/lineup2.svg", "w").write(sheet())
