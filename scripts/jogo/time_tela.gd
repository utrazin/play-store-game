class_name TimeTela
extends Node2D
## Tela "Monte seu time": nome, escudo (forma e símbolo), as duas cores e o padrão da camisa.
## Aparece sozinha na primeira vez e depois pelos Ajustes. Tudo desenhado aqui, por código,
## com o escudo e a camisa ao vivo no topo.

const COR_MADEIRA := Color("#8a5a2b")
const COR_MADEIRA_ESC := Color("#5e3a19")
const COR_PAPEL := Color("#f3e6c8")
const COR_FAIXA := Color("#b3001e")
const COR_OK := Color("#2f8f3a")
const COR_SORTEAR := Color("#d8861f")
const COR_SETA := Color("#3b2614")

## Tudo em coordenadas da tela de 1080 x 1920 (centrada na área visível).
const TABUA := Rect2(36, 70, 1008, 1790)
const ESCUDO_C := Vector2(300, 452)
const ESCUDO_ALT := 300.0
const CAMISA_C := Vector2(770, 470)
const CAMISA_ALT := 300.0
const NOME_BASE := 740.0
const CAMPO := Rect2(84, 790, 790, 112)
const DADO := Rect2(894, 790, 112, 112)
const LINHAS_Y := [976.0, 1104.0, 1232.0]
const LINHA_ALT := 104.0
const SETA_L := Rect2(300, 0, 104, LINHA_ALT)
const SETA_R := Rect2(902, 0, 104, LINHA_ALT)
const CORES_Y := [1424.0, 1566.0]
const BOLINHA_R := 32.0
const BOLINHA_X0 := 128.0
const BOLINHA_DX := 75.0
const BOTAO_SORTEAR := Rect2(84, 1660, 430, 130)
const BOTAO_PRONTO := Rect2(566, 1660, 440, 130)
const BOTAO_VOLTAR := Rect2(60, 84, 170, 76)

const ITENS := ["forma", "simbolo", "padrao"]
const ROTULOS := {"forma": "Escudo", "simbolo": "Símbolo", "padrao": "Camisa"}

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
## Primeira vez: sem botão de voltar (o time tem que sair).
var primeira_vez := false

var _t := {}
var _resposta: Callable
var _apertado := ""
var _rng := RandomNumberGenerator.new()
var _desenho: Node2D
var _campo: LineEdit
var _rotulos: Node2D
var _l_nome: Label
var _l_valores: Dictionary = {}
var _l_voltar: Label
var _tw: Tween


