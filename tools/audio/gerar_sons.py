#!/usr/bin/env python3
"""Gera os efeitos sonoros do jogo por síntese (sem gravação, sem banco de sons de terceiros).

Uso: python3 tools/audio/gerar_sons.py [pasta_saida]   (padrão: audio/sfx)
Cada som sai em WAV mono 16 bits, 32 kHz. O sorteio é fixo, então rodar de novo dá os mesmos arquivos.
"""
import math
import sys
import wave
from pathlib import Path

import numpy as np

SR = 32000
rng = np.random.default_rng(2026)


# ------------------------------------------------------------------ peças

def t_de(dur):
    return np.arange(int(dur * SR)) / SR


def silencio(dur):
    return np.zeros(int(dur * SR))


def ruido(dur):
    return rng.uniform(-1, 1, int(dur * SR))


def env_exp(dur, decai, ataque=0.003):
    t = t_de(dur)
    e = np.exp(-t / max(1e-4, decai))
    if ataque > 0:
        e *= np.clip(t / ataque, 0, 1)
    return e


def env_ar(dur, ataque, solta):
    t = t_de(dur)
    e = np.ones_like(t)
    e *= np.clip(t / max(1e-4, ataque), 0, 1)
    fim = dur - solta
    e *= np.clip((dur - t) / max(1e-4, solta), 0, 1)
    return e


def seno_var(freq, dur):
    """Seno com frequência que pode variar (array ou número)."""
    n = int(dur * SR)
    f = np.full(n, float(freq)) if np.isscalar(freq) else np.asarray(freq)[:n]
    fase = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(fase)


def varredura(f0, f1, dur, curva="exp"):
    t = t_de(dur) / dur
    if curva == "exp":
        return f0 * (f1 / f0) ** t
    return f0 + (f1 - f0) * t


def serra(freq, dur, ate=5000.0):
    """Dente de serra limitada em banda (soma de harmônicos até `ate` Hz)."""
    n = int(dur * SR)
    f = np.full(n, float(freq)) if np.isscalar(freq) else np.asarray(freq)[:n]
    fase = 2 * np.pi * np.cumsum(f) / SR
    out = np.zeros(n)
    fmax = float(np.max(f))
    k = 1
    while k * fmax < ate and k < 60:
        out += np.sin(k * fase) / k
        k += 1
    return out * 0.6


def quadrada(freq, dur, ate=5000.0):
    n = int(dur * SR)
    f = np.full(n, float(freq)) if np.isscalar(freq) else np.asarray(freq)[:n]
    fase = 2 * np.pi * np.cumsum(f) / SR
    out = np.zeros(n)
    fmax = float(np.max(f))
    k = 1
    while k * fmax < ate and k < 60:
        out += np.sin(k * fase) / k
        k += 2
    return out * 0.8


def biquad(x, tipo, f, q=0.707):
    """Filtro biquad (RBJ). f pode ser número ou array (varre o filtro)."""
    n = len(x)
    fs = np.full(n, float(f)) if np.isscalar(f) else np.asarray(f, dtype=float)[:n]
    y = np.zeros(n)
    x1 = x2 = y1 = y2 = 0.0
    passo = 32  # recalcula os coeficientes a cada 32 amostras
    for i0 in range(0, n, passo):
        fc = min(max(fs[i0], 20.0), SR * 0.45)
        w = 2 * math.pi * fc / SR
        cw, sw = math.cos(w), math.sin(w)
        a = sw / (2 * q)
        if tipo == "lp":
            b0, b1, b2 = (1 - cw) / 2, 1 - cw, (1 - cw) / 2
        elif tipo == "hp":
            b0, b1, b2 = (1 + cw) / 2, -(1 + cw), (1 + cw) / 2
        else:  # bp (ganho de pico 1)
            b0, b1, b2 = a, 0.0, -a
        a0, a1, a2 = 1 + a, -2 * cw, 1 - a
        b0, b1, b2, a1, a2 = b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0
        for i in range(i0, min(n, i0 + passo)):
            xi = x[i]
            yi = b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            x2, x1, y2, y1 = x1, xi, y1, yi
            y[i] = yi
    return y


