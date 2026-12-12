"""Biblioteca de desenho dos mockups (SVG escrito à mão, renderizado com resvg).

Personagens cabeçudos com contorno grosso, cenário da Várzea e peças de UI.
Tudo em coordenadas de 1080x1920.
"""
import math
from faces import draw_head, HEADS

W, H = 1080, 1920
INK = "#1d0f07"
_uid = [0]


def uid(p="i"):
    _uid[0] += 1
    return f"{p}{_uid[0]}"


def shade(hex_color, f):
    """f<1 escurece, f>1 clareia."""
    h = hex_color.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    if f <= 1:
        r, g, b = (int(c * f) for c in (r, g, b))
    else:
        t = f - 1
        r, g, b = (int(c + (255 - c) * t) for c in (r, g, b))
    return "#%02x%02x%02x" % (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))


def svg_doc(body, defs="", w=W, h=H):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
            f'width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>')


def text(x, y, s, size, font="Anton", fill="#fff", anchor="middle", stroke=None, sw=0,
         weight=None, extra="", ls=None, italic=False):
    st = f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" paint-order="stroke"' if stroke else ""
    wt = f' font-weight="{weight}"' if weight else ""
    lsp = f' letter-spacing="{ls}"' if ls is not None else ""
    it = ' font-style="italic"' if italic else ""
    s = s.replace("&", "&amp;")
    return (f'<text x="{x}" y="{y}" font-family="{font}" font-size="{size}" fill="{fill}" '
            f'text-anchor="{anchor}"{st}{wt}{lsp}{it} {extra}>{s}</text>')


# --------------------------------------------------------------------------
# Bola e moeda
# --------------------------------------------------------------------------

def ball(x, y, r, sw=4, gold=False):
    base = "#ffd23f" if gold else "#ffffff"
    patch = "#b8860b" if gold else INK
    g = [f'<g transform="translate({x},{y})">']
    if gold:
        g.append(f'<circle r="{r*1.9}" fill="#ffe680" opacity="0.35"/>')
        g.append(f'<circle r="{r*1.45}" fill="#ffe680" opacity="0.35"/>')
    g.append(f'<circle r="{r}" fill="{base}" stroke="{INK}" stroke-width="{sw}"/>')
    # pentágono central + pedaços
    pts = " ".join(f"{r*0.36*math.cos(math.radians(-90+72*i)):.1f},{r*0.36*math.sin(math.radians(-90+72*i)):.1f}" for i in range(5))
    g.append(f'<polygon points="{pts}" fill="{patch}"/>')
    cid = uid("bc")
    g.append(f'<clipPath id="{cid}"><circle r="{r-sw/2}"/></clipPath><g clip-path="url(#{cid})">')
    for i in range(5):
        a = math.radians(-90 + 72 * i)
        cx, cy = r * 0.95 * math.cos(a), r * 0.95 * math.sin(a)
        g.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r*0.3:.1f}" fill="{patch}"/>')
        x1, y1 = r * 0.36 * math.cos(a), r * 0.36 * math.sin(a)
        g.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{cx*0.8:.1f}" y2="{cy*0.8:.1f}" stroke="{patch}" stroke-width="{sw*0.6}"/>')
    g.append('</g>')
    g.append(f'<ellipse cx="{-r*0.35}" cy="{-r*0.4}" rx="{r*0.3}" ry="{r*0.18}" fill="#fff" opacity="0.7" transform="rotate(-30 {-r*0.35} {-r*0.4})"/>')
    if gold:
        for (a, l) in ((20, 1.9), (140, 1.6), (260, 2.1)):
            sx, sy = r * l * math.cos(math.radians(a)), r * l * math.sin(math.radians(a))
            g.append(sparkle(sx, sy, r * 0.45))
    g.append('</g>')
    return "".join(g)


def sparkle(x, y, s, fill="#fff8d0"):
    return (f'<path d="M {x} {y-s} Q {x+s*0.15} {y-s*0.15} {x+s} {y} Q {x+s*0.15} {y+s*0.15} {x} {y+s} '
            f'Q {x-s*0.15} {y+s*0.15} {x-s} {y} Q {x-s*0.15} {y-s*0.15} {x} {y-s} Z" fill="{fill}"/>')


def coin(x, y, r, sw=4, tilt=1.0):
    return (f'<g transform="translate({x},{y}) scale({tilt},1)">'
            f'<circle r="{r}" cy="{r*0.12}" fill="#a86b00" stroke="{INK}" stroke-width="{sw}"/>'
            f'<circle r="{r}" fill="#ffc928" stroke="{INK}" stroke-width="{sw}"/>'
            f'<circle r="{r*0.68}" fill="none" stroke="#e09a00" stroke-width="{r*0.12}"/>'
            f'<path d="M {-r*0.25} {-r*0.3} L {r*0.05} {-r*0.42} L {r*0.05} {r*0.38} M {-r*0.22} {r*0.38} L {r*0.32} {r*0.38}" '
            f'stroke="#b36b00" stroke-width="{r*0.16}" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<ellipse cx="{-r*0.35}" cy="{-r*0.42}" rx="{r*0.22}" ry="{r*0.12}" fill="#fff" opacity="0.75" transform="rotate(-35 {-r*0.35} {-r*0.42})"/>'
            f'</g>')


# --------------------------------------------------------------------------
# Personagens
# --------------------------------------------------------------------------

