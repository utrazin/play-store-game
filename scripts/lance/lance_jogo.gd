class_name LanceJogo
extends RefCounted
## Um lance do racha, sem desenho: quem está onde, a bola andando no caminho que o dedo
## desenhou, zagueiro cortando, goleiro pulando, e no fim as estrelas.
## A tela só lê isso e desenha. `eventos` avisa a tela do que aconteceu (som, efeito).

enum Fase { MIRANDO, BOLA, FIM }

const GRAVIDADE := 22.0
const RAPIDO_PASSE_ALTO := 2300.0   # traço mais rápido que isso (px/s) = passe por cima

var fase: Dictionary
var estado := Fase.MIRANDO
## Nossos: {"pos", "acao", "t_acao", "passo"} (o 0 começa com a bola).
var nos: Array[Dictionary] = []
## Zagueiros: {"pos", "casa", "reacao", "vel", "acao", "t_acao", "passo", "pulado", "perto"}.
var zagueiros: Array[Dictionary] = []
var goleiro := {}
var dono := 0
var bola := Vector3.ZERO
var giro := 0.0
var caminho := PackedVector3Array()
var total := 0.0
var s := 0.0
var vel := 0.0
var tipo := ""
var alto := false
var alvo := -1
var resultado := ""
var toques := 0
var passes := 0
var estilos: Array[String] = []
var eventos: Array[Dictionary] = []
var t := 0.0
var t_fim := 0.0
var cruz := {}
var rede := Vector2.ZERO
var rede_forca := 0.0
var _seguir := false
var _livre := false
var _v := Vector3.ZERO
var _na_poca := false


func _init(fase_: Dictionary) -> void:
	fase = fase_
	var v: Array = fase.get("voce", [0.0, 14.0])
	nos.append(_atleta(Vector3(float(v[0]), 0.0, float(v[1]))))
	for p in fase.get("parceiros", []):
		nos.append(_atleta(Vector3(float(p[0]), 0.0, float(p[1]))))
	var zaga: Dictionary = fase.get("zaga", {})
	for z in fase.get("zagueiros", []):
		var a := _atleta(Vector3(float(z[0]), 0.0, float(z[1])))
		a["casa"] = a["pos"]
		a["reacao"] = float(zaga.get("reacao", 0.2))
		a["vel"] = float(zaga.get("vel", 4.2))
		a["espera"] = 0.0
		a["pulado"] = false
		a["perto"] = false
		zagueiros.append(a)
	var g: Dictionary = fase.get("goleiro", {})
	goleiro = {"pos": Vector3(0.0, 0.0, 0.55), "reacao": float(g.get("reacao", 0.35)), "vel": float(g.get("vel", 4.2)),
		"espera": 0.0, "alvo": Vector2.ZERO, "mergulho": 0.0, "mergulhou": false, "lado": 1.0, "acao": "", "t_acao": 0.0,
		"passo": 0.0}
	bola = _pe(nos[0]["pos"])


func _atleta(p: Vector3) -> Dictionary:
	return {"pos": p, "acao": "", "t_acao": 0.0, "passo": 0.0}


## Onde a bola fica parada no pé de quem tem a bola (um pouco à frente).
func _pe(p: Vector3) -> Vector3:
	return p + Vector3(0.12, 0.0, -0.45)


# ------------------------------------------------------------------ o dedo

## Posição na tela de cada parceiro que pode receber (Vector2.INF para quem não pode).
func alvos_na_tela() -> Array:
	var r := []
	for i in nos.size():
		r.append(Vector2.INF if i == dono else LanceFisica.tela(nos[i]["pos"]))
	return r


## O que esse traço faria se soltasse agora (para a tela mostrar enquanto desenha).
func prever(traco: PackedVector2Array) -> Dictionary:
	return LanceFisica.classificar(traco, alvos_na_tela())