def sino(freq, dur, decai, parciais=((1, 1.0), (2.76, 0.4), (5.4, 0.2), (8.93, 0.1))):
    t = t_de(dur)
    out = np.zeros_like(t)
    for r, g in parciais:
        if freq * r > SR * 0.45:
            continue
        out += g * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * r / max(1e-4, decai) * 0.8)
    return cauda(out * np.clip(t / 0.002, 0, 1), 20)


def cauda(s, ms=6.0):
    """Esvazia o fim do sinal para não estalar quando ele é cortado."""
    s = np.array(s, dtype=float)
    n = min(len(s) // 3, int(ms * SR / 1000))
    if n > 0:
        s[-n:] *= np.linspace(1, 0, n)
    return s


def misturar(*partes):
    """partes: (inicio_s, sinal, ganho)."""
    fim = max(int(i * SR) + len(s) for i, s, _ in partes)
    out = np.zeros(fim)
    for i, s, g in partes:
        a = int(i * SR)
        out[a:a + len(s)] += cauda(s) * g
    return out


def nota(n):
    """Nome tipo 'C5' para frequência."""
    nomes = {"C": -9, "C#": -8, "D": -7, "D#": -6, "E": -5, "F": -4, "F#": -3, "G": -2, "G#": -1, "A": 0, "A#": 1, "B": 2}
    letra, oit = n[:-1], int(n[-1])
    return 440.0 * 2 ** ((nomes[letra] + (oit - 4) * 12) / 12)


def metal(freq, dur, decai):
    return sino(freq, dur, decai, ((1, 1.0), (2.32, 0.6), (4.25, 0.45), (6.63, 0.3), (9.38, 0.15)))


def vozes(n_vozes, f_lo, f_hi, dur, deslize=0.0, formantes=((700, 4), (1150, 5)), seed=1):
    """Muitas 'vozes' (serras com vibrato) passadas por formantes de vogal: dá torcida."""
    r = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    soma = np.zeros(n)
    for _ in range(n_vozes):
        f0 = r.uniform(f_lo, f_hi)
        vib = 1 + 0.012 * np.sin(2 * np.pi * r.uniform(4, 7) * t + r.uniform(0, 6))
        f = f0 * vib * (1 + deslize * t / dur)
        inicio = r.uniform(0, 0.12)
        e = np.clip((t - inicio) / 0.08, 0, 1)
        soma += serra(f, dur, ate=2600) * e * r.uniform(0.5, 1.0)
    out = np.zeros(n)
    for fc, q in formantes:
        out += biquad(soma, "bp", fc, q)
    return out / max(1, n_vozes ** 0.5)


# ------------------------------------------------------------------ sons

def s_toque():
    clique = biquad(ruido(0.02), "bp", 2400, 2.0) * env_exp(0.02, 0.004, 0.0005)
    corpo = seno_var(varredura(900, 700, 0.06), 0.06) * env_exp(0.06, 0.018)
    return misturar((0, clique, 0.7), (0, corpo, 0.5))


def s_abrir():
    d = 0.26
    return biquad(ruido(d), "bp", varredura(450, 2200, d), 1.4) * env_ar(d, 0.09, 0.15) * 1.6


def s_fechar():
    d = 0.2
    return biquad(ruido(d), "bp", varredura(2000, 450, d), 1.4) * env_ar(d, 0.04, 0.14) * 1.6


def s_pegar():
    d = 0.11
    tom = seno_var(varredura(320, 760, d), d) * env_ar(d, 0.008, 0.07)
    return tom + 0.25 * seno_var(varredura(640, 1520, d), d) * env_ar(d, 0.008, 0.06)


def s_soltar():
    d = 0.18
    baque = seno_var(varredura(130, 55, d), d) * env_exp(d, 0.06)
    terra = biquad(ruido(d), "lp", 500, 0.8) * env_exp(d, 0.04, 0.001)
    return misturar((0, baque, 0.9), (0, terra, 1.4))


def s_encaixe():
    d = 0.07
    return (seno_var(1320, d) + 0.3 * seno_var(2640, d)) * env_exp(d, 0.02, 0.002)


def s_fusao():
    sopro_d = 0.2
    sopro = biquad(ruido(sopro_d), "bp", varredura(300, 3200, sopro_d), 1.8) * env_ar(sopro_d, 0.15, 0.05) * 1.5
    pop_d = 0.12
    pop = seno_var(varredura(180, 880, pop_d), pop_d) * env_exp(pop_d, 0.05, 0.002)
    brilho = sino(nota("E6"), 0.8, 0.35) + 0.6 * sino(nota("B6"), 0.8, 0.3)
    baixo = seno_var(varredura(110, 70, 0.3), 0.3) * env_exp(0.3, 0.1)
    return misturar((0, sopro, 0.55), (0.17, pop, 0.8), (0.17, baixo, 0.7), (0.19, brilho, 0.33))


def s_moeda():
    a = quadrada(nota("B5"), 0.07, 7000) * env_ar(0.07, 0.002, 0.01)
    b = quadrada(nota("E6"), 0.32, 7000) * env_exp(0.32, 0.11, 0.002)
    brilho = sino(nota("E7"), 0.3, 0.12, ((1, 1.0), (2.76, 0.3)))
    return misturar((0, a, 0.32), (0.065, b, 0.32), (0.065, brilho, 0.12))


def s_moeda_cai():
    return sino(nota("C7"), 0.22, 0.08, ((1, 1.0), (2.76, 0.5), (5.4, 0.25))) * 0.7


def s_moeda_chega():
    return sino(nota("G6"), 0.12, 0.05, ((1, 1.0), (2.76, 0.3))) * 0.6


def s_compra():
    clique = biquad(ruido(0.035), "bp", 3000, 1.5) * env_exp(0.035, 0.008, 0.0005)
    gaveta = biquad(ruido(0.09), "lp", 900, 0.9) * env_ar(0.09, 0.01, 0.06)
    sino1 = metal(1760, 0.9, 0.45)
    sino2 = metal(2349, 0.8, 0.4)
    return misturar((0, clique, 0.9), (0.03, gaveta, 0.8), (0.07, sino1, 0.35), (0.13, sino2, 0.3))


def s_sem_grana():
    a = biquad(quadrada(210, 0.12, 3000), "lp", 1400) * env_ar(0.12, 0.005, 0.03)
    b = biquad(quadrada(160, 0.2, 3000), "lp", 1200) * env_ar(0.2, 0.005, 0.08)
    return misturar((0, a, 0.45), (0.14, b, 0.45))


def s_buzina():
    def fon(d):
        t = t_de(d)
        wob = 1 + 0.008 * np.sin(2 * np.pi * 9 * t)
        s = serra(392 * wob, d, 4200) + 0.8 * serra(494 * wob, d, 4200)
        s = biquad(s, "lp", 2200, 1.2) + 0.5 * biquad(s, "bp", 1100, 3)
        return biquad(np.tanh(s * 1.6), "lp", 3200, 0.8) * env_ar(d, 0.012, 0.03)
    return misturar((0, fon(0.13), 0.5), (0.2, fon(0.2), 0.5))


def s_caixote_cai():
    d = 0.22
    n = ruido(d)
    madeira = biquad(n, "bp", 190, 6) * 3 + biquad(n, "bp", 430, 7) * 2
    madeira *= env_exp(d, 0.05, 0.001)
    baixo = seno_var(varredura(95, 60, d), d) * env_exp(d, 0.07)
    return misturar((0, madeira, 0.8), (0, baixo, 0.6))


def s_caixote_abre():
    estalo = biquad(ruido(0.05), "bp", 1600, 1.2) * env_exp(0.05, 0.01, 0.0005)
    estalo2 = biquad(ruido(0.04), "bp", 2400, 1.5) * env_exp(0.04, 0.008, 0.0005)
    madeira = biquad(ruido(0.15), "bp", 320, 5) * env_exp(0.15, 0.04) * 2.5
    pop = seno_var(varredura(240, 900, 0.1), 0.1) * env_exp(0.1, 0.04, 0.002)
    arp = [sino(nota(n), 0.35, 0.15) for n in ("C6", "E6", "G6")]
    return misturar((0, estalo, 1.0), (0.025, estalo2, 0.7), (0, madeira, 0.8), (0.07, pop, 0.6),
                    (0.1, arp[0], 0.22), (0.16, arp[1], 0.22), (0.22, arp[2], 0.26))


def s_chute():
    d = 0.16
    baque = seno_var(varredura(160, 55, d), d) * env_exp(d, 0.045, 0.001)
    couro = biquad(ruido(0.06), "bp", 320, 2.5) * env_exp(0.06, 0.015, 0.0005) * 2
    estalo = biquad(ruido(0.012), "hp", 2500) * env_exp(0.012, 0.003, 0.0002)
    return misturar((0, baque, 1.0), (0, couro, 0.7), (0, estalo, 0.5))


def s_passe():
    d = 0.1
    baque = seno_var(varredura(230, 110, d), d) * env_exp(d, 0.03, 0.001)
    couro = biquad(ruido(0.04), "bp", 450, 2.5) * env_exp(0.04, 0.01, 0.0005) * 2
    return misturar((0, baque, 0.7), (0, couro, 0.5))


def s_toque_bola():
    d = 0.06
    return (seno_var(varredura(520, 380, d), d) * env_exp(d, 0.018, 0.001)
            + 0.4 * biquad(ruido(d), "bp", 1800, 2) * env_exp(d, 0.006, 0.0003))


def s_rede():
    d = 0.45
    n = ruido(d)
    s = biquad(n, "bp", 3800, 1.2) + 0.6 * biquad(n, "bp", 1900, 1.5)
    t = t_de(d)
    farfalha = 0.65 + 0.35 * np.sin(2 * np.pi * 23 * t) * np.sin(2 * np.pi * 7 * t)
    return s * farfalha * env_ar(d, 0.01, 0.3) * 1.1


def s_torcida():
    d = 2.4
    voz = vozes(36, 190, 420, d, deslize=0.08, formantes=((760, 3.5), (1200, 4), (2500, 6)), seed=7)
    chiado = biquad(biquad(ruido(d), "lp", 2200, 0.7), "hp", 250, 0.7) * 0.25
    t = t_de(d)
    onda = 1 + 0.12 * np.sin(2 * np.pi * 1.7 * t)
    return biquad((voz * 3.0 + chiado) * onda, "lp", 3500, 0.7) * env_ar(d, 0.22, 1.3)


def s_uuh():
    d = 1.1
    voz = vozes(28, 150, 300, d, deslize=-0.18, formantes=((380, 4), (800, 5)), seed=11)
    return voz * 2.6 * env_ar(d, 0.12, 0.6)


def s_defesa():
    tapa = biquad(ruido(0.06), "bp", 1300, 1.0) * env_exp(0.06, 0.012, 0.0005)
    baque = seno_var(varredura(140, 70, 0.14), 0.14) * env_exp(0.14, 0.04, 0.001)
    return misturar((0, tapa, 1.0), (0, baque, 0.8))


def s_trave():
    estalo = biquad(ruido(0.02), "hp", 2000) * env_exp(0.02, 0.004, 0.0002)
    return misturar((0, estalo, 0.6), (0, metal(520, 1.0, 0.5), 0.5))


def _apito(d):
    t = t_de(d)
    trinado = 0.78 + 0.22 * np.sin(2 * np.pi * 26 * t)
    f = 2900 * (1 + 0.012 * np.sin(2 * np.pi * 26 * t))
    tom = seno_var(f, d) + 0.12 * seno_var(f * 2, d)
    sopro = biquad(ruido(d), "bp", 2900, 6) * 0.5
    return (tom * trinado + sopro) * env_ar(d, 0.015, 0.05)


def s_apito():
    return _apito(0.32) * 0.45


def s_apito_fim():
    return misturar((0, _apito(0.16), 0.45), (0.24, _apito(0.16), 0.45), (0.48, _apito(0.65), 0.45))


def s_tique():
    d = 0.04
    return biquad(ruido(d), "bp", 1900, 8) * env_exp(d, 0.008, 0.0005) * 4


def s_acerto():
    d = 0.5
    return (sino(nota("G6"), d, 0.25, ((1, 1.0), (2.0, 0.35), (3.0, 0.12)))
            + 0.5 * sino(nota("D7"), d, 0.2, ((1, 1.0), (2.0, 0.2)))) * 0.6


def s_erro():
    d = 0.32
    t = t_de(d)
    trem = 0.75 + 0.25 * np.sin(2 * np.pi * 18 * t)
    s = biquad(quadrada(138, d, 2500) + quadrada(146, d, 2500), "lp", 1100)
    return s * trem * env_ar(d, 0.005, 0.08) * 0.4


def _metais(freq, d, brilho=1.0):
    t = t_de(d)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - 0.12) / 0.2, 0, 1)
    s = serra(freq * vib, d, 6000) + 0.5 * serra(freq * 1.003 * vib, d, 6000)
    abre = 600 + 2600 * brilho * np.clip(t / 0.05, 0, 1) * np.exp(-t * 1.2)
    return biquad(s, "lp", abre, 1.1) * env_ar(d, 0.015, min(0.12, d * 0.4))


