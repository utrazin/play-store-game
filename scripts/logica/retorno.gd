class_name Retorno
extends RefCounted
## Motivos para voltar (etapa 6): presente da semana, missões do dia, baú do vestiário,
## conquistas e o agendamento das notificações. Tudo aqui é lógica pura: recebe os dados
## de data/retorno.json, o estado salvo (um Dictionary) e a contagem de eventos do Estado,
## para rodar nos testes sem a cena.
##
## Estado salvo:
## {"presente": {"dia": 1..7, "ultimo": dia do calendário em que pegou (-1 nunca)},
##  "missoes": {"dia": dia do calendário, "lista": [{"id", "evento", "meta", "inicio", "pego"}], "bonus": bool},
##  "bau": {"pronto_em": unix},
##  "conquistas": {"id": true}}


static func novo() -> Dictionary:
	return {
		"presente": {"dia": 1, "ultimo": -1},
		"missoes": {"dia": -1, "lista": [], "bonus": false},
		"bau": {"pronto_em": 0},
		"conquistas": {},
	}


## Lê o que veio do save, sem confiar em nada: o que faltar volta ao padrão.
static func limpar(v: Variant) -> Dictionary:
	var r := novo()
	if not (v is Dictionary):
		return r
	var d: Dictionary = v
	var p: Variant = d.get("presente", {})
	if p is Dictionary:
		r["presente"]["dia"] = clampi(int((p as Dictionary).get("dia", 1)), 1, 7)
		r["presente"]["ultimo"] = int((p as Dictionary).get("ultimo", -1))
	var m: Variant = d.get("missoes", {})
	if m is Dictionary:
		var md: Dictionary = m
		r["missoes"]["dia"] = int(md.get("dia", -1))
		r["missoes"]["bonus"] = bool(md.get("bonus", false))
		var lista: Array = []
		for it: Variant in md.get("lista", []):
			if it is Dictionary:
				var x: Dictionary = it
				lista.append({"id": String(x.get("id", "")), "evento": String(x.get("evento", "")),
					"meta": maxi(1, int(x.get("meta", 1))), "inicio": int(x.get("inicio", 0)), "pego": bool(x.get("pego", false))})
		r["missoes"]["lista"] = lista
	var b: Variant = d.get("bau", {})
	if b is Dictionary:
		r["bau"]["pronto_em"] = int((b as Dictionary).get("pronto_em", 0))
	var c: Variant = d.get("conquistas", {})
	if c is Dictionary:
		for k: Variant in c:
			if bool(c[k]):
				r["conquistas"][String(k)] = true
	return r


## Dia do calendário (no fuso do aparelho) de um horário unix.
static func dia_de(unix: int, fuso_min: int) -> int:
	return floori(float(unix + fuso_min * 60) / 86400.0)


# ------------------------------------------------------------------ presente da semana

## Dá para abrir o envelope hoje? Perder um dia só pausa: o próximo envelope continua o mesmo.
static func presente_pronto(r: Dictionary, hoje: int) -> bool:
	return int(r["presente"]["ultimo"]) != hoje


static func presente_do_dia(dados: Dictionary, dia: int) -> Dictionary:
	for p: Variant in dados.get("presente", []):
		if int((p as Dictionary).get("dia", 0)) == dia:
			return p
	return {"dia": dia, "tipo": "figurinhas", "qtd": 5}


## Marca o envelope de hoje como aberto e devolve o que veio nele. Vazio se já abriu hoje.
static func pegar_presente(dados: Dictionary, r: Dictionary, hoje: int) -> Dictionary:
	if not presente_pronto(r, hoje):
		return {}
	var dia := int(r["presente"]["dia"])
	var p := presente_do_dia(dados, dia)
	r["presente"]["ultimo"] = hoje
	r["presente"]["dia"] = dia % 7 + 1
	return p


## Prêmio em cachê: minutos da produção atual, com um piso para o começo do jogo.
static func premio_cache(minutos: float, producao_s: float, minimo: float) -> float:
	return maxf(minimo, roundf(producao_s * 60.0 * minutos))


# ------------------------------------------------------------------ missões do dia

## Sorteia as missões do dia se ainda não sorteou hoje. `liberadas` são os ids que já
## fazem sentido para o jogador (sem racha antes do primeiro racha, sem contratar antes da loja).
## O sorteio usa o dia como semente: fechar e abrir o jogo não troca as missões.
static func preparar_missoes(dados: Dictionary, r: Dictionary, hoje: int, contagem: Dictionary, liberadas: Array) -> bool:
	if int(r["missoes"]["dia"]) == hoje and not (r["missoes"]["lista"] as Array).is_empty():
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(hoje * 7919 + 17)
	var pool: Array = []
	for m: Variant in dados.get("missoes", []):
		if String((m as Dictionary).get("id", "")) in liberadas:
			pool.append(m)
	var n := mini(int(dados.get("missoes_por_dia", 3)), pool.size())
	var lista: Array = []
	for i in n:
		var k := rng.randi_range(0, pool.size() - 1)
		var m: Dictionary = pool[k]
		pool.remove_at(k)
		var metas: Array = m.get("metas", [10])
		var meta := int(metas[rng.randi_range(0, metas.size() - 1)])
		var ev := String(m.get("evento", ""))
		lista.append({"id": String(m["id"]), "evento": ev, "meta": meta, "inicio": int(contagem.get(ev, 0)), "pego": false})
	r["missoes"] = {"dia": hoje, "lista": lista, "bonus": false}
	return true