PLAYERS = {
    # Léo Pelé: o apelido veio da semelhança com o Pelé. Pele escura, cabelo bem rente,
    # nariz largo e sorrisão aberto. Lateral do São Paulo: camisa branca com a faixa
    # vermelha, branca e preta no peito (o visual das fotos mais conhecidas dele).
    "leo": dict(nome="LÉO PELÉ", skin="#5e3620", hair="#141010",
                shirt="#ffffff", pattern=("band", ["#ffffff", "#e4002b", "#ffffff", "#111111"]),
                shorts="#ffffff", socks="#ffffff", boots="#111111", num="1", build="slim",
                trim="#e4002b", sock_band="#e4002b", shorts_stripe="#e4002b",
                extra=[],
                f=dict(head="round", hs=1.0, wr=1.02, eyes="big", es=0.36, brows="thin", nose="wide",
                       mouth="grin", ear=1.05, hair="cropped", hl=0.62)),
    # Obina: pele bem escura, cabeça raspada, orelhas de abano, sorrisão com janelinha, faixa na testa.
    "obina": dict(nome="OBINA", skin="#3e2316", hair="#0d0d0d",
                  shirt="#c8102e", pattern=("hoops", ["#c8102e", "#111111"]),
                  shorts="#ffffff", socks="#111111", boots="#f2c200", num="2", build="chunky",
                  extra=["headband"],
                  f=dict(head="long", hs=1.04, wr=0.88, eyes="dots", es=0.34, brows="thick", nose="wide",
                         mouth="toothy", ear=1.55, hair="shaved", hl=0.62)),
    # Walter: o centroavante gordinho. Pele morena escura, cabeça de pera, bochecha, papada, olho de sono.
    # Camisa do Goiás, onde foi artilheiro: verde vivo com gola branca, calção branco.
    "walter": dict(nome="WALTER", skin="#5a3520", hair="#151515",
                   shirt="#00a650", pattern=("solid", []), shorts="#ffffff", socks="#00a650",
                   boots="#ff6a00", num="3", trim="#ffffff", build="round", extra=["stubble", "double_chin"],
                   f=dict(head="pear", hs=1.06, wr=1.12, eyes="sleepy", es=0.3, brows="thin", nose="button",
                          mouth="smile", ear=0.9, hair="cropped", hl=0.86)),
    # Deyverson: o do Palmeiras. Cabeça raspada pintada de loiro platinado, pele parda clara,
    # barbicha, braço tatuado, olho arregalado e língua de fora (adora ser o centro das atenções).
    "deyverson": dict(nome="DEYVERSON", skin="#c8946a", hair="#f1dd7a",
                      shirt="#006437", pattern=("solid", []), shorts="#ffffff", socks="#006437",
                      boots="#e4002b", num="4", build="slim", extra=["stubble", "goatee", "tattoo"],
                      trim="#ffffff", brow_col="#6b4a2a",
                      f=dict(head="long", hs=0.98, wr=0.82, eyes="crazy", es=0.36, brows="raised", nose="long",
                             mouth="tongue", ear=1.0, hair="buzz", hl=0.7)),
    # Gabigol: pele parda, topo curto platinado com a lateral na régua, barba natural,
    # risquinho na sobrancelha, brinco e braço tatuado. Sorriso de canto, marrento.
    "gabigol": dict(nome="GABIGOL", skin="#a26a43", hair="#17100b",
                    shirt="#c8102e", pattern=("hoops", ["#c8102e", "#111111"]), shorts="#ffffff",
                    socks="#c8102e", boots="#ff2bd6", num="9", build="normal",
                    extra=["chinstrap", "earring", "brow_slit", "tattoo"],
                    f=dict(head="egg", hs=1.0, wr=0.94, eyes="big", es=0.35, brows="raised", nose="button",
                           mouth="smirk", ear=1.0, hair="twotone", hl=0.72, hl2=0.7, top_col="#f1e4bf", top_curls="small")),
    # Hulk: pele morena, cabelo preto curtinho, barba rala, cabecinha em corpo gigante, braço enorme.
    "hulk": dict(nome="HULK", skin="#9c6640", hair="#111111",
                 shirt="#111111", pattern=("stripes", ["#111111", "#ffffff"]), shorts="#111111",
                 socks="#111111", boots="#39ff14", num="10", build="muscle", extra=["chinstrap"],
                 f=dict(head="bean", hs=0.82, wr=1.24, eyes="dots", es=0.3, brows="angry", nose="wide",
                        mouth="grit", ear=0.85, hair="buzz", hl=0.72)),
    # Cássio: goleirão branco e altíssimo, queixo comprido, olho fino e calmo, cabelo escuro curto, barba rala.
    # Com a camisa do Corinthians, onde virou o gigante do Mundial: branca, calção preto.
    "cassio": dict(nome="CÁSSIO", skin="#efcaa6", hair="#2b1b10",
                   shirt="#ffffff", pattern=("solid", []), shorts="#111111", socks="#ffffff",
                   boots="#ff6a00", num="6", trim="#111111", sock_band="#111111", num_color="#ffffff", build="tall", extra=["gloves", "stubble", "goatee"],
                   f=dict(head="long", hs=1.0, wr=0.9, eyes="narrow", es=0.34, brows="thin", nose="long",
                          mouth="smile", ear=1.1, hair="slick", hl=0.5, sd=0.1)),
    # Diego Souza: pele morena clara, cabeção quadrado, cabelo na máquina, sobrancelha grossa, barba cheia, sério.
    # Com a camisa do Vasco (o time do coração, campeão da Copa do Brasil 2011): preta com a faixa branca.
    "diego": dict(nome="DIEGO SOUZA", skin="#b27b50", hair="#1b1b1b",
                  shirt="#111111", pattern=("sash", ["#111111", "#ffffff"]), shorts="#111111",
                  socks="#111111", boots="#ffffff", num="5", trim="#ffffff", build="chunky", extra=["beard"],
                  f=dict(head="square", hs=1.12, wr=1.06, eyes="narrow", es=0.34, brows="thick", nose="big",
                         mouth="flat", ear=1.0, hair="shaved", hl=0.62, sd=0.2)),
    # Felipe Melo: branco, cabelo escuro curto, barba preta cheia, braço todo tatuado,
    # sobrancelha brava e boca gritando (o volante pilhado).
    # Com a tricolor do Fluminense, campeão da Libertadores de 2023.
    "felipe": dict(nome="FELIPE MELO", skin="#e0b087", hair="#171210",
                   shirt="#7b1e2b", pattern=("stripes", ["#7b1e2b", "#ffffff", "#1f6b3a"]), shorts="#ffffff",
                   socks="#ffffff", boots="#111111", num="7", build="normal", extra=["beard", "tattoo"],
                   f=dict(head="square", hs=1.0, wr=1.02, eyes="angry", es=0.33, brows="angry", nose="big",
                          mouth="shout", ear=0.95, hair="buzz", hl=0.7, sd=0.0)),
    # Fred: pele clara, testa grande com entradas, narigão, o bigode famoso e barba, sorrisão.
    "fred": dict(nome="FRED", skin="#e2b38e", hair="#2e1d10",
                 shirt="#7b1e2b", pattern=("stripes", ["#7b1e2b", "#ffffff", "#1f6b3a"]),
                 shorts="#ffffff", socks="#ffffff", boots="#ffffff", num="8", build="normal",
                 extra=["mustache", "beard", "bags"],
                 f=dict(head="egg", hs=1.06, wr=1.0, eyes="sleepy", es=0.34, brows="thick", nose="big",
                        mouth="grin", ear=1.05, hair="receding", hl=0.8, sd=0.15)),

    # ---------------------------------------------------------------- estágio 2: Estádio brasileiro
    # Taffarel: goleiro do tetra. Branco, cabelo castanho no estilo mullet dos anos 90, cara tranquila.
    "taffarel": dict(nome="TAFFARELZÃO", skin="#f0cfae", hair="#4a3018",
                     shirt="#2a5bd7", pattern=("chevron", ["#2a5bd7", "#f7d117"]), shorts="#111111",
                     socks="#2a5bd7", boots="#111111", num="1", build="tall", extra=["gloves", "stubble"],
                     f=dict(head="long", hs=1.0, wr=0.92, eyes="narrow", es=0.33, brows="thin", nose="long",
                            mouth="smile", ear=1.0, hair="long", hl=0.55, len=0.35, sd=0.05)),
    # Adriano: o Imperador. Pele bem escura, cabeça raspada, corpão, olhar de quem vai bater forte.
    "adriano": dict(nome="IMPERADORZÃO", skin="#4f2d19", hair="#0d0d0d",
                    shirt="#0055a4", pattern=("stripes", ["#0055a4", "#111111"]), shorts="#111111",
                    socks="#111111", boots="#ffffff", num="10", build="muscle", extra=["stubble"],
                    f=dict(head="square", hs=1.02, wr=1.06, eyes="narrow", es=0.33, brows="thick", nose="wide",
                           mouth="smirk", ear=0.95, hair="shaved", hl=0.6)),
    # Thiago Silva: o Monstro. Pele morena, cabelo bem curto, barba curta, alto e sereno.
    "thiago_silva": dict(nome="MONSTRÃO", skin="#7a4a2e", hair="#0d0d0d",
                         shirt="#7b1e2b", pattern=("stripes", ["#7b1e2b", "#ffffff", "#1f6b3a"]), shorts="#ffffff",
                         socks="#7b1e2b", boots="#ffffff", num="3", build="tall", extra=["chinstrap"],
                         f=dict(head="egg", hs=1.0, wr=0.96, eyes="big", es=0.33, brows="thin", nose="wide",
                                mouth="smile", ear=1.05, hair="buzz", hl=0.7)),
    # Roberto Carlos: careca, baixinho e coxa de canhão. Sorrisão.
    "roberto_carlos": dict(nome="ROBERTO CANHÃO", skin="#5c3620", hair="#0d0d0d",
                           shirt="#ffffff", pattern=("yoke", ["#ffffff", "#f2f2f2"]), shorts="#ffffff",
                           socks="#ffffff", boots="#111111", num="6", build="chunky", trim="#d4af37",
                           extra=[],
                           f=dict(head="round", hs=0.98, wr=1.06, eyes="big", es=0.35, brows="thick", nose="wide",
                                  mouth="grin", ear=1.1, hair="bald", hl=0.6)),
    # Cafu: o capitão do penta. Pele escura, cabeça raspada, sorriso aberto, de amarelo.
    "cafu": dict(nome="CAPITÃO CAFUZÃO", skin="#4a2b18", hair="#0d0d0d",
                 shirt="#f7d117", pattern=("solid", []), shorts="#1d4f91", socks="#ffffff",
                 boots="#111111", num="2", build="slim", trim="#009b3a", num_color="#009b3a", extra=["stubble"],
                 f=dict(head="long", hs=1.02, wr=0.9, eyes="big", es=0.35, brows="raised", nose="wide",
                        mouth="grin", ear=1.15, hair="shaved", hl=0.6)),
    # Rivaldo: rosto comprido, cabelo curtinho, orelhas grandes, sério.
    "rivaldo": dict(nome="RIVALDUZO", skin="#b5835a", hair="#151515",
                    shirt="#a50044", pattern=("stripes", ["#a50044", "#004d98"]), shorts="#004d98",
                    socks="#004d98", boots="#ffffff", num="10", build="slim", extra=["stubble"],
                    f=dict(head="long", hs=1.08, wr=0.84, eyes="sleepy", es=0.33, brows="thin", nose="long",
                           mouth="flat", ear=1.3, hair="buzz", hl=0.72)),
    # Romário: o Baixinho. Pele morena, cabelo curto, olhar de quem já sabe onde vai fazer o gol.
    "romario": dict(nome="BAIXINHO ROMARINHO", skin="#6e4329", hair="#0d0d0d",
                    shirt="#ffffff", pattern=("sash", ["#ffffff", "#111111"]), shorts="#111111",
                    socks="#111111", boots="#111111", num="11", build="slim", extra=["stubble"],
                    f=dict(head="round", hs=0.94, wr=0.98, eyes="narrow", es=0.33, brows="angry", nose="wide",
                           mouth="smirk", ear=0.95, hair="cropped", hl=0.66)),
    # Kaká: branco, cabelo castanho certinho de lado, sorriso de bom moço.
    "kaka": dict(nome="KAKAZINHO", skin="#e6bb93", hair="#3b2414",
                 shirt="#fb090b", pattern=("stripes", ["#fb090b", "#111111"]), shorts="#ffffff",
                 socks="#111111", boots="#ffffff", num="22", build="tall", extra=[],
                 f=dict(head="egg", hs=1.0, wr=0.95, eyes="big", es=0.35, brows="thin", nose="button",
                        mouth="smile", ear=1.0, hair="slick", hl=0.5, sd=0.05)),
    # Ronaldinho: o Bruxo. Cabelo comprido cacheado com faixa, o sorrisão dentuço.
    "ronaldinho": dict(nome="BRUXINHO GAÚCHO", skin="#5e381f", hair="#0d0d0d",
                       shirt="#a50044", pattern=("stripes", ["#a50044", "#004d98"]), shorts="#004d98",
                       socks="#004d98", boots="#ffffff", num="10", build="slim", extra=["headband"],
                       f=dict(head="long", hs=1.0, wr=0.9, eyes="big", es=0.36, brows="raised", nose="wide",
                              mouth="toothy", ear=1.0, hair="locks", hl=0.62, len=1.0)),
    # Zico: o Galinho. Branco, cabelo cacheado dos anos 80, rosto fino.
    "zico": dict(nome="GALINHO", skin="#e8c09a", hair="#3a2310",
                 shirt="#c8102e", pattern=("hoops", ["#c8102e", "#111111"]), shorts="#ffffff",
                 socks="#111111", boots="#111111", num="10", build="slim", extra=[],
                 f=dict(head="long", hs=0.98, wr=0.86, eyes="big", es=0.34, brows="thin", nose="long",
                        mouth="smile", ear=1.0, hair="afro", hl=0.6)),

    # ---------------------------------------------------------------- estágio 3 e 4: Noite europeia e Copa
    # Yashin: o Aranha Negra. Branco, rosto comprido e sério, todo de preto (a boina fica para o guia de estilo).
    "yashin": dict(nome="IACHIN", skin="#efcfb0", hair="#2a2a2a",
                   shirt="#111111", pattern=("solid", []), shorts="#111111", socks="#111111",
                   boots="#111111", num="1", trim="#111111", num_color="#ffffff", build="tall", extra=["gloves"],
                   f=dict(head="long", hs=1.04, wr=0.86, eyes="narrow", es=0.32, brows="thick", nose="long",
                          mouth="flat", ear=1.05, hair="slick", hl=0.55)),
    # Maldini: cabelo comprido castanho, queixo forte, elegante; rubro-negro de listras.
    "maldini": dict(nome="MALDINO", skin="#e2b48c", hair="#3a2414",
                    shirt="#fb090b", pattern=("stripes", ["#fb090b", "#111111"]), shorts="#ffffff",
                    socks="#111111", boots="#111111", num="3", build="tall", extra=["stubble"],
                    f=dict(head="square", hs=1.0, wr=0.96, eyes="narrow", es=0.33, brows="thick", nose="long",
                           mouth="smile", ear=1.0, hair="long", hl=0.55, len=0.45)),
    # Zidane: careca no alto com a coroa de cabelo raspada, nariz grande, olhar fundo; branco total.
    "zidane": dict(nome="ZIDANI", skin="#d8a47a", hair="#1d1712",
                   shirt="#ffffff", pattern=("solid", []), shorts="#ffffff", socks="#ffffff",
                   boots="#111111", num="5", trim="#111111", num_color="#111111", build="tall", extra=["stubble"],
                   f=dict(head="egg", hs=1.06, wr=0.92, eyes="narrow", es=0.32, brows="thick", nose="big",
                          mouth="flat", ear=1.05, hair="receding", hl=0.82, sd=0.1)),
    # Beckenbauer: o Kaiser. Branco, cabelo castanho cheio dos anos 70, postura de lorde; branco.
    "beckenbauer": dict(nome="BEKENBAUA", skin="#f0cfae", hair="#5a3a1e",
                        shirt="#ffffff", pattern=("solid", []), shorts="#111111", socks="#ffffff",
                        boots="#111111", num="4", trim="#111111", num_color="#111111", build="tall", extra=[],
                        f=dict(head="egg", hs=1.0, wr=0.94, eyes="big", es=0.33, brows="thin", nose="long",
                               mouth="smile", ear=1.0, hair="slick", hl=0.5, sd=0.1)),
    # Cruyff: magro, cabelo comprido escorrido dos anos 70, rosto fino; laranja inteiro.
    "cruyff": dict(nome="CROIFF", skin="#f0cbaa", hair="#4a2c14",
                   shirt="#ff7f00", pattern=("solid", []), shorts="#ffffff", socks="#ff7f00",
                   boots="#111111", num="14", trim="#111111", num_color="#111111", build="slim", extra=[],
                   f=dict(head="long", hs=1.02, wr=0.82, eyes="narrow", es=0.33, brows="thin", nose="long",
                          mouth="smirk", ear=1.05, hair="long", hl=0.55, len=0.5)),
    # Ronaldo: o Fenômeno do penta, com o cabelo da final de 2002 (raspado com o tufo na frente), dentinhos.
    "ronaldo": dict(nome="RONALDO FENOMENAL", skin="#b98457", hair="#141414",
                    shirt="#f7d117", pattern=("solid", []), shorts="#1d4f91", socks="#ffffff",
                    boots="#ffffff", num="9", trim="#009b3a", num_color="#009b3a", build="normal", extra=[],
                    f=dict(head="round", hs=1.0, wr=1.0, eyes="big", es=0.35, brows="raised", nose="wide",
                           mouth="toothy", ear=1.15, hair="crest", hl=0.62)),
    # Maradona: baixinho e forte, cachos pretos volumosos; listras celestes e brancas.
    "maradona": dict(nome="MARADONO", skin="#c79063", hair="#141010",
                     shirt="#75aadb", pattern=("stripes", ["#75aadb", "#ffffff"]), shorts="#111111",
                     socks="#ffffff", boots="#111111", num="10", build="chunky", extra=["stubble"],
                     f=dict(head="round", hs=1.04, wr=1.04, eyes="big", es=0.34, brows="thick", nose="wide",
                            mouth="grin", ear=1.0, hair="curly", hl=0.62)),
    # Cristiano Ronaldo: alto e forte, cabelo curto com topete arrumado, sobrancelha fina; branco.
    "cristiano_ronaldo": dict(nome="CRISTIANO RONALTO", skin="#d6a27a", hair="#1b1410",
                              shirt="#ffffff", pattern=("solid", []), shorts="#ffffff", socks="#ffffff",
                              boots="#ffd23f", num="7", trim="#d4af37", num_color="#d4af37", build="muscle", extra=[],
                              f=dict(head="egg", hs=0.98, wr=0.94, eyes="big", es=0.34, brows="thin", nose="long",
                                     mouth="grin", ear=1.0, hair="flattop", hl=0.6)),
    # Messi: baixinho, barba cheia castanha, cabelo curto, olhar tranquilo; listras azul e grená.
    "messi": dict(nome="LIO MEZZI", skin="#e6bb93", hair="#3a2414",
                  shirt="#a50044", pattern=("stripes", ["#a50044", "#004d98"]), shorts="#004d98",
                  socks="#004d98", boots="#ffffff", num="10", build="slim", extra=["beard"],
                  f=dict(head="round", hs=0.96, wr=0.98, eyes="big", es=0.35, brows="thin", nose="button",
                         mouth="smile", ear=1.0, hair="buzz", hl=0.66, sd=0.05)),
    # Pelé: o Rei. Pele escura, cabelo curto, sorrisão aberto; amarela da Copa de 1970.
    "pele": dict(nome="EDSON REI", skin="#4f2d19", hair="#0d0d0d",
                 shirt="#f7d117", pattern=("solid", []), shorts="#1d4f91", socks="#ffffff",
                 boots="#111111", num="10", trim="#009b3a", num_color="#009b3a", build="normal", extra=[],
                 f=dict(head="round", hs=1.0, wr=1.0, eyes="big", es=0.36, brows="raised", nose="wide",
                        mouth="grin", ear=1.05, hair="cropped", hl=0.62)),
}


