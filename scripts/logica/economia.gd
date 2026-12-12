class_name Economia
extends RefCounted
## Contas do jogo, sem depender de cena nem de autoload, para os testes headless.
## Tudo que é número de balanceamento vem de data/*.json.

const SUFIXOS: Array[String] = ["", "mil", "mi", "bi", "tri", "quatri", "quinti"]


## Custo do próximo nível de um upgrade (definição de data/upgrades.json).
## Com "custos" a melhoria tem degraus de preço fixos (índice = nível que vai comprar);
## sem, o preço cresce custo_base * fator_custo ^ nível.
static func custo(def: Dictionary, nivel: int) -> float:
	if def.has("custos"):
		var c: Array = def["custos"]
		return float(c[clampi(nivel + 1, 0, c.size() - 1)])
	return roundf(float(def["custo_base"]) * pow(float(def["fator_custo"]), nivel))


## Nível máximo. Sem "max" e sem degraus, a melhoria não tem teto.
static func maximo(def: Dictionary) -> int:
	if def.has("custos"):
		return (def["custos"] as Array).size() - 1
	return int(def.get("max", 999999))


static func no_maximo(def: Dictionary, nivel: int) -> bool:
	return nivel >= maximo(def)


## Quanto custa comprar `qtd` níveis seguidos a partir de `nivel`.
static func custo_lote(def: Dictionary, nivel: int, qtd: int) -> float:
	var total := 0.0
	for i in qtd:
		if no_maximo(def, nivel + i):
			break
		total += custo(def, nivel + i)
	return total


## Quantos níveis seguidos dá para pagar com `dinheiro` (no máximo `limite`).
static func quantos_cabem(def: Dictionary, nivel: int, dinheiro: float, limite: int) -> int:
	var n := 0
	var gasto := 0.0
	while n < limite and not no_maximo(def, nivel + n):
		var c := custo(def, nivel + n)
		if gasto + c > dinheiro:
			break
		gasto += c
		n += 1
	return n


## Entrosamento: o cachê de um nível dobra a cada marco de junções daquele nível.
static func mult_entrosa(juncoes: int, marcos: Array, fator: float) -> float:
	var m := 1.0
	for k: Variant in marcos:
		if juncoes >= int(k):
			m *= fator
	return m


## Preço de contratar um boleiro do nível `t`, já tendo contratado `n` dele.
static func preco_contrato(t: int, n: int, base: float, fator: float, encarece: float) -> float:
	return roundf(base * pow(fator, t - 1) * pow(encarece, n))


## Soma o efeito de todos os upgrades de um tipo.
## Efeitos com "fator" multiplicam (fator ^ nível); com "soma" somam (soma * nível).
static func efeito(defs: Array, niveis: Dictionary, tipo: String, base: float) -> float:
	var valor := base
	for d: Dictionary in defs:
		var e: Dictionary = d["efeito"]
		if String(e["tipo"]) != tipo:
			continue
		var n := int(niveis.get(String(d["id"]), 0))
		if e.has("tabela"):
			# degraus: o valor do nível substitui o anterior (ex.: Kombi 10, 9, 8... segundos)
			var tab: Array = e["tabela"]
			if n > 0:
				valor = float(tab[clampi(n, 0, tab.size() - 1)])
		elif e.has("fator"):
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


# ------------------------------------------------------------------ caixote, peneira e racha

## Sorteia o tier de um caixote comum. Devolve [tier, sem_sorte_novo, saltou].
## A Kombi só traz quem você já conhece: o teto é o maior descoberto menos 1.
## Depois de `garantia` caixotes sem sorte, o próximo vem um nível acima.
## `base` é o primeiro tier do estágio (1 na Várzea, 11 no Estádio).
static func tier_caixote(maior: int, r: float, sorte: float, sorte_dupla: float, sem_sorte: int, garantia: int, base: int = 1) -> Array:
	var teto := maxi(base, maior - 1)
	if teto == base:
		return [base, sem_sorte, false]
	var salto := 0
	if r < sorte_dupla:
		salto = 2
	elif r < sorte_dupla + sorte:
		salto = 1
	if salto == 0 and sem_sorte + 1 >= garantia:
		salto = 1
	var tier := mini(base + salto, teto)
	return [tier, 0 if salto > 0 else sem_sorte + 1, salto > 0]


