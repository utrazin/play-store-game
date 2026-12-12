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
const QUADRO := Rect2(18, 18, 150, 126)       # quadrinho do número, em coordenadas da tábua
const NUM_BASE := 124.0
const CABIDE_X := Vector2(204, 394)          # onde ficam os coletes
const CABIDE_Y: Array[float] = [40.0, 94.0]
const FITA_CENTRO := Vector2(896, 170)
const VACA := Vector2(900, 200)
## Barra de baixo do plano novo: Melhorias, Contratar, Mapa, Racha e Vestiário
## (o desenho a giz está em art/varzea/prancheta.png, gerado por tools/mockups/dir_a.py).
const BOTOES: Array[Dictionary] = [
	{"id": "upgrades", "x": 150.0},
	{"id": "contratar", "x": 345.0},
	{"id": "mapa", "x": 540.0},
	{"id": "racha", "x": 735.0},
	{"id": "vestiario", "x": 930.0},
]
## Botões redondos das laterais, por cima da borda do campo (abaixo da estante de troféus
## e das bolinhas de poder). Esquerda: o que se pega todo dia. Direita: álbum, conquistas e ajustes.
const LATERAIS: Array[Dictionary] = [
	{"id": "torcida", "nome": "Torcida", "x": 68.0, "y": 790.0},
	{"id": "bau", "nome": "Baú", "x": 68.0, "y": 930.0},
	{"id": "presente", "nome": "Presente", "x": 68.0, "y": 1070.0},
	{"id": "missoes", "nome": "Missões", "x": 68.0, "y": 1210.0},
	{"id": "album", "nome": "Álbum", "x": 1012.0, "y": 790.0},
	{"id": "conquistas", "nome": "Conquistas", "x": 1012.0, "y": 930.0},
	{"id": "ajustes", "nome": "Ajustes", "x": 1012.0, "y": 1070.0},
	{"id": "loja", "nome": "Banca", "x": 1012.0, "y": 1210.0},
]
const LATERAL_R := 44.0
## Pílula do convite do racha (toque abre o vestiário do racha).
const CONVITE := Rect2(250, 636, 580, 64)

var altura: float = 1920.0

var _placas: Node2D
var _laterais: Node2D
## id do botão lateral -> true quando tem algo para pegar (bolinha vermelha).
var _marcas: Dictionary = {}
var _rotulos_laterais: Dictionary = {}
var _t_lateral := 0.0
var _lista_placas: Array[Sprite2D] = []
var _escala_placas := 1.0
var _texto_placar := ""
var _fita: Node2D
var _valor_fita: Label
var _ultimo_valor_fita := ""
var _tabua: Node2D
var _quadro: Node2D
var _num_campo: Label
var _de_max: Label
var _coletes: Node2D
var _em_campo := -1
var _vagas := -1
var _prancheta: Sprite2D
var _placar: Sprite2D
var _placa_estagio: Sprite2D
## Prefixo dos sprites do estágio ("" na Várzea, "estadio/" no Estádio).
var _prefixo := ""
var _contador: Node2D
var _contador_txt: Label
var _contador_n := -1
var figurinhas: FigurinhasHud
var _convite: Node2D
var _convite_txt: Label
var _badge: Node2D
var _n_convites := 0
var _t_convite := 0.0


