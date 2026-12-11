#!/usr/bin/env python3
"""Calcula o índice comparável (ICJ) dos 30 jogadores e gera docs/jogadores.md.

Uso (na raiz do repositório):
    python3 tools/calc_indice.py          # mostra a tabela no terminal
    python3 tools/calc_indice.py --gravar # também atualiza data/players.json e docs/jogadores.md
    python3 tools/calc_indice.py --aplicar # adota a ordem sugerida pelo índice e grava

Os pesos ficam em data/indice_pesos.json, para ajustar sem mexer no script.
Regras fixas: Léo Pelé é sempre o tier 1 e Pelé sempre o tier 30 (OVR 99).
A ordem sugerida só reordena DENTRO de cada estágio e só vira a ordem do jogo com --aplicar.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
ARQ_JOGADORES = RAIZ / "data" / "players.json"
ARQ_PESOS = RAIZ / "data" / "indice_pesos.json"
ARQ_BALANCO = RAIZ / "data" / "balance.json"
ARQ_DOC = RAIZ / "docs" / "jogadores.md"

FAIXAS_OVR = {1: (60, 79), 2: (80, 89), 3: (90, 98)}


def indice(j: dict, pesos: dict) -> float:
    st = j["stats"]
    gols = st.get("gols") or 0
    total = gols * pesos["por_gol"]
    total += (st.get("selecao_jogos") or 0) * pesos["por_jogo_selecao"]
    total += (st.get("selecao_gols") or 0) * pesos["por_gol_selecao"]
    for chave, qtd in j.get("contagem", {}).items():
        if chave not in pesos["itens"]:
            raise KeyError(f"{j['id']}: chave de contagem desconhecida '{chave}'")
        total += qtd * pesos["itens"][chave]
    return round(total, 1)


def calcular(dados: dict, pesos: dict, balanco: dict, aplicar: bool = False) -> list[dict]:
    jogs = dados["jogadores"]
    for j in jogs:
        j["indice"] = indice(j, pesos)

    # Ordem sugerida: dentro de cada estágio, por índice crescente.
    # Léo Pelé fica no 1 e Pelé no 30 por regra.
    fixos = {"leo_pele": 1, "pele": 30}
    for est in (1, 2, 3):
        grupo = [j for j in jogs if j["estagio"] == est]
        vagas = sorted(j["tier_original"] for j in grupo if j["id"] not in fixos)
        moveis = sorted((j for j in grupo if j["id"] not in fixos), key=lambda x: x["indice"])
        for vaga, j in zip(vagas, moveis):
            j["tier_sugerido"] = vaga
        for j in grupo:
            if j["id"] in fixos:
                j["tier_sugerido"] = fixos[j["id"]]

    # Ordem em uso: o campo "tier" (o tier sugerido só vira "tier" com --aplicar).
    if aplicar:
        for j in jogs:
            j["tier"] = j["tier_sugerido"]
    ordem = sorted(jogs, key=lambda x: x["tier"])

    # OVR: cada estágio tem uma faixa; dentro dela, escala logarítmica do índice,
    # sempre subindo pelo menos 1 de tier em tier. Pelé é 99 por regra.
    for est, (a, b) in FAIXAS_OVR.items():
        grupo = [j for j in ordem if j["estagio"] == est and j["id"] != "pele"]
        logs = [math.log(max(1.0, j["indice"])) for j in grupo]
        lo, hi = min(logs), max(logs)
        ovrs, ultimo = [], a - 1
        for lg in logs:
            bruto = a + (b - a) * (lg - lo) / (hi - lo) if hi > lo else a
            ultimo = max(int(round(bruto)), ultimo + 1)
            ovrs.append(ultimo)
        if ovrs and ovrs[-1] > b:  # sem espaço: distribui por igual na faixa
            n = len(grupo)
            ovrs = [a + round(i * (b - a) / max(1, n - 1)) for i in range(n)]
        for j, o in zip(grupo, ovrs):
            j["ovr"] = o
    for j in jogs:
        if j["id"] == "pele":
            j["ovr"] = 99

    # Cachê base provisório (calibrado na etapa 8).
    base = balanco["cache_base_tier1"]
    fator = balanco["fator_cache_por_tier"]
    for j in jogs:
        j["cache_base"] = round(base * fator ** (j["tier"] - 1), 2)
    return ordem


def fmt_num(v) -> str:
    return "n/d" if v is None else f"{v:,}".replace(",", ".")


def gerar_doc(ordem: list[dict], pesos: dict) -> str:
    nomes_est = {1: "Várzea", 2: "Estádio brasileiro", 3: "Noite europeia"}
    linhas = [
        "# Escada dos 30 jogadores",
        "",
        "Gerado por `tools/calc_indice.py` a partir de `data/players.json` e `data/indice_pesos.json`.",
        "Pesquisa feita em dezembro de 2026; números de carreira podem ter mudado para quem ainda joga.",
        "",
        "## Como o índice funciona",
        "",
        "O ICJ (índice comparável do jogador) soma pontos de três blocos:",
        "",
        f"- **Volume:** {pesos['por_gol']} ponto por gol (clube + seleção), {pesos['por_jogo_selecao']} por jogo pela seleção principal e {pesos['por_gol_selecao']} por gol pela seleção.",
        "- **Títulos:** Copa do Mundo vale mais que tudo, depois Champions, Copa América/Euro, Libertadores, ligas nacionais e assim por diante.",
        "- **Prêmios:** Bola de Ouro, Melhor do Mundo FIFA, melhor jogador de Copa, FIFPro, Bola de Ouro da Placar, artilharias etc.",
        "",
        "A tabela de pesos completa está em `data/indice_pesos.json`. Gols e jogos de clube vêm da caixa de informações da Wikipedia,",
        "que em geral conta só jogos de liga, então servem para comparar ordem de grandeza e não como total oficial.",
        "Bolas de Ouro retroativas da France Football (para quem não podia concorrer por não ser europeu) valem um pouco menos que as reais.",
        "",
        "Cada estágio tem uma faixa de OVR (Várzea 60 a 79, Estádio 80 a 89, Noite europeia 90 a 98). Dentro da faixa o OVR segue",
        "o índice em escala logarítmica e sempre sobe pelo menos 1 de um tier para o próximo. Pelé é 99 por regra.",
        "",
        "A coluna **Índice sugere** mostra onde o jogador ficaria se a ordem dentro do estágio seguisse só o índice",
        "(\"=\" quando não muda). A ordem do jogo continua a da proposta original até ser aprovada; para adotar a sugestão,",
        "rode `python3 tools/calc_indice.py --aplicar`.",
        "",
    ]
    for est in (1, 2, 3):
        linhas += [f"## Estágio {est}: {nomes_est[est]}", "",
                   "| Tier | Índice sugere | Jogador | Posição | País | Gols | Seleção (J/G) | Principais títulos | Principais prêmios | ICJ | OVR | Fontes |",
                   "|---|---|---|---|---|---|---|---|---|---|---|---|"]
        for j in [x for x in ordem if x["estagio"] == est]:
            st = j["stats"]
            fontes = " ".join(f"[{i + 1}]({u})" for i, u in enumerate(j["fontes"]))
            sug = "=" if j["tier_sugerido"] == j["tier"] else f"**{j['tier_sugerido']}**"
            linhas.append(
                f"| {j['tier']} | {sug} | **{j['nome_real']}** | {j['posicao']} | {j['nacionalidade']} | "
                f"{fmt_num(st.get('gols'))} | {st.get('selecao_jogos', 0)}/{st.get('selecao_gols', 0)} | "
                f"{'; '.join(st['titulos'][:4])} | {'; '.join(st['premios'][:3]) or '-'} | {j['indice']} | {j['ovr']} | {fontes} |")
        linhas.append("")
    linhas += ["## Frases das figurinhas", ""]
    for j in ordem:
        linhas.append(f"- **{j['tier']}. {j['nome_real']}** ({j['nome_parodia']}): {j['frase_figurinha']}")
    linhas.append("")
    return "\n".join(linhas)


def main() -> int:
    dados = json.loads(ARQ_JOGADORES.read_text(encoding="utf-8"))
    pesos = json.loads(ARQ_PESOS.read_text(encoding="utf-8"))
    balanco = json.loads(ARQ_BALANCO.read_text(encoding="utf-8"))
    aplicar = "--aplicar" in sys.argv
    ordem = calcular(dados, pesos, balanco, aplicar)

    print("tier  jogador              ICJ      OVR  sugestão do índice")
    for j in ordem:
        sug = "" if j["tier_sugerido"] == j["tier"] else f"-> {j['tier_sugerido']}"
        print(f"{j['tier']:>4}  {j['nome_real']:<20} {j['indice']:>7}  {j['ovr']:>3}  {sug}")

    if "--gravar" in sys.argv or aplicar:
        dados["jogadores"].sort(key=lambda x: x["tier"])
        ARQ_JOGADORES.write_text(json.dumps(dados, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        ARQ_DOC.write_text(gerar_doc(ordem, pesos), encoding="utf-8")
        print(f"\nGravado: {ARQ_JOGADORES.relative_to(RAIZ)} e {ARQ_DOC.relative_to(RAIZ)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
