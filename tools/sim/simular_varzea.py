#!/usr/bin/env python3
"""Simulador do ritmo da Várzea.

Lê data/balance.json, data/upgrades.json e data/players.json e joga a Várzea
com dois robôs: um ativo (toca a Kombi, abre caixote na hora, aceita desafio)
e um parado (só junta e compra de vez em quando). Mostra quando cada boleiro
novo aparece e quando a Várzea fecha (tier 10 descoberto).

As regras aqui imitam scripts/autoload/estado.gd e scripts/main.gd. Se mudar
uma regra lá, mude aqui também.

Uso:  python3 tools/sim/simular_varzea.py [--rodadas 20] [--detalhe]
"""
import argparse
import json
import random
import statistics
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
BAL = json.loads((RAIZ / "data/balance.json").read_text("utf-8"))
UPS = json.loads((RAIZ / "data/upgrades.json").read_text("utf-8"))["upgrades"]
JOG = json.loads((RAIZ / "data/players.json").read_text("utf-8"))["jogadores"]
CACHE = {j["tier"]: j["cache_base"] for j in JOG}
TIER_MAX = 10
DEF = {u["id"]: u for u in UPS}
DES = BAL["desafio"]
PODERES = list(BAL["poderes"].keys())
# ritmo de um jogador ativo de verdade (não um robô): toques por segundo
TOQUES_KOMBI = 0.6
TOQUES_BOLEIRO = 0.5


def sorteio_peneira(maior, r):
    """Caixote da Peneira: um boleiro já conhecido, entre maior-4 e maior-2,
    com mais chance para o de baixo (pesos de balance.json)."""
    longe, perto = BAL["peneira_faixa"]
    opcoes = sorted({max(1, maior - d) for d in range(perto, longe + 1)})
    pesos = BAL["peneira_pesos"][:len(opcoes)]
    alvo = r * sum(pesos)
    for tier, p in zip(opcoes, pesos):
        if alvo < p:
            return tier
        alvo -= p
    return opcoes[-1]


def custo(u, n):
    return round(u["custo_base"] * u["fator_custo"] ** n)