func _ready() -> void:
	_placar = GameData.sprite("placar")
	add_child(_placar)
	_placas = Node2D.new()
	_placas.draw.connect(_desenhar_pontos)
	add_child(_placas)
	_placa_estagio = GameData.sprite("placa_estagio")
	add_child(_placa_estagio)

	_fita = Node2D.new()
	_fita.position = FITA_CENTRO
	_fita.rotation = deg_to_rad(-4.0)
	add_child(_fita)
	_valor_fita = Texto.rotulo("+0", Texto.MARKER, 46, Color("#1a6b2a"), Vector2(0, 8), Texto.Ancora.MEIO, 0, Texto.TINTA, 170.0)
	_fita.add_child(_valor_fita)

	_tabua = Node2D.new()
	_tabua.position = TABUA
	add_child(_tabua)
	_tabua.add_child(GameData.sprite("tabua"))
	# quadrinho escuro com "EM CAMPO" e o 7/12 na mesma linha (o Enzo achou o "7 / DE 12" ruim)
	_quadro = Node2D.new()
	_quadro.draw.connect(_desenhar_quadro)
	_tabua.add_child(_quadro)
	_tabua.add_child(Texto.rotulo("EM CAMPO", Texto.ANTON, 26, Texto.CREME, Vector2(QUADRO.get_center().x, QUADRO.position.y + 34),
		Texto.Ancora.MEIO, 0, Texto.TINTA, QUADRO.size.x))
	_num_campo = Texto.rotulo("1", Texto.BOWLBY, 66, Color("#ffd23f"), Vector2.ZERO, Texto.Ancora.INICIO, 10, Texto.TINTA, 140.0)
	_tabua.add_child(_num_campo)
	_de_max = Texto.rotulo("/12", Texto.BOWLBY, 36, Texto.CREME, Vector2.ZERO, Texto.Ancora.INICIO, 8, Texto.TINTA, 120.0)
	_tabua.add_child(_de_max)
	_coletes = Node2D.new()
	_tabua.add_child(_coletes)

	figurinhas = FigurinhasHud.new()
	figurinhas.position = Vector2(432, 372)
	add_child(figurinhas)
	Estado.figurinhas_mudaram.connect(figurinhas.atualizar)

	_laterais = Node2D.new()
	_laterais.draw.connect(_desenhar_laterais)
	add_child(_laterais)
	for b: Dictionary in LATERAIS:
		var rl := Texto.rotulo(String(b["nome"]), Texto.KALAM, 25, Texto.CREME,
			Vector2(float(b["x"]), float(b["y"]) + LATERAL_R + 26), Texto.Ancora.MEIO, 6, Texto.TINTA, 132.0)
		_laterais.add_child(rl)
		_rotulos_laterais[String(b["id"])] = rl

	_prancheta = GameData.sprite("prancheta")
	add_child(_prancheta)
	# convite do racha: pílula de papel debaixo do topo e bolinha com o número no botão Racha
	_convite = Node2D.new()
	_convite.visible = false
	_convite.draw.connect(_desenhar_convite)
	add_child(_convite)
	_convite.position = CONVITE.get_center()
	_convite_txt = Texto.rotulo("", Texto.BOWLBY, 28, Texto.TINTA, Vector2(34, 12),
		Texto.Ancora.MEIO, 0, Texto.TINTA, CONVITE.size.x - 110)
	_convite.add_child(_convite_txt)
	_badge = Node2D.new()
	_badge.draw.connect(_desenhar_badge)
	add_child(_badge)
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
		_contador.position = Vector2(227, h - 220)


# ------------------------------------------------------------------ tema do estágio

## Troca o placar, as plaquinhas, a placa do estágio e a fita pelo jeito do estágio.
## Na Várzea: tábua com plaquinhas penduradas e fita crepe na vaquinha.
## No Estádio: placar eletrônico com números de LED e visor no cofre de aço.
func aplicar_tema(prefixo: String) -> void:
	_prefixo = prefixo
	GameData.aplicar(_placar, prefixo + "placar")
	GameData.aplicar(_placa_estagio, prefixo + "placa_estagio")
	var digital := prefixo != ""
	if digital:
		_fita.position = Vector2(892, 172)
		_fita.rotation = 0.0
		_valor_fita.add_theme_font_override("font", Texto.ANTON)
		_valor_fita.add_theme_color_override("font_color", Color("#9ff0c0"))
	else:
		_fita.position = FITA_CENTRO
		_fita.rotation = deg_to_rad(-4.0)
		_valor_fita.add_theme_font_override("font", Texto.MARKER)
		_valor_fita.add_theme_color_override("font_color", Color("#1a6b2a"))
	_ultimo_valor_fita = ""
	_texto_placar = ""
	_lista_placas.clear()


func _digital() -> bool:
	return _prefixo != ""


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
	# mesma forma = mesmas posições de ponto e vírgula. Só comparar o tamanho deixava "1,24 mi"
	# virar "11,2 mi" com a vírgula no lugar velho (o "11,23 mi que aparecia como 1,12" do Enzo)
	var mesmo_formato := Economia.forma_placar(antigo) == Economia.forma_placar(txt) and not _lista_placas.is_empty()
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


