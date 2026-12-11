class_name Caixote
extends Node2D
## Caixote de feira que a Kombi solta no campo. Um toque abre; se ninguém tocar,
## abre sozinho depois de um tempo. A posição é o meio do fundo (o campo ordena por y).
## Ocupa vaga na tábua, como um boleiro.

signal abriu(caixote: Caixote)

const ESCALA := 0.82

var tier: int = 1
var peneira := false
## 0 comum, 1 com sorte (um nível acima), 2 sorte dupla.
var sorte: int = 0
var aberto := false
## O da Peneira não abre sozinho: espera o toque, que começa o teste do Seu Zé.
var em_teste := false

var _corpo: Sprite2D
var _t := 0.0
var _espera := 8.0
var _pousou := false


func configurar(info: Dictionary) -> void:
	tier = int(info.get("tier", 1))
	peneira = bool(info.get("peneira", false))
	sorte = int(info.get("sorte", 0))


func nome_sprite() -> String:
	if peneira:
		return "caixote_peneira"
	match sorte:
		1:
			return "caixote_sorte"
		2:
			return "caixote_dupla"
	return "caixote_comum"


func _ready() -> void:
	_corpo = GameData.sprite(nome_sprite())
	_corpo.scale = Vector2.ONE * ESCALA
	add_child(_corpo)
	_espera = float(GameData.bal("caixote_abre_sozinho_s", 8.0))
	_t = randf() * 3.0


## Caixote que já estava no campo (save carregado).
func ja_no_chao() -> void:
	_pousou = true


## O caixote chega pelo alto, num arco a partir da porta da Kombi.
func chegar(de: Vector2) -> void:
	var destino := position
	position = de
	_corpo.scale = Vector2.ONE * ESCALA * 0.5
	var meio := (de + destino) * 0.5 + Vector2(0, -230)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(t: float) -> void:
		position = de.lerp(meio, t).lerp(meio.lerp(destino, t), t), 0.0, 1.0, 0.45)
	tw.tween_property(_corpo, "scale", Vector2.ONE * ESCALA, 0.45)
	tw.tween_property(_corpo, "rotation", TAU * (1.0 if randf() < 0.5 else -1.0), 0.45)
	tw.chain().tween_callback(func() -> void:
		_corpo.rotation = 0.0
		_pousou = true
		Juice.som("caixote_cai", randf_range(0.92, 1.08))
		Juice.vibrar(10, 0.2)
		Faiscas.soltar(get_parent(), position + Vector2(0, -4), Faiscas.Tipo.CAL, 8, 1.0, Color("#e9d3a6"))
		_quicar())


func _quicar() -> void:
	var tw := _corpo.create_tween()
	tw.tween_property(_corpo, "scale", Vector2(1.2, 0.78) * ESCALA, 0.06)
	tw.tween_property(_corpo, "scale", Vector2.ONE * ESCALA, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func area_toque() -> Rect2:
	return Rect2(position + Vector2(-80, -150), Vector2(160, 170))


func _process(delta: float) -> void:
	if aberto or not _pousou:
		return
	_t += delta
	# chacoalha de vez em quando, mais forte se tem sorte dentro
	var ciclo := fmod(_t, 2.2)
	var forca := 0.05 + 0.03 * sorte + (0.06 if peneira else 0.0)
	_corpo.rotation = sin(ciclo * 30.0) * forca if ciclo < 0.35 and not em_teste else 0.0
	if not peneira and _t >= _espera + 3.0:
		abrir()
	if sorte > 0 or peneira:
		queue_redraw()


## Pode ser chamado pelo toque ou pelo tempo. Emite `abriu` uma vez.
func abrir() -> void:
	if aberto:
		return
	aberto = true
	_corpo.rotation = 0.0
	var tw := create_tween()
	tw.tween_property(_corpo, "scale", Vector2(1.18, 0.8) * ESCALA, 0.07)
	tw.tween_callback(func() -> void:
		_estilhacar()
		abriu.emit(self)
		queue_free())


## Lascas de madeira voando para os lados.
func _estilhacar() -> void:
	var pai := get_parent()
	if pai == null:
		return
	for i in 6:
		var l := GameData.sprite("lasca")
		l.position = position + Vector2(randf_range(-50, 50), randf_range(-110, -30))
		l.rotation = randf() * TAU
		pai.add_child(l)
		var dir := Vector2(randf_range(-1.0, 1.0), randf_range(-1.2, -0.4)).normalized()
		var tw := l.create_tween().set_parallel(true)
		tw.tween_property(l, "position", l.position + dir * randf_range(90, 160) + Vector2(0, 60), 0.45).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "rotation", l.rotation + randf_range(-6, 6), 0.45)
		tw.tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.15)
		tw.chain().tween_callback(l.queue_free)


func _draw() -> void:
	if not _pousou or aberto:
		return
	# brilho no chão para o caixote com sorte ou da Peneira
	if sorte > 0 or peneira:
		var cor := Color("#3aa0ff") if peneira else (Color("#ffd23f") if sorte == 2 else Color("#3fbf5f"))
		var p := 0.5 + 0.5 * sin(_t * 5.0)
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 82.0 + p * 8.0, Color(cor, 0.22))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