func _ready() -> void:
	visible = false
	_rng.randomize()
	_desenho = Node2D.new()
	_desenho.draw.connect(_desenhar)
	add_child(_desenho)
	_rotulos = Node2D.new()
	add_child(_rotulos)
	_rotulo("MONTE SEU TIME", Texto.LUCKIEST, 74, Color("#ffd23f"), Vector2(540, 228), 12, 900.0)
	_l_nome = _rotulo("", Texto.BOWLBY, 52, Texto.CREME, Vector2(540, NOME_BASE - 16), 12, 960.0)
	_rotulo("Nome do time", Texto.KALAM, 30, Texto.CREME, Vector2(CAMPO.position.x + 6, CAMPO.position.y - 10), 8, 500.0, Texto.Ancora.INICIO)
	for i in ITENS.size():
		var y: float = LINHAS_Y[i]
		_rotulo(ROTULOS[ITENS[i]], Texto.BOWLBY, 40, Texto.TINTA, Vector2(110, y + LINHA_ALT * 0.5 + 15), 0, 190.0, Texto.Ancora.INICIO)
		_l_valores[ITENS[i]] = _rotulo("", Texto.BOWLBY, 40, Texto.TINTA, Vector2((SETA_L.end.x + SETA_R.position.x) * 0.5, y + LINHA_ALT * 0.5 + 15), 0, 480.0)
	_rotulo("Cor 1", Texto.KALAM, 32, Texto.CREME, Vector2(90, CORES_Y[0] - 50), 8, 400.0, Texto.Ancora.INICIO)
	_rotulo("Cor 2", Texto.KALAM, 32, Texto.CREME, Vector2(90, CORES_Y[1] - 50), 8, 400.0, Texto.Ancora.INICIO)
	_rotulo("SORTEAR", Texto.BOWLBY, 46, Texto.CREME, BOTAO_SORTEAR.get_center() + Vector2(0, 17), 8, 420.0).set_meta("botao", "sortear")
	_rotulo("PRONTO!", Texto.BOWLBY, 50, Texto.CREME, BOTAO_PRONTO.get_center() + Vector2(0, 18), 8, 420.0).set_meta("botao", "pronto")
	_l_voltar = _rotulo("VOLTAR", Texto.BOWLBY, 30, Texto.CREME, BOTAO_VOLTAR.get_center() + Vector2(0, 11), 6, 170.0)
	_l_voltar.set_meta("botao", "voltar")
	for l in _rotulos.get_children():
		if l.has_meta("botao"):
			l.set_meta("y0", (l as Label).position.y)
	_campo = LineEdit.new()
	_campo.position = CAMPO.position + Vector2(24, 14)
	_campo.size = CAMPO.size - Vector2(48, 28)
	_campo.max_length = MeuTime.MAX_NOME
	_campo.placeholder_text = "Unidos da Laje"
	_campo.add_theme_font_override("font", Texto.BOWLBY)
	_campo.add_theme_font_size_override("font_size", 46)
	_campo.add_theme_color_override("font_color", Texto.TINTA)
	_campo.add_theme_color_override("font_placeholder_color", Color(Texto.TINTA, 0.35))
	_campo.add_theme_color_override("caret_color", COR_FAIXA)
	_campo.add_theme_constant_override("caret_width", 4)
	for st in ["normal", "focus", "read_only"]:
		_campo.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_campo.context_menu_enabled = false
	_campo.text_changed.connect(_nome_mudou)
	_campo.text_submitted.connect(func(_s: String) -> void: _campo.release_focus())
	_rotulos.add_child(_campo)


func _rotulo(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float,
		ancora: Texto.Ancora = Texto.Ancora.MEIO) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, ancora, contorno, Texto.TINTA, larg)
	_rotulos.add_child(l)
	return l


## Abre a tela com o time de agora. `resposta` recebe true quando o time foi salvo.
func abrir(primeira: bool, resposta: Callable) -> void:
	primeira_vez = primeira
	_resposta = resposta
	_t = MeuTime.limpar(Estado.meu_time)
	_campo.text = String(_t["nome"])
	_apertado = ""
	ativo = true
	visible = true
	_l_voltar.visible = not primeira
	_posicionar()
	_atualizar()
	modulate.a = 0.0
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 1.0, 0.2)


func _posicionar() -> void:
	# a tela foi pensada em 1080 x 1920: centra na vertical quando a área é mais alta
	var oy := area_tela.position.y + maxf(0.0, (area_tela.size.y - 1920.0) * 0.5)
	_desenho.position = Vector2(0, oy)
	_rotulos.position = Vector2(0, oy)


func _local(p: Vector2) -> Vector2:
	return p - _rotulos.position


func _pedir_nome_web() -> void:
	var atual := JSON.stringify(String(_t.get("nome", "")))
	var r: Variant = JavaScriptBridge.eval("(function(){var r = window.prompt('Nome do time (até %d letras)', %s); return r === null ? '' : String(r);})()" % [MeuTime.MAX_NOME, atual], true)
	var nome := String(r) if r != null else ""
	if nome.strip_edges() == "":
		return
	nome = nome.left(MeuTime.MAX_NOME)
	_campo.text = nome
	_nome_mudou(nome)


func _nome_mudou(s: String) -> void:
	_t["nome"] = s
	_atualizar()


