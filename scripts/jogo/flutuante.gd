class_name Flutuante
extends Label
## Número gordo que sobe e some (+128). Fonte Luckiest Guy com contorno, como no mockup.

const FONTE := preload("res://art/fontes/LuckiestGuy-Regular.ttf")


static func criar(texto_: String, pos: Vector2, tamanho: int = 56, cor: Color = Color("#ffe14d")) -> Flutuante:
	var f := Flutuante.new()
	f.text = texto_
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_theme_font_override("font", FONTE)
	f.add_theme_font_size_override("font_size", tamanho)
	f.add_theme_color_override("font_color", cor)
	f.add_theme_color_override("font_outline_color", Color("#1d0f07"))
	f.add_theme_constant_override("outline_size", int(tamanho * 0.32))
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.size = Vector2(520, tamanho * 1.4)
	f.pivot_offset = f.size * 0.5
	f.position = pos - f.size * 0.5
	f.rotation = deg_to_rad(randf_range(-7.0, 4.0))
	return f


func _ready() -> void:
	scale = Vector2(0.4, 0.4)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.15, 1.15), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.08)
	tw.parallel().tween_property(self, "position:y", position.y - 110.0, 0.9).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(queue_free)
