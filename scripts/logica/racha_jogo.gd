class_name RachaJogo
extends RefCounted
## Regras do racha novo (etapa 8), sem tela: convites, força dos times, janelas dos lances,
## roteiro da partida, prêmios e o Campeonato do Bairro. Quem desenha e joga é a RachaTela;
## o estado fica em Estado.racha (um Dictionary simples, para salvar fácil).

const RODADAS: Array[String] = ["Quartas", "Semifinal", "Final"]


## Estado novo do racha.
static func novo() -> Dictionary:
	return {"convites": [], "t_convite": -1.0, "campeonato": {}, "dia_vitoria": -1, "torcida_ate": 0,
		"historico": {}, "v": 0, "e": 0, "d": 0, "gols_pro": 0, "gols_contra": 0, "seguidas": 0}


## Completa um estado salvo com o que faltar (saves antigos ou versões futuras).
static func limpar(d: Variant) -> Dictionary:
	var r := novo()
	if d is Dictionary:
		for k: Variant in (d as Dictionary):
			if r.has(k):
				r[k] = (d as Dictionary)[k]
	if not (r["convites"] is Array):
		r["convites"] = []
	if not (r["historico"] is Dictionary):
		r["historico"] = {}
	if not (r["campeonato"] is Dictionary):
		r["campeonato"] = {}
	return r


# ------------------------------------------------------------------ convites

## Passa `delta` segundos de jogo. Devolve true quando chega um convite novo.
## O relógio só anda com o racha liberado e com vaga para guardar convite (cabem `max_convites`).
static func tique(r: Dictionary, delta: float, liberado: bool, cfg: Dictionary) -> bool:
	if not liberado:
		return false
	if float(r["t_convite"]) < 0.0:
		r["t_convite"] = float(cfg.get("primeiro_s", 45.0))
	if (r["convites"] as Array).size() >= int(cfg.get("max_convites", 3)):
		return false
	r["t_convite"] = float(r["t_convite"]) - delta
	if float(r["t_convite"]) <= 0.0:
		r["t_convite"] = float(cfg.get("convite_s", 600.0))
		return true
	return false


## Guarda o convite do `rival`. Revanche toma o lugar de um convite comum se não couber.
static func adicionar_convite(r: Dictionary, rival: String, revanche: bool, cfg: Dictionary) -> void:
	var lista: Array = r["convites"]
	for c: Dictionary in lista:
		if String(c["rival"]) == rival:
			c["revanche"] = bool(c["revanche"]) or revanche
			return
	if lista.size() >= int(cfg.get("max_convites", 3)):
		if not revanche:
			return
		for i in lista.size():
			if not bool(lista[i]["revanche"]):
				lista.remove_at(i)
				break
		if lista.size() >= int(cfg.get("max_convites", 3)):
			return
	lista.append({"rival": rival, "revanche": revanche})


## Usa o convite `i` (devolve o convite, ou vazio).
static func usar_convite(r: Dictionary, i: int) -> Dictionary:
	var lista: Array = r["convites"]
	if i < 0 or i >= lista.size():
		return {}
	var c: Dictionary = lista[i]
	lista.remove_at(i)
	return c


## Sorteia o rival do próximo convite: não repete quem já está guardado nem o último que veio.
static func sortear_rival(r: Dictionary, nomes: Array, rng: RandomNumberGenerator, ultimo: String) -> String:
	var livres: Array = []
	for n: Variant in nomes:
		var tem := false
		for c: Dictionary in r["convites"]:
			if String(c["rival"]) == String(n):
				tem = true
		if not tem and String(n) != ultimo:
			livres.append(String(n))
	if livres.is_empty():
		livres = nomes.duplicate()
	if livres.is_empty():
		return ""
	return String(livres[rng.randi() % livres.size()])


# ------------------------------------------------------------------ força e janelas

## Nível médio dos 5 que entram em campo.
static func media(tiers: Array) -> float:
	if tiers.is_empty():
		return 1.0
	var s := 0.0
	for t: Variant in tiers:
		s += float(t)
	return s / tiers.size()


## Os 5 do racha: os melhores níveis do campo (em ordem, do melhor pro pior). Faltando gente,
## completa com moleques do primeiro nível do mundo.
static func escalar(tiers: Array, primeiro: int, n: int = 5) -> Array:
	var t := tiers.duplicate()
	t.sort()
	t.reverse()
	var out: Array = t.slice(0, n)
	while out.size() < n:
		out.append(primeiro)
	return out


