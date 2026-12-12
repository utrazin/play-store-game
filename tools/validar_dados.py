#!/usr/bin/env python3
"""Mesmas checagens de tests/run_tests.gd, em Python, para rodar sem o Godot."""
import json
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
CAMPOS = ["id", "estagio", "nome_real", "nome_parodia", "posicao", "nacionalidade", "ovr",
          "stats", "fontes", "frase_figurinha", "cache_base", "paleta"]


def main() -> int:
    falhas = []
    jogs = sorted(json.loads((RAIZ / "data/players.json").read_text("utf-8"))["jogadores"], key=lambda j: j["tier"])
    if len(jogs) != 30:
        falhas.append(f"esperava 30 jogadores, achei {len(jogs)}")
    if sorted(j["tier"] for j in jogs) != list(range(1, 31)):
        falhas.append("tiers não vão de 1 a 30 sem repetir")
    faixas = json.loads((RAIZ / "data/stages.json").read_text("utf-8"))["estagios"]
    mundo = {t: e["id"] for e in faixas for t in range(e["tiers"][0], e["tiers"][1] + 1)}
    if sorted(mundo) != list(range(1, 31)):
        falhas.append("os mundos não cobrem os níveis de 1 a 30 sem buraco")
    ovr_ant = 0
    for j in jogs:
        falhas += [f"{j.get('id')} sem o campo {c}" for c in CAMPOS if c not in j]
        if j["estagio"] != mundo.get(j["tier"]):
            falhas.append(f"{j['id']} no estágio errado")
        if j["ovr"] <= ovr_ant:
            falhas.append(f"OVR de {j['id']} não sobe")
        ovr_ant = j["ovr"]
    if jogs and (jogs[0]["id"] != "leo_pele" or jogs[-1]["id"] != "pele"):
        falhas.append("Léo Pelé tem que ser o 1 e Pelé o 30")
    for arq in ["config.json", "balance.json", "stages.json", "indice_pesos.json"]:
        json.loads((RAIZ / "data" / arq).read_text("utf-8"))
    for f in falhas:
        print("  x", f)
    print("OK" if not falhas else f"FALHOU: {len(falhas)}")
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main())
