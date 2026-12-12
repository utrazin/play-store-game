class_name VestiarioTela
extends Node2D
## O armário do Vestiário: skins compradas com figurinhas (campo, bola, Kombi, rede,
## comemoração do gol e número da camisa) e o atalho para mudar o time (nome, cores e escudo).
## Quem decide preço e posse é o Estado (Skins); aqui só mostra, compra e troca.

## Comprou ou trocou: o main reaplica as skins na tela e salva.
signal mudou(id: String, comprou: bool)
## Botão "MEU TIME": o main fecha o armário e abre a tela do time.
signal quer_time

const ARMARIO := Vector2(980, 1500)
const COR_FUNDO := Color(0.03, 0.02, 0.01, 0.88)
const COR_MADEIRA := Color("#8a5a2b")
const COR_PORTA := Color("#2c4a6b")
const GIZ := Color("#f6f1e4")
const AMARELO := Color("#ffd23f")
const VERDE := Color("#3fb24f")
const PAPEL := Color("#f3e6c8")
const APAGADO := Color("#b9a874")

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var aba := "campo"

var _cx := 540.0
var _topo := 0.0
var _t := 0.0
var _botoes: Array[Dictionary] = []   # [{"r", "acao", "cor", "ligado"}]
var _cartoes: Array[Dictionary] = []  # [{"r", "skin", "usando", "tem"}]
var _abas: Array[Dictionary] = []     # [{"r", "cat", "atual"}]
var _apertado := ""
var _desenho: Node2D
var _conteudo: Node2D
var _l_fig: Label


func _ready() -> void:
	visible = false
	_desenho = Node2D.new()
	_desenho.draw.connect(_desenhar)
	add_child(_desenho)
	_conteudo = Node2D.new()
	add_child(_conteudo)


func abrir(qual: String = "") -> void:
	if qual != "":
		aba = qual
	ativo = true
	visible = true
	Juice.som("abrir")
	_montar()


func fechar() -> void:
	if not ativo:
		return
	ativo = false
	visible = false
	Juice.som("fechar")


func _process(delta: float) -> void:
	if ativo:
		_t += delta
		_desenho.queue_redraw()


func _montar() -> void:
	for c in _conteudo.get_children():
		_conteudo.remove_child(c)
		c.queue_free()
	_botoes.clear()
	_cartoes.clear()
	_abas.clear()
	_cx = area_tela.get_center().x
	_topo = area_tela.position.y + maxf(16.0, (area_tela.size.y - ARMARIO.y) * 0.5)
	var dados := GameData.skins
	_rot("VESTIÁRIO", Texto.LUCKIEST, 76, AMARELO, Vector2(_cx, _topo + 116), 12, 860.0)
	_l_fig = _rot("Você tem %d figurinhas pra trocar por estilo" % Estado.figurinhas, Texto.KALAM, 32, GIZ, Vector2(_cx, _topo + 176), 6, 860.0)
	# abas: 2 fileiras de 3
	var cats := Skins.categorias(dados)
	for i in cats.size():
		var c: Dictionary = cats[i]
		var cat := String(c["id"])
		var r := Rect2(_cx - 450 + (i % 3) * 306, _topo + 214 + floori(i / 3.0) * 92, 288, 78)
		_abas.append({"r": r, "cat": cat, "atual": cat == aba})
		_botoes.append({"r": r, "acao": "aba_" + cat, "cor": AMARELO if cat == aba else COR_PORTA, "ligado": false})
		_rot(String(c["nome"]).to_upper(), Texto.BOWLBY, 34, Texto.TINTA if cat == aba else GIZ, r.get_center() + Vector2(0, 13), 0 if cat == aba else 6, 270.0)
	var texto_aba := ""
	for cc: Variant in cats:
		if String((cc as Dictionary)["id"]) == aba:
			texto_aba = String((cc as Dictionary).get("texto", ""))
	_rot(texto_aba, Texto.KALAM, 30, GIZ, Vector2(_cx, _topo + 444), 6, 860.0)
	# cartões das skins: 2 colunas
	var lista := Skins.da_categoria(dados, aba)
	var em_uso := String(Estado.skin(aba).get("id", ""))
	for i in lista.size():
		var s: Dictionary = lista[i]
		var col := i % 2
		var lin := floori(i / 2.0)
		var r := Rect2(_cx - 450 + col * 460, _topo + 480 + lin * 236, 440, 214)
		var tem := Skins.tem(Estado.skins, s)
		var usando := String(s["id"]) == em_uso
		_cartoes.append({"r": r, "skin": s, "usando": usando, "tem": tem})
		var l_nome := _rot(String(s["nome"]), Texto.BOWLBY, 30, Texto.TINTA, Vector2(r.position.x + 295, r.position.y + 50), 0, 250.0)
		Texto.quebrar(l_nome, 72.0)
		var rb := Rect2(r.position.x + 170, r.position.y + 96, 250, 96)
		if usando:
			_rot("EM USO", Texto.BOWLBY, 36, Color("#1a6b2a"), rb.get_center() + Vector2(0, 14), 0, 240.0)
		elif tem:
			_botoes.append({"r": rb, "acao": "usar_" + String(s["id"]), "cor": VERDE, "ligado": false})
			_rot("USAR", Texto.BOWLBY, 38, Texto.CREME, rb.get_center() + Vector2(0, 14), 6, 230.0)
		else:
			var preco := int(s.get("preco", 0))
			var da := Estado.figurinhas >= preco
			_botoes.append({"r": rb, "acao": "comprar_" + String(s["id"]), "cor": AMARELO if da else APAGADO, "ligado": da})
			_rot("TROCAR", Texto.BOWLBY, 32, Texto.TINTA, rb.get_center() + Vector2(0, -2), 0, 230.0)
			_rot("%d figurinhas" % preco, Texto.KALAM, 26, Texto.TINTA, rb.get_center() + Vector2(0, 34), 0, 230.0)
		if aba == "numero":
			var cor := _cor_numero(s)
			_rot("10", Texto.ANTON, 64, cor, r.position + Vector2(86, 150), 10, 140.0)
	var y_base := _topo + ARMARIO.y - 150
	var rt := Rect2(_cx - 450, y_base, 430, 110)
	_botoes.append({"r": rt, "acao": "meu_time", "cor": COR_PORTA, "ligado": false})
	_rot("MEU TIME", Texto.BOWLBY, 42, Texto.CREME, rt.get_center() + Vector2(0, 15), 8, 400.0)
	var rv := Rect2(_cx + 20, y_base, 430, 110)
	_botoes.append({"r": rv, "acao": "voltar", "cor": COR_MADEIRA, "ligado": false})
	_rot("VOLTAR", Texto.BOWLBY, 44, Texto.CREME, rv.get_center() + Vector2(0, 16), 8, 400.0)
	_desenho.queue_redraw()


