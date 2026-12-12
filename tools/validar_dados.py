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
    falhas += conferir_economia()
    for f in falhas:
        print("  x", f)
    print("OK" if not falhas else f"FALHOU: {len(falhas)}")
    return 1 if falhas else 0


def conferir_economia() -> list:
    """As melhorias e o balance.json do jogo têm que bater com data/economia.json (o que o CI simula)."""
    falhas = []
    eco = json.loads((RAIZ / "data/economia.json").read_text("utf-8"))
    bal = json.loads((RAIZ / "data/balance.json").read_text("utf-8"))
    ups = {u["id"]: u for u in json.loads((RAIZ / "data/upgrades.json").read_text("utf-8"))["upgrades"]}
    def igual(nome, a, b):
        if a != b:
            falhas.append(f"{nome}: jogo {a} x economia {b}")
    k = ups.get("kombi", {})
    igual("Kombi custos", [float(x) for x in k.get("custos", [])], [float(x) for x in eco["chegada_custo"]])
    igual("Kombi tempos", k.get("efeito", {}).get("tabela"), eco["chegada_s"])
    igual("Kombi requisitos", k.get("req_nivel"), eco["chegada_req"])
    f = ups.get("fama", {})
    igual("Fama custos", [float(x) for x in f.get("custos", [])[1:]], [float(eco["nivel_chegada_custo"][n]) for n in ("2", "3", "4")])
    igual("Fama requisitos", f.get("req_nivel", [])[1:], [eco["nivel_chegada_req"][n] for n in ("2", "3", "4")])
    for uid, base, fator, ini, mx in (("campo_maior", "vagas_custo_base", "vagas_custo_fator", "vagas_ini", "vagas_max"),
                                      ("meio_fio", "fila_custo_base", "fila_custo_fator", "fila_ini", "fila_max")):
        u = ups.get(uid, {})
        igual(uid + " preço", (u.get("custo_base"), u.get("fator_custo")), (eco[base], eco[fator]))
        igual(uid + " máximo", u.get("max"), eco[mx] - eco[ini])
    v = ups.get("vaquinha", {})
    igual("Vaquinha", (v.get("custo_base"), v.get("fator_custo"), v.get("efeito", {}).get("fator"), "max" in v),
          (eco["vaq_custo_base"], eco["vaq_custo_fator"], eco["vaq_fator_efeito"], False))
    for chave in ("entrosa_marcos", "entrosa_fator", "festa_mundo", "loja_distancia", "loja_preco_base",
                  "loja_preco_fator", "loja_compra_mundo", "offline_taxa", "peneira_meta"):
        igual("balance " + chave, bal.get(chave), eco[chave])
    igual("balance vagas", bal.get("capacidade_campo_inicial"), eco["vagas_ini"])
    igual("balance meio-fio", (bal.get("meio_fio_inicial"), bal.get("meio_fio_max")), (eco["fila_ini"], eco["fila_max"]))
    igual("balance Kombi", float(bal.get("spawn_intervalo_s", 0)), float(eco["chegada_s"][0]))
    return falhas


if __name__ == "__main__":
    sys.exit(main())
