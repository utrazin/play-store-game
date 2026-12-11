class_name Hud
extends Node2D
## Placar de madeira com plaquinhas penduradas, cofrinho da vaquinha, placa do estágio,
## tábua dos coletes (quantos em campo) e a prancheta de baixo com os 4 botões.
## Coordenadas da tela de 1080 de largura; `altura` é a altura visível.

const PLACA_X0 := 164.0
const PLACA_PASSO := 104.0
const PONTO_PASSO := 26.0
const PLACA_Y := 106.0           # prego das plaquinhas
const PLACAR_LIMITE_X := 760.0   # não invadir a vaquinha
const ROTS: Array[float] = [-3.0, 2.0, 0.0, -2.0, 3.0, -1.0]
const ROTS_COLETE: Array[float] = [-6.0, 4.0, -2.0, 5.0, -4.0, 2.0]
const TABUA := Vector2(636, 296)
const FITA_CENTRO := Vector2(896, 170)
const VACA := Vector2(900, 200)
const BOTOES: Array[Dictionary] = [
	{"id": "album", "x": 175.0},
	{"id": "upgrades", "x": 415.0},
	{"id": "estagios", "x": 665.0},
	{"id": "ajustes", "x": 905.0},
]

var altura: float = 1920.0

var _placas: Node2D
var _lista_placas: Array[Sprite2D] = []
var _escala_placas := 1.0
var _texto_placar := ""
var _fita: Node2D
var _valor_fita: Label
var _ultimo_valor_fita := ""
var _tabua: Node2D
var _num_campo: Label
var _de_max: Label
var _coletes: Node2D
var _em_campo := -1
var _vagas := -1
var _prancheta: Sprite2D
var _contador: Node2D
var _contador_txt: Label
var _contador_n := -1


func _ready() -> void:
	add_child(GameData.sprite("placar"))
	_placas = Node2D.new()
	_placas.draw.connect(_desenhar_pontos)
	add_child(_placas)
	add_child(GameData.sprite("placa_estagio"))

	_fita = Node2D.new()
	_fita.position = FITA_CENTRO
	_fita.rotation = deg_to_rad(-4.0)
	add_child(_fita)
	_valor_fita = Texto.rotulo("+0", Texto.MARKER, 46, Color("#1a6b2a"), Vector2(0, 8), Texto.Ancora.MEIO, 0, Texto.TINTA, 170.0)
	_fita.add_child(_valor_fita)

	_tabua = Node2D.new()
	_tabua.position = TABUA
	_tabua.draw.connect(_desenhar_pregos)
	add_child(_tabua)
	var tb := GameData.sprite("tabua")
	_tabua.add_child(tb)
	_num_campo = Texto.rotulo("1", Texto.BOWLBY, 78, Color("#ffd23f"), Vector2(92, 92), Texto.Ancora.MEIO, 10, Texto.TINTA, 200.0)
	_tabua.add_child(_num_campo)
	# "DE 12" grande e em caixa alta: no teste do Enzo o "de 12" a caneta sumia na madeira
	_de_max = Texto.rotulo("DE 12", Texto.BOWLBY, 40, Texto.CREME, Vector2(92, 146), Texto.Ancora.MEIO, 9, Texto.TINTA, 200.0)
	_tabua.add_child(_de_max)
	_coletes = Node2D.new()
	_tabua.add_child(_coletes)

	_prancheta = GameData.sprite("prancheta")
	add_child(_prancheta)
	_contador = Node2D.new()
	_contador.rotation = deg_to_rad(8.0)
	add_child(_contador)
	_contador.add_child(GameData.sprite("cartao_amarelo"))
	_contador_txt = Texto.rotulo("0", Texto.ANTON, 44, Texto.TINTA, Vector2(0, 16), Texto.Ancora.MEIO, 0, Texto.TINTA, 100.0)
	_contador.add_child(_contador_txt)
	posicionar(altura)


func posicionar(h: float) -> void:
	altura = h
	if _prancheta:
		_prancheta.position = Vector2(0, h - 370)
		_contador.position = Vector2(492, h - 220)


# ------------------------------------------------------------------ placar