def _prato(d):
    return biquad(ruido(d), "hp", 5000, 0.7) * env_exp(d, d * 0.35, 0.001)


def s_subida():
    notas = [("C5", 0.0, 0.12), ("E5", 0.12, 0.12), ("G5", 0.24, 0.12), ("C6", 0.36, 0.75)]
    partes = [(ini, _metais(nota(n), d), 0.32) for n, ini, d in notas]
    partes += [(ini, _metais(nota(n) / 2, d, 0.6), 0.18) for n, ini, d in notas]
    partes.append((0.36, _prato(1.3), 0.25))
    return misturar(*partes)


def s_vitoria():
    notas = [("G4", 0.0, 0.11), ("G4", 0.13, 0.11), ("G4", 0.26, 0.11), ("C5", 0.39, 0.7)]
    partes = [(ini, _metais(nota(n), d), 0.34) for n, ini, d in notas]
    partes += [(ini, _metais(nota(n) * 1.26, d, 0.7), 0.2) for n, ini, d in notas]
    partes.append((0.39, _prato(1.2), 0.22))
    return misturar(*partes)


def s_derrota():
    notas = [(nota("G3") * 2 ** (1 / 12), 0.0, 0.3), (nota("G3"), 0.32, 0.3), (nota("F#3"), 0.64, 0.3)]
    partes = []
    for f, ini, d in notas:
        partes.append((ini, _metais(f, d, 0.5), 0.36))
    d = 0.9
    t = t_de(d)
    f = nota("F3") * (1 + 0.02 * np.sin(2 * np.pi * 6 * t) * np.clip(t / 0.2, 0, 1))
    s = serra(f, d, 4000)
    wah = 500 + 700 * (0.5 + 0.5 * np.sin(2 * np.pi * 3 * t))
    partes.append((0.96, biquad(s, "lp", wah, 2.0) * env_ar(d, 0.02, 0.35), 0.4))
    return misturar(*partes)


