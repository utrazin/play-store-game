class_name MoedaChao
extends Node2D
## Moeda que um boleiro deixa cair no chão. Toque para pegar; some se ninguém pegar.

signal pega(moeda: MoedaChao)

var valor: float = 1.0
var dura: float = 10.0

var _sp: Sprite2D
var _t: float = 0.0
var _pegou := false
const FRAMES: Array[int] = [0, 1, 2, 3, 2, 1]


func _ready() -> void:
	_sp = GameData.sprite("moeda_0")
	_sp.scale = Vector2.ONE * 0.9
	add_child(_sp)
	# pulinho ao cair
	_sp.position = Vector2(0, -60)
	var tw := create_tween()
	tw.tween_property(_sp, "position", Vector2(0, -22), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Segundos desde que caiu (o gandula olha isso).
func idade() -> float:
	return _t


func area_toque() -> Rect2:
	return Rect2(position + Vector2(-48, -72), Vector2(96, 96))


func _process(delta: float) -> void:
	if _pegou:
		return
	_t += delta
	var i := int(_t * 9.0) % FRAMES.size()
	GameData.aplicar(_sp, "moeda_%d" % FRAMES[i])
	_sp.flip_h = i >= 3
	if _t > dura - 2.0:
		visible = int(_t * 8.0) % 2 == 0
	if _t >= dura:
		queue_free()


func pegar() -> bool:
	if _pegou:
		return false
	_pegou = true
	visible = true
	queue_redraw()
	pega.emit(self)
	return true


func voar_para(destino: Vector2) -> void:
	var tw := create_tween().set_parallel(true)
	var meio := (position + destino) * 0.5 + Vector2(0, -180)
	var ini := position
	tw.tween_method(func(t: float) -> void:
		position = ini.lerp(meio, t).lerp(meio.lerp(destino, t), t), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_sp, "scale", Vector2.ONE * 0.6, 0.55)
	tw.chain().tween_callback(queue_free)


func _draw() -> void:
	if not _pegou:
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 20.0, Color(0.165, 0.063, 0.02, 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