func _cor_numero(s: Dictionary) -> Color:
	var c := String(s.get("cor", "time"))
	if c == "time":
		return MeuTime.kit(Estado.meu_time)["num"]
	return Color(c)


func _rot(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.MEIO, contorno, Texto.TINTA, larg)
	_conteudo.add_child(l)
	return l


# ------------------------------------------------------------------ toque

func tocar(p: Vector2) -> void:
	_apertado = _acao_em(p)
	_desenho.queue_redraw()


func soltar(p: Vector2) -> void:
	var era := _apertado
	_apertado = ""
	_desenho.queue_redraw()
	if era == "" or _acao_em(p) != era:
		return
	acionar(era)


## Executa uma ação ("aba_<cat>", "comprar_<id>", "usar_<id>", "meu_time", "voltar").
## Devolve true se comprou ou trocou. Também usada pela captura.
func acionar(acao: String) -> bool:
	if acao == "voltar":
		fechar()
		return false
	if acao == "meu_time":
		fechar()
		quer_time.emit()
		return false
	if acao.begins_with("aba_"):
		aba = acao.trim_prefix("aba_")
		Juice.som("toque")
		_montar()
		return false
	if acao.begins_with("usar_"):
		var id := acao.trim_prefix("usar_")
		if not Estado.usar_skin(id):
			return _negar()
		Juice.som("toque")
		Juice.vibrar(14, 0.3)
		mudou.emit(id, false)
		_montar()
		return true
	if acao.begins_with("comprar_"):
		var id2 := acao.trim_prefix("comprar_")
		var r := Estado.comprar_skin(id2)
		if not bool(r["ok"]):
			return _negar()
		Juice.som("compra")
		Juice.vibrar(30, 0.5)
		var onde := centro(acao)
		Faiscas.soltar(self, onde, Faiscas.Tipo.CONFETE, 18, 0.9)
		mudou.emit(id2, true)
		_montar()
		return true
	return false


func _negar() -> bool:
	Juice.som("sem_grana")
	Juice.vibrar(30, 0.35)
	var tw := create_tween()
	for k in 4:
		tw.tween_property(_conteudo, "position:x", 10.0 if k % 2 == 0 else -10.0, 0.04)
	tw.tween_property(_conteudo, "position:x", 0.0, 0.04)
	return false


func centro(acao: String) -> Vector2:
	for b: Dictionary in _botoes:
		if String(b["acao"]) == acao:
			return (b["r"] as Rect2).get_center()
	return Vector2(_cx, _topo + 400)