def s_descoberta():
    arp = ["C6", "E6", "G6", "C7"]
    partes = [(i * 0.07, sino(nota(n), 0.6, 0.25), 0.25) for i, n in enumerate(arp)]
    d = 0.8
    brilho = biquad(ruido(d), "hp", 6000, 0.7) * env_ar(d, 0.2, 0.5) * 0.15
    partes.append((0.05, brilho, 1.0))
    return misturar(*partes)


def s_bolha():
    d = 0.12
    return seno_var(varredura(380, 1400, d), d) * env_ar(d, 0.004, 0.08) * 0.6


def s_estouro():
    estalo = biquad(ruido(0.05), "bp", 1200, 0.9) * env_exp(0.05, 0.012, 0.0005)
    baixo = seno_var(varredura(120, 60, 0.15), 0.15) * env_exp(0.15, 0.04)
    papel = biquad(ruido(0.6), "hp", 3500) * env_exp(0.6, 0.15, 0.01) * 0.25
    return misturar((0, estalo, 1.0), (0, baixo, 0.7), (0.03, papel, 0.8))


def s_carimbo():
    baque = seno_var(varredura(110, 50, 0.22), 0.22) * env_exp(0.22, 0.07, 0.001)
    papel = biquad(ruido(0.12), "bp", 900, 0.9) * env_exp(0.12, 0.03, 0.0005)
    return misturar((0, baque, 1.0), (0, papel, 0.9))


