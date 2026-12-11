#!/usr/bin/env python3
"""Calcula OVR e cachê dos 30 jogadores e gera docs/jogadores.md.

Uso (na raiz do repositório):
    python3 tools/calc_indice.py          # mostra a tabela no terminal
    python3 tools/calc_indice.py --gravar # também atualiza data/players.json e docs/jogadores.md

A ordem do jogo é o campo "tier" de data/players.json, escolhida à mão.
O OVR sobe de forma regular dentro da faixa de cada estágio; Pelé é 99.
O placar de currículo ("indice", pesos em data/indice_pesos.json) fica só como referência.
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


def calcular(dados: dict, pesos: dict, balanco: dict) -> list[dict]:
    jogs = dados["jogadores"]
    for j in jogs:
        j["indice"] = indice(j, pesos)
    ordem = sorted(jogs, key=lambda x: x["tier"])

    # OVR segue a ordem do jogo: cada estágio tem uma faixa e o OVR sobe
    # de forma regular dentro dela. Pelé é 99 por regra.
    for est, (a, b) in FAIXAS_OVR.items():
        grupo = [j for j in ordem if j["estagio"] == est and j["id"] != "pele"]
        n = len(grupo)
        for i, j in enumerate(grupo):
            j["ovr"] = a + round(i * (b - a) / max(1, n - 1))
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
        "Gerado por `tools/calc_indice.py` a partir de `data/players.json`. Pesquisa feita em dezembro de 2026;",
        "números de quem ainda joga podem ter mudado.",
        "",
        "## Como a ordem foi montada",
        "",
        "- **Uma ordem só:** o número do tier é a ordem do jogo, escolhida à mão. Léo Pelé abre e Pelé fecha, por regra.",
        "- **Todas as posições:** cada estágio tem pelo menos um goleiro e um defensor.",
        "- **Noite europeia:** só lendas do time dos sonhos da Bola de Ouro (France Football, 2020), primeiro e segundo times.",
        "- **OVR:** cada estágio tem uma faixa (Várzea 60 a 79, Estádio 80 a 89, Noite europeia 90 a 98) e o OVR sobe",
        "  de forma regular conforme o tier. Pelé é 99.",
        "",
        "Jogos e gols contam todas as competições oficiais (liga, copas, torneios continentais e estaduais), clube e seleção somados.",
        "A base são as tabelas de estatística de carreira de cada jogador (links na coluna Fontes); amistosos não entram.",
        "Quando a fonte tem limite (data de corte, carreira incompleta), a observação aparece entre parênteses.",
        "",
    ]
    for est in (1, 2, 3):
        linhas += [f"## Estágio {est}: {nomes_est[est]}", "",
                   "| Tier | Jogador | Posição | País | Por que aqui | Jogos | Gols | Seleção (jogos/gols) | Principais títulos | OVR | Fontes |",
                   "|---|---|---|---|---|---|---|---|---|---|---|"]
        for j in [x for x in ordem if x["estagio"] == est]:
            st = j["stats"]
            obs = f" ({st['obs_numeros']})" if st.get("obs_numeros") else ""
            fontes = " ".join(f"[{i + 1}]({u})" for i, u in enumerate(j["fontes"]))
            linhas.append(
                f"| {j['tier']} | **{j['nome_real']}** | {j['posicao']} | {j['nacionalidade']} | {j['por_que_aqui']} | "
                f"{fmt_num(st.get('jogos'))} | {fmt_num(st.get('gols'))}{obs} | {st.get('selecao_jogos', 0)}/{st.get('selecao_gols', 0)} | "
                f"{'; '.join(st['titulos'][:4])} | {j['ovr']} | {fontes} |")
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
    ordem = calcular(dados, pesos, balanco)

    print("tier  jogador              posição                      OVR  currículo")
    for j in ordem:
        print(f"{j['tier']:>4}  {j['nome_real']:<20} {j['posicao']:<28} {j['ovr']:>3}  {j['indice']:>7}")

    if "--gravar" in sys.argv:
        dados["jogadores"].sort(key=lambda x: x["tier"])
        ARQ_JOGADORES.write_text(json.dumps(dados, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        ARQ_DOC.write_text(gerar_doc(ordem, pesos), encoding="utf-8")
        print(f"\nGravado: {ARQ_JOGADORES.relative_to(RAIZ)} e {ARQ_DOC.relative_to(RAIZ)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