## Caixote da Peneira: um boleiro já conhecido entre maior-longe e maior-perto,
## com pesos (o primeiro peso é o do mais baixo). Nunca abaixo de `base`.
static func tier_peneira(maior: int, r: float, longe: int, perto: int, pesos: Array, base: int = 1) -> int:
	var opcoes: Array[int] = []
	for d in range(longe, perto - 1, -1):
		var t := maxi(base, maior - d)
		if not (t in opcoes):
			opcoes.append(t)
	var soma := 0.0
	for i in opcoes.size():
		soma += float(pesos[mini(i, pesos.size() - 1)])
	var alvo := r * soma
	for i in opcoes.size():
		var p := float(pesos[mini(i, pesos.size() - 1)])
		if alvo < p:
			return opcoes[i]
		alvo -= p
	return opcoes[opcoes.size() - 1]


## Chance de ganhar o racha: começa em `base` e anda `por_nivel` a cada nível de diferença.
static func chance_racha(forca: int, rival: int, base: float, por_nivel: float, minimo: float, maximo: float) -> float:
	return clampf(base + por_nivel * float(forca - rival), minimo, maximo)


## Percentual inteiro para mostrar: 0.62 -> "62%".
static func porcento(v: float) -> String:
	return "%d%%" % int(roundf(v * 100.0))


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


## Ajustes > Números: "cientifico" troca "1,23 mi" por "1,23e6" (para quem prefere).
static var cientifico := false


## Número curto para fita, moeda voando e preço: até 9.999 inteiro, depois "12,4 mil", "1,24 mi".
static func curto(v: float) -> String:
	if v < 10000.0:
		return milhar(v)
	if cientifico:
		return _cientifico(v)
	var e := int(floorf(log(v) / log(1000.0)))
	e = clampi(e, 1, SUFIXOS.size() - 1)
	return "%s %s" % [_tres(v / pow(1000.0, e)), SUFIXOS[e]]


## Para o placar de plaquinhas: até 999.999 mostra tudo; depois 3 algarismos + sufixo pintado.
## Devolve {"digitos": "48.720", "sufixo": ""} ou {"digitos": "1,24", "sufixo": "mi"}.
static func placar(v: float) -> Dictionary:
	if v < 1000000.0:
		return {"digitos": milhar(v), "sufixo": ""}
	if cientifico:
		var ex := int(floorf(log(v) / log(10.0)))
		return {"digitos": _tres(v / pow(10.0, ex)), "sufixo": "e%d" % ex}
	var e := int(floorf(log(v) / log(1000.0)))
	e = clampi(e, 2, SUFIXOS.size() - 1)
	return {"digitos": _tres(v / pow(1000.0, e)), "sufixo": SUFIXOS[e]}


static func _cientifico(v: float) -> String:
	var ex := int(floorf(log(v) / log(10.0)))
	return "%se%d" % [_tres(v / pow(10.0, ex)), ex]


## Segundos com uma casa e vírgula: 3.72 -> "3,7 s".
static func segundos(v: float) -> String:
	return ("%.1f s" % v).replace(".", ",")


## Forma do texto do placar com os números trocados por 0. Se a forma muda (a vírgula
## andou, o sufixo trocou), o placar remonta as plaquinhas em vez de só trocar os números.
static func forma_placar(txt: String) -> String:
	var out := ""
	for ch in txt:
		out += "0" if ch >= "0" and ch <= "9" else ch
	return out