class Jogo:
    def __init__(self, ativo, rng):
        self.ativo = ativo
        self.rng = rng
        self.t = 0.0
        self.moedas = 0.0
        self.niveis = {u["id"]: 0 for u in UPS}
        self.campo = [1]          # tiers em campo
        self.fora = []            # (volta_em, [tiers]) boleiros jogando o desafio
        self.caixotes = []        # (abre_em, tier)
        self.maior = 1
        self.descobertas = {1: 0.0}
        self.progresso = BAL["spawn_progresso_inicial"]
        self.sem_sorte = 0
        self.peneira = 0
        self.trofeus = 0
        self.poder = {}           # tipo -> segundos restantes
        self.saco = []
        self.t_poder = BAL["poder_primeiro_s"]
        self.t_desafio = DES["primeiro_s"]
        self.t_ima = 0.0
        self.t_junta = 0.0
        self.t_juntar = 0.0
        self.t_compra = 0.0
        self.dispensas = 0
        self.compras = []
        self.desafios = [0, 0]

    # ---------------------------------------------------------- efeitos
    def ef(self, tipo, base):
        v = base
        for u in UPS:
            e = u["efeito"]
            if e["tipo"] != tipo:
                continue
            n = self.niveis[u["id"]]
            if "fator" in e:
                v *= e["fator"] ** n
            else:
                v += e["soma"] * n
        return v

    def intervalo(self):
        v = self.ef("intervalo_spawn", BAL["spawn_intervalo_s"])
        if "turbo" in self.poder:
            v /= BAL["poderes"]["turbo"]["mult_spawn"]
        return v

    def capacidade(self):
        return int(self.ef("capacidade", BAL["capacidade_campo_inicial"]))

    def mult_cache(self):
        m = self.ef("mult_cache", 1.0) * (1 + DES["bonus_trofeu"] * self.trofeus)
        if "dobro" in self.poder:
            m *= BAL["poderes"]["dobro"]["mult_cache"]
        return m

    def ocupado(self):
        return len(self.campo) + len(self.caixotes) + sum(len(f[1]) for f in self.fora)

    def producao(self):
        return sum(CACHE[t] for t in self.campo) * self.mult_cache()

    def requisitos_ok(self, u):
        for r in u["requisitos"]:
            if "upgrade" in r and self.niveis[r["upgrade"]] < r["nivel"]:
                return False
            if "descoberto" in r and self.maior < r["descoberto"]:
                return False
        return True

    # ---------------------------------------------------------- caixote
    def tier_caixote(self):
        if self.peneira >= self.ef("meta_peneira", BAL["peneira_meta"]):
            self.peneira = 0
            return sorteio_peneira(self.maior, self.rng.random()), True
        teto = max(1, self.maior - 1)
        if teto == 1:
            return 1, False
        sorte = self.ef("sorte", BAL["sorte_base"])
        dupla = self.ef("sorte_dupla", 0.0)
        r = self.rng.random()
        salto = 2 if r < dupla else (1 if r < dupla + sorte else 0)
        if salto == 0 and self.sem_sorte + 1 >= BAL["garantia_caixotes"]:
            salto = 1
        self.sem_sorte = 0 if salto else self.sem_sorte + 1
        return min(1 + salto, teto), False

    def abrir(self, tier, peneira=False):
        # o caixote da Peneira não enche a barra (igual ao jogo)
        if not peneira:
            self.peneira = min(self.peneira + 1, self.ef("meta_peneira", BAL["peneira_meta"]))
        self.campo.append(tier)
        self.descobrir(tier)

    def descobrir(self, tier):
        if tier > self.maior:
            self.maior = tier
            self.descobertas[tier] = self.t

    def juntar_um(self):
        cont = {}
        for t in self.campo:
            cont[t] = cont.get(t, 0) + 1
        pares = sorted(t for t, c in cont.items() if c >= 2 and t < TIER_MAX)
        if not pares:
            return False
        t = pares[0]
        self.campo.remove(t)
        self.campo.remove(t)
        self.campo.append(t + 1)
        self.descobrir(t + 1)
        return True

    # ---------------------------------------------------------- passo
    def passo(self, dt):
        self.t += dt
        a = self.ativo
        for k in list(self.poder):
            self.poder[k] -= dt
            if self.poder[k] <= 0:
                del self.poder[k]
        prod = self.producao()
        self.moedas += prod * dt
        # moedas do chão: cada boleiro solta uma a cada ~11,5 s
        intervalo_moeda = sum(BAL["moeda_chao_intervalo_s"]) / 2
        if "ima" in self.poder:
            intervalo_moeda *= BAL["poderes"]["ima"]["moeda_intervalo"]
        pega = 1.0 if ("ima" in self.poder or self.niveis["gandula"] > 0) else (0.8 if a else 0.0)
        self.moedas += pega * BAL["moeda_chao_vale_s"] * prod / intervalo_moeda * dt
        # toques nos boleiros (só o ativo), no melhor que tem
        if a and self.campo:
            vale = BAL["toque_vale_s"] * CACHE[max(self.campo)] * self.mult_cache() * self.ef("mult_toque", 1.0)
            self.moedas += vale * TOQUES_BOLEIRO * dt
        # Kombi
        cheio = self.ocupado() >= self.capacidade()
        if not cheio:
            self.progresso += dt / self.intervalo()
            if a:
                self.progresso += TOQUES_KOMBI * dt * BAL["toque_kombi_s"] / self.intervalo()
            if self.progresso >= 1.0:
                self.progresso = 0.0
                espera = 1.5 if a else BAL["caixote_abre_sozinho_s"]
                self.caixotes.append((self.t + espera,) + self.tier_caixote())
        for c in [c for c in self.caixotes if c[0] <= self.t]:
            self.caixotes.remove(c)
            self.abrir(c[1], c[2])
        for f in [f for f in self.fora if f[0] <= self.t]:
            self.fora.remove(f)
            self.campo += f[1]
        # juntar (o jogador leva ~1 s por fusão; o parado olha a cada 5 s)
        self.t_juntar -= dt
        if self.t_juntar <= 0:
            if self.juntar_um():
                self.t_juntar = 1.5 if a else 5.0
        # roupeiro e poder de juntar
        if self.niveis["ima"] > 0:
            self.t_ima += dt
            if self.t_ima >= BAL["ima_intervalo_s"] * BAL["ima_fator"] ** (self.niveis["ima"] - 1):
                self.t_ima = 0
                self.juntar_um()
        if "junta" in self.poder:
            self.t_junta += dt
            if self.t_junta >= BAL["poderes"]["junta"]["junta_intervalo_s"]:
                self.t_junta = 0
                self.juntar_um()
        # bolinha de poder (saco embaralhado: não repete até sair todas)
        self.t_poder -= dt
        if self.t_poder <= 0:
            self.t_poder = self.ef("intervalo_poder", BAL["poder_intervalo_s"])
            if not self.saco:
                self.saco = PODERES[:]
                self.rng.shuffle(self.saco)
            tipo = self.saco.pop()
            if a or self.rng.random() < 0.3:
                self.poder[tipo] = self.ef("duracao_poder", BAL["poder_dura_s"])
        # desafio
        if self.maior >= DES["descoberto_minimo"]:
            self.t_desafio -= dt
            if self.t_desafio <= 0:
                self.t_desafio = self.rng.uniform(*DES["intervalo_s"])
                self.desafio()
        # campo travado: dispensa o menor
        if self.ocupado() >= self.capacidade() and not self.caixotes:
            if len(set(self.campo)) == len(self.campo) and self.campo:
                menor = min(self.campo)
                self.campo.remove(menor)
                self.moedas += BAL["dispensa_reembolso_s"] * CACHE[menor] * self.mult_cache()
                self.dispensas += 1
        # compras
        self.t_compra -= dt
        if self.t_compra <= 0:
            self.t_compra = 0.5 if a else 30.0
            self.comprar()

    def desafio(self):
        if not self.ativo:
            return
        m = self.maior
        rival = (m - 1) + 2 * (m - 2) + self.rng.randint(-1, 1)
        trio = sorted(self.campo, reverse=True)[:DES["max_boleiros"]]
        forca = sum(trio)
        p = min(DES["chance_max"], max(DES["chance_min"], DES["chance_base"] + DES["chance_por_nivel"] * (forca - rival)))
        if p < 0.5 or len(trio) < DES["max_boleiros"]:
            return
        prod = self.producao()
        for t in trio:
            self.campo.remove(t)
        self.fora.append((self.t + DES["jogo_s"], trio))
        if self.rng.random() < p:
            self.moedas += DES["premio_s"] * prod
            self.trofeus += 1
            self.desafios[0] += 1
        else:
            self.moedas += DES["consolo_s"] * prod
            self.desafios[1] += 1

    def comprar(self):
        while True:
            livres = [u for u in UPS if self.niveis[u["id"]] < u["max"] and self.requisitos_ok(u)]
            if not livres:
                return
            cheio = self.ocupado() >= self.capacidade() - 1
            def prio(u):
                c = custo(u, self.niveis[u["id"]])
                return c * (0.3 if (cheio and u["id"] == "campo_maior") else 1.0)
            u = min(livres, key=prio)
            c = custo(u, self.niveis[u["id"]])
            if c > self.moedas:
                return
            self.moedas -= c
            self.niveis[u["id"]] += 1
            self.compras.append((self.t, u["id"], self.niveis[u["id"]]))