func _acao_em(p: Vector2) -> String:
	for b: Dictionary in _botoes:
		if (b["r"] as Rect2).grow(8).has_point(p):
			return String(b["acao"])
	return ""


# ------------------------------------------------------------------ desenho

func _desenhar() -> void:
	var d := _desenho
	d.draw_rect(area_tela, COR_FUNDO, true)
	var arm := Rect2(_cx - ARMARIO.x * 0.5, _topo, ARMARIO.x, ARMARIO.y)
	d.draw_rect(Rect2(arm.position + Vector2(10, 16), arm.size), Color(0, 0, 0, 0.5), true)
	d.draw_rect(arm.grow(22), COR_MADEIRA, true)
	d.draw_rect(arm.grow(22), Texto.TINTA, false, 6.0)
	d.draw_rect(arm, Color("#1e3348"), true)
	# chapa do armário: frisos de metal e furinhos de ventilação lá em cima
	for i in 5:
		var y := _topo + 300 + i * 260
		d.draw_line(Vector2(arm.position.x + 30, y), Vector2(arm.end.x - 30, y), Color(1, 1, 1, 0.04), 18.0)
	for i in 12:
		d.draw_rect(Rect2(arm.position.x + 40 + i * 76, _topo + 22, 50, 8), Color(0, 0, 0, 0.35), true)
	d.draw_rect(arm, Texto.TINTA, false, 4.0)
	for c: Dictionary in _cartoes:
		var r: Rect2 = c["r"]
		d.draw_rect(Rect2(r.position + Vector2(6, 10), r.size), Color(0, 0, 0, 0.4), true)
		d.draw_rect(r, PAPEL if not bool(c["usando"]) else Color("#d7e8cf"), true)
		d.draw_rect(r, AMARELO if bool(c["usando"]) else Texto.TINTA, false, 7.0 if bool(c["usando"]) else 5.0)
		_previa(c["skin"], Rect2(r.position + Vector2(18, 26), Vector2(140, 162)), bool(c["tem"]))
	for b: Dictionary in _botoes:
		var r: Rect2 = b["r"]
		var desce := 6.0 if _apertado == String(b["acao"]) else 0.0
		d.draw_rect(Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, 0.45), true)
		var rr := Rect2(r.position + Vector2(0, desce), r.size)
		d.draw_rect(rr, b["cor"], true)
		if bool(b["ligado"]):
			var brilho := 0.5 + 0.5 * sin(_t * 5.0)
			d.draw_rect(rr.grow(4 + brilho * 4), Color(AMARELO, 0.35), false, 4.0)
		d.draw_rect(rr, Texto.TINTA, false, 6.0)