## Solta o traço: a bola sai. Devolve o tipo ("chute", "passe", "conduzir") ou "" se não valeu.
func soltar(traco: PackedVector2Array, segundos: float) -> String:
	if estado != Fase.MIRANDO:
		return ""
	var c := prever(traco)
	var tp := String(c.get("tipo", ""))
	if tp == "":
		return ""
	var rap := LanceFisica.rapidez(traco, segundos)
	var inicio := bola
	tipo = tp
	alto = false
	match tp:
		"chute":
			caminho = LanceFisica.caminho_chute(traco, inicio)
			vel = clampf(19.0 + rap / 220.0, 21.0, 30.0)
			cruz = LanceFisica.cruzamento(caminho)
			_goleiro_le()
		"passe":
			alvo = int(c["alvo"])
			alto = rap > RAPIDO_PASSE_ALTO
			caminho = LanceFisica.caminho_passe(traco, inicio, _pe(nos[alvo]["pos"]), alto)
			vel = 14.5 if alto else 17.5
			passes += 1
		"conduzir":
			caminho = LanceFisica.caminho_conduzir(traco, inicio)
			vel = 6.6
	total = LanceFisica.comprimento3(caminho)
	s = 0.0
	toques += 1
	estado = Fase.BOLA
	var quem: Dictionary = nos[dono]
	quem["acao"] = "corre" if tp == "conduzir" else "chuta"
	quem["t_acao"] = 0.3
	for z in zagueiros:
		# bola por cima engana: o zagueiro fica olhando ela subir
		z["espera"] = float(z["reacao"]) + (0.3 if alto else 0.0)
		z["perto"] = false
	eventos.append({"tipo": tp, "pos": inicio, "alto": alto})
	return tp


# ------------------------------------------------------------------ o tempo

func passo(dt: float) -> void:
	t += dt
	for a in nos + zagueiros + [goleiro]:
		a["t_acao"] = maxf(0.0, float(a["t_acao"]) - dt)
		if float(a["t_acao"]) <= 0.0 and String(a["acao"]) in ["chuta", "corre", "domina"]:
			a["acao"] = ""
	match estado:
		Fase.MIRANDO:
			_ajeitar(dt)
		Fase.BOLA:
			_rolar(dt)
		Fase.FIM:
			t_fim += dt
			if _seguir:
				_seguir_caminho(dt)
	if _livre:
		_bola_solta(dt)
	rede_forca = maxf(0.0, rede_forca - dt * 1.6)


## Parado, todo mundo se ajeita: zagueiro chega um pouco em quem tem a bola, goleiro acompanha.
func _ajeitar(dt: float) -> void:
	var dono_p: Vector3 = nos[dono]["pos"]
	for z in zagueiros:
		var casa: Vector3 = z["casa"]
		var quer := casa + (dono_p - casa) * 0.12
		_andar(z, quer, 1.4, dt)
	var g := goleiro
	var gp: Vector3 = g["pos"]
	gp.x = move_toward(gp.x, clampf(dono_p.x * 0.3, -2.0, 2.0), 2.2 * dt)
	g["pos"] = gp
	bola = _pe(dono_p)


func _rolar(dt: float) -> void:
	var fator := 1.0
	if bola.y < 0.2 and _dentro_da_poca(bola):
		fator = 0.45
		if not _na_poca:
			_na_poca = true
			eventos.append({"tipo": "poca", "pos": bola})
	else:
		_na_poca = false
	var antes := bola
	s += vel * dt * fator
	bola = LanceFisica.ponto_em(caminho, minf(s, total))
	giro += antes.distance_to(bola) * 2.4
	if tipo == "conduzir":
		var quem: Dictionary = nos[dono]
		var p := LanceFisica.ponto_em(caminho, maxf(0.0, s - 0.5))
		quem["passo"] = float(quem["passo"]) + Vector2(p.x, p.z).distance_to(Vector2(quem["pos"].x, quem["pos"].z))
		quem["pos"] = p
		quem["acao"] = "corre"
		quem["t_acao"] = 0.1
	if tipo == "passe" and alvo >= 0:
		# quem vai receber dá uma chegadinha na bola
		var rec: Dictionary = nos[alvo]
		var falta := total - s
		if falta < 3.0:
			rec["acao"] = "domina"
			rec["t_acao"] = 0.25
	for z in zagueiros:
		if _zagueiro(z, dt):
			return
	if tipo == "chute":
		_goleiro(dt)
		if bool(cruz.get("cruza", false)) and s >= float(cruz["s"]):
			_decidir_chute()
			return
	if s >= total:
		match tipo:
			"passe":
				dono = alvo
				nos[dono]["acao"] = "domina"
				nos[dono]["t_acao"] = 0.3
				bola = _pe(nos[dono]["pos"])
				estado = Fase.MIRANDO
				eventos.append({"tipo": "dominio", "pos": bola})
			"conduzir":
				nos[dono]["pos"] = LanceFisica.ponto_em(caminho, maxf(0.0, total - 0.45))
				bola = _pe(nos[dono]["pos"])
				estado = Fase.MIRANDO
				eventos.append({"tipo": "parou", "pos": bola})
			_:
				_acabar("fora")