## Nível do time rival: perto do nosso, um pouco mais forte a cada rodada do campeonato.
static func nivel_rival(nossa: float, rodada: int, faixa: Array, rng: RandomNumberGenerator) -> int:
	var base := roundi(nossa) + (rodada if rodada >= 0 else rng.randi_range(-1, 1))
	return clampi(base, int(faixa[0]), int(faixa[1]))


## Quanto a diferença de nível mexe nas janelas (1 = times iguais).
static func fator(nossa: float, deles: float, cfg: Dictionary) -> float:
	return clampf(1.0 + float(cfg.get("fator_nivel", 0.08)) * (nossa - deles), 0.6, 1.6)


## Janela de tempo (s) do gesto: "passe", "drible" ou "defesa". Treino e o jeito do rival mexem.
static func janela(tipo: String, f: float, treino: int, jeito: Dictionary, cfg: Dictionary) -> float:
	var base := float(cfg.get(tipo + "_s", 1.0))
	var por_treino := 0.08 if tipo == "defesa" else 0.06
	return base * f * (1.0 + por_treino * treino) * float(jeito.get(tipo, 1.0))


## Quanto do gol o goleiro deles cobre (0 = nada, 1 = tudo), medido do meio até a trave.
static func cobre(f: float, treino_chute: int, jeito: Dictionary, cfg: Dictionary) -> float:
	var c := float(cfg.get("cobre_base", 0.42)) / f - 0.03 * treino_chute + float(jeito.get("cobre", 0.0))
	return clampf(c, 0.15, 0.75)


## Resultado do chute: `mira` vai de -1 (trave esquerda) a 1 (trave direita); `goleiro` é onde
## está o meio do goleiro na hora do chute, na mesma escala.
static func julgar_chute(mira: float, goleiro: float, alcance: float) -> String:
	if absf(mira) > 1.0:
		return "fora"
	if absf(mira - goleiro) <= alcance:
		return "defendeu"
	return "gol"


## Gesto feito `erro` segundos depois da hora certa, numa janela de `jan` s: vale?
static func no_tempo(erro: float, jan: float, folga_antes: float = 0.05) -> bool:
	return erro >= -folga_antes and erro <= jan


# ------------------------------------------------------------------ roteiro

## Os lances decisivos da partida, em ordem: [{"lado": "ataque"/"defesa", "jogada", "minuto"}].
## Quem é mais forte ataca mais vezes; o jeito do rival escolhe que jogada aparece mais.
static func roteiro(rng: RandomNumberGenerator, f: float, jeito: Dictionary, cfg: Dictionary) -> Array:
	var n := rng.randi_range(int(cfg.get("lances_min", 3)), int(cfg.get("lances_max", 5)))
	var p := clampf(0.5 + (f - 1.0) * 0.6 + float(jeito.get("ataque", 0.0)), 0.3, 0.7)
	var ataques := clampi(roundi(n * p), 1, n - 1)
	var lados: Array = []
	for i in n:
		lados.append("ataque" if i < ataques else "defesa")
	_embaralhar(lados, rng)
	var pesos: Dictionary = jeito.get("pesos", {"passe": 1, "drible": 1, "chute": 1})
	var minutos: Array = []
	var dur := int(cfg.get("minutos", 20))
	var passo := float(dur - 2) / n
	for i in n:
		minutos.append(clampi(1 + int(passo * i + rng.randf_range(0.6, passo - 0.4)), 1, dur - 1))
	var out: Array = []
	for i in n:
		var j := "chute"
		if lados[i] == "ataque":
			j = _sortear_peso(pesos, rng)
		else:
			j = "defesa"
		out.append({"lado": lados[i], "jogada": j, "minuto": int(minutos[i])})
	return out


