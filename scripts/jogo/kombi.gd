class_name Kombi
extends Node2D
## A Kombi do Seu Zé, o olheiro. Enche a buzina sozinha; cada toque acelera.
## Quando a buzina enche e tem vaga, solta um boleiro pela porta.
## A posição do nó é o chão debaixo da Kombi (o campo ordena por y).

signal soltou(tier: int, porta: Vector2)
signal lotado

const PORTA := Vector2(-4, 32)     # onde a próxima bola espera, relativo ao nó

var progresso: float = 0.0
## A cena diz se cabe mais um boleiro.
var tem_vaga: Callable = func() -> bool: return true

var _corpo: Sprite2D
var _bola: Sprite2D
var _buzina: Sprite2D
var _dica: Node2D
var _t := 0.0
var _cheio := false
var _t_balao := 0.0


func _ready() -> void:
	_corpo = GameData.sprite("kombi")
	add_child(_corpo)
	_bola = GameData.sprite("bola")
	_bola.position = PORTA
	_bola.scale = Vector2.ONE * 1.1
	add_child(_bola)


## A buzina e a dica ficam numa camada de cima (para os boleiros não taparem).
func montar_balao(camada: Node2D) -> void:
	_buzina = GameData.sprite("bibi_0")
	_buzina.position = position + Vector2(169, -336)
	camada.add_child(_buzina)
	_dica = Node2D.new()
	camada.add_child(_dica)
	var branco := Color.WHITE
	_dica.add_child(Texto.rotulo("toque pra", Texto.KALAM, 30, branco, position + Vector2(86, -358), Texto.Ancora.FIM, 10))
	_dica.add_child(Texto.rotulo("acelerar", Texto.KALAM, 30, branco, position + Vector2(86, -324), Texto.Ancora.FIM, 10))
	_dica.visible = Estado.toques_kombi < 3


func area_toque() -> Rect2:
	return Rect2(position + Vector2(-290, -430), Vector2(540, 470))


func _process(delta: float) -> void:
	_t += delta
	if not _cheio:
		progresso += delta / maxf(0.3, Estado.intervalo_spawn())
	if progresso >= 1.0:
		progresso = 1.0
		if tem_vaga.call():
			_cheio = false
			_soltar()
		elif not _cheio:
			_cheio = true
			lotado.emit()
	elif _cheio and tem_vaga.call():
		_cheio = false
	Estado.spawn_progresso = progresso
	_atualizar_buzina(delta)
	# a bola da porta balança mais quando está quase saindo
	var agito := 1.0 + progresso * 3.0
	_bola.position = PORTA + Vector2(sin(_t * 9.0 * agito) * progresso * 4.0, 0)
	_bola.rotation = sin(_t * 6.0) * 0.2 * progresso
	queue_redraw()


func _atualizar_buzina(delta: float) -> void:
	if _buzina == null:
		return
	var n := clampi(int(floor(progresso * 8.0 + 0.001)), 0, 8)
	GameData.aplicar(_buzina, "bibi_%d" % n)
	_t_balao = maxf(0.0, _t_balao - delta)
	var s := 1.0 + _t_balao * 0.8
	if _cheio:
		s *= 1.0 + 0.05 * sin(_t * 12.0)
	_buzina.scale = Vector2(s, s)
	_buzina.rotation = sin(_t * 40.0) * _t_balao * 0.6


## Toque na Kombi: acelera a buzina. Devolve false se o campo está cheio.
func tocar() -> bool:
	Estado.toques_kombi += 1
	if _dica and _dica.visible and Estado.toques_kombi >= 3:
		var tw := _dica.create_tween()
		tw.tween_property(_dica, "modulate:a", 0.0, 0.4)
		tw.tween_callback(func() -> void: _dica.visible = false)
	_t_balao = 0.25
	var tw2 := _corpo.create_tween()
	tw2.tween_property(_corpo, "scale", Vector2(1.04, 0.95), 0.05)
	tw2.tween_property(_corpo, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _cheio:
		_tremer()
		return false
	progresso = minf(1.0, progresso + float(GameData.bal("toque_kombi_avanco", 0.125)))
	return true


func _tremer() -> void:
	var tw := _corpo.create_tween()
	for i in 4:
		tw.tween_property(_corpo, "position:x", 8.0 if i % 2 == 0 else -8.0, 0.04)
	tw.tween_property(_corpo, "position:x", 0.0, 0.04)


func _soltar() -> void:
	progresso = 0.0
	_t_balao = 0.3
	soltou.emit(Estado.tier_spawn(), position + PORTA)
	_bola.scale = Vector2.ZERO
	var tw := _bola.create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(_bola, "scale", Vector2.ONE * 1.1, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	# sombra da bola e risquinhos de movimento na porta, como no mockup
	draw_set_transform(PORTA + Vector2(0, 20), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 22.0, Color(0.165, 0.063, 0.02, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var a := 0.4 + 0.4 * progresso
	draw_arc(Vector2(55, 40), 28.0, deg_to_rad(200), deg_to_rad(290), 8, Color(1, 1, 1, a), 5.0, true)
	draw_arc(Vector2(50, 66), 26.0, deg_to_rad(210), deg_to_rad(300), 8, Color(1, 1, 1, a * 0.75), 5.0, true)
