class_name Cachorro
extends Node2D
## O vira-lata que atravessa o campo de vez em quando. Só enfeite (e late se tocar).

signal saiu

var vel := 170.0
var direcao := 1.0
var _sp: Sprite2D
var _t := 0.0
var _parado := 0.0


func _ready() -> void:
	_sp = GameData.sprite("cachorro")
	_sp.flip_h = direcao < 0.0
	add_child(_sp)


func area_toque() -> Rect2:
	return Rect2(position + Vector2(-70, -90), Vector2(140, 110))


func latir() -> void:
	_parado = 0.7
	var tw := _sp.create_tween()
	tw.tween_property(_sp, "position:y", -26.0, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sp, "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	_t += delta
	if _parado > 0.0:
		_parado -= delta
		GameData.aplicar(_sp, "cachorro")
		return
	position.x += vel * direcao * delta
	GameData.aplicar(_sp, "cachorro" if int(_t * 7.0) % 2 == 0 else "cachorro_passo")
	_sp.position.y = -absf(sin(_t * 11.0)) * 5.0
	if position.x < -160.0 or position.x > 1240.0:
		saiu.emit()
		queue_free()