static func _sortear_peso(pesos: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k: Variant in pesos:
		total += float(pesos[k])
	var x := rng.randf() * total
	for k: Variant in pesos:
		x -= float(pesos[k])
		if x <= 0.0:
			return String(k)
	return "chute"


static func _embaralhar(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


## Pênaltis: depois de `cobradas` cobranças de cada lado (mesmo número), já tem vencedor?
## 3 para cada; empatou, vai uma a uma. Devolve "nos", "eles" ou "".
static func penaltis_decidiu(nos: int, eles: int, cobradas_nos: int, cobradas_eles: int) -> String:
	var faltam_nos := maxi(0, 3 - cobradas_nos)
	var faltam_eles := maxi(0, 3 - cobradas_eles)
	if cobradas_nos <= 3 and cobradas_eles <= 3:
		if nos > eles + faltam_eles:
			return "nos"
		if eles > nos + faltam_nos:
			return "eles"
		if cobradas_nos < 3 or cobradas_eles < 3:
			return ""
	if cobradas_nos == cobradas_eles and nos != eles:
		return "nos" if nos > eles else "eles"
	return ""


# ------------------------------------------------------------------ prêmios

## O que o racha paga. `prod_s` é o cachê por segundo do campo inteiro.
## {"cache", "figurinhas", "torcida_s", "primeira"}.
static func premio(r: Dictionary, venceu: bool, revanche: bool, prod_s: float, hoje: int, cfg: Dictionary) -> Dictionary:
	var minutos := float(cfg.get("premio_min", 3.0)) if venceu else float(cfg.get("consolo_min", 0.5))
	if venceu and revanche:
		minutos *= float(cfg.get("revanche_mult", 2.0))
	var primeira := venceu and int(r["dia_vitoria"]) != hoje
	return {"cache": prod_s * 60.0 * minutos,
		"figurinhas": int(cfg.get("primeira_do_dia", 10)) if primeira else 0,
		"torcida_s": float(cfg.get("torcida_min", 10.0)) * 60.0 if venceu else 0.0,
		"primeira": primeira}


## Anota o resultado no estado (placar, sequência, dia da vitória, revanche, torcida).
static func registrar(r: Dictionary, rival: String, nos: int, eles: int, venceu: bool, hoje: int, agora: int, pr: Dictionary, cfg: Dictionary, guarda_revanche: bool = true) -> void:
	r["gols_pro"] = int(r["gols_pro"]) + nos
	r["gols_contra"] = int(r["gols_contra"]) + eles
	if venceu:
		r["v"] = int(r["v"]) + 1
		r["seguidas"] = int(r["seguidas"]) + 1
		r["dia_vitoria"] = hoje
		r["torcida_ate"] = maxi(int(r["torcida_ate"]), agora) + int(pr.get("torcida_s", 0.0))
	else:
		r["d"] = int(r["d"]) + 1
		r["seguidas"] = 0
		if guarda_revanche:
			adicionar_convite(r, rival, true, cfg)
	(r["historico"] as Dictionary)[rival] = {"nos": nos, "eles": eles}


## Segundos que faltam da Torcida inflamada.
static func torcida_falta(r: Dictionary, agora: int) -> int:
	return maxi(0, int(r["torcida_ate"]) - agora)


# ------------------------------------------------------------------ Campeonato do Bairro

## Semana do ano a partir do dia (dias contados desde 1/1/1970, uma quinta): começa na segunda.
static func semana_de(dia: int) -> int:
	return floori((dia + 3) / 7.0)


## Tabela nova da semana: 8 times em mata-mata, o seu é o primeiro da chave. Os jogos dos
## outros já vêm sorteados (sempre os mesmos na mesma semana).
static func campeonato_novo(semana: int, rivais: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bairro_%d" % semana)
	var pool := rivais.duplicate()
	_embaralhar(pool, rng)
	while pool.size() < 7:
		pool.append(pool[pool.size() % maxi(1, rivais.size())] if not pool.is_empty() else "Rua de Cima FC")
	var chave: Array = ["Você"] + pool.slice(0, 7)
	var w23 := String(chave[2 + rng.randi_range(0, 1)])
	var w45 := String(chave[4 + rng.randi_range(0, 1)])
	var w67 := String(chave[6 + rng.randi_range(0, 1)])
	var finalista := w45 if rng.randf() < 0.5 else w67
	return {"semana": semana, "chave": chave, "adversarios": [chave[1], w23, finalista],
		"outros": [w23, w45, w67], "rodada": 0, "fora": false, "campeao": false}


## A tabela da semana (cria se mudou a semana).
static func campeonato(r: Dictionary, semana: int, rivais: Array) -> Dictionary:
	var c: Dictionary = r["campeonato"]
	if c.is_empty() or int(c.get("semana", -1)) != semana:
		c = campeonato_novo(semana, rivais)
		r["campeonato"] = c
	return c


## Dá para jogar o campeonato agora? (não caiu e não é campeão)
static func campeonato_aberto(c: Dictionary) -> bool:
	return not c.is_empty() and not bool(c["fora"]) and not bool(c["campeao"])


static func adversario(c: Dictionary) -> String:
	if not campeonato_aberto(c):
		return ""
	return String((c["adversarios"] as Array)[int(c["rodada"])])


## Registra o jogo do campeonato. Devolve true se acabou de ser campeão.
static func campeonato_jogou(c: Dictionary, venceu: bool) -> bool:
	if not campeonato_aberto(c):
		return false
	if not venceu:
		c["fora"] = true
		return false
	c["rodada"] = int(c["rodada"]) + 1
	if int(c["rodada"]) >= RODADAS.size():
		c["campeao"] = true
		return true
	return false
