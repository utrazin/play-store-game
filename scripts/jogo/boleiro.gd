class_name Boleiro
extends Node2D
## Um jogador em campo. A posição do nó é o ponto do pé (o campo ordena por y).
## Vaga pelo campo, faz embaixadinha, comemora, e pode ser pego pelo dedo.

signal soltou_moeda(boleiro: Boleiro)

enum Modo { PARADO, ANDANDO, EMBAIXADINHA, COMEMORANDO, PEGO, ENTRANDO, FUNDINDO }

const ESCALA := 0.86
const PASSO_FPS := 9.0
const CICLO: Array[String] = ["run", "stand", "run2", "stand"]

var tier: int = 1
var id_jogador: String = "leo_pele"
var modo: Modo = Modo.PARADO
var lado: String = "d"          # "d" olhando para a direita, "e" para a esquerda
var limites: Rect2 = Rect2(90, 650, 900, 900)
var destaque: float = 0.0       # 0 = nada, 1 = par possível, 2 = em cima do par
## Áreas onde não para (a Kombi, a placa do racha). A cena atualiza.
var evitar: Array[Rect2] = []
## Está escalado no racha: some do campo, mas continua ocupando a vaga.
var no_racha := false
## Esperando a resposta de "dispensar?": ninguém mexe nele (nem o Roupeiro).
var reservado := false

## Animáveis por tween: achatamento do corpo e altura do corpo acima do chão.
var squash: Vector2 = Vector2.ONE
var elev: float = 0.0

var _corpo: Sprite2D
var _bola: Sprite2D
var _alvo: Vector2
var _vel: float = 110.0
var _t_modo: float = 0.0
var _t_proximo: float = 0.0
var _t_moeda: float = 0.0
var _t_passo: float = 0.0
var _t_toque: float = 0.0
var _pose_atual: String = ""
var _pulso: float = 0.0
var _bob: float = 0.0            # sobe e desce do passo, do pulinho...
var _respira: float = 0.0
var _inclina: float = 0.0


func configurar(t: int) -> void:
	tier = t
	var j := GameData.jogador_por_tier(t)
	id_jogador = String(j.get("id", "leo_pele"))


func _ready() -> void:
	_corpo = Sprite2D.new()
	_corpo.centered = false
	add_child(_corpo)
	_bola = GameData.sprite("bola")
	_bola.material = GameData.material_skin("bola")
	_bola.visible = false
	_bola.scale = Vector2.ONE * 0.9
	add_child(_bola)
	if lado == "":
		lado = "d"
	_pose("parado")
	_t_proximo = randf_range(0.6, 2.5)
	_t_moeda = _novo_t_moeda()
	_pulso = randf() * 10.0
	_aplicar_corpo()


func _novo_t_moeda() -> float:
	var faixa: Array = GameData.bal("moeda_chao_intervalo_s", [9.0, 14.0])
	var t := randf_range(float(faixa[0]), float(faixa[1]))
	if Estado.poder_ativo("ima"):
		t *= float(GameData.poder("ima").get("moeda_intervalo", 0.35))
	return t


## O ímã acabou de ligar: a próxima moeda cai logo.
func encurtar_moeda() -> void:
	_t_moeda = minf(_t_moeda, _novo_t_moeda())


func _pose(p: String) -> void:
	var nome := "jogadores/%s_%s_%s" % [id_jogador, p, "d" if p == "lifted" else lado]
	if nome == _pose_atual:
		return
	_pose_atual = nome
	GameData.aplicar(_corpo, nome)


## Retângulo tocável, em coordenadas do pai (o campo).
func area_toque() -> Rect2:
	return Rect2(position + Vector2(-72, -262) * ESCALA, Vector2(144, 272) * ESCALA)


func pode_interagir() -> bool:
	return not reservado and modo != Modo.FUNDINDO and modo != Modo.ENTRANDO


var _chave_desenho := Vector3(-1, -1, -1)