## Zagueiro vai na bola. Devolve true se cortou.
func _zagueiro(z: Dictionary, dt: float) -> bool:
	var zp: Vector3 = z["pos"]
	var d := Vector2(zp.x, zp.z).distance_to(Vector2(bola.x, bola.z))
	z["espera"] = float(z["espera"]) - dt
	if float(z["espera"]) <= 0.0:
		var quer := _onde_cortar(zp)
		if tipo == "conduzir" and d < 4.5:
			quer = bola
		if Vector2(quer.x, quer.z).distance_to(Vector2(zp.x, zp.z)) < 4.0:
			_andar(z, quer, float(z["vel"]), dt)
		zp = z["pos"]
		d = Vector2(zp.x, zp.z).distance_to(Vector2(bola.x, bola.z))
		if d < 1.7 and bola.y < LanceFisica.ALTURA_ZAG and String(z["acao"]) == "":
			z["acao"] = "carrinho"
			z["t_acao"] = 0.45
	var alcance := LanceFisica.ALCANCE_ZAG * (0.85 if tipo == "conduzir" else 1.0)
	if d < alcance and bola.y < LanceFisica.ALTURA_ZAG:
		_cortou(z)
		return true
	if d < 1.4 and bola.y >= LanceFisica.ALTURA_ZAG and not bool(z["pulado"]):
		z["pulado"] = true
		_estilo("chapeu")
		eventos.append({"tipo": "chapeu", "pos": bola})
	if tipo == "conduzir":
		if d < 1.6:
			z["perto"] = true
		elif bool(z["perto"]) and d > 2.3:
			z["perto"] = false
			_estilo("drible")
			eventos.append({"tipo": "drible", "pos": bola})
	return false


## O ponto do resto do caminho mais perto do zagueiro (e que ele ainda alcança baixo).
func _onde_cortar(zp: Vector3) -> Vector3:
	var melhor := bola
	var dm := INF
	var olha := s
	while olha < minf(total, s + 9.0):
		var p := LanceFisica.ponto_em(caminho, olha)
		if p.y < LanceFisica.ALTURA_ZAG:
			var d := Vector2(p.x, p.z).distance_to(Vector2(zp.x, zp.z))
			if d < dm:
				dm = d
				melhor = p
		olha += 0.4
	melhor.y = 0.0
	return melhor


func _andar(a: Dictionary, para: Vector3, v: float, dt: float) -> void:
	var p: Vector3 = a["pos"]
	var novo := p.move_toward(Vector3(para.x, 0.0, para.z), v * dt)
	a["passo"] = float(a["passo"]) + p.distance_to(novo)
	a["pos"] = novo


func _cortou(z: Dictionary) -> void:
	z["acao"] = "carrinho"
	z["t_acao"] = 0.6
	var zp: Vector3 = z["pos"]
	var lado := signf(bola.x - zp.x)
	if lado == 0.0:
		lado = 1.0
	_v = Vector3(lado * 3.5, 3.0, 7.5)
	_livre = true
	eventos.append({"tipo": "corte", "pos": bola})
	_acabar("roubou" if tipo == "conduzir" else "cortou")


# ------------------------------------------------------------------ goleiro

func _goleiro_le() -> void:
	var g := goleiro
	var gx := float(cruz.get("x", 0.0))
	var gy := float(cruz.get("y", 0.0))
	if not bool(cruz.get("cruza", false)):
		gx = 0.0
	g["alvo"] = Vector2(gx, gy)
	var engano := clampf(LanceFisica.curva(caminho, float(cruz.get("s", INF))) * 0.06, 0.0, 0.22)
	if LanceFisica.altura_max(caminho, float(cruz.get("s", INF))) > 4.0:
		engano += 0.12
	g["espera"] = float(g["reacao"]) + engano
	g["mergulhou"] = false
	g["mergulho"] = 0.0


