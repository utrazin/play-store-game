class_name Economia
extends RefCounted
## Contas do jogo, sem depender de cena nem de autoload, para os testes headless.
## Tudo que é número de balanceamento vem de data/*.json.

const SUFIXOS: Array[String] = ["", "mil", "mi", "bi", "tri", "quatri", "quinti"]


## Custo do próximo nível de um upgrade (definição de data/upgrades.json).
static func custo(def: Dictionary, nivel: int) -> float:
	return roundf(float(def["custo_base"]) * pow(float(def["fator_custo"]), nivel))


static func no_maximo(def: Dictionary, nivel: int) -> bool:
	return nivel >= int(def.get("max", 999))


## Soma o efeito de todos os upgrades de um tipo.
## Efeitos com "fator" multiplicam (fator ^ nível); com "soma" somam (soma * nível).
static func efeito(defs: Array, niveis: Dictionary, tipo: String, base: float) -> float:
	var valor := base
	for d: Dictionary in defs:
		var e: Dictionary = d["efeito"]
		if String(e["tipo"]) != tipo:
			continue
		var n := int(niveis.get(String(d["id"]), 0))
		if e.has("fator"):
			valor *= pow(float(e["fator"]), n)
		elif e.has("soma"):
			valor += float(e["soma"]) * n
	return valor


## Produção por segundo de uma lista de tiers em campo.
static func producao(tiers: Array, cache_por_tier: Dictionary, mult: float) -> float:
	var total := 0.0
	for t: Variant in tiers:
		total += float(cache_por_tier.get(int(t), 0.0))
	return total * mult


## Ganho enquanto o jogo esteve fechado.
static func ganho_offline(producao_s: float, segundos: float, horas_max: float, taxa: float) -> float:
	var s := clampf(segundos, 0.0, horas_max * 3600.0)
	return producao_s * s * taxa


## Junta dois iguais: devolve o tier novo, ou -1 se não pode (diferentes ou topo do estágio).
static func tier_da_fusao(a: int, b: int, tier_max_liberado: int) -> int:
	if a != b:
		return -1
	if a >= tier_max_liberado:
		return -1
	return a + 1


# ------------------------------------------------------------------ números em pt-BR

## Inteiro com ponto de milhar: 48720 -> "48.720".
static func milhar(v: float) -> String:
	var s := str(int(floorf(maxf(v, 0.0))))
	var out := ""
	var cont := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cont += 1
		if cont % 3 == 0 and i > 0:
			out = "." + out
	return out


## Três algarismos com vírgula: 1.24, 12.4, 124.
static func _tres(v: float) -> String:
	if v >= 100.0:
		return str(int(floorf(v)))
	if v >= 10.0:
		return ("%.1f" % (floorf(v * 10.0) / 10.0)).replace(".", ",")
	return ("%.2f" % (floorf(v * 100.0) / 100.0)).replace(".", ",")


## Número curto para fita, moeda voando e preço: até 9.999 inteiro, depois "12,4 mil", "1,24 mi".
static func curto(v: float) -> String:
	if v < 10000.0:
		return milhar(v)
	var e := int(floorf(log(v) / log(1000.0)))
	e = clampi(e, 1, SUFIXOS.size() - 1)
	return "%s %s" % [_tres(v / pow(1000.0, e)), SUFIXOS[e]]


## Para o placar de plaquinhas: até 999.999 mostra tudo; depois 3 algarismos + sufixo pintado.
## Devolve {"digitos": "48.720", "sufixo": ""} ou {"digitos": "1,24", "sufixo": "mi"}.
static func placar(v: float) -> Dictionary:
	if v < 1000000.0:
		return {"digitos": milhar(v), "sufixo": ""}
	var e := int(floorf(log(v) / log(1000.0)))
	e = clampi(e, 2, SUFIXOS.size() - 1)
	return {"digitos": _tres(v / pow(1000.0, e)), "sufixo": SUFIXOS[e]}


## Segundos com uma casa e vírgula: 3.72 -> "3,7 s".
static func segundos(v: float) -> String:
	return ("%.1f s" % v).replace(".", ",")