func _process(delta: float) -> void:
	_t_modo += delta
	_t_toque = maxf(0.0, _t_toque - delta)
	_pulso += delta
	_respira = 0.0
	match modo:
		Modo.PARADO:
			_bob = 0.0
			_respira = sin(_pulso * 3.0) * 0.014
			_inclina = 0.0
			_t_proximo -= delta
			if _t_proximo <= 0.0:
				_decidir()
		Modo.ANDANDO:
			_andar(delta)
		Modo.EMBAIXADINHA:
			_embaixadinha_anim()
		Modo.COMEMORANDO:
			_comemorar_anim()
		_:
			pass
	if modo != Modo.PEGO and modo != Modo.FUNDINDO and modo != Modo.ENTRANDO:
		_t_moeda -= delta
		if _t_moeda <= 0.0:
			_t_moeda = _novo_t_moeda()
			soltou_moeda.emit(self)
	_aplicar_corpo()
	# a sombra só muda quando ele pula/amassa ou está destacado: não redesenha à toa
	var chave := Vector3(roundf((elev + _bob) * 0.5), roundf(squash.x * 100.0), destaque)
	if destaque > 0.0 or chave != _chave_desenho:
		_chave_desenho = chave
		queue_redraw()


func _aplicar_corpo() -> void:
	_corpo.scale = Vector2(ESCALA * squash.x * (1.0 - _respira), ESCALA * squash.y * (1.0 + _respira))
	_corpo.position = Vector2(0, -elev - _bob)
	_corpo.rotation = _inclina


func _decidir() -> void:
	var r := randf()
	if r < 0.72:
		ir_para(ponto_livre())
	elif r < 0.9:
		embaixadinha(1.4)
	else:
		comemorar(1.0)


## Um ponto do campo fora das áreas a evitar (desiste depois de algumas tentativas).
func ponto_livre() -> Vector2:
	var p := position
	var reserva := position
	var tem_reserva := false
	for i in 16:
		p = Vector2(randf_range(limites.position.x, limites.end.x), randf_range(limites.position.y, limites.end.y))
		if esta_em_area_evitada(p):
			continue
		if not caminho_cruza(position, p):
			return p
		if not tem_reserva:
			reserva = p
			tem_reserva = true
	return reserva if tem_reserva else p


## O caminho reto de `a` até `b` passa por dentro de alguma área evitada?
## Quem já está dentro (a placa apareceu em cima dele) pode sair andando.
func caminho_cruza(a: Vector2, b: Vector2) -> bool:
	for r in evitar:
		if r.has_point(a):
			continue
		for i in range(1, 13):
			if r.has_point(a.lerp(b, i / 12.0)):
				return true
	return false


func esta_em_area_evitada(p: Vector2) -> bool:
	for r in evitar:
		if r.has_point(p):
			return true
	return false


## A área evitada mudou (a placa do racha apareceu): quem está dentro sai, e quem
## ia passar por dentro dela troca de destino.
func revisar_rumo() -> void:
	if modo == Modo.PEGO or modo == Modo.FUNDINDO or reservado or no_racha:
		return
	if esta_em_area_evitada(position):
		ir_para(ponto_livre())
	elif modo == Modo.ANDANDO and (esta_em_area_evitada(_alvo) or caminho_cruza(position, _alvo)):
		ir_para(ponto_livre())


func ir_para(p: Vector2) -> void:
	_alvo = p
	_vel = randf_range(95.0, 140.0)
	modo = Modo.ANDANDO
	_t_modo = 0.0


## Sai correndo (quem levanta do meio-fio e entra em campo).
func correr_para(p: Vector2) -> void:
	ir_para(p)
	_vel = 330.0


func _andar(delta: float) -> void:
	var d := _alvo - position
	if d.length() < 6.0:
		parar()
		return
	var passo := d.normalized() * _vel * delta
	if passo.length() > d.length():
		passo = d
	# não entra atrás da Kombi nem da placa do racha: se o próximo passo cai lá dentro, muda o rumo
	if not esta_em_area_evitada(position) and esta_em_area_evitada(position + passo):
		var novo := ponto_livre()
		if caminho_cruza(position, novo):
			parar()
		else:
			ir_para(novo)
		return
	position += passo
	if absf(d.x) > 4.0:
		lado = "d" if d.x > 0.0 else "e"
	_t_passo += delta
	var i := int(_t_passo * PASSO_FPS) % CICLO.size()
	_pose(CICLO[i])
	var fase := _t_passo * PASSO_FPS * PI * 0.5
	_bob = absf(sin(fase)) * 7.0
	_inclina = deg_to_rad(3.0) * (1.0 if lado == "d" else -1.0)


func parar() -> void:
	modo = Modo.PARADO
	_t_modo = 0.0
	_t_proximo = randf_range(1.2, 3.8)
	_inclina = 0.0
	_bob = 0.0
	_bola.visible = false
	_pose("parado")


func embaixadinha(duracao: float) -> void:
	modo = Modo.EMBAIXADINHA
	_t_modo = 0.0
	_t_proximo = duracao
	_inclina = 0.0
	_pose("juggle")
	_bola.visible = true