func _goleiro(dt: float) -> void:
	var g := goleiro
	g["espera"] = float(g["espera"]) - dt
	if float(g["espera"]) > 0.0:
		return
	var alvo_x := clampf((g["alvo"] as Vector2).x, -LanceFisica.GOL_MEIA - 0.6, LanceFisica.GOL_MEIA + 0.6)
	var gp: Vector3 = g["pos"]
	var falta := (float(cruz.get("s", total)) - s) / maxf(1.0, vel)
	if not bool(g["mergulhou"]) and falta < 0.32 and absf(alvo_x - gp.x) > 0.7:
		g["mergulhou"] = true
		g["lado"] = signf(alvo_x - gp.x)
		g["acao"] = "mergulho"
		g["t_acao"] = 1.6
		eventos.append({"tipo": "mergulho", "pos": gp})
	var v := float(g["vel"]) * (1.3 if bool(g["mergulhou"]) else 1.0)
	var antes := gp.x
	gp.x = move_toward(gp.x, alvo_x, v * dt)
	g["passo"] = float(g["passo"]) + absf(gp.x - antes)
	g["pos"] = gp
	if bool(g["mergulhou"]):
		g["mergulho"] = minf(1.0, float(g["mergulho"]) + dt * 4.5)


## O goleiro alcança a bola que chega em (x, y) na linha?
func goleiro_pega(x: float, y: float) -> bool:
	var g := goleiro
	var gx := (g["pos"] as Vector3).x
	var dx := absf(x - gx)
	var m := float(g["mergulho"])
	if dx <= 0.55 and y <= 2.6:
		return true
	return dx <= 0.55 + 1.35 * m and y <= 2.25


func _decidir_chute() -> void:
	var x := float(cruz["x"])
	var y := float(cruz["y"])
	var r := LanceFisica.na_linha(x, y)
	if r == "gol" and goleiro_pega(x, y):
		r = "defesa"
	match r:
		"gol":
			rede = Vector2(x, y)
			if absf(x) > 3.2 and y > 1.7:
				_estilo("angulo")
			if LanceFisica.curva(caminho, float(cruz["s"])) > 1.3:
				_estilo("curva")
			if LanceFisica.altura_max(caminho, float(cruz["s"])) > 3.6:
				_estilo("cobertura")
			if no_pneu(x, y):
				_estilo("pneu")
				eventos.append({"tipo": "pneu", "pos": Vector3(x, y, 0.0)})
			_seguir = true
			eventos.append({"tipo": "gol", "pos": bola})
		"defesa":
			var g := goleiro
			g["acao"] = "defendeu" if not bool(g["mergulhou"]) else "mergulho"
			g["t_acao"] = 1.6
			_v = Vector3(signf(x - (g["pos"] as Vector3).x + 0.001) * 5.0, 3.5, 7.0)
			_livre = true
			eventos.append({"tipo": "defesa", "pos": bola})
		"trave":
			_v = Vector3(-signf(x) * 2.5, 1.5, 9.0)
			_livre = true
			eventos.append({"tipo": "trave", "pos": bola})
		_:
			_seguir = true
			eventos.append({"tipo": "fora", "pos": bola})
	_acabar(r)


func _acabar(r: String) -> void:
	resultado = r
	estado = Fase.FIM
	t_fim = 0.0


func _seguir_caminho(dt: float) -> void:
	s += vel * dt * 0.8
	bola = LanceFisica.ponto_em(caminho, minf(s, total))
	if resultado == "gol" and bola.z <= -LanceFisica.FUNDO_REDE * 0.8:
		_seguir = false
		rede_forca = 1.0
		_v = Vector3(0.0, 0.0, 0.6)
		_livre = true
		eventos.append({"tipo": "rede", "pos": bola})
	elif s >= total:
		_seguir = false


func _bola_solta(dt: float) -> void:
	_v.y -= GRAVIDADE * dt
	bola += _v * dt
	giro += _v.length() * dt * 2.0
	if bola.y < 0.0:
		bola.y = 0.0
		if absf(_v.y) > 1.5:
			eventos.append({"tipo": "quique", "pos": bola})
		_v.y = -_v.y * 0.45
		_v.x *= 0.82
		_v.z *= 0.82
	if resultado == "gol" and bola.z < -LanceFisica.FUNDO_REDE:
		bola.z = -LanceFisica.FUNDO_REDE
		_v.z = 0.0
	if _v.length() < 0.3 and bola.y <= 0.01:
		_livre = false


func _dentro_da_poca(p: Vector3) -> bool:
	var r: Array = fase.get("poca", [])
	if r.size() < 4:
		return false
	return p.x >= float(r[0]) and p.x <= float(r[2]) and p.z >= float(r[1]) and p.z <= float(r[3])


# ------------------------------------------------------------------ estrelas