func atualizar_placar(valor: float) -> void:
	var d := Economia.placar(valor)
	var txt := String(d["digitos"]) + "|" + String(d["sufixo"])
	if txt == _texto_placar:
		return
	var antigo := _texto_placar
	_texto_placar = txt
	var digitos := String(d["digitos"])
	var sufixo := String(d["sufixo"])
	var mesmo_formato := antigo.length() == txt.length() and not _lista_placas.is_empty()
	if mesmo_formato:
		var idx := 0
		for i in digitos.length():
			var ch := digitos[i]
			if ch == "." or ch == ",":
				continue
			var placa := _lista_placas[idx]
			idx += 1
			var rot := placa.get_child(0) as Label
			if rot.text != ch:
				rot.text = ch
				_balancar(placa)
		return
	_montar_placas(digitos, sufixo)


func _montar_placas(digitos: String, sufixo: String) -> void:
	for c in _placas.get_children():
		_placas.remove_child(c)
		c.queue_free()
	_lista_placas.clear()
	var largura := 0.0
	for ch in digitos:
		largura += PONTO_PASSO if (ch == "." or ch == ",") else PLACA_PASSO
	var fonte_suf := Texto.MARKER
	var larg_suf := 0.0
	if sufixo != "":
		larg_suf = fonte_suf.get_string_size(sufixo, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x + 18.0
	var k := minf(1.0, (PLACAR_LIMITE_X - PLACA_X0) / maxf(1.0, largura + larg_suf - 8.0))
	_placas.position = Vector2(PLACA_X0, PLACA_Y)
	_escala_placas = k
	_placas.scale = Vector2(k, k)
	var x := 0.0
	var pontos: Array = []
	var i := 0
	for ch in digitos:
		if ch == "." or ch == ",":
			pontos.append(Vector2(x + 10.0, 130.0))
			x += PONTO_PASSO
			continue
		var placa := GameData.sprite("plaquinha")
		placa.position = Vector2(x + 48.0, 0)
		placa.rotation = deg_to_rad(ROTS[i % ROTS.size()])
		placa.set_meta("rot", placa.rotation)
		placa.set_meta("t", 0)
		var r := Texto.rotulo(ch, Texto.ANTON, 104, Texto.CREME, Vector2(2, 122), Texto.Ancora.MEIO, 0, Texto.TINTA, 120.0)
		placa.add_child(r)
		_placas.add_child(placa)
		_lista_placas.append(placa)
		x += PLACA_PASSO
		i += 1
	if sufixo != "":
		var s := Texto.rotulo(sufixo, fonte_suf, 60, Color("#ffd23f"), Vector2(x + 6.0, 112.0), Texto.Ancora.INICIO, 8, Texto.TINTA, 200.0)
		_placas.add_child(s)
	_placas.set_meta("pontos", pontos)
	_placas.queue_redraw()


## Plaquinha balança quando o número muda (as que mudam toda hora não ficam tremendo).
func _balancar(placa: Sprite2D) -> void:
	var agora := Time.get_ticks_msec()
	if agora - int(placa.get_meta("t", 0)) < 450:
		return
	placa.set_meta("t", agora)
	var base := float(placa.get_meta("rot", 0.0))
	placa.rotation = base
	var tw := placa.create_tween()
	tw.tween_property(placa, "rotation", base + deg_to_rad(7.0), 0.07)
	tw.tween_property(placa, "rotation", base - deg_to_rad(4.0), 0.12)
	tw.tween_property(placa, "rotation", base, 0.18).set_trans(Tween.TRANS_SINE)


func _desenhar_pontos() -> void:
	for p: Vector2 in _placas.get_meta("pontos", []):
		_placas.draw_circle(p, 10.5, Texto.TINTA)
		_placas.draw_circle(p, 9.0, Texto.CREME)


## Pulinho no placar quando entra dinheiro de toque ou moeda.
func pulsar_placar() -> void:
	if _placas.has_meta("tw"):
		var velho: Tween = _placas.get_meta("tw")
		if velho and velho.is_valid():
			velho.kill()
	var tw := _placas.create_tween()
	_placas.set_meta("tw", tw)
	var s := Vector2(_escala_placas, _escala_placas)
	_placas.scale = s
	tw.tween_property(_placas, "scale", s * 1.06, 0.06)
	tw.tween_property(_placas, "scale", s, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func atualizar_por_segundo(v: float) -> void:
	var t := "+" + Texto.dinheiro(v)
	if t == _ultimo_valor_fita:
		return
	_ultimo_valor_fita = t
	_valor_fita.text = t
	var tam := 46 if t.length() <= 6 else 38
	_valor_fita.add_theme_font_size_override("font_size", tam)
	_valor_fita.position.y = 8 - Texto.MARKER.get_ascent(tam)


# ------------------------------------------------------------------ tábua dos coletes

func atualizar_campo(em_campo: int, vagas: int) -> void:
	if em_campo == _em_campo and vagas == _vagas:
		return
	var mudou_vagas := vagas != _vagas
	_em_campo = em_campo
	_vagas = vagas
	_num_campo.text = str(em_campo)
	_num_campo.add_theme_color_override("font_color", Color("#ff5a3c") if em_campo >= vagas else Color("#ffd23f"))
	_de_max.text = "DE %d" % vagas
	for c in _coletes.get_children():
		c.queue_free()
	for i in vagas:
		if i >= em_campo:
			continue
		var p := _prego(i, vagas)
		var col := GameData.sprite("coletes/colete_%d" % mini(i + 1, 20))
		col.position = p + Vector2(0, 2)
		col.rotation = deg_to_rad(ROTS_COLETE[_coluna(i, vagas) % 6])
		_coletes.add_child(col)
	_tabua.queue_redraw()
	if mudou_vagas:
		var tw := _tabua.create_tween()
		tw.tween_property(_tabua, "scale", Vector2(1.06, 1.06), 0.08)
		tw.tween_property(_tabua, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _por_fileira(n: int) -> int:
	return int(ceil(n / 2.0))


func _coluna(i: int, n: int) -> int:
	return i % _por_fileira(n)


func _prego(i: int, n: int) -> Vector2:
	var pf := _por_fileira(n)
	var esp := 38.0 if pf <= 1 else minf(38.0, 214.0 / float(pf - 1))
	var r := i / pf
	var c := i % pf
	return Vector2(186.0 + c * esp, 52.0 + r * 50.0)


func _desenhar_pregos() -> void:
	for i in _vagas:
		var p := _prego(i, _vagas)
		_tabua.draw_circle(p, 6.0, Texto.TINTA)
		_tabua.draw_circle(p, 4.0, Color("#cfd3d8"))
		if i >= _em_campo:
			var c := Color(Texto.CREME, 0.6)
			_tabua.draw_line(p + Vector2(-10, 10), p + Vector2(10, 30), c, 3.0, true)
			_tabua.draw_line(p + Vector2(10, 10), p + Vector2(-10, 30), c, 3.0, true)


# ------------------------------------------------------------------ prancheta

func atualizar_contador(n: int) -> void:
	if n == _contador_n:
		return
	var subiu := n > _contador_n
	_contador_n = n
	_contador.visible = n > 0
	_contador_txt.text = str(n) if n < 10 else "9+"
	if n > 0 and subiu:
		_contador.scale = Vector2(0.5, 0.5)
		var tw := _contador.create_tween()
		tw.tween_property(_contador, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Qual botão da prancheta está neste ponto (ou "").
func botao_em(p: Vector2) -> String:
	if p.y < altura - 300 or p.y > altura - 20:
		return ""
	for b: Dictionary in BOTOES:
		if absf(p.x - float(b["x"])) < 115.0:
			return String(b["id"])
	return ""


## Área da prancheta (toques aqui nunca vão pro campo).
func na_prancheta(p: Vector2) -> bool:
	return p.y > altura - 330


func afundar_botao(id: String) -> void:
	for b: Dictionary in BOTOES:
		if String(b["id"]) == id:
			var marca := Node2D.new()
			var cx := float(b["x"])
			var cy := altura - 370 + 40 + 50 + 118
			marca.draw.connect(func() -> void:
				marca.draw_circle(Vector2(cx, cy), 96.0, Color(1, 1, 1, 0.12)))
			add_child(marca)
			var tw := marca.create_tween()
			tw.tween_property(marca, "modulate:a", 0.0, 0.3)
			tw.tween_callback(marca.queue_free)