static func progresso_missao(m: Dictionary, contagem: Dictionary) -> int:
	return clampi(int(contagem.get(String(m["evento"]), 0)) - int(m["inicio"]), 0, int(m["meta"]))


static func missao_pronta(m: Dictionary, contagem: Dictionary) -> bool:
	return not bool(m["pego"]) and progresso_missao(m, contagem) >= int(m["meta"])


## Resgata a missão `i`. Devolve as figurinhas ganhas (0 se ainda não dava).
static func pegar_missao(dados: Dictionary, r: Dictionary, i: int, contagem: Dictionary) -> int:
	var lista: Array = r["missoes"]["lista"]
	if i < 0 or i >= lista.size() or not missao_pronta(lista[i], contagem):
		return 0
	lista[i]["pego"] = true
	return int(dados.get("missao_figurinhas", 5))


static func bonus_pronto(r: Dictionary) -> bool:
	var lista: Array = r["missoes"]["lista"]
	if lista.is_empty() or bool(r["missoes"]["bonus"]):
		return false
	for m: Dictionary in lista:
		if not bool(m["pego"]):
			return false
	return true


static func pegar_bonus(dados: Dictionary, r: Dictionary) -> int:
	if not bonus_pronto(r):
		return 0
	r["missoes"]["bonus"] = true
	return int(dados.get("missoes_bonus_figurinhas", 10))


static func texto_missao(dados: Dictionary, m: Dictionary) -> String:
	for d: Variant in dados.get("missoes", []):
		var dd: Dictionary = d
		if String(dd.get("id", "")) == String(m["id"]):
			var meta := int(m["meta"])
			var t := String(dd.get("texto_plural", dd.get("texto", "%d"))) if meta > 1 else String(dd.get("texto", "%d"))
			return t % meta
	return String(m["id"])


# ------------------------------------------------------------------ baú do vestiário

static func bau_pronto(r: Dictionary, agora: int) -> bool:
	return agora >= int(r["bau"]["pronto_em"])


static func bau_falta(r: Dictionary, agora: int) -> int:
	return maxi(0, int(r["bau"]["pronto_em"]) - agora)


## Abre o baú (se pronto) e liga o cronômetro do próximo. Devolve false se ainda não dava.
static func abrir_bau(r: Dictionary, agora: int, horas: float) -> bool:
	if not bau_pronto(r, agora):
		return false
	r["bau"]["pronto_em"] = agora + int(horas * 3600.0)
	return true


# ------------------------------------------------------------------ conquistas

static func progresso_conquista(c: Dictionary, contagem: Dictionary) -> int:
	return mini(int(contagem.get(String(c.get("evento", "")), 0)), int(c.get("meta", 1)))


static func conquista_pronta(r: Dictionary, c: Dictionary, contagem: Dictionary) -> bool:
	return not r["conquistas"].has(String(c["id"])) and progresso_conquista(c, contagem) >= int(c.get("meta", 1))


static func resgatar_conquista(r: Dictionary, c: Dictionary, contagem: Dictionary) -> int:
	if not conquista_pronta(r, c, contagem):
		return 0
	r["conquistas"][String(c["id"])] = true
	return int(c.get("figurinhas", 5))


static func conquistas_prontas(dados: Dictionary, r: Dictionary, contagem: Dictionary) -> int:
	var n := 0
	for c: Variant in dados.get("conquistas", []):
		if conquista_pronta(r, c, contagem):
			n += 1
	return n


# ------------------------------------------------------------------ notificações

## Encaixa os avisos no dia de quem joga: nada de madrugada (antes de `hora_inicio` vai para
## essa hora; depois de `hora_fim` vai para a manhã seguinte), um de cada tipo e no máximo
## `max_por_dia` por dia. `pedidos`: [{"tipo", "em": segundos a partir de agora}].
## `hora_agora`: hora local de agora (0 a 24, com fração). Devolve a lista ajustada, por ordem.
static func agendar(pedidos: Array, hora_agora: float, cfg: Dictionary) -> Array:
	var h0 := float(cfg.get("hora_inicio", 9))
	var h1 := float(cfg.get("hora_fim", 22))
	var maximo := int(cfg.get("max_por_dia", 2))
	var ordem := pedidos.duplicate()
	ordem.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["em"]) < float(b["em"]))
	var vistos := {}
	var por_dia := {}
	var saida: Array = []
	for p: Dictionary in ordem:
		var tipo := String(p["tipo"])
		if vistos.has(tipo):
			continue
		var abs_s := hora_agora * 3600.0 + float(p["em"])
		var dia := floori(abs_s / 86400.0)
		var hora := fmod(abs_s, 86400.0) / 3600.0
		if hora < h0:
			abs_s = dia * 86400.0 + h0 * 3600.0
		elif hora >= h1:
			dia += 1
			abs_s = dia * 86400.0 + h0 * 3600.0
		while int(por_dia.get(dia, 0)) >= maximo:
			dia += 1
			abs_s = dia * 86400.0 + h0 * 3600.0
		por_dia[dia] = int(por_dia.get(dia, 0)) + 1
		vistos[tipo] = true
		saida.append({"tipo": tipo, "em": abs_s - hora_agora * 3600.0})
	saida.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["em"]) < float(b["em"]))
	return saida
