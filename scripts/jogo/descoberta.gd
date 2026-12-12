class_name Descoberta
extends Node2D
## Efeito de boleiro novo: a tela escurece, o boleiro cresce no meio com uma aura
## girando, e a faixa mostra o nome e o nível. Dura uns 2 s; um toque pula.
## Se vierem dois de uma vez, mostra um depois do outro.

signal terminou

const DURACAO := 2.0
const CENTRO_Y := 0.47           # fração da altura da tela

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false

var _fila: Array[int] = []
var _t := 0.0
var _escuro := 0.0
var _boleiro: Sprite2D
var _faixa: Node2D
var _titulo: Label
var _nome: Label
var _nivel: Label
var _tw: Tween


func _ready() -> void:
	visible = false
	_boleiro = Sprite2D.new()
	_boleiro.centered = false
	add_child(_boleiro)
	_faixa = Node2D.new()
	_faixa.draw.connect(_desenhar_faixa)
	add_child(_faixa)
	_titulo = Texto.rotulo("NOVO BOLEIRO!", Texto.LUCKIEST, 66, Color("#ffd23f"), Vector2(0, -92), Texto.Ancora.MEIO, 14, Texto.TINTA, 900.0)
	_faixa.add_child(_titulo)
	_nome = Texto.rotulo("", Texto.BOWLBY, 50, Texto.CREME, Vector2(0, 14), Texto.Ancora.MEIO, 10, Texto.TINTA, 640.0)
	_faixa.add_child(_nome)
	_nivel = Texto.rotulo("", Texto.KALAM, 34, Texto.CREME, Vector2(0, 66), Texto.Ancora.MEIO, 8, Texto.TINTA, 640.0)
	_faixa.add_child(_nivel)


func mostrar(tier: int) -> void:
	if tier in _fila:
		return
	_fila.append(tier)
	if not ativo:
		_proximo()


func _proximo() -> void:
	if _fila.is_empty():
		ativo = false
		visible = false
		terminou.emit()
		return
	var tier: int = _fila.pop_front()
	ativo = true
	visible = true
	_t = 0.0
	var j := GameData.jogador_por_tier(tier)
	var nome_sp := "jogadores/%s_celebrate_d" % String(j.get("id", "leo_pele"))
	GameData.aplicar(_boleiro, nome_sp)
	var c := Vector2(area_tela.get_center().x, area_tela.position.y + area_tela.size.y * CENTRO_Y)
	_boleiro.position = c + Vector2(0, 150)
	_faixa.position = c + Vector2(0, 300)
	_nome.text = GameData.nome_exibido(j)
	_nivel.text = ("nível %d  ·  camisa %d" % [tier, int(j["numero"])]) if j.has("numero") else "nível %d" % tier
	if _tw:
		_tw.kill()
	_escuro = 0.0
	_boleiro.scale = Vector2.ONE * 0.9
	_boleiro.modulate = Color(3, 3, 3, 1)
	_faixa.scale = Vector2(0.2, 0.2)
	_faixa.modulate.a = 0.0
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "_escuro", 1.0, 0.15)
	_tw.tween_property(_boleiro, "scale", Vector2.ONE * 1.6, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_boleiro, "modulate", Color.WHITE, 0.3)
	_tw.tween_property(_faixa, "scale", Vector2.ONE, 0.3).set_delay(0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_faixa, "modulate:a", 1.0, 0.12).set_delay(0.15)
	Juice.som("descoberta")
	Juice.vibrar(60, 0.6)
	Faiscas.soltar(self, c + Vector2(0, -120), Faiscas.Tipo.CONFETE, 26, 1.1)
	# some nos últimos 0,3 s
	_tw.tween_property(self, "_escuro", 0.0, 0.3).set_delay(DURACAO - 0.3)
	_tw.tween_property(_boleiro, "modulate:a", 0.0, 0.3).set_delay(DURACAO - 0.3)
	_tw.tween_property(_faixa, "modulate:a", 0.0, 0.3).set_delay(DURACAO - 0.3)
	_tw.chain().tween_callback(_proximo)


## Um toque durante o efeito pula para o fim.
func pular() -> void:
	if not ativo:
		return
	if _tw:
		_tw.kill()
	_proximo()


func _process(delta: float) -> void:
	if not ativo:
		return
	_t += delta
	_boleiro.rotation = sin(_t * 6.0) * 0.04
	queue_redraw()
	_faixa.queue_redraw()


func _draw() -> void:
	if not ativo:
		return
	draw_rect(area_tela, Color(0.06, 0.02, 0.0, 0.6 * _escuro), true)
	var c := _boleiro.position + Vector2(0, -190 * _boleiro.scale.y * 0.5)
	var a := _escuro * _boleiro.modulate.a
	# raios amarelos girando atrás do boleiro
	var n := 14
	for i in n:
		var ang := _t * 0.9 + TAU * i / n
		var p1 := c + Vector2.from_angle(ang - 0.09) * 520.0
		var p2 := c + Vector2.from_angle(ang + 0.09) * 520.0
		draw_colored_polygon(PackedVector2Array([c, p1, p2]), Color(1.0, 0.85, 0.25, 0.22 * a))
	# aura
	for k in 4:
		var r := 150.0 + k * 40.0 + sin(_t * 5.0) * 8.0
		draw_circle(c, r, Color(1.0, 0.86, 0.3, 0.09 * a))
	draw_set_transform(_boleiro.position + Vector2(0, 4), 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, 100.0, Color(0, 0, 0, 0.35 * a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _desenhar_faixa() -> void:
	# fita vermelha atrás do nome, com as pontas cortadas
	var w := maxf(420.0, _nome.get_theme_font("font").get_string_size(_nome.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x + 120.0)
	w = minf(w, 700.0)
	var h := 96.0
	var y0 := -42.0
	var pts := PackedVector2Array([Vector2(-w / 2 - 40, y0), Vector2(w / 2 + 40, y0 - 8), Vector2(w / 2 + 10, y0 + h / 2 - 4),
		Vector2(w / 2 + 40, y0 + h - 8), Vector2(-w / 2 - 40, y0 + h), Vector2(-w / 2 - 10, y0 + h / 2)])
	var sombra := PackedVector2Array()
	for p in pts:
		sombra.append(p + Vector2(6, 9))
	_faixa.draw_colored_polygon(sombra, Color(0, 0, 0, 0.4))
	_faixa.draw_colored_polygon(pts, Color("#e4002b"))
	var fecha := pts.duplicate()
	fecha.append(pts[0])
	_faixa.draw_polyline(fecha, Texto.TINTA, 6.0, true)
