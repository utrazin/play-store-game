class_name Poeira
extends Node2D
## Nuvem de poeira de barro + anel de impacto, para a fusão e a chegada de um boleiro.

var cor := Color("#e8b58a")
var forte := true
var _bolas: Array[Dictionary] = []
var _t := 0.0
const DURA := 0.6


func _ready() -> void:
	var n := 12 if forte else 7
	for i in n:
		var a := TAU * i / n + randf_range(-0.2, 0.2)
		_bolas.append({"dir": Vector2(cos(a), sin(a) * 0.45), "v": randf_range(140, 260) * (1.0 if forte else 0.6),
			"r": randf_range(14, 26) * (1.0 if forte else 0.7)})


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURA:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var f := _t / DURA
	var e := 1.0 - pow(1.0 - f, 3.0)
	if forte:
		# anel de impacto no chão
		var r := 30.0 + e * 150.0
		var pts := PackedVector2Array()
		for i in 41:
			var a := TAU * i / 40.0
			pts.append(Vector2(cos(a) * r, sin(a) * r * 0.34))
		draw_polyline(pts, Color(1, 0.95, 0.85, (1.0 - f) * 0.9), 10.0 * (1.0 - f) + 2.0, true)
		# flash branco no começo
		if f < 0.25:
			draw_circle(Vector2(0, -100), 120.0 * (1.0 - f * 4.0), Color(1, 1, 1, 0.55 * (1.0 - f * 4.0)))
	for b: Dictionary in _bolas:
		var p: Vector2 = b["dir"] * float(b["v"]) * e + Vector2(0, -30.0 * e)
		var rr: float = float(b["r"]) * (0.6 + e * 0.8)
		draw_circle(p, rr + 3.0, Color(0.11, 0.06, 0.03, 0.35 * (1.0 - f)))
		draw_circle(p, rr, Color(cor, 0.85 * (1.0 - f)))