func _embaixadinha_anim() -> void:
	var periodo := 0.42
	var f := fmod(_t_modo, periodo) / periodo
	var alt := 4.0 * f * (1.0 - f)      # parábola 0..1..0
	var pe := Vector2(40, -48) * ESCALA
	if lado == "e":
		pe.x = -pe.x
	_bola.position = pe + Vector2(0, -alt * 160.0 * ESCALA - elev)
	_bola.rotation += 0.25
	_bob = (1.0 - alt) * 3.0
	if _t_modo >= _t_proximo:
		parar()


func comemorar(duracao: float) -> void:
	modo = Modo.COMEMORANDO
	_t_modo = 0.0
	_t_proximo = duracao
	_inclina = 0.0
	_bola.visible = false
	_pose("celebrate")


func _comemorar_anim() -> void:
	var f := fmod(_t_modo, 0.36) / 0.36
	var alt := 4.0 * f * (1.0 - f)
	_bob = alt * 26.0
	_respira = -(1.0 - alt) * 0.06
	if _t_modo >= _t_proximo:
		parar()


func _tween() -> Tween:
	return create_tween().set_parallel(false)


## Toque rápido: embaixadinha curta. Devolve false se ainda está no intervalo do toque anterior.
func tocar() -> bool:
	if not pode_interagir() or _t_toque > 0.0:
		return false
	_t_toque = 0.2
	embaixadinha(0.84)
	squash = Vector2(1.14, 0.86)
	_tween().tween_property(self, "squash", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return true


func pegar() -> void:
	modo = Modo.PEGO
	_bola.visible = false
	_bob = 0.0
	_pose("lifted")
	squash = Vector2(0.9, 1.14)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "squash", Vector2(1.06, 1.06), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "elev", 30.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Inclina seguindo o dedo enquanto está pego.
func inclinar(vel_x: float) -> void:
	_inclina = lerp_angle(_inclina, clampf(vel_x * 0.0009, -0.35, 0.35), 0.3)


func soltar() -> void:
	destaque = 0.0
	parar()
	var tw := _tween()
	tw.tween_property(self, "elev", 0.0, 0.12).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "squash", Vector2(1.16, 0.84), 0.05)
	tw.tween_property(self, "squash", Vector2.ONE, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Entrada em campo: pula de pequeno para o tamanho certo.
func entrar(comemorando: bool) -> void:
	modo = Modo.ENTRANDO
	squash = Vector2(0.2, 0.2)
	var tw := _tween()
	tw.tween_property(self, "squash", Vector2(1.12, 1.12), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "squash", Vector2.ONE, 0.12)
	tw.tween_callback(func() -> void:
		if comemorando:
			comemorar(1.4)
		else:
			parar())


## Vai até o par e some (a fusão cria o jogador novo no lugar).
func fundir_em(destino: Vector2, duracao: float) -> Tween:
	modo = Modo.FUNDINDO
	destaque = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position", destino, duracao).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "squash", Vector2(0.4, 1.3), duracao).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate", Color(3, 3, 3, 1), duracao)
	return tw


func _draw() -> void:
	# sombra no chão (fica no lugar quando o jogador sobe)
	var alt := elev + _bob
	var k := clampf(1.0 - alt / 220.0, 0.55, 1.0)
	_elipse(Vector2(0, 2), Vector2(56, 16) * ESCALA * k * squash.x, Color(0.165, 0.063, 0.02, 0.32 * k))
	if destaque > 0.0:
		var pul := 0.5 + 0.5 * sin(_pulso * 10.0)
		var forte := destaque >= 2.0
		var r := (96.0 if forte else 80.0) * ESCALA + pul * 6.0
		var cor := Color("#ffe14d")
		_elipse(Vector2(0, 2), Vector2(r * 1.25, r * 0.42), Color(cor, 0.25 if forte else 0.12))
		_anel(Vector2(0, 2), Vector2(r, r * 0.34), cor, 8.0 if forte else 5.0)


func _elipse(c: Vector2, raio: Vector2, cor: Color) -> void:
	if raio.x <= 0.0:
		return
	draw_set_transform(c, 0.0, Vector2(1.0, raio.y / raio.x))
	draw_circle(Vector2.ZERO, raio.x, cor)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _anel(c: Vector2, raio: Vector2, cor: Color, largura: float) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * raio.x, sin(a) * raio.y))
	draw_polyline(pts, cor, largura, true)