func _estilo(nome: String) -> void:
	if not nome in estilos:
		estilos.append(nome)


## A Peneira pendura um pneu no gol: a bola passou por dentro dele?
func no_pneu(x: float, y: float) -> bool:
	var p: Array = fase.get("pneu", [])
	if p.size() < 3:
		return false
	return Vector2(x, y).distance_to(Vector2(float(p[0]), float(p[1]))) <= float(p[2])


## Pontos da bola na Peneira: gol vale 1, gol no pneu vale mais 2 e cada estilo mais 1.
func pontos_peneira() -> int:
	if resultado != "gol":
		return 0
	var n := 1
	for st in estilos:
		n += 2 if st == "pneu" else 1
	return n


func objetivo_ok() -> bool:
	if resultado != "gol":
		return false
	var o: Dictionary = fase.get("objetivo", {})
	match String(o.get("tipo", "")):
		"toques":
			return toques <= int(o.get("max", 1))
		"passes":
			return passes >= int(o.get("min", 1))
		"estilo":
			return String(o.get("estilo", "")) in estilos
	return true


## [gol, objetivo da fase, gol bonito (dois lances de estilo)].
func estrelas() -> Array[bool]:
	var gol := resultado == "gol"
	return [gol, objetivo_ok(), gol and estilos.size() >= 2]


func quantas_estrelas() -> int:
	var n := 0
	for e in estrelas():
		if e:
			n += 1
	return n


## A tela pega os eventos novos e esvazia a lista.
func tirar_eventos() -> Array[Dictionary]:
	var r := eventos.duplicate()
	eventos.clear()
	return r


