class_name Bolinha
extends Node2D
## Bolinha de poder que um boleiro deixa no campo. Um toque ativa o poder;
## se ninguém tocar, ela pisca e some.

var tipo: String = "dobro"
var dura: float = 15.0

var _corpo: Sprite2D
var _t := 0.0
var _pega := false


func _ready() -> void:
	_corpo = GameData.sprite("poder_" + tipo)
	add_child(_corpo)
	_corpo.scale = Vector2.ZERO
	var tw := _corpo.create_tween()
	tw.tween_property(_corpo, "scale", Vector2.ONE * 1.15, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_corpo, "scale", Vector2.ONE, 0.12)


func area_toque() -> Rect2:
	return Rect2(position + Vector2(-60, -110), Vector2(120, 130))


func _process(delta: float) -> void:
	if _pega:
		return
	_t += delta
	_corpo.position = Vector2(0, -52 - absf(sin(_t * 3.2)) * 18.0)
	if _t > dura - 3.0:
		_corpo.visible = fmod(_t, 0.3) < 0.18
	if _t >= dura:
		queue_free()
	queue_redraw()


## Toque: some voando para o lugar do poder no alto do campo.
func pegar(para: Vector2) -> bool:
	if _pega:
		return false
	_pega = true
	_corpo.visible = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position", para + Vector2(0, 52), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_corpo, "scale", Vector2.ONE * 0.6, 0.35)
	tw.chain().tween_callback(queue_free)
	queue_redraw()
	return true


func _draw() -> void:
	if _pega:
		return
	var k := 1.0 - absf(sin(_t * 3.2)) * 0.3
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 30.0 * k, Color(0.165, 0.063, 0.02, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