func _atualizar() -> void:
	var nome := MeuTime.limpar_nome(String(_t.get("nome", "")))
	_l_nome.text = nome.to_upper() if nome != "" else "SEU TIME"
	_encaixar(_l_nome, 52, 960.0)
	for k: String in ITENS:
		var nomes: Dictionary = {"forma": MeuTime.NOMES_FORMA, "simbolo": MeuTime.NOMES_SIMBOLO, "padrao": MeuTime.NOMES_PADRAO}[k]
		var lb: Label = _l_valores[k]
		lb.text = String(nomes.get(String(_t[k]), ""))
		_encaixar(lb, 40, 480.0)
	_desenho.queue_redraw()


## Diminui a fonte até o texto caber na largura.
func _encaixar(l: Label, tam: int, larg: float) -> void:
	var f: Font = l.get_theme_font("font")
	var t := tam
	while t > 22 and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x > larg - 20:
		t -= 2
	var base_y := l.position.y + f.get_ascent(l.get_theme_font_size("font_size"))
	l.add_theme_font_size_override("font_size", t)
	l.position.y = base_y - f.get_ascent(t)


# ------------------------------------------------------------------ toque

func tocar(p: Vector2) -> void:
	var q := _local(p)
	var b := _botao_em(q)
	if CAMPO.grow(8).has_point(q):
		if OS.has_feature("web") and Tutorial.no_toque():
			# no navegador do celular o teclado virtual não abre para o campo do Godot:
			# pede o nome na caixinha do próprio navegador
			_pedir_nome_web.call_deferred()
			return
		_campo.grab_focus()
		_campo.caret_column = _campo.text.length()
		return
	_campo.release_focus()
	if b.begins_with("cor"):
		_escolher_cor(b)
		return
	_apertado = b
	_desenho.queue_redraw()


func soltar(p: Vector2) -> void:
	if _apertado == "":
		return
	var b := _botao_em(_local(p))
	var era := _apertado
	_apertado = ""
	_desenho.queue_redraw()
	if b == era:
		_apertar(b)


func _botao_em(q: Vector2) -> String:
	if BOTAO_PRONTO.grow(10).has_point(q):
		return "pronto"
	if BOTAO_SORTEAR.grow(10).has_point(q):
		return "sortear"
	if DADO.grow(10).has_point(q):
		return "dado"
	if not primeira_vez and BOTAO_VOLTAR.grow(10).has_point(q):
		return "voltar"
	for i in ITENS.size():
		var y: float = LINHAS_Y[i]
		if Rect2(SETA_L.position + Vector2(0, y), SETA_L.size).grow(12).has_point(q):
			return "%s:-1" % ITENS[i]
		if Rect2(SETA_R.position + Vector2(0, y), SETA_R.size).grow(12).has_point(q):
			return "%s:1" % ITENS[i]
		# tocar no meio da linha também avança
		if Rect2(SETA_L.end.x, y, SETA_R.position.x - SETA_L.end.x, LINHA_ALT).has_point(q):
			return "%s:1" % ITENS[i]
	for f in 2:
		for i in MeuTime.CORES.size():
			if q.distance_to(_bolinha(f, i)) <= BOLINHA_R + 8.0:
				return "cor%d:%d" % [f + 1, i]
	return ""


func _apertar(b: String) -> void:
	match b:
		"pronto":
			_t["nome"] = MeuTime.limpar_nome(_campo.text)
			if String(_t["nome"]) == "":
				_t["nome"] = MeuTime.nome_sorteado(_rng)
			Estado.definir_time(_t)
			_fechar(true)
		"voltar":
			_fechar(false)
		"sortear":
			_t = MeuTime.sortear(_rng)
			_campo.text = String(_t["nome"])
			_atualizar()
		"dado":
			_t["nome"] = MeuTime.nome_sorteado(_rng)
			_campo.text = String(_t["nome"])
			_atualizar()
		_:
			var partes := b.split(":")
			if partes.size() == 2 and ITENS.has(partes[0]):
				var lista: Array = {"forma": MeuTime.FORMAS, "simbolo": MeuTime.SIMBOLOS, "padrao": MeuTime.PADROES}[partes[0]]
				_t[partes[0]] = MeuTime.girar(lista, String(_t[partes[0]]), int(partes[1]))
				_atualizar()