## Lance sorteado do dia: mesmo dia, mesmo lance (a semente é o dia).
static func desafio_do_dia(dia: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = dia * 7919 + 17
	var rivais := ["Vila Esperança", "Paysandu do Brejo", "Estrela do Norte", "Grêmio da Laje", "Santa Cruz do Beco",
		"Bangu da Feira", "Unidos da Caixa d'Água", "Atlético Terrão"]
	var voce := [snappedf(r.randf_range(-1.5, 1.5), 0.1), snappedf(r.randf_range(13.5, 15.5), 0.1)]
	var parceiros := []
	var n_parc := r.randi_range(0, 2)
	var lados := [-1.0, 1.0]
	if r.randf() < 0.5:
		lados.reverse()
	for k in n_parc:
		parceiros.append([snappedf(lados[k] * r.randf_range(2.4, 3.4), 0.1), snappedf(r.randf_range(7.0, 11.0), 0.1)])
	var zagueiros := []
	var tentativas := 0
	var n_zag := r.randi_range(2, 4)
	while zagueiros.size() < n_zag and tentativas < 200:
		tentativas += 1
		var z := Vector2(r.randf_range(-3.0, 3.0), r.randf_range(5.0, 11.5))
		var ok := z.distance_to(Vector2(voce[0], voce[1])) > 3.0
		for p in parceiros:
			ok = ok and z.distance_to(Vector2(p[0], p[1])) > 1.9
		for o in zagueiros:
			ok = ok and z.distance_to(Vector2(o[0], o[1])) > 1.5
		if ok:
			zagueiros.append([snappedf(z.x, 0.1), snappedf(z.y, 0.1)])
	var objetivos := [{"tipo": "toques", "max": 1 if parceiros.is_empty() else 2, "texto": "Gol com no máximo %d toque%s" % [
			1 if parceiros.is_empty() else 2, "" if parceiros.is_empty() else "s"]},
		{"tipo": "estilo", "estilo": "curva", "texto": "Gol com curva"},
		{"tipo": "estilo", "estilo": "angulo", "texto": "Gol no ângulo"}]
	if not parceiros.is_empty():
		objetivos.append({"tipo": "passes", "min": 1, "texto": "Gol depois de um passe"})
		objetivos.append({"tipo": "estilo", "estilo": "chapeu", "texto": "Bola por cima de um zagueiro"})
	var f := {
		"id": "dia",
		"nome": "Desafio do dia",
		"rival": rivais[r.randi() % rivais.size()],
		"fala": "Todo dia tem um lance novo. Amanhã é outro.",
		"voce": voce,
		"parceiros": parceiros,
		"zagueiros": zagueiros,
		"zaga": {"reacao": snappedf(r.randf_range(0.18, 0.26), 0.01), "vel": snappedf(r.randf_range(3.8, 4.5), 0.1)},
		"goleiro": {"reacao": snappedf(r.randf_range(0.3, 0.36), 0.01), "vel": snappedf(r.randf_range(4.2, 4.6), 0.1)},
		"objetivo": objetivos[r.randi() % objetivos.size()],
		"dica": [],
		"cores": [["#2a7bd8", "#ffffff"], ["#111111", "#ffd23f"], ["#7a2bd8", "#ffffff"], ["#e87d1e", "#1d1d1d"]][r.randi() % 4],
	}
	if r.randf() < 0.4:
		var px := r.randf_range(-3.0, 1.5)
		var pz := r.randf_range(6.0, 11.0)
		f["poca"] = [snappedf(px, 0.1), snappedf(pz, 0.1), snappedf(px + r.randf_range(2.0, 3.2), 0.1), snappedf(pz + r.randf_range(1.8, 3.0), 0.1)]
	return f


## Os pontos do pneu na boca do gol (x, altura): cantos de cima, cantos de baixo, meia altura.
const PNEUS := [[-3.2, 2.15], [3.2, 2.15], [-3.3, 0.75], [3.3, 0.75], [-1.7, 2.3], [1.7, 2.3]]


## Uma bola da Peneira do olheiro. `k` é a bola (0 a 4): cada uma fica mais difícil.
## `mundo` deixa o goleiro mais esperto. Bola 3 tem barreira parada; bolas 1 e 4, marcação.
static func bola_peneira(k: int, rng: RandomNumberGenerator, mundo: int = 1) -> Dictionary:
	var dif := clampf(k * 0.25 + (mundo - 1) * 0.2, 0.0, 1.6)
	var lado := -1.0 if rng.randf() < 0.5 else 1.0
	var voce := [snappedf(lado * rng.randf_range(0.0, 2.6), 0.1), snappedf(rng.randf_range(13.0, 15.5 + k * 0.6), 0.1)]
	var p: Array = PNEUS[rng.randi() % PNEUS.size()]
	var raio := maxf(0.62, 0.9 - k * 0.06)
	var zagueiros := []
	var zaga := {"reacao": snappedf(0.3 - dif * 0.05, 0.01), "vel": snappedf(3.6 + dif * 0.5, 0.1)}
	var nome := "Chute livre"
	var fala := "Pneu pendurado no gol. Bota a bola lá dentro!"
	match k:
		1, 4:
			nome = "Com marcação" if k == 1 else "Última bola"
			fala = "Tem gente no caminho. Desenha a curva por fora."
			var zx := float(voce[0]) * 0.4 + rng.randf_range(-1.2, 1.2)
			zagueiros.append([snappedf(zx, 0.1), snappedf(float(voce[1]) - rng.randf_range(4.5, 6.0), 0.1)])
			if k == 4:
				zagueiros.append([snappedf(clampf(zx + (1.6 if zx < 0.0 else -1.6), -3.0, 3.0), 0.1), snappedf(rng.randf_range(4.5, 6.5), 0.1)])
		3:
			nome = "Falta com barreira"
			fala = "Barreira de três. Por cima ou com curva."
			var bz := float(voce[1]) - 6.5
			var bx := float(voce[0]) * (bz / float(voce[1]))
			for d in [-0.55, 0.0, 0.55]:
				zagueiros.append([snappedf(bx + d, 0.05), snappedf(bz, 0.1)])
			zaga = {"reacao": 9.0, "vel": 0.0}
		2:
			nome = "No ângulo"
			p = PNEUS[rng.randi() % 2]
			fala = "Agora o pneu tá no ângulo. Capricha."
	return {
		"id": "peneira_%d" % k,
		"nome": nome,
		"fala": fala,
		"voce": voce,
		"parceiros": [],
		"zagueiros": zagueiros,
		"zaga": zaga,
		"goleiro": {"reacao": snappedf(0.44 - dif * 0.07, 0.01), "vel": snappedf(3.9 + dif * 0.45, 0.1)},
		"objetivo": {"tipo": "estilo", "estilo": "pneu", "texto": "Gol dentro do pneu"},
		"dica": [],
		"pneu": [float(p[0]), float(p[1]), snappedf(raio, 0.01)],
		"cores": ["#e8e2d0", "#2a5fa8"],
	}


static func carregar_fases() -> Array:
	var f := FileAccess.open("res://data/lances.json", FileAccess.READ)
	if f == null:
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		return (d as Dictionary).get("racha", [])
	return []
