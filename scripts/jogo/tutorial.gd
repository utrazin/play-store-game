class_name Tutorial
extends Node2D
## O "como funciona" que aparece na primeira vez de cada minijogo: uma prancheta com
## páginas. Cada página tem um título, um desenho animado (feito por quem chama) e
## duas ou três linhas curtas. PRÓXIMO passa, BORA! fecha. Espaço e Enter também.
##
## Página: {"titulo": String, "linhas": Array[String], "desenho": Callable(ci, area: Rect2, t: float)}

const LARG := 900.0
const ALT := 1240.0
const COR_MADEIRA := Color("#8a5a2b")
const COR_PAPEL := Color("#f3e6c8")
const COR_LAPIS := Color("#3b2a1e")
const COR_FAIXA := Color("#b3001e")
const COR_BOTAO := Color("#2f8f3a")
## Onde fica o desenho da página (relativo ao centro da prancheta).
const AREA_DESENHO := Rect2(-380, -400, 760, 560)
const BOTAO_PULAR := Rect2(-380, 470, 280, 110)
const BOTAO_SEGUIR := Rect2(-60, 470, 440, 110)

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var pagina := 0

var _paginas: Array = []
var _resposta: Callable
var _t := 0.0
var _escuro := 0.0
var _placa: Node2D
var _desenho: Node2D
var _titulo: Label
var _linhas: Array[Label] = []
var _txt_seguir: Label
var _txt_pular: Label
var _apertado := ""
var _tw: Tween