## A forma do texto do placar: todo algarismo vira 0 ("11,2|mi" -> "00,0|mi").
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
		var placa := GameData.sprite(_prefixo + "plaquinha")
		placa.position = Vector2(x + 48.0, 0)
		placa.rotation = 0.0 if _digital() else deg_to_rad(ROTS[i % ROTS.size()])
		placa.set_meta("rot", placa.rotation)
		placa.set_meta("t", 0)
		var cor_num := Color("#ffd23f") if _digital() else Texto.CREME
		var r := Texto.rotulo(ch, Texto.ANTON, 104, cor_num, Vector2(2, 122), Texto.Ancora.MEIO, 0, Texto.TINTA, 120.0)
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
	if _digital():
		# no placar eletrônico o número vira como plaquinha de aeroporto
		placa.scale = Vector2(1.0, 0.2)
		placa.create_tween().tween_property(placa, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	var base := float(placa.get_meta("rot", 0.0))
	placa.rotation = base
	var tw := placa.create_tween()
	tw.tween_property(placa, "rotation", base + deg_to_rad(7.0), 0.07)
	tw.tween_property(placa, "rotation", base - deg_to_rad(4.0), 0.12)
	tw.tween_property(placa, "rotation", base, 0.18).set_trans(Tween.TRANS_SINE)


func _desenhar_pontos() -> void:
	for p: Vector2 in _placas.get_meta("pontos", []):
		_placas.draw_circle(p, 10.5, Texto.TINTA)
		_placas.draw_circle(p, 9.0, Color("#ffd23f") if _digital() else Texto.CREME)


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
	var fonte := Texto.ANTON if _digital() else Texto.MARKER
	if _digital():
		tam = 40 if t.length() <= 6 else 32
	_valor_fita.add_theme_font_size_override("font_size", tam)
	_valor_fita.position.y = 8 - fonte.get_ascent(tam)


# ------------------------------------------------------------------ tábua dos coletes

func atualizar_campo(em_campo: int, vagas: int) -> void:
	if em_campo == _em_campo and vagas == _vagas:
		return
	var mudou_vagas := vagas != _vagas
	_em_campo = em_campo
	_vagas = vagas
	_num_campo.text = str(em_campo)
	_num_campo.add_theme_color_override("font_color", Color("#ff5a3c") if em_campo >= vagas else Color("#ffd23f"))
	_de_max.text = "/%d" % vagas
	_alinhar_fracao()
	for c in _coletes.get_children():
		c.queue_free()
	var esc := _escala_cabide(vagas)
	for i in vagas:
		var p := _prego(i, vagas)
		var cheio := i < em_campo
		var col := GameData.sprite("coletes/colete_%d" % mini(i + 1, 20) if cheio else "coletes/colete_vazio")
		col.position = p + Vector2(0, 2)
		col.scale = Vector2.ONE * esc
		if cheio:
			col.rotation = deg_to_rad(ROTS_COLETE[i % 6] * 0.5)
		_coletes.add_child(col)
	_quadro.queue_redraw()
	if mudou_vagas:
		var tw := _tabua.create_tween()
		tw.tween_property(_tabua, "scale", Vector2(1.06, 1.06), 0.08)
		tw.tween_property(_tabua, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## "7" grande e "/12" menor, na mesma linha de base, centrados no quadrinho.
func _alinhar_fracao() -> void:
	var t1 := _num_campo.get_theme_font_size("font_size")
	var t2 := _de_max.get_theme_font_size("font_size")
	var w1 := Texto.BOWLBY.get_string_size(_num_campo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, t1).x
	var w2 := Texto.BOWLBY.get_string_size(_de_max.text, HORIZONTAL_ALIGNMENT_LEFT, -1, t2).x
	var k := minf(1.0, (QUADRO.size.x - 14.0) / (w1 + 4.0 + w2))
	_num_campo.scale = Vector2.ONE * k
	_de_max.scale = Vector2.ONE * k
	var x := QUADRO.get_center().x - (w1 + 4.0 + w2) * k * 0.5
	# o pivô dos rótulos fica na linha de base, então a escala não tira o número do lugar
	_num_campo.position = Vector2(x, NUM_BASE - Texto.BOWLBY.get_ascent(t1))
	_de_max.position = Vector2(x + (w1 + 4.0) * k, NUM_BASE - Texto.BOWLBY.get_ascent(t2))


## Até 6 vagas numa fileira só; depois em duas, sempre com o mesmo espaço entre os pregos.
func _por_fileira(n: int) -> int:
	return n if n <= 6 else int(ceil(n / 2.0))


func _escala_cabide(n: int) -> float:
	return 0.85 if _por_fileira(n) > 8 else 1.0


func _prego(i: int, n: int) -> Vector2:
	var pf := _por_fileira(n)
	var larg := CABIDE_X.y - CABIDE_X.x
	var esp := minf(44.0, larg / float(maxi(1, pf - 1)))
	var x0 := CABIDE_X.x + (larg - esp * (pf - 1)) * 0.5
	var y: float = (CABIDE_Y[0] + CABIDE_Y[1]) * 0.5 if n <= 6 else CABIDE_Y[i / pf]
	return Vector2(x0 + (i % pf) * esp, y)


func _desenhar_quadro() -> void:
	var caixa := StyleBoxFlat.new()
	caixa.set_corner_radius_all(12)
	caixa.bg_color = Color(0, 0, 0, 0.35)
	_quadro.draw_style_box(caixa, Rect2(QUADRO.position + Vector2(3, 4), QUADRO.size))
	caixa.bg_color = Color("#241509")
	caixa.border_color = Texto.TINTA
	caixa.set_border_width_all(4)
	_quadro.draw_style_box(caixa, QUADRO)
	for i in _vagas:
		var p := _prego(i, _vagas)
		_quadro.draw_circle(p, 5.0, Texto.TINTA)
		_quadro.draw_circle(p, 3.0, Color("#cfd3d8"))


# ------------------------------------------------------------------ prancheta

func atualizar_contador(n: int) -> void:
	if n == _contador_n:
		return
	var subiu := n > _contador_n
	_contador_n = n
	_contador.visible = n > 0
	_contador_txt.text = str(n) if n < 10 else "9+"
	if n > 0 and subiu:
		Juice.som("bolha", 1.35, -8.0)
		_contador.scale = Vector2(0.5, 0.5)
		var tw := _contador.create_tween()
		tw.tween_property(_contador, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Qual botão da prancheta está neste ponto (ou "").
func botao_em(p: Vector2) -> String:
	if p.y < altura - 300 or p.y > altura - 20:
		return ""
	for b: Dictionary in BOTOES:
		if absf(p.x - float(b["x"])) < 96.0:
			return String(b["id"])
	return ""


## Botão lateral no ponto (Baú, Presente, Álbum...), ou "".
func lateral_em(p: Vector2) -> String:
	for b: Dictionary in LATERAIS:
		if p.distance_to(centro_lateral(String(b["id"]))) < LATERAL_R + 22.0:
			return String(b["id"])
	return ""


func centro_lateral(id: String) -> Vector2:
	for b: Dictionary in LATERAIS:
		if String(b["id"]) == id:
			return Vector2(float(b["x"]), float(b["y"]))
	return Vector2(540, 960)


## O que tem para pegar (bolinha vermelha) e quanto falta para o baú abrir.
func atualizar_laterais(marcas: Dictionary, bau_falta_s: int, torcida_falta_s: int = 0) -> void:
	_marcas = marcas
	var rb: Label = _rotulos_laterais.get("bau")
	if rb:
		rb.text = "Baú" if bau_falta_s <= 0 else _relogio(bau_falta_s)
	var rt: Label = _rotulos_laterais.get("torcida")
	if rt:
		rt.text = "Torcida" if torcida_falta_s <= 0 else _relogio(torcida_falta_s)
		rt.modulate = Color("#ffd23f") if torcida_falta_s > 0 else Color.WHITE
	_laterais.queue_redraw()


func _relogio(s: int) -> String:
	var h := floori(s / 3600.0)
	var m := floori((s % 3600) / 60.0)
	if h > 0:
		return "%dh %02dm" % [h, m]
	return "%dm %02ds" % [m, s % 60]


func _process(delta: float) -> void:
	if _convite.visible:
		_t_convite += delta
		_convite.scale = Vector2.ONE * (1.0 + absf(sin(_t_convite * 3.0)) * 0.03)
	if _marcas.values().has(true):
		_t_lateral += delta
		_laterais.queue_redraw()


func _desenhar_laterais() -> void:
	for b: Dictionary in LATERAIS:
		var id := String(b["id"])
		var c := Vector2(float(b["x"]), float(b["y"]))
		var pulo := 0.0
		if bool(_marcas.get(id, false)):
			pulo = -absf(sin(_t_lateral * 4.0)) * 6.0
		c.y += pulo
		_laterais.draw_circle(c + Vector2(4, 7), LATERAL_R, Color(0, 0, 0, 0.4))
		_laterais.draw_circle(c, LATERAL_R, Color("#b0743a"))
		_laterais.draw_circle(c, LATERAL_R - 10, Color("#1f3b2c"))
		_laterais.draw_arc(c, LATERAL_R, 0.0, TAU, 40, Texto.TINTA, 6.0, true)
		_laterais.draw_arc(c, LATERAL_R - 10, 0.0, TAU, 40, Texto.TINTA, 3.0, true)
		var giz := Color("#f6f1e4")
		_icone_lateral(id, c, giz)
		if bool(_marcas.get(id, false)):
			var bc := c + Vector2(LATERAL_R * 0.72, -LATERAL_R * 0.72)
			_laterais.draw_circle(bc, 14.0, Texto.TINTA)
			_laterais.draw_circle(bc, 11.0, Color("#e0241b"))
			_laterais.draw_circle(bc + Vector2(-3, -3), 3.5, Color(1, 1, 1, 0.55))


func _icone_lateral(id: String, c: Vector2, giz: Color) -> void:
	match id:
		"torcida":
			# bandeira de torcida tremulando
			_laterais.draw_line(c + Vector2(-16, 22), c + Vector2(-16, -22), giz, 4.0, true)
			var onda := PackedVector2Array([c + Vector2(-16, -22), c + Vector2(0, -26), c + Vector2(20, -18),
				c + Vector2(20, 2), c + Vector2(2, -4), c + Vector2(-16, 0), c + Vector2(-16, -22)])
			_laterais.draw_colored_polygon(onda, Color("#d8361f"))
			_laterais.draw_polyline(onda, giz, 3.0, true)
			return
		"bau":
			# baú de madeira com tampa arredondada
			_laterais.draw_rect(Rect2(c + Vector2(-20, -4), Vector2(40, 22)), Color("#8a5a2b"), true)
			_laterais.draw_rect(Rect2(c + Vector2(-20, -4), Vector2(40, 22)), giz, false, 3.0)
			_laterais.draw_arc(c + Vector2(0, -4), 20.0, PI, TAU, 16, giz, 3.0, true)
			_laterais.draw_line(c + Vector2(-20, -4), c + Vector2(20, -4), giz, 3.0, true)
			_laterais.draw_rect(Rect2(c + Vector2(-4, -8), Vector2(8, 10)), Color("#ffd23f"), true)
			return
		"presente":
			# envelope de figurinha com laço
			_laterais.draw_rect(Rect2(c + Vector2(-20, -14), Vector2(40, 32)), Color("#ffd23f"), true)
			_laterais.draw_rect(Rect2(c + Vector2(-20, -14), Vector2(40, 32)), giz, false, 3.0)
			_laterais.draw_line(c + Vector2(0, -14), c + Vector2(0, 18), Color("#d8361f"), 5.0, true)
			_laterais.draw_line(c + Vector2(-20, 2), c + Vector2(20, 2), Color("#d8361f"), 5.0, true)
			_laterais.draw_arc(c + Vector2(-7, -18), 7.0, 0.0, TAU, 12, giz, 3.0, true)
			_laterais.draw_arc(c + Vector2(7, -18), 7.0, 0.0, TAU, 12, giz, 3.0, true)
			return
		"missoes":
			# prancheta com três tiques
			_laterais.draw_rect(Rect2(c + Vector2(-17, -20), Vector2(34, 42)), giz, false, 3.0)
			for i in 3:
				var y := -9.0 + i * 11.0
				_laterais.draw_polyline(PackedVector2Array([c + Vector2(-11, y), c + Vector2(-7, y + 4), c + Vector2(-1, y - 4)]), giz, 3.0, true)
				_laterais.draw_line(c + Vector2(3, y), c + Vector2(12, y), giz, 3.0, true)
			return
		"loja":
			# banquinha de jornal: toldo listrado e envelope no balcão
			for i in 4:
				_laterais.draw_rect(Rect2(c + Vector2(-22 + i * 11, -22), Vector2(11, 14)), Color("#d8361f") if i % 2 == 0 else giz, true)
			_laterais.draw_rect(Rect2(c + Vector2(-22, -22), Vector2(44, 14)), giz, false, 3.0)
			_laterais.draw_rect(Rect2(c + Vector2(-18, -8), Vector2(36, 28)), Color("#1f6b3a"), true)
			_laterais.draw_rect(Rect2(c + Vector2(-18, -8), Vector2(36, 28)), giz, false, 3.0)
			_laterais.draw_rect(Rect2(c + Vector2(-10, 0), Vector2(20, 13)), Color("#ffd23f"), true)
			_laterais.draw_polyline(PackedVector2Array([c + Vector2(-10, 0), c + Vector2(0, 7), c + Vector2(10, 0)]), Texto.TINTA, 2.0, true)
			return
		"conquistas":
			# medalha com fita
			_laterais.draw_line(c + Vector2(-10, -22), c + Vector2(0, -2), Color("#2f8fd8"), 6.0, true)
			_laterais.draw_line(c + Vector2(10, -22), c + Vector2(0, -2), Color("#d8361f"), 6.0, true)
			_laterais.draw_circle(c + Vector2(0, 8), 14.0, Color("#ffd23f"))
			_laterais.draw_arc(c + Vector2(0, 8), 14.0, 0.0, TAU, 20, giz, 3.0, true)
			_laterais.draw_arc(c + Vector2(0, 8), 7.0, 0.0, TAU, 12, Color("#b8860b"), 2.5, true)
			return
	if id == "album":
		# álbum aberto
		var esq := PackedVector2Array([c + Vector2(-20, -14), c + Vector2(-2, -18), c + Vector2(-2, 16), c + Vector2(-20, 20), c + Vector2(-20, -14)])
		var dir := PackedVector2Array([c + Vector2(2, -18), c + Vector2(20, -14), c + Vector2(20, 20), c + Vector2(2, 16), c + Vector2(2, -18)])
		_laterais.draw_polyline(esq, giz, 4.0, true)
		_laterais.draw_polyline(dir, giz, 4.0, true)
		_laterais.draw_line(c + Vector2(-15, -6), c + Vector2(-7, -8), giz, 3.0, true)
		_laterais.draw_line(c + Vector2(7, -8), c + Vector2(15, -6), giz, 3.0, true)
	else:
		# apito do Prof.
		var corpo := PackedVector2Array([c + Vector2(-20, -6), c + Vector2(6, -6), c + Vector2(16, -2), c + Vector2(20, 8),
			c + Vector2(14, 18), c + Vector2(2, 20), c + Vector2(-6, 12), c + Vector2(-6, 6), c + Vector2(-20, 6), c + Vector2(-20, -6)])
		_laterais.draw_polyline(corpo, giz, 4.0, true)
		_laterais.draw_arc(c + Vector2(6, 8), 5.0, 0.0, TAU, 12, giz, 3.0, true)
		_laterais.draw_arc(c + Vector2(14, -16), 8.0, PI, PI * 1.8, 8, giz, 3.0, true)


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
				marca.draw_circle(Vector2(cx, cy), 86.0, Color(1, 1, 1, 0.12)))
			add_child(marca)
			var tw := marca.create_tween()
			tw.tween_property(marca, "modulate:a", 0.0, 0.3)
			tw.tween_callback(marca.queue_free)


## Convites do racha guardados: `n` na bolinha do botão e o primeiro na pílula do topo.
func mostrar_convites(n: int, texto: String) -> void:
	_n_convites = n
	_convite.visible = n > 0 and texto != ""
	_convite_txt.text = texto
	# o Label cresce sozinho quando o texto muda: volta para a largura da pílula
	_convite_txt.size.x = CONVITE.size.x - 110
	_convite_txt.position.x = 34 - (CONVITE.size.x - 110) * 0.5
	_convite.queue_redraw()
	_badge.queue_redraw()


## Onde tocar para abrir o convite (vazio se não tem).
func area_convite() -> Rect2:
	return CONVITE if _convite.visible else Rect2()


func _desenhar_convite() -> void:
	var r := Rect2(-CONVITE.size * 0.5, CONVITE.size)
	_convite.draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.35), true)
	_convite.draw_rect(r, Color("#f6e7b8"), true)
	_convite.draw_rect(r, Texto.TINTA, false, 4.0)
	# apito desenhado à esquerda
	var c := r.position + Vector2(48, 32)
	_convite.draw_circle(c, 18.0, Color("#d9dde0"))
	_convite.draw_arc(c, 18.0, 0.0, TAU, 24, Texto.TINTA, 3.0, true)
	_convite.draw_rect(Rect2(c + Vector2(10, -10), Vector2(24, 12)), Color("#d9dde0"), true)
	_convite.draw_rect(Rect2(c + Vector2(10, -10), Vector2(24, 12)), Texto.TINTA, false, 3.0)
	_convite.draw_circle(c, 6.0, Texto.TINTA)


func _desenhar_badge() -> void:
	if _n_convites <= 0:
		return
	var c := Vector2(735 + 58, altura - 162 - 64)
	_badge.draw_circle(c, 24.0, Texto.TINTA)
	_badge.draw_circle(c, 20.0, Color("#e0241b"))
	var f: Font = Texto.ANTON
	var t := str(_n_convites)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	_badge.draw_string(f, c + Vector2(-w * 0.5, 10), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
