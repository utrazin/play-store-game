"""Folha com os 10 jogadores da Várzea lado a lado, corpo inteiro e rosto de perto."""
from lib import *
ORDER = ["leo", "obina", "walter", "deyverson", "diego", "cassio", "felipe", "fred", "gabigol", "hulk"]
TRAITS = {"leo": "black power, bigodinho, olhão", "obina": "orelha de abano, faixa, janelinha",
          "walter": "bochechudo, papada, olho de sono", "deyverson": "cacho doido, olho torto, língua",
          "diego": "cabeção quadrado, barba, sério", "cassio": "queixo comprido, olho fino, luvas",
          "felipe": "monocelha, careca, gritando", "fred": "testa grande, narigão, bigode",
          "gabigol": "topete loiro, sobrancelha, brinco", "hulk": "cabecinha, braço enorme, dente"}
POSES = {"leo": "stand", "obina": "stand", "walter": "stand", "deyverson": "stand", "diego": "stand",
         "cassio": "gk", "felipe": "stand", "fred": "stand", "gabigol": "stand", "hulk": "flex"}
def sheet():
    w, h = 2300, 1500
    b = [f'<rect width="{w}" height="{h}" fill="#f3e6cf"/><rect width="{w}" height="{h}" fill="url(#ht)"/>']
    b.append(text(w/2, 90, "VÁRZEA · OS 10 JOGADORES", 72, "Bowlby One", INK, "middle"))
    for i, k in enumerate(ORDER):
        col, row = i % 5, i // 5
        cx = 230 + col * 460
        base = 620 + row * 700
        b.append(f'<ellipse cx="{cx}" cy="{base}" rx="110" ry="20" fill="#000" opacity="0.15"/>')
        b.append(player(k, cx, base, 1.75, pose=POSES[k], sw=6))
        b.append(text(cx, base + 70, PLAYERS[k]["nome"], 46, "Anton", INK, "middle"))
        b.append(text(cx, base + 108, TRAITS[k], 25, "Rubik", "#7a4a2a", "middle", weight=700))
    from album import halftone_defs
    return svg_doc("".join(b), halftone_defs("#c4622d", 0.12, 14, "ht"), w, h)
if __name__ == "__main__":
    open("out/lineup.svg", "w").write(sheet())