def _limb(points, w, color, sw, cap="round"):
    d = "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in points)
    return (f'<path d="{d}" stroke="{INK}" stroke-width="{w+2*sw}" fill="none" stroke-linecap="{cap}" stroke-linejoin="round"/>'
            f'<path d="{d}" stroke="{color}" stroke-width="{w}" fill="none" stroke-linecap="{cap}" stroke-linejoin="round"/>')


def _limb_fill(points, w, color):
    d = "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in points)
    return f'<path d="{d}" stroke="{color}" stroke-width="{w}" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'


def player(key, x, y, s=1.0, pose="stand", flip=False, sw=6, look=0.0, rot=0, squash=(1, 1),
           glow=None, silhouette=None, number_back=False):
    p = PLAYERS[key] if isinstance(key, str) else key
    skin, hair = p["skin"], p["hair"]
    skin_d = shade(skin, 0.72)
    build = p["build"]
    bw = {"slim": 0.88, "normal": 1.0, "chunky": 1.12, "round": 1.18, "muscle": 1.55, "tall": 1.0}[build]
    leg_len = {"tall": 1.14, "slim": 1.1, "round": 0.9}.get(build, 1.0)
    trim = p.get("trim", "#ffffff" if p["shirt"] not in ("#ffffff",) else "#1d0f07")
    arm_w = {"muscle": 30, "chunky": 18, "round": 18}.get(build, 15)
    sil = silhouette  # cor única para silhueta
    C = (lambda c: sil) if sil else (lambda c: c)
    out = []
    fx = -1 if flip else 1
    tf = f'translate({x},{y}) rotate({rot}) scale({s*fx*squash[0]},{s*squash[1]})'
    out.append(f'<g transform="{tf}">')
    if glow:
        out.append(f'<g opacity="0.9"><ellipse cx="0" cy="-110" rx="{95*bw}" ry="135" fill="{glow}" opacity="0.35"/></g>')

    top = -50 * leg_len  # topo das pernas (base do short)
    hip = top - 28       # topo do short
    sh_y = hip - (62 if build == "muscle" else 50)      # ombros
    head_cy = sh_y - 44
    hw = 33 * bw         # meia largura do ombro
    ww = 29 * bw if build != "muscle" else 26 * bw

    # ---- pernas
    if pose == "juggle":
        legs = [([(-13 * bw, top), (-16, -8)], (-20, -6), 0), ([(13 * bw, top), (30, top - 6), (34, top + 20)], (40, top + 26), -25)]
    elif pose == "lifted":
        legs = [([(-12 * bw, top), (-20, 8)], (-22, 14), 30), ([(12 * bw, top), (18, 12)], (20, 18), -20)]
    elif pose == "run":
        legs = [([(-12 * bw, top), (-30, -24), (-40, -10)], (-46, -8), 15), ([(12 * bw, top), (20, -8)], (24, -6), 0)]
    elif pose == "run2":  # passo trocado, para o ciclo de corrida do jogo
        legs = [([(-12 * bw, top), (-22, -8)], (-26, -6), 0), ([(12 * bw, top), (26, -28), (36, -12)], (42, -10), -12)]
    elif pose == "kick":  # perna direita lá em cima, de bico na bola
        legs = [([(-13 * bw, top), (-18, -8)], (-22, -6), 0), ([(13 * bw, top), (46, top - 2), (80, top - 22)], (86, top - 26), -40)]
    elif pose == "pass":  # toque de lado, perna mais baixa
        legs = [([(-13 * bw, top), (-18, -8)], (-22, -6), 0), ([(13 * bw, top), (36, top + 16), (56, top + 26)], (62, top + 28), -18)]
    elif pose == "header":  # no ar, pernas dobradas para trás
        legs = [([(-12 * bw, top), (-24, top + 22), (-34, top + 34)], (-38, top + 38), 25), ([(12 * bw, top), (22, top + 22), (14, top + 40)], (16, top + 44), -8)]
    elif pose == "gk_ready":  # goleiro esperando, pernas abertas
        legs = [([(-13 * bw, top), (-34, -22), (-42, -8)], (-46, -6), 8), ([(13 * bw, top), (34, -22), (42, -8)], (46, -6), -8)]
    elif pose == "dive":  # goleiro esticado (o jogo gira o desenho de lado)
        legs = [([(-8 * bw, top), (-12, -8)], (-14, -6), 0), ([(8 * bw, top), (12, -8)], (14, -6), 0)]
    else:
        legs = [([(-13 * bw, top), (-17, -10)], (-21, -6), 0), ([(13 * bw, top), (17, -10)], (21, -6), 0)]
    leg_w = 15 if build != "muscle" else 20
    for pts, (bx, by), brot in legs:
        out.append(_limb(pts, leg_w, C(skin), sw))
        # meião
        sock_pts = [pts[-2] if len(pts) > 2 else ((pts[0][0] + pts[-1][0]) / 2, (pts[0][1] + pts[-1][1]) / 2), pts[-1]]
        out.append(_limb_fill(sock_pts, leg_w, C(p["socks"])))
        if not sil:
            (ax, ay), (zx, zy) = sock_pts
            lerp = lambda t: (ax + (zx - ax) * t, ay + (zy - ay) * t)
            band = p.get("sock_band", trim if p["socks"] != trim else p["shirt"])
            out.append(_limb_fill([lerp(0.0), lerp(0.14)], leg_w + 1, band))
            out.append(_limb_fill([lerp(0.24), lerp(0.32)], leg_w + 1, band))
            # sombra do lado de trás da perna
            out.append(f'<path d="M {pts[0][0]+leg_w*0.3:.1f} {pts[0][1]:.1f} L {pts[-1][0]+leg_w*0.3:.1f} {pts[-1][1]-4:.1f}" stroke="#000" stroke-width="4" opacity="0.15"/>')
        fx_ = 4 if bx > 0 else -4
        boot = (f'<g transform="translate({bx},{by}) rotate({brot})">'
                + ("".join(f'<circle cx="{fx_+dx}" cy="9" r="2.8" fill="{INK}"/>' for dx in (-10, -2, 6, 13)) if not sil else "")
                + f'<path d="M {fx_-17} 2 Q {fx_-17} -10 {fx_-4} -10 L {fx_+8} -8 Q {fx_+19} -5 {fx_+20} 3 Q {fx_+20} 9 {fx_+12} 9 L {fx_-12} 9 Q {fx_-17} 9 {fx_-17} 2 Z" '
                f'fill="{C(p["boots"])}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
        if not sil:
            boot += (f'<path d="M {fx_-14} 4 L {fx_+18} 4" stroke="{shade(p["boots"],0.6)}" stroke-width="3"/>'
                     f'<path d="M {fx_-6} -7 l 3 5 M {fx_} -7 l 3 5" stroke="{shade(p["boots"],0.55) if p["boots"]!="#111111" else "#ffffff"}" stroke-width="2.2" stroke-linecap="round"/>'
                     f'<ellipse cx="{fx_-6}" cy="-5" rx="5" ry="2" fill="#fff" opacity="0.45"/>')
        out.append(boot + '</g>')

    # ---- braço de trás (direita do personagem = lado oposto) desenhado antes do tronco
    def arm_pts(side):
        sx = side * (hw - 4)
        a = sh_y + 10
        if pose == "celebrate":
            return [(sx, a), (side * (hw + 30), a - 30), (side * (hw + 40), a - 84)]
        if pose == "ears":
            return [(sx, a), (side * (hw + 26), a - 20), (side * 62 * bw / bw, head_cy + 4)]
        if pose == "flex":
            return [(sx, a), (side * (hw + 34), a + 4), (side * (hw + 30), a - 40)]
        if pose == "juggle":
            return [(sx, a), (side * (hw + 24), a + 10), (side * (hw + 46), a + 4)]
        if pose == "lifted":
            return [(sx, a), (side * (hw + 22), a - 22), (side * (hw + 34), a - 52)]
        if pose == "run":
            return [(sx, a), (side * (hw + 14), a + 20 * side), (side * (hw + 4), a + 44 * side - 10)]
        if pose == "run2":
            return [(sx, a), (side * (hw + 14), a - 20 * side + 8), (side * (hw + 4), a - 44 * side + 30)]
        if pose == "gk":
            return [(sx, a), (side * (hw + 26), a - 8), (side * (hw + 40), a - 34)]
        if pose in ("kick", "pass"):
            return [(sx, a), (side * (hw + 30), a - 2), (side * (hw + 58), a - 18 if side < 0 else a + 6)]
        if pose == "header":
            return [(sx, a), (side * (hw + 24), a + 8), (side * (hw + 44), a - 12)]
        if pose == "gk_ready":
            return [(sx, a), (side * (hw + 30), a + 16), (side * (hw + 54), a + 26)]
        if pose == "dive":
            return [(sx, a), (side * (hw + 16), a - 62), (side * (hw + 26), a - 132)]
        if pose == "hips":
            return [(sx, a), (side * (hw + 24), a + 20), (side * (ww + 2), hip + 4)]
        if pose == "point":
            if side == 1:
                return [(sx, a), (side * (hw + 14), a - 38), (side * (hw + 20), a - 92)]
            return [(sx, a), (side * (hw + 10), a + 26), (side * (hw + 8), a + 50)]
        if pose == "cross":
            return [(sx, a), (side * (hw + 8), a + 30), (-side * 12, a + 26)]
        return [(sx, a), (side * (hw + 10), a + 26), (side * (hw + 8), a + 50)]

    arms = {}
    for side in (-1, 1):
        pts = arm_pts(side)
        arms[side] = pts

    def draw_arm(side, fore_only=False):
        pts = arms[side]
        r = []
        if fore_only:
            # antebraço e mão por cima da cabeça (braço levantado)
            mx = pts[0][0] + (pts[1][0] - pts[0][0]) * 0.55
            my = pts[0][1] + (pts[1][1] - pts[0][1]) * 0.55
            r.append(_limb([(mx, my), pts[1], pts[2]], arm_w, C(skin), sw))
            Wm = arm_w + 10
            r.append(_limb([(pts[0][0] + (mx - pts[0][0]) * 0.5, pts[0][1] + (my - pts[0][1]) * 0.5), (mx, my)], Wm, C(p["shirt"]), sw, cap="butt"))
            r.append(_hand(pts, side))
            return "".join(r)
        r.append(_limb(pts, arm_w, C(skin), sw))
        if "tattoo" in p.get("extra", []) and not sil:
            # tatuagem fechando o braço: traços de tinta no antebraço e abaixo da manga
            tc = shade(skin, 0.42)
            (x0, y0), (x1, y1), (x2, y2) = pts[0], pts[1], pts[-1]
            for t in (0.62, 0.78, 0.92):
                tx, ty = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                r.append(f'<circle cx="{tx:.1f}" cy="{ty:.1f}" r="{arm_w*0.22:.1f}" fill="none" stroke="{tc}" stroke-width="2.6" opacity="0.8"/>')
            for t in (0.2, 0.45, 0.7):
                tx, ty = x1 + (x2 - x1) * t, y1 + (y2 - y1) * t
                r.append(f'<path d="M {tx-arm_w*0.3:.1f} {ty:.1f} l {arm_w*0.3:.1f} {-arm_w*0.25:.1f} l {arm_w*0.3:.1f} {arm_w*0.25:.1f}" fill="none" stroke="{tc}" stroke-width="2.6" opacity="0.8" stroke-linejoin="round"/>')
        # manga: começa por dentro do tronco (o tronco é desenhado por cima e esconde a raiz),
        # assim o ombro fica todo de tecido, sem pele aparecendo
        mx = pts[0][0] + (pts[1][0] - pts[0][0]) * 0.55
        my = pts[0][1] + (pts[1][1] - pts[0][1]) * 0.55
        s0 = (pts[0][0] - side * 12, pts[0][1] + 2)
        Wm = arm_w + 10
        r.append(_limb([s0, pts[0], (mx, my)], Wm, C(p["shirt"]), sw, cap="butt"))
        if not sil:
            r.append(f'<path d="M {pts[0][0]:.1f} {pts[0][1]+Wm*0.3:.1f} L {mx:.1f} {my+Wm*0.25:.1f}" stroke="#000" stroke-width="5" opacity="0.15" fill="none" stroke-linecap="round"/>')
        if not sil:
            tx0 = pts[0][0] + (pts[1][0] - pts[0][0]) * 0.47
            ty0 = pts[0][1] + (pts[1][1] - pts[0][1]) * 0.47
            r.append(_limb([(tx0, ty0), (mx, my)], arm_w + 8, trim, sw * 0.6, cap="butt"))
        r.append(_hand(pts, side))
        return "".join(r)

    def _hand(pts, side):
        r = []
        hx, hy = pts[-1]
        if "gloves" in p.get("extra", []):
            r.append(f'<circle cx="{hx}" cy="{hy}" r="{17}" fill="{C("#7fe03a")}" stroke="{INK}" stroke-width="{sw}"/>'
                     f'<path d="M {hx-8} {hy-4} L {hx+8} {hy-4}" stroke="{C("#2b6b10")}" stroke-width="3"/>')
        else:
            hr_ = arm_w * 0.62 + 2
            vx, vy = hx - pts[-2][0], hy - pts[-2][1]
            L = math.hypot(vx, vy) or 1
            tx, ty = -vy / L * side, vx / L * side
            r.append(f'<circle cx="{hx+tx*hr_*0.75 - vx/L*hr_*0.3:.1f}" cy="{hy+ty*hr_*0.75 - vy/L*hr_*0.3:.1f}" r="{hr_*0.45:.1f}" fill="{C(skin)}" stroke="{INK}" stroke-width="{sw*0.8}"/>')
            r.append(f'<circle cx="{hx}" cy="{hy}" r="{hr_}" fill="{C(skin)}" stroke="{INK}" stroke-width="{sw}"/>')
            if not sil:
                r.append(f'<path d="M {hx-hr_*0.4:.1f} {hy+hr_*0.2:.1f} q {hr_*0.4:.1f} {hr_*0.35:.1f} {hr_*0.8:.1f} 0" stroke="{shade(skin,0.65)}" stroke-width="2.5" fill="none"/>')
        return "".join(r)

    raised = pose in ("celebrate", "ears", "lifted", "point", "dive")
    out.append(draw_arm(-1))
    out.append(draw_arm(1))

    # ---- short
    shorts_d = (f'M {-ww-2} {hip} L {ww+2} {hip} L {ww+6} {top+4} Q {ww*0.4} {top+8} 2 {top-6} '
                f'Q {-ww*0.4} {top+8} {-ww-6} {top+4} Z')
    out.append(f'<path d="{shorts_d}" fill="{C(p["shorts"])}"/>')
    if not sil:
        sid = uid("sh")
        sc = p.get("shorts_stripe", p["shirt"] if p["shirt"] != p["shorts"] else trim)
        out.append(f'<clipPath id="{sid}"><path d="{shorts_d}"/></clipPath><g clip-path="url(#{sid})">'
                   f'<path d="M {-ww-6} {hip} L {-ww+2} {hip} L {-ww-1} {top+8} L {-ww-9} {top+8} Z" fill="{sc}"/>'
                   f'<path d="M {ww+6} {hip} L {ww-2} {hip} L {ww+1} {top+8} L {ww+9} {top+8} Z" fill="{sc}"/>'
                   f'<rect x="{ww*0.2}" y="{hip}" width="40" height="40" fill="#000" opacity="0.14"/>'
                   f'<path d="M 2 {hip+8} L 2 {top-6}" stroke="#000" stroke-width="2.5" opacity="0.25"/></g>')
    out.append(f'<path d="{shorts_d}" fill="none" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
    # ---- tronco
    if build == "round":
        torso = (f'M {-hw} {sh_y+6} Q {-hw} {sh_y-4} {-hw+12} {sh_y-6} L {hw-12} {sh_y-6} Q {hw} {sh_y-4} {hw} {sh_y+6} '
                 f'Q {ww+22} {(sh_y+hip)/2+6} {ww+2} {hip+4} Q 0 {hip+14} {-ww-2} {hip+4} Q {-ww-22} {(sh_y+hip)/2+6} {-hw} {sh_y+6} Z')
    else:
        torso = (f'M {-hw} {sh_y+6} Q {-hw} {sh_y-4} {-hw+12} {sh_y-6} L {hw-12} {sh_y-6} Q {hw} {sh_y-4} {hw} {sh_y+6} '
                 f'L {ww+2} {hip+4} Q 0 {hip+10} {-ww-2} {hip+4} Z')
    tid = uid("t")
    out.append(f'<clipPath id="{tid}"><path d="{torso}"/></clipPath>')
    out.append(f'<path d="{torso}" fill="{C(p["shirt"])}"/>')
    if not sil:
        kind, cols = p["pattern"]
        out.append(f'<g clip-path="url(#{tid})">')
        if kind == "stripes":
            n = len(cols)
            stw = 13
            for i, xx in enumerate(range(-80, 80, stw)):
                out.append(f'<rect x="{xx}" y="{sh_y-20}" width="{stw}" height="120" fill="{cols[i % n]}"/>')
        elif kind == "hoops":
            for i, yy in enumerate(range(int(sh_y - 10), int(hip + 12), 13)):
                out.append(f'<rect x="-80" y="{yy}" width="160" height="13" fill="{cols[i % 2]}"/>')
        elif kind == "sash":
            # faixa diagonal do ombro esquerdo até o quadril direito
            out.append(f'<path d="M {-hw-20} {sh_y-14} L {-hw+10} {sh_y-14} L {ww+30} {hip+14} L {ww} {hip+14} Z" fill="{cols[1]}"/>')
        elif kind == "halves":
            out.append(f'<rect x="0" y="{sh_y-20}" width="90" height="140" fill="{cols[1]}"/>')
        elif kind == "pinstripes":
            for xx in range(-80, 80, 11):
                out.append(f'<rect x="{xx}" y="{sh_y-20}" width="4.5" height="140" fill="{cols[1]}"/>')
        elif kind == "center":
            out.append(f'<rect x="-14" y="{sh_y-20}" width="28" height="140" fill="{cols[1]}"/>')
        elif kind == "quarters":
            mid = (sh_y + hip) / 2
            out.append(f'<rect x="0" y="{sh_y-20}" width="90" height="{mid-sh_y+20}" fill="{cols[1]}"/>'
                       f'<rect x="-90" y="{mid}" width="90" height="80" fill="{cols[1]}"/>')
        elif kind == "yoke":
            out.append(f'<rect x="-90" y="{sh_y-20}" width="180" height="{(hip-sh_y)*0.38+20}" fill="{cols[1]}"/>')
        elif kind == "band":
            # faixa horizontal de três cores no peito (a do São Paulo)
            for i, c in enumerate(cols[1:4]):
                out.append(f'<rect x="-90" y="{sh_y+16+i*7}" width="180" height="7" fill="{c}"/>')
        elif kind == "chevron":
            out.append(f'<path d="M {-hw-10} {sh_y-14} L {-hw+12} {sh_y-14} L 0 {sh_y+26} L {hw-12} {sh_y-14} L {hw+10} {sh_y-14} L 0 {sh_y+46} Z" fill="{cols[1]}"/>')
        # sombra lateral do tronco
        out.append(f'<rect x="{hw*0.35}" y="{sh_y-20}" width="60" height="120" fill="#000" opacity="0.18"/>')
        # gola
        out.append(f'<path d="M -15 {sh_y-7} L 0 {sh_y+12} L 15 {sh_y-7}" fill="{shade(skin,0.8)}" stroke="{trim}" stroke-width="6" stroke-linejoin="round"/>'
                   f'<path d="M -18 {sh_y-9} L 0 {sh_y+16} L 18 {sh_y-9}" fill="none" stroke="{INK}" stroke-width="2.5" stroke-linejoin="round"/>')
        out.append(f'<path d="M {-hw*0.55} {hip-6} q 8 -10 18 -4 M {hw*0.2} {hip-2} q 10 -12 22 -6" stroke="#000" stroke-width="3" opacity="0.18" fill="none" stroke-linecap="round"/>')
        # escudinho no peito
        out.append(f'<path d="M {-hw*0.5-7} {sh_y+12} L {-hw*0.5+7} {sh_y+12} L {-hw*0.5+7} {sh_y+20} Q {-hw*0.5} {sh_y+27} {-hw*0.5-7} {sh_y+20} Z" fill="{trim}" stroke="{INK}" stroke-width="2"/>')
        # número no peito
        if not number_back:
            # branco com contorno de tinta: se lê em qualquer camisa (o preto some na branca)
            nc = p.get("num_color", "#ffffff")
            out.append(f'<g transform="translate({hw*0.38},0) scale({fx},1)"><text x="0" y="{sh_y+34}" font-family="Anton" font-size="24" fill="{nc}" text-anchor="middle" stroke="{INK}" stroke-width="4" paint-order="stroke">{p["num"]}</text></g>')
        out.append('</g>')
    out.append(f'<path d="{torso}" fill="none" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
    if build == "muscle" and not sil:
        out.append(f'<path d="M -16 {sh_y+18} Q -6 {sh_y+28} 0 {sh_y+16} Q 6 {sh_y+28} 16 {sh_y+18}" stroke="{INK}" stroke-width="3" fill="none" opacity="0.6"/>')


    # ---- cabeça (formato e rosto próprios de cada jogador, ver faces.py)
    F = p["f"]
    hr = 54 * F.get("hs", 1.0)
    hrx = hr * F.get("wr", 1.0)
    bh = HEADS[F.get("head", "round")][4]
    hcx, hcy = 0, sh_y + 6 - hr * bh
    nw = 13 * (1.4 if build in ("muscle", "chunky", "round") else 1.0)
    out.append(f'<rect x="{-nw}" y="{sh_y-16}" width="{nw*2}" height="22" fill="{C(skin)}" stroke="{INK}" stroke-width="{sw}"/>')
    if not sil:
        out.append(f'<rect x="{-nw+sw/2}" y="{sh_y-16}" width="{nw*2-sw}" height="10" fill="#000" opacity="0.2"/>')
    out.append(draw_head(p, hcx, hcy, hr, hrx, sw, look, sil, C))
    if raised:
        for sd_ in (-1, 1):
            if arms[sd_][-1][1] < sh_y - 10:
                out.append(draw_arm(sd_, fore_only=True))
    out.append('</g>')
    return "".join(out)


def _hair(style, cx, cy, rx, r, col, sw, sil):
    o = []
    top = cy - r * 0.99
    if style == "buzz":
        d = (f'M {cx-rx+1} {cy-4} C {cx-rx} {cy-r*1.35} {cx+rx} {cy-r*1.35} {cx+rx-1} {cy-4} '
             f'C {cx+rx*0.8} {cy-r*0.55} {cx+rx*0.4} {cy-r*0.62} {cx} {cy-r*0.6} C {cx-rx*0.4} {cy-r*0.62} {cx-rx*0.8} {cy-r*0.55} {cx-rx+1} {cy-4} Z')
        o.append(f'<path d="{d}" fill="{col}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
        if not sil:
            o.append(f'<path d="M {cx-rx*0.5} {cy-r*0.82} q 14 -8 30 -2" stroke="#fff" stroke-width="4" opacity="0.25" fill="none" stroke-linecap="round"/>')
    elif style == "hightop":
        circles = []
        for i in range(9):
            a = math.radians(196 + i * 18.5)
            circles.append((cx + rx * 0.98 * math.cos(a), cy - 4 + r * 1.08 * math.sin(a), 15))
        for i in range(4):
            circles.append((cx - rx * 0.42 + i * rx * 0.28, cy - r * 1.14, 16))
        base = (f'M {cx-rx+1} {cy-4} C {cx-rx} {cy-r*1.35} {cx+rx} {cy-r*1.35} {cx+rx-1} {cy-4} '
                f'C {cx+rx*0.8} {cy-r*0.55} {cx-rx*0.8} {cy-r*0.55} {cx-rx+1} {cy-4} Z')
        for (xx, yy, rr) in circles:
            o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr+sw/2}" fill="{INK}"/>')
        o.append(f'<path d="{base}" fill="{col}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
        for (xx, yy, rr) in circles:
            o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr-sw/2}" fill="{col}"/>')
        o.append(f'<path d="M {cx-rx*0.78} {cy-r*0.5} C {cx-rx*0.5} {cy-r*0.72} {cx+rx*0.5} {cy-r*0.72} {cx+rx*0.78} {cy-r*0.5}" stroke="{INK}" stroke-width="{sw*0.8}" fill="none" stroke-linecap="round"/>')
        if not sil:
            o.append(f'<path d="M {cx-rx*0.55} {cy-r*1.05} q 20 -12 44 -6" stroke="#fff" stroke-width="5" opacity="0.18" fill="none" stroke-linecap="round"/>')
    elif style == "flattop":
        d = (f'M {cx-rx+2} {cy-2} L {cx-rx-2} {cy-r*1.22} Q {cx-rx} {cy-r*1.42} {cx-rx*0.8} {cy-r*1.44} L {cx+rx*0.8} {cy-r*1.44} '
             f'Q {cx+rx} {cy-r*1.42} {cx+rx+2} {cy-r*1.22} L {cx+rx-2} {cy-2} '
             f'C {cx+rx*0.7} {cy-r*0.55} {cx-rx*0.7} {cy-r*0.55} {cx-rx+2} {cy-2} Z')
        o.append(f'<path d="{d}" fill="{col}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
        if not sil:
            o.append(f'<rect x="{cx-rx*0.6}" y="{cy-r*1.38}" width="{rx*0.7}" height="6" rx="3" fill="#fff" opacity="0.2"/>')
    elif style == "crest":
        # laterais raspadas
        d = (f'M {cx-rx+1} {cy-4} C {cx-rx} {cy-r*1.3} {cx+rx} {cy-r*1.3} {cx+rx-1} {cy-4} '
             f'C {cx+rx*0.8} {cy-r*0.5} {cx-rx*0.8} {cy-r*0.5} {cx-rx+1} {cy-4} Z')
        o.append(f'<path d="{d}" fill="{"#3a2a1c" if not sil else col}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round" opacity="1"/>')
        # topete loiro
        d2 = (f'M {cx-rx*0.62} {cy-r*0.72} C {cx-rx*0.7} {cy-r*1.4} {cx-rx*0.3} {cy-r*1.6} {cx-rx*0.1} {cy-r*1.62} '
              f'L {cx-rx*0.02} {cy-r*1.95} L {cx+rx*0.22} {cy-r*1.62} L {cx+rx*0.45} {cy-r*1.98} L {cx+rx*0.55} {cy-r*1.52} '
              f'L {cx+rx*0.92} {cy-r*1.72} C {cx+rx*0.8} {cy-r*1.2} {cx+rx*0.75} {cy-r*0.9} {cx+rx*0.62} {cy-r*0.72} '
              f'C {cx+rx*0.3} {cy-r*0.92} {cx-rx*0.3} {cy-r*0.92} {cx-rx*0.62} {cy-r*0.72} Z')
        o.append(f'<path d="{d2}" fill="{col}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
        if not sil:
            o.append(f'<path d="M {cx-rx*0.3} {cy-r*1.1} Q {cx} {cy-r*1.45} {cx+rx*0.25} {cy-r*1.5}" stroke="#fff6c0" stroke-width="5" fill="none" stroke-linecap="round" opacity="0.8"/>')
    elif style == "curly":
        circles = []
        for i in range(11):
            a = math.radians(200 + i * 14)
            circles.append((cx + rx * 1.0 * math.cos(a), cy - 6 + r * 1.05 * math.sin(a), 17))
        for i in range(5):
            circles.append((cx - rx * 0.5 + i * rx * 0.25, cy - r * 1.05, 18))
        for (xx, yy, rr) in circles:
            o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr+sw/2}" fill="{INK}"/>')
        for (xx, yy, rr) in circles:
            o.append(f'<circle cx="{xx:.1f}" cy="{yy:.1f}" r="{rr-sw/2}" fill="{col}"/>')
        if not sil:
            for (xx, yy, rr) in circles[::2]:
                o.append(f'<path d="M {xx-6:.1f} {yy-2:.1f} q 6 -6 12 0" stroke="#fff" stroke-width="3" opacity="0.2" fill="none"/>')
    elif style == "slick":
        d = (f'M {cx-rx+1} {cy-2} C {cx-rx-4} {cy-r*1.4} {cx+rx*0.2} {cy-r*1.55} {cx+rx+4} {cy-r*0.9} '
             f'L {cx+rx-1} {cy-2} C {cx+rx*0.6} {cy-r*0.6} {cx} {cy-r*0.75} {cx-rx*0.35} {cy-r*0.72} '
             f'C {cx-rx*0.5} {cy-r*0.55} {cx-rx*0.8} {cy-r*0.45} {cx-rx+1} {cy-2} Z')
        o.append(f'<path d="{d}" fill="{col}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
        if not sil:
            o.append(f'<path d="M {cx-rx*0.6} {cy-r*0.95} Q {cx} {cy-r*1.35} {cx+rx*0.7} {cy-r*1.05}" stroke="#fff" stroke-width="4" opacity="0.25" fill="none"/>')
    return "".join(o)


def _face(kind, cx, cy, rx, r, skin, sw, look, ex, hair):
    o = []
    ey = cy - r * 0.08
    lx = look * 5
    for side in (-1, 1):
        exx = cx + side * rx * 0.36
        o.append(f'<ellipse cx="{exx}" cy="{ey}" rx="{rx*0.2}" ry="{r*0.25}" fill="#fff" stroke="{INK}" stroke-width="{sw*0.7}"/>')
        o.append(f'<circle cx="{exx+lx+side*1}" cy="{ey+3}" r="{r*0.11}" fill="{INK}"/>')
        o.append(f'<circle cx="{exx+lx+side*1-2.5}" cy="{ey-0.5}" r="{r*0.04}" fill="#fff"/>')
    # sobrancelhas
    bro = {"shout": 12, "smirk": -4, "laugh": -6, "tongue": 4}.get(kind, 0)
    for side in (-1, 1):
        x0 = cx + side * rx * 0.18
        x1 = cx + side * rx * 0.56
        y0 = ey - r * 0.36 + (bro if side == -1 or kind != "smirk" else -8) * 0.6
        y1 = ey - r * 0.42 - (bro * 0.2)
        if kind == "shout":
            y0, y1 = ey - r * 0.28, ey - r * 0.46
        o.append(f'<path d="M {x0} {y0} Q {(x0+x1)/2} {min(y0,y1)-8} {x1} {y1}" stroke="{INK}" stroke-width="{sw*1.3}" stroke-linecap="round" fill="none"/>')
    # nariz
    ny = cy + r * 0.22
    o.append(f'<path d="M {cx-rx*0.12} {ny} Q {cx} {ny+r*0.16} {cx+rx*0.14} {ny}" stroke="{shade(skin,0.55)}" stroke-width="{sw*0.8}" fill="none" stroke-linecap="round"/>')
    o.append(f'<ellipse cx="{cx+2}" cy="{ny-2}" rx="{rx*0.14}" ry="{r*0.1}" fill="{shade(skin,0.82)}"/>')
    if "mustache" in ex:
        o.append(f'<path d="M {cx-rx*0.26} {ny+r*0.2} Q {cx} {ny+r*0.08} {cx+rx*0.26} {ny+r*0.2}" stroke="{hair}" stroke-width="{sw*0.9}" fill="none" stroke-linecap="round"/>')
    # boca
    my = cy + r * 0.52
    if kind in ("grin", "laugh", "shout", "tongue"):
        wmo = rx * (0.42 if kind != "shout" else 0.3)
        depth = r * (0.38 if kind != "shout" else 0.5)
        if kind == "shout":
            d = f'M {cx-wmo} {my-6} Q {cx} {my-14} {cx+wmo} {my-6} Q {cx+wmo} {my+depth} {cx} {my+depth} Q {cx-wmo} {my+depth} {cx-wmo} {my-6} Z'
        else:
            d = f'M {cx-wmo} {my-8} Q {cx} {my-2} {cx+wmo} {my-8} Q {cx+wmo*0.7} {my+depth} {cx} {my+depth} Q {cx-wmo*0.7} {my+depth} {cx-wmo} {my-8} Z'
        mid = uid("m")
        o.append(f'<clipPath id="{mid}"><path d="{d}"/></clipPath>')
        o.append(f'<path d="{d}" fill="#5a0f12"/>')
        o.append(f'<g clip-path="url(#{mid})"><rect x="{cx-wmo}" y="{my-20}" width="{wmo*2}" height="{18 if kind!="shout" else 16}" fill="#fff"/>'
                 f'<ellipse cx="{cx}" cy="{my+depth}" rx="{wmo*0.6}" ry="{depth*0.45}" fill="#e2566a"/></g>')
        if kind == "tongue":
            o.append(f'<path d="M {cx-8} {my+depth-8} Q {cx} {my+depth+22} {cx+10} {my+depth-6}" fill="#e2566a" stroke="{INK}" stroke-width="3"/>')
        o.append(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>')
    elif kind == "smirk":
        o.append(f'<path d="M {cx-rx*0.3} {my} Q {cx} {my+12} {cx+rx*0.36} {my-8}" stroke="{INK}" stroke-width="{sw}" fill="none" stroke-linecap="round"/>')
    else:
        o.append(f'<path d="M {cx-rx*0.3} {my-4} Q {cx} {my+16} {cx+rx*0.3} {my-4}" stroke="{INK}" stroke-width="{sw}" fill="#7a1a1e" stroke-linecap="round"/>')
    # bochechas
    for side in (-1, 1):
        o.append(f'<ellipse cx="{cx+side*rx*0.6}" cy="{cy+r*0.34}" rx="{rx*0.14}" ry="{r*0.08}" fill="#ff6b5a" opacity="0.22"/>')
    return "".join(o)


def shadow(x, y, rx, op=0.28, ry=None):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry or rx*0.28}" fill="#2a1005" opacity="{op}"/>'


# --------------------------------------------------------------------------
# Cachorros (vira-latas e raças brasileiras)
# --------------------------------------------------------------------------

# pelagens: c = corpo, cd = orelhas e patas de trás, barriga, patas da frente,
# orelha (pe, caida, dobrada), manchas no corpo, mancha no rosto, máscara no focinho,
# listras (rajado), sobrancelhas, escala (porte)
PELAGENS = {
    "caramelo": {"c": "#d98b3a", "cd": "#a85f1f", "barriga": "#f6d29a", "orelha": "pe"},
    "malhado": {"c": "#2b2622", "cd": "#1a1614", "barriga": "#f4efe6", "orelha": "caida",
                "patas": "#f4efe6", "focinho": "#f4efe6", "faixa": "#f4efe6",
                "manchas": [(18, -48, 22, 16, "#f4efe6")]},
    "paulistinha": {"c": "#f4efe6", "cd": "#2b2622", "barriga": "#ffffff", "orelha": "dobrada", "escala": 0.86,
                    "cabeca": "#c9853f", "focinho": "#f4efe6",
                    "manchas": [(-26, -54, 26, 16, "#2b2622"), (16, -58, 16, 10, "#2b2622")]},
    "fila": {"c": "#c58a3e", "cd": "#8a5a26", "barriga": "#e7b878", "orelha": "caida", "escala": 1.18,
             "mascara": "#2b1a10"},
    "pretinho": {"c": "#36312d", "cd": "#221e1b", "barriga": "#5a524b", "orelha": "pe",
                 "sobrancelha": "#d08a3a", "focinho": "#4a423c"},
    "rajado": {"c": "#a8743a", "cd": "#6e4620", "barriga": "#f4efe6", "orelha": "dobrada", "escala": 1.05,
               "listras": "#4a2c14", "focinho": "#f4efe6"},
    "ovelheiro": {"c": "#b9b5af", "cd": "#2b2622", "barriga": "#f4efe6", "orelha": "dobrada",
                  "patas": "#f4efe6", "faixa": "#f4efe6",
                  "manchas": [(-30, -48, 18, 12, "#2b2622"), (6, -56, 14, 9, "#2b2622"), (30, -40, 10, 8, "#5d5a56")]},
}


def dog(x, y, s=1.0, flip=False, pelo="caramelo", passo=False):
    """Cachorro de lado. `pelo` é uma chave de PELAGENS (ou um dict igual)."""
    P = PELAGENS[pelo] if isinstance(pelo, str) else pelo
    f = -1 if flip else 1
    c, cd = P["c"], P["cd"]
    barriga = P.get("barriga", "#f6d29a")
    patas = P.get("patas", c)
    focinho = P.get("focinho", barriga)
    cabeca = P.get("cabeca", c)
    s = s * P.get("escala", 1.0)
    sw = 5 / P.get("escala", 1.0)
    pernas = [(-34, -6, cd), (24, 6, cd), (-22, 4, patas), (36, -4, patas)]
    if passo:
        pernas[0] = (-34, 8, cd)
    o = [f'<g transform="translate({x},{y}) scale({s*f},{s})">', shadow(0, 2, 60, 0.25)]
    o.append(f'<path d="M -46 -42 q -28 -18 -22 -44" stroke="{INK}" stroke-width="{12+2*sw}" fill="none" stroke-linecap="round"/>'
             f'<path d="M -46 -42 q -28 -18 -22 -44" stroke="{c}" stroke-width="12" fill="none" stroke-linecap="round"/>')
    for lx, dx, cc in pernas:
        o.append(f'<path d="M {lx} -28 L {lx+dx} 0" stroke="{INK}" stroke-width="{11+2*sw}" stroke-linecap="round"/>'
                 f'<path d="M {lx} -28 L {lx+dx} 0" stroke="{cc}" stroke-width="11" stroke-linecap="round"/>')
    cid = uid("dg")
    o.append(f'<clipPath id="{cid}"><ellipse cx="0" cy="-40" rx="52" ry="26"/></clipPath>')
    o.append(f'<ellipse cx="0" cy="-40" rx="52" ry="26" fill="{c}"/>')
    o.append(f'<g clip-path="url(#{cid})">')
    if P.get("listras"):
        for i in range(-5, 6):
            o.append(f'<path d="M {i*10} -70 q 6 16 -2 34" stroke="{P["listras"]}" stroke-width="4" fill="none" opacity="0.8"/>')
    for (mx, my, rx, ry, mc) in P.get("manchas", []):
        o.append(f'<ellipse cx="{mx}" cy="{my}" rx="{rx}" ry="{ry}" fill="{mc}"/>')
    o.append(f'<ellipse cx="4" cy="-22" rx="38" ry="12" fill="{barriga}"/>')
    o.append('</g>')
    o.append(f'<ellipse cx="0" cy="-40" rx="52" ry="26" fill="none" stroke="{INK}" stroke-width="{sw}"/>')
    # cabeça
    o.append('<g transform="translate(52,-66)">')
    orelha = P.get("orelha", "pe")

    def orelhas(fundo):
        if orelha == "pe":
            a = f'<path d="M -14 -16 L -26 -40 L -2 -26 Z" fill="{cd}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
            b = f'<path d="M 12 -14 L 30 -36 L 22 -8 Z" fill="{cd}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
        elif orelha == "caida":
            a = f'<path d="M -16 -16 Q -34 -14 -30 14 Q -18 20 -10 -6 Z" fill="{cd}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
            b = f'<path d="M 10 -18 Q 30 -16 26 8 Q 16 12 6 -6 Z" fill="{cd}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
        else:  # dobrada: sobe e tomba para a frente
            a = f'<path d="M -16 -16 L -20 -38 L 0 -30 L -4 -22 Z" fill="{cd}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
            b = f'<path d="M 10 -16 L 22 -34 L 32 -16 L 20 -14 Z" fill="{cd}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
        return a if fundo else b

    o.append(orelhas(True))
    hid = uid("dh")
    o.append(f'<clipPath id="{hid}"><ellipse cx="0" cy="0" rx="28" ry="24"/></clipPath>')
    o.append(f'<ellipse cx="0" cy="0" rx="28" ry="24" fill="{cabeca}"/>')
    if P.get("faixa"):
        o.append(f'<g clip-path="url(#{hid})"><path d="M 2 -30 Q 12 -6 10 24 L 26 24 Q 22 -4 10 -30 Z" fill="{P["faixa"]}"/></g>')
    if cabeca != c:
        o.append(f'<g clip-path="url(#{hid})"><ellipse cx="-14" cy="-18" rx="20" ry="12" fill="{c}"/></g>')
    o.append(f'<ellipse cx="0" cy="0" rx="28" ry="24" fill="none" stroke="{INK}" stroke-width="{sw}"/>')
    if orelha != "caida":
        o.append(orelhas(False))
    o.append(f'<ellipse cx="22" cy="10" rx="18" ry="12" fill="{focinho}" stroke="{INK}" stroke-width="{sw}"/>')
    if P.get("mascara"):
        o.append(f'<ellipse cx="24" cy="8" rx="16" ry="10" fill="{P["mascara"]}" opacity="0.85"/>')
    o.append(f'<ellipse cx="34" cy="4" rx="6" ry="5" fill="{INK}"/>')
    if P.get("sobrancelha"):
        o.append(f'<ellipse cx="8" cy="-12" rx="5" ry="3" fill="{P["sobrancelha"]}"/>')
    o.append(f'<circle cx="6" cy="-4" r="5" fill="{INK}"/><circle cx="4.5" cy="-5.5" r="1.6" fill="#fff"/>')
    o.append(f'<path d="M 22 20 q 6 14 14 2" fill="#e2566a" stroke="{INK}" stroke-width="3"/>')
    if orelha == "caida":
        o.append(orelhas(False))
    o.append('</g></g>')
    return "".join(o)


# --------------------------------------------------------------------------
# Kombi do olheiro
# --------------------------------------------------------------------------

def kombi(x, y, s=1.0, top="#f4efe2", bottom="#2aa198", sw=6, label="OLHEIRO", label_font="Luckiest Guy"):
    o = [f'<g transform="translate({x},{y}) scale({s})">', shadow(0, 4, 160, 0.3)]
    body = 'M -150 -20 L -150 -150 Q -150 -190 -110 -192 L 110 -192 Q 150 -190 156 -150 L 162 -60 Q 166 -20 140 -20 Z'
    bid = uid("k")
    o.append(f'<clipPath id="{bid}"><path d="{body}"/></clipPath>')
    o.append(f'<path d="{body}" fill="{top}"/>')
    o.append(f'<g clip-path="url(#{bid})"><rect x="-200" y="-112" width="400" height="120" fill="{bottom}"/>'
             f'<path d="M 120 -112 L 170 -112 L 170 -40 Z" fill="{bottom}"/>'
             f'<path d="M 40 -112 L 170 -112 L 170 -150 Q 120 -112 40 -112" fill="{bottom}"/>'
             f'<rect x="-200" y="-40" width="400" height="60" fill="#000" opacity="0.12"/></g>')
    o.append(f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
    # janelas
    for wx in (-128, -64, 0):
        o.append(f'<rect x="{wx}" y="-176" width="54" height="46" rx="10" fill="#8fd3ff" stroke="{INK}" stroke-width="{sw*0.8}"/>'
                 f'<path d="M {wx+10} -168 L {wx+22} -168 L {wx+8} -138" fill="#fff" opacity="0.5"/>')
    o.append(f'<path d="M 66 -176 L 120 -176 Q 140 -174 144 -150 L 146 -130 L 66 -130 Z" fill="#8fd3ff" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>')
    # porta aberta (bolas saindo)
    o.append(f'<rect x="-60" y="-108" width="58" height="84" rx="6" fill="#3b1d0e" stroke="{INK}" stroke-width="{sw*0.8}"/>')
    # rack com saco de bolas
    o.append(f'<rect x="-120" y="-206" width="200" height="12" rx="6" fill="#555" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    o.append(f'<path d="M -100 -206 Q -110 -270 -40 -272 Q 30 -270 30 -206 Z" fill="#2f7d32" stroke="{INK}" stroke-width="{sw*0.8}"/>')
    for (bx, by) in ((-78, -236), (-42, -246), (-8, -232), (-56, -214), (-22, -214)):
        o.append(ball(bx, by, 17, sw=3))
    o.append(f'<path d="M -100 -206 Q -110 -270 -40 -272 Q 30 -270 30 -206" fill="none" stroke="#1b4d1d" stroke-width="3" stroke-dasharray="8 6"/>')
    # letreiro
    o.append(text(72, -56, label, 30, label_font, "#fff", "middle", INK, 7))
    # farol e para-choque
    o.append(f'<circle cx="150" cy="-78" r="12" fill="#fff6b0" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    o.append(f'<rect x="-158" y="-34" width="328" height="16" rx="8" fill="#cfcfcf" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    for wx in (-96, 104):
        o.append(f'<circle cx="{wx}" cy="-18" r="30" fill="#222" stroke="{INK}" stroke-width="{sw}"/>'
                 f'<circle cx="{wx}" cy="-18" r="13" fill="#d8d8d8" stroke="{INK}" stroke-width="3"/>')
    o.append('</g>')
    return "".join(o)


# --------------------------------------------------------------------------
# Cenário da Várzea
# --------------------------------------------------------------------------

def varzea_defs():
    return (
        '<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="#3b2a6b"/><stop offset="0.35" stop-color="#c8507a"/>'
        '<stop offset="0.7" stop-color="#ff8a4c"/><stop offset="1" stop-color="#ffc56b"/></linearGradient>'
        '<radialGradient id="sun"><stop offset="0" stop-color="#fff4c4"/><stop offset="0.35" stop-color="#ffd36b"/>'
        '<stop offset="1" stop-color="#ff8a4c" stop-opacity="0"/></radialGradient>'
        '<linearGradient id="clay" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="#b9572a"/><stop offset="0.5" stop-color="#c8663a"/><stop offset="1" stop-color="#b65429"/></linearGradient>'
        '<filter id="claynoise" x="0" y="0" width="100%" height="100%">'
        '<feTurbulence type="fractalNoise" baseFrequency="0.012 0.03" numOctaves="3" seed="7" result="n"/>'
        '<feColorMatrix in="n" type="matrix" values="0 0 0 0 0.35  0 0 0 0 0.12  0 0 0 0 0.03  0 0 0 1.6 -0.55"/>'
        '</filter>'
        '<filter id="claygrain" x="0" y="0" width="100%" height="100%">'
        '<feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="1" seed="3" result="n"/>'
        '<feColorMatrix in="n" type="matrix" values="0 0 0 0 1  0 0 0 0 0.85  0 0 0 0 0.7  0 0 0 2 -1.2"/>'
        '</filter>'
        '<linearGradient id="vignette" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="#1a0800" stop-opacity="0.35"/><stop offset="0.2" stop-color="#1a0800" stop-opacity="0"/>'
        '<stop offset="0.8" stop-color="#1a0800" stop-opacity="0"/><stop offset="1" stop-color="#1a0800" stop-opacity="0.45"/></linearGradient>'
        '<radialGradient id="warm" cx="0.5" cy="0.15" r="0.9"><stop offset="0" stop-color="#ffb35c" stop-opacity="0.28"/>'
        '<stop offset="1" stop-color="#ffb35c" stop-opacity="0"/></radialGradient>'
    )


def house(x, y, w, h, col, sw=5, brick=False, tank=True, win=2, seed=0):
    o = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{col}" stroke="{INK}" stroke-width="{sw}"/>']
    if brick:
        for row in range(int(h // 16)):
            yy = y + 8 + row * 16
            off = 0 if row % 2 else 14
            for xx in range(int(x + off), int(x + w - 10), 28):
                o.append(f'<rect x="{xx+3}" y="{yy-5}" width="22" height="10" fill="{shade(col,0.82)}" opacity="0.6"/>')
    for i in range(win):
        wx = x + 16 + i * (w - 32) / max(1, win) + 4
        o.append(f'<rect x="{wx:.0f}" y="{y+18}" width="{(w-32)/max(1,win)-14:.0f}" height="34" fill="{"#ffd77a" if (i+seed)%3==0 else "#3a2140"}" stroke="{INK}" stroke-width="{sw*0.7}"/>')
    # laje
    o.append(f'<rect x="{x-6}" y="{y-8}" width="{w+12}" height="12" fill="#9a8f86" stroke="{INK}" stroke-width="{sw*0.8}"/>')
    if tank:
        tx = x + w * 0.65
        o.append(f'<path d="M {tx} {y-8} L {tx+4} {y-40} L {tx+44} {y-40} L {tx+48} {y-8} Z" fill="#2b7bd6" stroke="{INK}" stroke-width="{sw*0.8}" stroke-linejoin="round"/>'
                 f'<rect x="{tx-2}" y="{y-48}" width="52" height="10" rx="4" fill="#2b7bd6" stroke="{INK}" stroke-width="{sw*0.8}"/>')
    return "".join(o)


def varzea_scene(sw=6, field_top=560, field_bot=1700, style="soft", with_players=True, field=True, varal=True):
    """Fundo da várzea: céu, casas, muro, varal, campo de barro, trave, chinelos, poça."""
    o = []
    o.append(f'<rect width="{W}" height="{H}" fill="url(#sky)"/>')
    o.append(f'<circle cx="760" cy="430" r="260" fill="url(#sun)"/>')
    o.append(f'<circle cx="760" cy="430" r="70" fill="#fff1b8" opacity="0.95"/>')
    # morro distante
    o.append(f'<path d="M 0 360 Q 180 250 360 320 Q 520 230 700 300 Q 880 240 1080 310 L 1080 560 L 0 560 Z" fill="#7a3a5c" opacity="0.55"/>')
    # casas (silhueta distante)
    for i, (hx, hy, hw, hh) in enumerate([(-10, 330, 120, 140), (100, 300, 90, 170), (180, 340, 110, 130), (840, 320, 100, 150), (930, 290, 160, 180)]):
        o.append(f'<rect x="{hx}" y="{hy}" width="{hw}" height="{hh}" fill="#8e4766" opacity="0.8"/>')
        for k in range(2):
            o.append(f'<rect x="{hx+14+k*40}" y="{hy+20}" width="18" height="16" fill="#ffd77a" opacity="0.8"/>')
    # casas próximas
    o.append(house(-20, 380, 190, 150, "#e07a3c", sw, brick=True, seed=1))
    o.append(house(170, 410, 150, 120, "#5fb3a6", sw, tank=False, win=2, seed=2))
    o.append(house(800, 370, 170, 160, "#f2c14e", sw, seed=0))
    o.append(house(960, 400, 140, 130, "#c9562d", sw, brick=True, tank=False, win=1, seed=4))
    # fios de poste
    o.append(f'<path d="M 0 300 Q 300 360 540 310 Q 800 260 1080 330" stroke="{INK}" stroke-width="3" fill="none" opacity="0.7"/>')
    o.append(f'<path d="M 0 320 Q 320 390 560 330 Q 820 290 1080 350" stroke="{INK}" stroke-width="2.5" fill="none" opacity="0.6"/>')
    # pipa no céu
    o.append(f'<g transform="translate(330,190) rotate(12)"><path d="M 0 -34 L 26 0 L 0 40 L -26 0 Z" fill="#ffd23f" stroke="{INK}" stroke-width="4"/>'
             f'<path d="M 0 -34 L 0 40 M -26 0 L 26 0" stroke="{INK}" stroke-width="2.5"/>'
             f'<path d="M 0 40 q -14 30 6 54 q 18 24 -6 50" stroke="{INK}" stroke-width="2.5" fill="none"/>'
             f'<path d="M 0 -34 Q 120 80 220 170" stroke="{INK}" stroke-width="1.5" fill="none" opacity="0.5"/></g>')
    # muro pichado
    wy = field_top - 120
    o.append(f'<rect x="-10" y="{wy}" width="1100" height="130" fill="#d9c7a8" stroke="{INK}" stroke-width="{sw}"/>')
    o.append(f'<rect x="-10" y="{wy}" width="1100" height="16" fill="#bfa987" stroke="{INK}" stroke-width="{sw*0.6}"/>')
    # reboco caído (tijolo aparente)
    for (bx, by, bw_, bh) in ((700, wy + 30, 90, 46),):
        o.append(f'<path d="M {bx} {by} q 20 -10 50 -4 q 40 6 {bw_-50} 10 l -6 {bh} q -40 6 -90 -2 Z" fill="#c4622d" stroke="{INK}" stroke-width="3"/>')
        for r_ in range(3):
            o.append(f'<path d="M {bx+6} {by+12+r_*14} L {bx+bw_-14} {by+12+r_*14}" stroke="#8f3f18" stroke-width="2"/>')
    # propaganda antiga pintada no muro: desbotada só nas bordas, com o letreiro limpo e contornado
    o.append(f'<g transform="rotate(-1.5 200 {wy+70})">'
             f'<rect x="58" y="{wy+28}" width="290" height="88" fill="#efe4cc" opacity="0.9"/>'
             f'<rect x="66" y="{wy+36}" width="274" height="72" fill="none" stroke="#b3412b" stroke-width="3" opacity="0.8"/>'
             + text(203, wy + 80, "BAR DO NECO", 42, "Anton", "#b3412b", "middle", "#fff8ea", 5, ls=2)
             + text(203, wy + 103, "cerveja trincando · tira-gosto", 17, "Kalam", "#3f4f6e", "middle", weight=700)
             + '</g>')
    # tinta descascada só nos cantos da placa, longe das letras
    for (bx, by, rx_, ry_) in ((64, wy + 34, 14, 8), (342, wy + 110, 16, 7), (70, wy + 112, 10, 5)):
        o.append(f'<ellipse cx="{bx}" cy="{by}" rx="{rx_}" ry="{ry_}" fill="#d9c7a8" opacity="0.9"/>')
    o.append(f'<path d="M 120 {wy+116} l 0 14 M 260 {wy+116} l 0 10" stroke="#b3412b" stroke-width="3" opacity="0.4"/>')
    # pichações de spray
    o.append(f'<g opacity="0.55">'
             + text(560, wy + 82, "10", 46, "Permanent Marker", "#d94a7a", "middle", extra='transform="rotate(6 560 %d)"' % (wy + 70))
             + f'<path d="M 620 {wy+100} q 30 -40 60 0 q 30 40 60 0" stroke="#5fae3c" stroke-width="6" fill="none" stroke-linecap="round"/>'
             + '</g>')
    # Resenha FC: spray forte, amarelo vivo com contorno escuro, para ler de longe
    o.append(text(915, wy + 92, "Resenha FC", 42, "Permanent Marker", "#ffc21a", "middle", INK, 6,
                  extra='transform="rotate(-3 915 %d)"' % (wy + 80)))
    o.append(f'<path d="M 858 {wy+100} l 0 16 M 950 {wy+98} l 0 12" stroke="#ffc21a" stroke-width="4" stroke-linecap="round"/>')
    # varal entre as casas, no vão entre a placa da Várzea e a tábua de coletes
    vx0, vx1, vy = 384, 626, wy - 118
    if varal:
        o.append(f'<path d="M {vx0} {vy} Q {(vx0+vx1)/2} {vy+40} {vx1} {vy}" stroke="{INK}" stroke-width="3" fill="none"/>')
    for i, (cx_, cc) in enumerate(((430, "#ffd23f"), (490, "#1f6b3a"), (550, "#ff3d7f"), (594, "#ffffff"))):
        t = (cx_ - vx0) / (vx1 - vx0)
        yy = vy + 40 * 2 * t * (1 - t) * 1.0
        sc = 0.8 if cc != "#ffffff" else 0.6
        if not varal:
            continue
        o.append(f'<g transform="translate({cx_},{yy:.0f}) rotate({(-1)**i*4}) scale({sc})"><path d="M -26 0 L 26 0 L 34 14 L 22 20 L 22 58 L -22 58 L -22 20 L -34 14 Z" fill="{cc}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
                 f'<rect x="-4" y="-6" width="8" height="10" fill="#c99a5b" stroke="{INK}" stroke-width="2"/></g>')
    for px in (vx0, vx1):
        o.append(f'<rect x="{px-5}" y="{vy-14}" width="10" height="{wy-vy+18}" fill="#7a4a24" stroke="{INK}" stroke-width="3"/>')

    if not field:
        return "".join(o)
    # campo de barro
    ft, fb = field_top, field_bot
    field = f'M -40 {ft} L 1120 {ft} L 1120 {fb} L -40 {fb} Z'
    o.append(f'<path d="{field}" fill="url(#clay)"/>')
    o.append(f'<rect x="0" y="{ft}" width="{W}" height="{fb-ft}" filter="url(#claynoise)" opacity="0.9"/>')
    o.append(f'<rect x="0" y="{ft}" width="{W}" height="{fb-ft}" filter="url(#claygrain)" opacity="0.35"/>')
    # manchas mais claras (terra batida)
    for (cx_, cy_, rx_, ry_) in ((540, ft + 520, 260, 120), (200, ft + 800, 150, 60), (880, ft + 300, 140, 60)):
        o.append(f'<ellipse cx="{cx_}" cy="{cy_}" rx="{rx_}" ry="{ry_}" fill="#e09a5f" opacity="0.28"/>')
    # linhas de cal apagadas
    lc = "#fff3dc"
    o.append(f'<path d="M 30 {ft+60} L 1050 {ft+60}" stroke="{lc}" stroke-width="8" opacity="0.55" stroke-dasharray="120 18 60 30 200 12"/>')
    o.append(f'<ellipse cx="540" cy="{ft+560}" rx="190" ry="88" stroke="{lc}" stroke-width="8" fill="none" opacity="0.45" stroke-dasharray="90 14 140 26 60 18"/>')
    o.append(f'<path d="M 0 {ft+560} L 1080 {ft+560}" stroke="{lc}" stroke-width="8" opacity="0.4" stroke-dasharray="160 30 90 20"/>')
    o.append(f'<path d="M 300 {ft+60} L 320 {ft+230} L 760 {ft+230} L 780 {ft+60}" stroke="{lc}" stroke-width="8" opacity="0.45" fill="none" stroke-dasharray="100 14 70 22"/>')
    # trave de madeira torta (fundo)
    gx, gy = 540, ft + 70
    o.append(f'<path d="M {gx-170} {gy-10} L {gx-150} {gy-150} L {gx+40} {gy-140} L {gx+168} {gy-160} L {gx+160} {gy-6}" fill="none" stroke="{INK}" stroke-width="22" stroke-linejoin="round" stroke-linecap="round"/>')
    o.append(f'<path d="M {gx-170} {gy-10} L {gx-150} {gy-150} L {gx+40} {gy-140} L {gx+168} {gy-160} L {gx+160} {gy-6}" fill="none" stroke="#c99a5b" stroke-width="12" stroke-linejoin="round" stroke-linecap="round"/>')
    o.append(f'<path d="M {gx-150} {gy-150} L {gx+168} {gy-160}" stroke="#8a5a2b" stroke-width="3" stroke-dasharray="10 14" opacity="0.6"/>')
    # rede rasgada
    for i in range(1, 9):
        xx = gx - 150 + i * 36
        o.append(f'<path d="M {xx} {gy-148+i*-1} L {xx+8} {gy-30}" stroke="#ffffff" stroke-width="2.5" opacity="{0.55 if i not in (5,6) else 0.15}"/>')
    for j in range(1, 5):
        o.append(f'<path d="M {gx-148} {gy-150+j*26} L {gx+164} {gy-160+j*28}" stroke="#ffffff" stroke-width="2.5" opacity="0.5"/>')
    # chinelos marcando o gol de baixo
    for (cx_, rr) in ((360, -20), (720, 25)):
        o.append(chinelo(cx_, fb - 80, rr))
    # poça
    o.append(f'<ellipse cx="860" cy="{ft+930}" rx="120" ry="36" fill="#6b4a3a" opacity="0.45"/>')
    o.append(f'<ellipse cx="856" cy="{ft+926}" rx="104" ry="28" fill="#8fb6c8"/>')
    o.append(f'<path d="M 790 {ft+920} q 40 -10 80 -2" stroke="#fff" stroke-width="5" opacity="0.7" fill="none" stroke-linecap="round"/>')
    o.append(f'<ellipse cx="900" cy="{ft+934}" rx="30" ry="6" fill="#ffc56b" opacity="0.6"/>')
    # tufos de mato
    for (tx, ty) in ((40, ft + 20), (1030, ft + 120), (20, ft + 640), (1050, ft + 760), (90, fb - 40), (980, fb - 30), (500, ft + 900)):
        o.append(tuft(tx, ty))
    # pedrinhas
    for (sx_, sy_) in ((150, ft + 380), (930, ft + 520), (620, ft + 720), (300, ft + 980)):
        o.append(f'<ellipse cx="{sx_}" cy="{sy_}" rx="9" ry="6" fill="#8d7765" stroke="{INK}" stroke-width="2.5"/>')
    return "".join(o)


def chinelo(x, y, rot):
    return (f'<g transform="translate({x},{y}) rotate({rot})">'
            f'<ellipse cx="0" cy="4" rx="22" ry="46" fill="#2a1005" opacity="0.25"/>'
            f'<path d="M 0 -44 C 26 -44 24 -6 18 10 C 14 30 20 44 0 46 C -20 44 -14 30 -18 10 C -24 -6 -26 -44 0 -44 Z" fill="#ffd23f" stroke="{INK}" stroke-width="5"/>'
            f'<path d="M 0 -26 L -16 6 M 0 -26 L 16 6" stroke="#1d7f3a" stroke-width="7" stroke-linecap="round"/>'
            f'<circle cx="0" cy="-26" r="4" fill="#1d7f3a"/></g>'
            f'<g transform="translate({x+34},{y+16}) rotate({rot+30})">'
            f'<path d="M 0 -44 C 26 -44 24 -6 18 10 C 14 30 20 44 0 46 C -20 44 -14 30 -18 10 C -24 -6 -26 -44 0 -44 Z" fill="#ffd23f" stroke="{INK}" stroke-width="5"/>'
            f'<path d="M 0 -26 L -16 6 M 0 -26 L 16 6" stroke="#1d7f3a" stroke-width="7" stroke-linecap="round"/></g>')


def tuft(x, y):
    return (f'<g transform="translate({x},{y})">'
            f'<path d="M -22 0 Q -20 -30 -10 -34 Q -8 -14 0 -40 Q 6 -16 12 -30 Q 18 -12 24 0 Z" fill="#6aa83a" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
            f'<path d="M -6 -6 L -4 -22 M 8 -6 L 10 -20" stroke="#4a7d22" stroke-width="3"/></g>')


def floater(x, y, s, size=48, fill="#ffe14d", font="Luckiest Guy", rot=-6):
    return (f'<g transform="rotate({rot} {x} {y})">' + text(x, y, s, size, font, fill, "middle", INK, size * 0.18) + '</g>')


def merge_ring(x, y, r, col="#ffe14d"):
    return (f'<ellipse cx="{x}" cy="{y}" rx="{r*1.25}" ry="{r*0.42}" fill="{col}" opacity="0.25"/>'
            f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{r*0.34}" fill="none" stroke="{col}" stroke-width="8"/>'
            f'<ellipse cx="{x}" cy="{y}" rx="{r*1.25}" ry="{r*0.42}" fill="none" stroke="{col}" stroke-width="4" stroke-dasharray="18 12" opacity="0.8"/>')


def field_cast(sw=6, items=None):
    """Elenco espalhado no campo, usado nas 3 direções (mesma cena de jogo)."""
    o = []
    items = items or [
        ("fred", 250, 930, 0.92, "celebrate", False),
        ("obina", 840, 860, 0.86, "ears", True),
        ("walter", 770, 1240, 0.88, "stand", True),
        ("leo", 330, 1300, 0.9, "stand", False),       # alvo do merge
        ("deyverson", 600, 1060, 0.86, "run", False),
        ("cassio", 540, 760, 0.8, "gk", False),
        ("felipe", 620, 1440, 0.92, "flex", True),
        ("diego", 940, 1050, 0.88, "stand", True),
        ("leo", 140, 1520, 0.88, "juggle", False),
    ]
    for key, x, y, s, pose, fl in sorted(items, key=lambda t: t[2]):
        o.append(shadow(x, y + 2, 54 * s, 0.32))
        if key == "leo" and x == 330:
            o.append(merge_ring(x, y, 92))
        o.append(player(key, x, y, s, pose, fl, sw=sw, look=(1 if not fl else -1) * 0.5))
        if pose == "juggle":
            o.append(ball(x + 34 * s, y - 120 * s, 20, 4))
    return "".join(o)


def dragged_leo(x, y, sw=6):
    """Léo Pelé levantado pelo dedo, com sombra grande lá embaixo."""
    o = [shadow(x - 10, y + 150, 70, 0.22, 20)]
    o.append(player("leo", x, y, 0.98, "lifted", False, sw=sw, rot=-8, squash=(0.94, 1.08), look=-0.6))
    # dedo
    o.append(f'<g transform="translate({x+6},{y-112})">'
             f'<circle r="40" fill="#ffffff" opacity="0.22"/><circle r="40" fill="none" stroke="#ffffff" stroke-width="5" opacity="0.85"/>'
             f'<circle r="12" fill="#ffffff" opacity="0.9"/></g>')
    # linhas de movimento
    for i in range(3):
        o.append(f'<path d="M {x+70} {y-120+i*30} q 30 6 60 0" stroke="#fff" stroke-width="6" stroke-linecap="round" fill="none" opacity="0.7"/>')
    return "".join(o)


# --------------------------------------------------------------------------
# Peças compartilhadas de UI: LED de placar e giz
# --------------------------------------------------------------------------

def led_defs():
    return ('<pattern id="leddots" x="0" y="0" width="7" height="7" patternUnits="userSpaceOnUse">'
            '<circle cx="3.5" cy="3.5" r="2.7" fill="#fff"/></pattern>'
            '<mask id="ledmask" maskUnits="userSpaceOnUse" x="0" y="0" width="1080" height="1920">'
            '<rect width="1080" height="1920" fill="url(#leddots)"/></mask>'
            '<filter id="ledglow" x="-20%" y="-50%" width="140%" height="200%"><feGaussianBlur stdDeviation="7"/></filter>'
            '<pattern id="ledoff" x="0" y="0" width="7" height="7" patternUnits="userSpaceOnUse">'
            '<circle cx="3.5" cy="3.5" r="2.5" fill="#2a1a12"/></pattern>')


def led_text(x, y, s, size, color="#ffb020", font="Chakra Petch", anchor="middle", ls=2):
    t = text(x, y, s, size, font, color, anchor, weight=700, ls=ls)
    return (f'<g filter="url(#ledglow)" opacity="0.75">{t}</g>'
            f'<g mask="url(#ledmask)">{t}</g>')


def chalk_defs():
    return ('<filter id="chalk" x="-5%" y="-5%" width="110%" height="110%">'
            '<feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="5" result="t"/>'
            '<feColorMatrix in="t" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 -2.4 1.75" result="m"/>'
            '<feComposite in="SourceGraphic" in2="m" operator="in"/></filter>'
            '<filter id="boardnoise" x="0" y="0" width="100%" height="100%">'
            '<feTurbulence type="fractalNoise" baseFrequency="0.02 0.05" numOctaves="3" seed="11" result="n"/>'
            '<feColorMatrix in="n" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 0.35 -0.08"/></filter>'
            '<filter id="woodgrain" x="0" y="0" width="100%" height="100%">'
            '<feTurbulence type="fractalNoise" baseFrequency="0.004 0.12" numOctaves="3" seed="2" result="n"/>'
            '<feColorMatrix in="n" type="matrix" values="0 0 0 0 0.25  0 0 0 0 0.12  0 0 0 0 0.04  0 0 0 1.4 -0.45"/></filter>')


def chalk(content):
    return f'<g filter="url(#chalk)">{content}</g>'