def s_trofeu():
    return misturar((0, metal(nota("E6"), 0.7, 0.35), 0.3), (0.09, metal(nota("B6"), 0.8, 0.4), 0.3))


SONS = {
    "toque": s_toque, "abrir": s_abrir, "fechar": s_fechar,
    "pegar": s_pegar, "soltar": s_soltar, "encaixe": s_encaixe, "fusao": s_fusao,
    "moeda": s_moeda, "moeda_cai": s_moeda_cai, "moeda_chega": s_moeda_chega,
    "compra": s_compra, "sem_grana": s_sem_grana, "buzina": s_buzina,
    "caixote_cai": s_caixote_cai, "caixote_abre": s_caixote_abre,
    "chute": s_chute, "passe": s_passe, "toque_bola": s_toque_bola, "rede": s_rede,
    "torcida": s_torcida, "uuh": s_uuh, "defesa": s_defesa, "trave": s_trave,
    "apito": s_apito, "apito_fim": s_apito_fim, "tique": s_tique, "acerto": s_acerto, "erro": s_erro,
    "subida": s_subida, "vitoria": s_vitoria, "derrota": s_derrota, "descoberta": s_descoberta,
    "bolha": s_bolha, "estouro": s_estouro, "carimbo": s_carimbo, "trofeu": s_trofeu,
}


def salvar(nome, sinal, pasta):
    sinal = np.asarray(sinal, dtype=float)
    sinal -= np.mean(sinal)                       # tira o deslocamento
    pico = np.max(np.abs(sinal)) or 1.0
    sinal = sinal / pico * 0.7                    # pico em -3 dB
    borda = min(len(sinal) // 4, int(0.004 * SR))
    if borda > 0:                                 # sem estalo no fim
        sinal[-borda:] *= np.linspace(1, 0, borda)
    dados = (np.clip(sinal, -1, 1) * 32767).astype("<i2")
    with wave.open(str(pasta / f"{nome}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(dados.tobytes())
    return len(sinal) / SR


def main():
    pasta = Path(sys.argv[1] if len(sys.argv) > 1 else "audio/sfx")
    pasta.mkdir(parents=True, exist_ok=True)
    for nome, f in SONS.items():
        dur = salvar(nome, f(), pasta)
        print(f"{nome:14s} {dur:5.2f} s")


if __name__ == "__main__":
    main()