def jogar(ativo, semente, limite_s=4 * 3600):
    j = Jogo(ativo, random.Random(semente))
    while j.maior < TIER_MAX and j.t < limite_s:
        j.passo(0.1)
    return j


def mmss(s):
    return f"{int(s // 60):d}:{int(s % 60):02d}"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--rodadas", type=int, default=20)
    ap.add_argument("--detalhe", action="store_true")
    args = ap.parse_args()
    for ativo in (True, False):
        jogos = [jogar(ativo, s) for s in range(args.rodadas)]
        nome = "ATIVO" if ativo else "PARADO"
        print(f"\n== {nome} ({args.rodadas} rodadas) ==")
        for tier in range(2, TIER_MAX + 1):
            ts = [j.descobertas.get(tier) for j in jogos if tier in j.descobertas]
            if ts:
                print(f"  tier {tier:2d}: mediana {mmss(statistics.median(ts))}  (de {mmss(min(ts))} a {mmss(max(ts))})")
        fim = [j.t for j in jogos]
        print(f"  Várzea completa: mediana {mmss(statistics.median(fim))}")
        print(f"  dispensas (mediana): {statistics.median(j.dispensas for j in jogos)}"
              f" | troféus: {statistics.median(j.trofeus for j in jogos)}"
              f" | compras: {statistics.median(len(j.compras) for j in jogos)}")
        if args.detalhe:
            j = jogos[0]
            print("  níveis no fim:", {k: v for k, v in j.niveis.items() if v})
            print("  primeiras compras:", [(mmss(t), i, n) for t, i, n in j.compras[:14]])


if __name__ == "__main__":
    main()
