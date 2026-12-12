class_name Aviso
extends Node2D
## Aviso numa tira de fita crepe colada na tela, escrito a caneta (Kalam).

const FONTE := preload("res://art/fontes/Kalam-Bold.ttf")

var _fita: Sprite2D
var _rotulo: Label
var _tw: Tween


func _ready() -> void:
	visible = false
	_fita = GameData.sprite("fita")
	_fita.offset = -Vector2(300, 52)
	add_child(_fita)
	_rotulo = RotuloSeguro.new()
	_rotulo.tam_base = 36
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo.add_theme_font_override("font", FONTE)
	_rotulo.add_theme_font_size_override("font_size", 36)
	_rotulo.add_theme_color_override("font_color", Color("#1d0f07"))
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo.size = Vector2(560, 90)
	_rotulo.position = Vector2(-280, -47)
	Texto.quebrar(_rotulo, 90.0)
	add_child(_rotulo)


func mostrar(texto: String, segundos: float = 2.4) -> void:
	_rotulo.text = texto
	var linhas := 1 if texto.length() < 30 else 2
	_rotulo.add_theme_font_size_override("font_size", 36 if linhas == 1 else 30)
	_fita.scale = Vector2(1.0, 1.0 if linhas == 1 else 1.25)
	visible = true
	rotation = deg_to_rad(randf_range(-3.0, 3.0))
	scale = Vector2(0.6, 0.6)
	modulate.a = 1.0
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_interval(segundos)
	_tw.tween_property(self, "modulate:a", 0.0, 0.3)
	_tw.tween_callback(func() -> void: visible = false)