## Miniatura da skin, desenhada por código no canto do cartão.
func _previa(s: Dictionary, r: Rect2, tem: bool) -> void:
	var d := _desenho
	var c := r.get_center()
	var cor_txt := String(s.get("cor", "#ffffff"))
	var cor := Color(cor_txt) if cor_txt != "time" else Color(String(MeuTime.limpar(Estado.meu_time)["cor1"]))
	d.draw_rect(r, Color(0, 0, 0, 0.08), true)
	match String(s.get("cat", "")):
		"campo":
			var g := Rect2(r.position + Vector2(6, 16), r.size - Vector2(12, 32))
			d.draw_rect(g, cor, true)
			d.draw_rect(g.grow(-8), Color(1, 1, 1, 0.8), false, 3.0)
			d.draw_line(Vector2(g.position.x + 8, c.y), Vector2(g.end.x - 8, c.y), Color(1, 1, 1, 0.8), 3.0)
			d.draw_arc(c, 22.0, 0, TAU, 24, Color(1, 1, 1, 0.8), 3.0, true)
			d.draw_rect(g, Texto.TINTA, false, 4.0)
		"bola":
			d.draw_circle(c + Vector2(4, 8), 50.0, Color(0, 0, 0, 0.25))
			d.draw_circle(c, 52.0, Texto.TINTA)
			d.draw_circle(c, 46.0, cor)
			d.draw_colored_polygon(_poligono(c, 15.0, 5, -PI / 2), Color("#2b2b2b"))
			for k in 5:
				var a := -PI / 2 + TAU * k / 5.0
				d.draw_line(c + Vector2.from_angle(a) * 15.0, c + Vector2.from_angle(a) * 42.0, Color("#2b2b2b"), 3.0)
		"kombi":
			var corpo := Rect2(r.position.x + 6, c.y - 40, r.size.x - 12, 70)
			d.draw_rect(corpo, cor, true)
			d.draw_rect(Rect2(corpo.position, Vector2(corpo.size.x, 26)), Color("#f6f1e4"), true)
			for k in 3:
				d.draw_rect(Rect2(corpo.position.x + 10 + k * 42, corpo.position.y + 32, 32, 22), Color("#8fd3ff"), true)
			d.draw_rect(corpo, Texto.TINTA, false, 4.0)
			for x: float in [corpo.position.x + 30, corpo.end.x - 30]:
				d.draw_circle(Vector2(x, corpo.end.y + 4), 16.0, Texto.TINTA)
				d.draw_circle(Vector2(x, corpo.end.y + 4), 7.0, Color("#c9c9c9"))
		"rede":
			var g2 := r.grow(-10)
			d.draw_rect(g2, Color("#2a3b2c"), true)
			var c2 := Color(String(s.get("cor2", cor_txt))) if cor_txt != "time" else Color(String(MeuTime.limpar(Estado.meu_time)["cor2"]))
			for k in 7:
				var x := g2.position.x + g2.size.x * k / 6.0
				d.draw_line(Vector2(x, g2.position.y), Vector2(x, g2.end.y), cor if k % 2 == 0 else c2, 3.0)
			for k in 8:
				var y := g2.position.y + g2.size.y * k / 7.0
				d.draw_line(Vector2(g2.position.x, y), Vector2(g2.end.x, y), c2 if k % 2 == 0 else cor, 3.0)
			d.draw_rect(g2, Color.WHITE, false, 6.0)
		"comemoracao":
			_boneco(c, String(s.get("pose", "braco")), cor)
		"numero":
			# a camisa; o número vem num rótulo por cima (fonte de verdade)
			var camisa := PackedVector2Array()
			for v: Vector2 in [Vector2(-30, -70), Vector2(-62, -56), Vector2(-70, -20), Vector2(-50, -14), Vector2(-46, 70),
					Vector2(46, 70), Vector2(50, -14), Vector2(70, -20), Vector2(62, -56), Vector2(30, -70), Vector2(0, -56)]:
				camisa.append(c + v)
			d.draw_colored_polygon(camisa, Color(String(MeuTime.limpar(Estado.meu_time)["cor1"])))
			camisa.append(camisa[0])
			d.draw_polyline(camisa, Texto.TINTA, 4.0, true)
	if not tem:
		# cadeadinho no canto
		var cad := r.position + Vector2(r.size.x - 22, 22)
		d.draw_arc(cad + Vector2(0, -4), 10.0, PI, TAU, 12, Texto.TINTA, 4.0, true)
		d.draw_rect(Rect2(cad + Vector2(-14, -4), Vector2(28, 22)), AMARELO, true)
		d.draw_rect(Rect2(cad + Vector2(-14, -4), Vector2(28, 22)), Texto.TINTA, false, 3.0)


## Bonequinho de giz fazendo a comemoração.
func _boneco(c: Vector2, pose: String, cor: Color) -> void:
	var d := _desenho
	var cabeca := c + Vector2(0, -50)
	var ombro := c + Vector2(0, -28)
	var quadril := c + Vector2(0, 22)
	var giro := 0.0
	var bracos: Array[Vector2] = [Vector2(-34, -20), Vector2(30, -52)]
	var pernas: Array[Vector2] = [Vector2(-22, 52), Vector2(22, 52)]
	match pose:
		"aviao":
			giro = -0.3
			bracos = [Vector2(-56, 0), Vector2(56, 0)]
		"cambalhota":
			giro = 2.4
			d.draw_arc(c, 76.0, -2.4, 0.6, 18, Color(cor, 0.9), 5.0, true)
		"joelho":
			quadril = c + Vector2(0, 30)
			bracos = [Vector2(-40, -44), Vector2(40, -44)]
			pernas = [Vector2(-44, 8), Vector2(30, 40)]
		"danca":
			bracos = [Vector2(-40, -40), Vector2(36, 12)]
			pernas = [Vector2(-30, 50), Vector2(14, 34)]
	var t := Transform2D(giro, Vector2.ZERO)
	var pts: Array[Vector2] = [cabeca, ombro, quadril]
	for k in pts.size():
		pts[k] = c + t * (pts[k] - c)
	d.draw_line(pts[1], pts[2], cor, 9.0, true)
	for b in bracos:
		d.draw_line(pts[1], pts[1] + t.basis_xform(b), cor, 7.0, true)
	for pe in pernas:
		d.draw_line(pts[2], pts[2] + t.basis_xform(pe), cor, 7.0, true)
	d.draw_circle(pts[0], 16.0, Texto.TINTA)
	d.draw_circle(pts[0], 12.0, Color("#e0ac69"))


func _poligono(c: Vector2, raio: float, n: int, giro: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in n:
		p.append(c + Vector2.from_angle(giro + TAU * k / n) * raio)
	return p