## Escolher a cor 1 igual à cor 2 (ou o contrário) troca as duas de lugar.
func _escolher_cor(b: String) -> void:
	var partes := b.split(":")
	var qual := "cor1" if partes[0] == "cor1" else "cor2"
	var outra := "cor2" if qual == "cor1" else "cor1"
	var nova := String(MeuTime.CORES[int(partes[1])])
	if nova == String(_t[outra]):
		_t[outra] = _t[qual]
	_t[qual] = nova
	_atualizar()


func _fechar(salvou: bool) -> void:
	ativo = false
	_campo.release_focus()
	var cb := _resposta
	_resposta = Callable()
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 0.0, 0.18)
	_tw.tween_callback(func() -> void: visible = false)
	if cb.is_valid():
		cb.call(salvou)


# ------------------------------------------------------------------ desenho

func _bolinha(fileira: int, i: int) -> Vector2:
	return Vector2(BOLINHA_X0 + i * BOLINHA_DX, CORES_Y[fileira])


func _desenhar() -> void:
	var d := _desenho
	var fora := Rect2(area_tela.position - d.position, area_tela.size)
	d.draw_rect(fora, Color("#2a1a0c"), true)
	# tábua grande com réguas
	d.draw_rect(Rect2(TABUA.position + Vector2(10, 14), TABUA.size), Color(0, 0, 0, 0.4), true)
	d.draw_rect(TABUA, COR_MADEIRA, true)
	for i in range(1, 9):
		var y := TABUA.position.y + TABUA.size.y * i / 9.0
		d.draw_line(Vector2(TABUA.position.x, y), Vector2(TABUA.end.x, y), COR_MADEIRA_ESC, 4.0)
	for i in 22:
		var y := TABUA.position.y + 26.0 + i * 80.0
		d.draw_line(Vector2(TABUA.position.x + 30 + (i % 4) * 110, y), Vector2(TABUA.position.x + 300 + (i % 3) * 170, y + 5),
			Color(COR_MADEIRA_ESC, 0.3), 2.0)
	d.draw_rect(TABUA, Texto.TINTA, false, 6.0)
	for c in [TABUA.position + Vector2(22, 22), Vector2(TABUA.end.x - 22, TABUA.position.y + 22),
			Vector2(TABUA.position.x + 22, TABUA.end.y - 22), TABUA.end - Vector2(22, 22)]:
		d.draw_circle(c, 10.0, Texto.TINTA)
		d.draw_circle(c, 6.5, Color("#cfd3d8"))
	# faixa do título
	d.draw_set_transform(Vector2(540, 200), deg_to_rad(-1.2), Vector2.ONE)
	d.draw_rect(Rect2(-404, -50, 820, 100), Color(0, 0, 0, 0.35), true)
	d.draw_rect(Rect2(-410, -58, 820, 100), COR_FAIXA, true)
	d.draw_rect(Rect2(-410, -58, 820, 100), Texto.TINTA, false, 5.0)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not primeira_vez:
		_botao(BOTAO_VOLTAR, Color("#7d6a5c"), _apertado == "voltar")
	# vitrine: escudo e camisa ao vivo
	var vitrine := Rect2(84, 290, 922, 360)
	d.draw_rect(vitrine, Color("#3b2614"), true)
	d.draw_rect(vitrine, Texto.TINTA, false, 5.0)
	d.draw_circle(ESCUDO_C + Vector2(0, 10), 190.0, Color(1, 1, 1, 0.05))
	d.draw_circle(CAMISA_C + Vector2(0, 10), 190.0, Color(1, 1, 1, 0.05))
	Escudo.desenhar(d, ESCUDO_C, ESCUDO_ALT, _t)
	Escudo.desenhar_camisa(d, CAMISA_C, CAMISA_ALT, _t, 10)
	# campo do nome (papel) e o dado
	d.draw_rect(Rect2(CAMPO.position + Vector2(6, 8), CAMPO.size), Color(0, 0, 0, 0.35), true)
	d.draw_rect(CAMPO, COR_PAPEL, true)
	d.draw_rect(CAMPO, Color(COR_FAIXA, 0.9) if _campo.has_focus() else Texto.TINTA, false, 5.0)
	d.draw_line(CAMPO.position + Vector2(24, CAMPO.size.y - 22), CAMPO.end - Vector2(24, 22), Color(Texto.TINTA, 0.25), 2.0)
	_botao(DADO, COR_SORTEAR, _apertado == "dado")
	_dado(DADO.get_center() + Vector2(0, 6 if _apertado == "dado" else 0))
	# linhas de escolha (papel com setas)
	for i in ITENS.size():
		var y: float = LINHAS_Y[i]
		var r := Rect2(84, y, 922, LINHA_ALT)
		d.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.3), true)
		d.draw_rect(r, COR_PAPEL, true)
		d.draw_rect(r, Texto.TINTA, false, 4.0)
		for lado in [-1, 1]:
			var id := "%s:%d" % [ITENS[i], lado]
			var sr: Rect2 = SETA_L if lado < 0 else SETA_R
			var rr := Rect2(sr.position + Vector2(0, y), sr.size).grow(-10)
			var desce := 4.0 if _apertado == id else 0.0
			d.draw_rect(Rect2(rr.position + Vector2(0, desce), rr.size), COR_SETA, true)
			var c := rr.get_center() + Vector2(0, desce)
			var s := 22.0
			d.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6 * lado, -s), c + Vector2(s * 0.8 * lado, 0), c + Vector2(-s * 0.6 * lado, s)]), Color("#ffd23f"))
	# paletas
	for f in 2:
		var atual := String(_t["cor%d" % (f + 1)])
		for i in MeuTime.CORES.size():
			var c := _bolinha(f, i)
			var cor := Color(String(MeuTime.CORES[i]))
			d.draw_circle(c + Vector2(2, 4), BOLINHA_R, Color(0, 0, 0, 0.35))
			d.draw_circle(c, BOLINHA_R, cor)
			d.draw_arc(c, BOLINHA_R, 0.0, TAU, 32, Texto.TINTA, 4.0, true)
			if String(MeuTime.CORES[i]) == atual:
				d.draw_arc(c, BOLINHA_R + 9.0, 0.0, TAU, 32, Color("#ffd23f"), 7.0, true)
				d.draw_arc(c, BOLINHA_R + 13.0, 0.0, TAU, 32, Texto.TINTA, 3.0, true)
	_botao(BOTAO_SORTEAR, COR_SORTEAR, _apertado == "sortear")
	_botao(BOTAO_PRONTO, COR_OK, _apertado == "pronto")
	# os textos dos botões descem junto quando apertados
	for l in _rotulos.get_children():
		if l is Label and l.has_meta("botao"):
			var lb := l as Label
			var desc := 6.0 if _apertado == String(lb.get_meta("botao")) else 0.0
			lb.position.y = float(lb.get_meta("y0")) + desc


func _botao(r: Rect2, cor: Color, apertado: bool) -> void:
	var d := _desenho
	var desce := 6.0 if apertado else 0.0
	d.draw_rect(Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, 0.45), true)
	var rr := Rect2(r.position + Vector2(0, desce), r.size)
	d.draw_rect(rr, cor, true)
	d.draw_rect(Rect2(rr.position, Vector2(rr.size.x, 14)), Color(1, 1, 1, 0.18), true)
	d.draw_rect(rr, Texto.TINTA, false, 5.0)


## Dadinho para sortear só o nome.
func _dado(c: Vector2) -> void:
	var d := _desenho
	var r := Rect2(c - Vector2(30, 30), Vector2(60, 60))
	d.draw_rect(r, Texto.CREME, true)
	d.draw_rect(r, Texto.TINTA, false, 4.0)
	for v in [Vector2(-15, -15), Vector2(15, 15), Vector2(0, 0), Vector2(15, -15), Vector2(-15, 15)]:
		d.draw_circle(c + v, 5.5, Texto.TINTA)
