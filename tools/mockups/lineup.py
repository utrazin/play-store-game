"""Folha com os 10 jogadores da Várzea lado a lado, corpo inteiro e rosto de perto."""
from lib import *
ORDER = ["leo", "obina", "walter", "deyverson", "diego", "cassio", "felipe", "fred", "gabigol", "hulk"]
TRAITS = {"leo": "cara de Pelé, cabelo rente, sorrisão", "obina": "orelha de abano, faixa, janelinha",
          "walter": "bochechudo, papada, olho de sono", "deyverson": "cacho descolorido, tatuagem, língua",
          "diego": "cabeção quadrado, barba, sério", "cassio": "queixo comprido, olho fino, luvas",
          "felipe": "barba preta, tatuagem, gritando", "fred": "testa grande, narigão, bigode",
          "gabigol": "platinado, risco na sobrancelha", "hulk": "cabecinha, braço enorme, dente"}
POSES = {"leo": "juggle", "obina": "stand", "walter": "hips", "deyverson": "run", "diego": "cross",
         "cassio": "gk", "felipe": "point", "fred": "celebrate", "gabigol": "hips", "hulk": "flex"}
def sheet():
    w, h = 2300, 1560
    b = [f'<rect width="{w}" height="{h}" fill="#f3e6cf"/><rect width="{w}" height="{h}" fill="url(#ht)"/>']
    b.append(text(w/2, 78, "VÁRZEA · OS 10 JOGADORES", 64, "Bowlby One", INK, "middle"))
    for i, k in enumerate(ORDER):
        col, row = i % 5, i // 5
        cx = 230 + col * 460
        base = 700 + row * 700
        b.append(f'<ellipse cx="{cx}" cy="{base}" rx="110" ry="20" fill="#000" opacity="0.15"/>')
        b.append(player(k, cx, base, 1.75, pose=POSES[k], sw=6))
        if POSES[k] == "juggle":
            b.append(ball(cx + 70, base - 150, 26, 5))
        b.append(text(cx, base + 70, PLAYERS[k]["nome"], 46, "Anton", INK, "middle"))
        b.append(text(cx, base + 108, TRAITS[k], 25, "Rubik", "#7a4a2a", "middle", weight=700))
    from album import halftone_defs
    return svg_doc("".join(b), halftone_defs("#c4622d", 0.12, 14, "ht"), w, h)
if __name__ == "__main__":
    open("out/lineup.svg", "w").write(sheet())