## Celular ou tablet (toque) ou computador (mouse e teclado), para o texto certo.
static func no_toque() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## Texto curto em cima do desenho (para as páginas).
static func escrever(ci: CanvasItem, txt: String, base: Vector2, tam: int, cor: Color, fonte: Font = null, contorno: int = 0) -> void:
	var f := fonte if fonte else Texto.LUCKIEST
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	if contorno > 0:
		ci.draw_string_outline(f, base - Vector2(w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, contorno, Texto.TINTA)
	ci.draw_string(f, base - Vector2(w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _ready() -> void:
	visible = false
	_placa = Node2D.new()
	_placa.draw.connect(_desenhar_placa)
	add_child(_placa)
	_desenho = Node2D.new()
	_desenho.draw.connect(_desenhar_pagina)
	_placa.add_child(_desenho)
	_titulo = Texto.rotulo("", Texto.LUCKIEST, 62, Color("#ffd23f"), Vector2(0, -506), Texto.Ancora.MEIO, 12, Texto.TINTA, 760.0)
	_titulo.rotation = deg_to_rad(-2.0)
	_placa.add_child(_titulo)
	for i in 3:
		var l := Texto.rotulo("", Texto.KALAM, 42, COR_LAPIS, Vector2(0, 236 + i * 64), Texto.Ancora.MEIO, 0, Texto.TINTA, 800.0)
		_placa.add_child(l)
		_linhas.append(l)
	_txt_pular = Texto.rotulo("PULAR", Texto.BOWLBY, 38, Texto.CREME, BOTAO_PULAR.get_center() + Vector2(0, 14), Texto.Ancora.MEIO, 8, Texto.TINTA, 260.0)
	_placa.add_child(_txt_pular)
	_txt_seguir = Texto.rotulo("", Texto.BOWLBY, 46, Texto.CREME, BOTAO_SEGUIR.get_center() + Vector2(0, 17), Texto.Ancora.MEIO, 8, Texto.TINTA, 420.0)
	_placa.add_child(_txt_seguir)


## Mostra as páginas; `resposta` é chamada quando a pessoa fecha (BORA! ou PULAR).
func abrir(paginas: Array, resposta: Callable) -> void:
	_paginas = paginas
	_resposta = resposta
	pagina = 0
	ativo = true
	visible = true
	_t = 0.0
	_mostrar_pagina()
	_placa.position = area_tela.get_center()
	_placa.scale = Vector2.ONE * 0.6
	_placa.modulate.a = 0.0
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "_escuro", 1.0, 0.2)
	_tw.tween_property(_placa, "scale", Vector2.ONE * _escala(), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_placa, "modulate:a", 1.0, 0.15)


func _escala() -> float:
	return minf(1.0, minf(area_tela.size.x / (LARG + 60.0), area_tela.size.y / (ALT + 80.0)))


func _mostrar_pagina() -> void:
	var p: Dictionary = _paginas[pagina]
	_titulo.text = String(p.get("titulo", ""))
	var ls: Array = p.get("linhas", [])
	for i in _linhas.size():
		_linhas[i].text = String(ls[i]) if i < ls.size() else ""
	var ultima := pagina >= _paginas.size() - 1
	_txt_seguir.text = "BORA!" if ultima else "PRÓXIMO"
	_txt_pular.visible = not ultima
	_t = 0.0


## Espaço ou Enter: passa a página (ou fecha na última).
func avancar() -> void:
	if not ativo:
		return
	if pagina < _paginas.size() - 1:
		pagina += 1
		_mostrar_pagina()
	else:
		_fechar()


func tocar(p: Vector2) -> void:
	_apertado = _botao_em(p)
	_placa.queue_redraw()


func soltar(p: Vector2) -> void:
	var b := _botao_em(p)
	var era := _apertado
	_apertado = ""
	_placa.queue_redraw()
	if b == "" or b != era:
		return
	if b == "seguir":
		avancar()
	elif b == "pular":
		_fechar()


func _botao_em(p: Vector2) -> String:
	var local := (p - _placa.position) / _placa.scale.x
	if BOTAO_SEGUIR.grow(16).has_point(local):
		return "seguir"
	if _txt_pular.visible and BOTAO_PULAR.grow(16).has_point(local):
		return "pular"
	return ""


func _fechar() -> void:
	ativo = false
	var cb := _resposta
	_resposta = Callable()
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "_escuro", 0.0, 0.2)
	_tw.tween_property(_placa, "modulate:a", 0.0, 0.18)
	_tw.chain().tween_callback(func() -> void: visible = false)
	if cb.is_valid():
		cb.call()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_placa.position = area_tela.get_center()
	_desenho.queue_redraw()
	queue_redraw()


func _draw() -> void:
	draw_rect(area_tela, Color(0.08, 0.03, 0.0, 0.7 * _escuro), true)


func _desenhar_placa() -> void:
	var p := _placa
	var r := Rect2(-LARG * 0.5, -ALT * 0.5, LARG, ALT)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0, 0, 0, 0.4)
	caixa.set_corner_radius_all(34)
	p.draw_style_box(caixa, Rect2(r.position + Vector2(12, 16), r.size))
	caixa.bg_color = COR_MADEIRA
	caixa.border_color = Texto.TINTA
	caixa.set_border_width_all(6)
	p.draw_style_box(caixa, r)
	var papel := Rect2(r.position + Vector2(34, 150), Vector2(LARG - 68, ALT - 184))
	p.draw_rect(Rect2(papel.position + Vector2(4, 6), papel.size), Color(0, 0, 0, 0.18), true)
	p.draw_rect(papel, COR_PAPEL, true)
	# faixa do título
	p.draw_set_transform(Vector2(0, AREA_DESENHO.position.y - 114), deg_to_rad(-2.0), Vector2.ONE)
	p.draw_rect(Rect2(-372, -58, 744, 104), Color(0, 0, 0, 0.3), true)
	p.draw_rect(Rect2(-378, -66, 744, 104), COR_FAIXA, true)
	p.draw_rect(Rect2(-378, -66, 744, 104), Texto.TINTA, false, 5.0)
	p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# moldura do desenho
	p.draw_rect(AREA_DESENHO.grow(6), Texto.TINTA, true)
	# bolinhas das páginas
	var n := _paginas.size()
	for i in n:
		var c := Vector2((i - (n - 1) * 0.5) * 40.0, 420)
		p.draw_circle(c, 11.0, Texto.TINTA)
		p.draw_circle(c, 7.0, Color("#ffd23f") if i == pagina else COR_PAPEL)
	# botões
	_botao(p, BOTAO_SEGUIR, COR_BOTAO, _apertado == "seguir")
	if _txt_pular.visible:
		_botao(p, BOTAO_PULAR, Color("#7b6a58"), _apertado == "pular")


func _botao(p: Node2D, r: Rect2, cor: Color, apertado: bool) -> void:
	var d := Vector2(0, 6) if apertado else Vector2.ZERO
	var caixa := StyleBoxFlat.new()
	caixa.set_corner_radius_all(22)
	caixa.bg_color = Color(0, 0, 0, 0.35)
	p.draw_style_box(caixa, Rect2(r.position + Vector2(0, 10), r.size))
	caixa.bg_color = cor
	caixa.border_color = Texto.TINTA
	caixa.set_border_width_all(5)
	p.draw_style_box(caixa, Rect2(r.position + d, r.size))


func _desenhar_pagina() -> void:
	if _paginas.is_empty():
		return
	var pg: Dictionary = _paginas[pagina]
	var f: Variant = pg.get("desenho")
	if f is Callable and (f as Callable).is_valid():
		(f as Callable).call(_desenho, AREA_DESENHO, _t)
