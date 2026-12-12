class_name LojaTela
extends Node2D
## A Banca: a loja do jogo (pacotes de figurinhas, sem anúncios, pacote de iniciante) e os
## vídeos com prêmio. Etapa 12: só layout. Os botões mostram "em breve" e nada cobra nem
## toca vídeo; quem ligar a loja de verdade troca `_em_breve` pela compra/vídeo.
## Os itens vêm de data/loja.json.

const BANCA := Vector2(980, 1500)
const COR_FUNDO := Color(0.03, 0.02, 0.01, 0.88)
const VERDE_BANCA := Color("#1f6b3a")
const VERDE_ESCURO := Color("#174f2b")
const LONA_A := Color("#e0241b")
const LONA_B := Color("#f6f1e4")
const GIZ := Color("#f6f1e4")
const AMARELO := Color("#ffd23f")
const PAPEL := Color("#f3e6c8")
const APAGADO := Color("#9a8f84")
const TV := Color("#2b2f36")

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var aba := "pacotes"
## Último botão de compra/vídeo tocado (a captura confere).
var ultimo_pedido := ""

var _cx := 540.0
var _topo := 0.0
var _t := 0.0
var _botoes: Array[Dictionary] = []   # [{"r", "acao", "cor", "ligado"}]
var _cartoes: Array[Dictionary] = []  # [{"r", "item", "tipo"}]
var _abas: Array[Dictionary] = []     # [{"r", "id", "atual"}]
var _apertado := ""
var _desenho: Node2D
var _conteudo: Node2D
var _l_nota: Label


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
	ultimo_pedido = ""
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
	_topo = area_tela.position.y + maxf(16.0, (area_tela.size.y - BANCA.y) * 0.5)
	_rot("A BANCA", Texto.LUCKIEST, 80, AMARELO, Vector2(_cx, _topo + 252), 12, 860.0)
	_rot("Figurinha, pacote e vídeo com prêmio", Texto.KALAM, 32, GIZ, Vector2(_cx, _topo + 300), 6, 860.0)
	var nomes := {"pacotes": "PACOTES", "videos": "VÍDEOS"}
	var i := 0
	for id: String in ["pacotes", "videos"]:
		var r := Rect2(_cx - 450 + i * 460, _topo + 322, 440, 80)
		_abas.append({"r": r, "id": id, "atual": id == aba})
		_botoes.append({"r": r, "acao": "aba_" + id, "cor": AMARELO if id == aba else VERDE_ESCURO, "ligado": false})
		_rot(String(nomes[id]), Texto.BOWLBY, 38, Texto.TINTA if id == aba else GIZ, r.get_center() + Vector2(0, 14), 0 if id == aba else 6, 400.0)
		i += 1
	if aba == "videos":
		_montar_videos()
	else:
		_montar_pacotes()
	var rv := Rect2(_cx - 215, _topo + BANCA.y - 150, 430, 110)
	_botoes.append({"r": rv, "acao": "voltar", "cor": Color("#8a5a2b"), "ligado": false})
	_rot("VOLTAR", Texto.BOWLBY, 44, Texto.CREME, rv.get_center() + Vector2(0, 16), 8, 400.0)
	_l_nota = _rot("Compras e vídeos chegam no lançamento", Texto.KALAM, 30, Color(GIZ, 0.85), Vector2(_cx, _topo + BANCA.y - 172), 6, 860.0)
	_desenho.queue_redraw()


func _montar_pacotes() -> void:
	var lista: Array = GameData.loja.get("pacotes", [])
	var col := 0
	var lin := 0
	for v: Variant in lista:
		var it := v as Dictionary
		var r: Rect2
		if bool(it.get("destaque", false)):
			r = Rect2(_cx - 450, _topo + 424, 900, 240)
		else:
			r = Rect2(_cx - 450 + col * 460, _topo + 684 + lin * 296, 440, 278)
			col += 1
			if col == 2:
				col = 0
				lin += 1
		_cartoes.append({"r": r, "item": it, "tipo": "pacote"})
		var acao := "comprar_" + String(it["id"])
		if bool(it.get("destaque", false)):
			_rot(String(it["nome"]).to_upper(), Texto.BOWLBY, 40, Texto.TINTA, Vector2(r.position.x + 560, r.position.y + 100), 0, 560.0)
			var l_txt := _rot(String(it.get("texto", "")), Texto.KALAM, 30, Texto.TINTA, Vector2(r.position.x + 560, r.position.y + 136), 0, 540.0)
			Texto.quebrar(l_txt, 56.0)
			var rb := Rect2(r.position.x + 380, r.position.y + 168, 360, 56)
			_botoes.append({"r": rb, "acao": acao, "cor": APAGADO, "ligado": false})
			_rot("EM BREVE", Texto.BOWLBY, 34, Texto.CREME, rb.get_center() + Vector2(0, 11), 6, 330.0)
			_rot(String(it.get("selo", "")), Texto.BOWLBY, 24, Texto.CREME, Vector2(r.end.x - 130, r.position.y + 45), 5, 200.0)
		else:
			var l_nome := _rot(String(it["nome"]), Texto.BOWLBY, 30, Texto.TINTA, Vector2(r.position.x + 290, r.position.y + 50), 0, 250.0)
			Texto.quebrar(l_nome, 72.0)
			var l_txt2 := _rot(String(it.get("texto", "")), Texto.KALAM, 26, Texto.TINTA, Vector2(r.position.x + 290, r.position.y + 140), 0, 250.0)
			Texto.quebrar(l_txt2, 64.0)
			var rb2 := Rect2(r.position.x + 30, r.position.y + 200, 380, 62)
			_botoes.append({"r": rb2, "acao": acao, "cor": APAGADO, "ligado": false})
			_rot("EM BREVE", Texto.BOWLBY, 32, Texto.CREME, rb2.get_center() + Vector2(0, 12), 6, 340.0)


func _montar_videos() -> void:
	var lista: Array = GameData.loja.get("videos", [])
	for k in lista.size():
		var it := lista[k] as Dictionary
		var r := Rect2(_cx - 450, _topo + 424 + k * 220, 900, 200)
		_cartoes.append({"r": r, "item": it, "tipo": "video"})
		_rot(String(it["nome"]), Texto.BOWLBY, 36, Texto.TINTA, Vector2(r.position.x + 520, r.position.y + 58), 0, 600.0)
		_rot(String(it.get("texto", "")), Texto.KALAM, 30, Texto.TINTA, Vector2(r.position.x + 520, r.position.y + 96), 0, 600.0)
		_rot("Onde: " + String(it.get("onde", "")), Texto.KALAM, 24, Color(Texto.TINTA, 0.7), Vector2(r.position.x + 520, r.position.y + 128), 0, 600.0)
		var rb := Rect2(r.position.x + 330, r.position.y + 142, 380, 46)
		_botoes.append({"r": rb, "acao": "video_" + String(it["id"]), "cor": APAGADO, "ligado": false})
		_rot("ASSISTIR  ·  em breve", Texto.BOWLBY, 26, Texto.CREME, rb.get_center() + Vector2(0, 9), 5, 350.0)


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


## Executa uma ação ("aba_pacotes", "aba_videos", "comprar_<id>", "video_<id>", "voltar").
## Compras e vídeos ainda não existem: devolve false e avisa "em breve". Também usada pela captura.
func acionar(acao: String) -> bool:
	if acao == "voltar":
		fechar()
		return false
	if acao.begins_with("aba_"):
		aba = acao.trim_prefix("aba_")
		Juice.som("toque")
		_montar()
		return false
	if acao.begins_with("comprar_") or acao.begins_with("video_"):
		ultimo_pedido = acao
		_em_breve(acao)
		return false
	return false


## Lugar de ligar a compra (Google Play Billing) e o vídeo com prêmio.
func _em_breve(acao: String) -> void:
	Juice.som("toque")
	Juice.vibrar(12, 0.2)
	var nome := ""
	for c: Dictionary in _cartoes:
		var it: Dictionary = c["item"]
		if acao.ends_with("_" + String(it["id"])):
			nome = String(it["nome"])
	if _l_nota != null:
		_l_nota.text = "%s chega no lançamento" % nome if nome != "" else "Chega no lançamento"
		_l_nota.modulate = AMARELO
		var tw := create_tween()
		tw.tween_property(_l_nota, "scale", Vector2(1.08, 1.08), 0.08)
		tw.tween_property(_l_nota, "scale", Vector2.ONE, 0.12)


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
	var bx := Rect2(_cx - BANCA.x * 0.5, _topo, BANCA.x, BANCA.y)
	d.draw_rect(Rect2(bx.position + Vector2(10, 16), bx.size), Color(0, 0, 0, 0.5), true)
	d.draw_rect(bx.grow(18), Texto.TINTA, true)
	d.draw_rect(bx, VERDE_BANCA, true)
	# lona listrada da banca de jornal, com a barra ondulada embaixo
	var lona_h := 120.0
	var listras := 10
	var lw := bx.size.x / listras
	for k in listras:
		var rk := Rect2(bx.position.x + k * lw, _topo, lw, lona_h)
		d.draw_rect(rk, LONA_A if k % 2 == 0 else LONA_B, true)
		var meio := Vector2(rk.position.x + lw * 0.5, _topo + lona_h)
		d.draw_circle(meio, lw * 0.5, LONA_A if k % 2 == 0 else LONA_B)
	d.draw_line(Vector2(bx.position.x, _topo + lona_h), Vector2(bx.end.x, _topo + lona_h), Color(0, 0, 0, 0.18), 6.0)
	d.draw_rect(bx, Texto.TINTA, false, 5.0)
	for c: Dictionary in _cartoes:
		var r: Rect2 = c["r"]
		var it: Dictionary = c["item"]
		var destaque := bool(it.get("destaque", false))
		d.draw_rect(Rect2(r.position + Vector2(6, 10), r.size), Color(0, 0, 0, 0.4), true)
		d.draw_rect(r, Color("#fff4c2") if destaque else PAPEL, true)
		d.draw_rect(r, AMARELO if destaque else Texto.TINTA, false, 7.0 if destaque else 5.0)
		if destaque:
			var selo := Rect2(Vector2(r.end.x - 240, r.position.y + 14), Vector2(220, 44))
			d.draw_rect(selo, Color("#d8361f"), true)
			d.draw_rect(selo, Texto.TINTA, false, 3.0)
			_icone(String(it.get("icone", "")), r.position + Vector2(150, 120), 1.25)
		elif String(c["tipo"]) == "video":
			_icone(String(it.get("icone", "")), r.position + Vector2(120, 108), 0.95)
		else:
			_icone(String(it.get("icone", "")), r.position + Vector2(84, 98), 0.9)
	for b: Dictionary in _botoes:
		var r: Rect2 = b["r"]
		var desce := 6.0 if _apertado == String(b["acao"]) else 0.0
		d.draw_rect(Rect2(r.position + Vector2(0, 8), r.size), Color(0, 0, 0, 0.45), true)
		var rr := Rect2(r.position + Vector2(0, desce), r.size)
		d.draw_rect(rr, b["cor"], true)
		d.draw_rect(rr, Texto.TINTA, false, 5.0)


## Ícones desenhados por código: envelope, maço, caixa, iniciante, sem anúncios e as telinhas dos vídeos.
func _icone(id: String, c: Vector2, k: float) -> void:
	var d := _desenho
	match id:
		"envelope":
			_envelope(c, k, 0.0)
		"maco":
			for i in 3:
				_envelope(c + Vector2(-14 + i * 14, 14 - i * 14) * k, k * 0.9, -0.12 + i * 0.12)
		"caixa":
			var cx := Rect2(c + Vector2(-56, -30) * k, Vector2(112, 76) * k)
			d.draw_rect(cx, Color("#c98d4a"), true)
			d.draw_rect(cx, Texto.TINTA, false, 4.0)
			d.draw_line(c + Vector2(-56, -12) * k, c + Vector2(56, -12) * k, Texto.TINTA, 3.0)
			for i in 4:
				_envelope(c + Vector2(-36 + i * 24, -44) * k, k * 0.45, -0.2 + i * 0.13)
		"iniciante":
			var pts := PackedVector2Array()
			for i in 16:
				var raio := (70.0 if i % 2 == 0 else 50.0) * k
				var a := i * TAU / 16.0 + _t * 0.4
				pts.append(c + Vector2(cos(a), sin(a)) * raio)
			d.draw_colored_polygon(pts, AMARELO)
			pts.append(pts[0])
			d.draw_polyline(pts, Texto.TINTA, 4.0, true)
			_envelope(c, k * 0.8, -0.1)
		"sem_anuncios":
			_tela_tv(c, k)
			d.draw_arc(c, 46.0 * k, 0.0, TAU, 28, Color("#d8361f"), 8.0, true)
			d.draw_line(c + Vector2(-32, -32) * k, c + Vector2(32, 32) * k, Color("#d8361f"), 8.0, true)
		"torcida":
			_tela_tv(c, k)
			d.draw_line(c + Vector2(-18, 20) * k, c + Vector2(-18, -24) * k, GIZ, 4.0, true)
			var onda := PackedVector2Array([c + Vector2(-18, -24) * k, c + Vector2(2, -28) * k, c + Vector2(24, -18) * k,
				c + Vector2(24, 2) * k, c + Vector2(2, -4) * k, c + Vector2(-18, 0) * k])
			d.draw_colored_polygon(onda, Color("#d8361f"))
		"offline":
			_tela_tv(c, k)
			d.draw_arc(c, 26.0 * k, 0.0, TAU, 24, GIZ, 4.0, true)
			d.draw_line(c, c + Vector2(0, -18) * k, GIZ, 4.0, true)
			d.draw_line(c, c + Vector2(14, 6) * k, GIZ, 4.0, true)
		"contratar":
			_tela_tv(c, k)
			d.draw_circle(c + Vector2(0, -14) * k, 12.0 * k, GIZ)
			d.draw_rect(Rect2(c + Vector2(-16, 0) * k, Vector2(32, 26) * k), AMARELO, true)
		"peneira":
			_tela_tv(c, k)
			d.draw_circle(c + Vector2(0, -10) * k, 14.0 * k, GIZ)
			d.draw_arc(c + Vector2(0, -10) * k, 14.0 * k, 0.0, TAU, 16, Texto.TINTA, 2.0, true)
			d.draw_line(c + Vector2(-20, 24) * k, c + Vector2(20, 24) * k, GIZ, 5.0, true)


func _envelope(c: Vector2, k: float, giro: float) -> void:
	var d := _desenho
	d.draw_set_transform(c, giro, Vector2(k, k))
	d.draw_rect(Rect2(-40, -28, 80, 56), AMARELO, true)
	d.draw_rect(Rect2(-40, -28, 80, 56), Texto.TINTA, false, 4.0)
	d.draw_polyline(PackedVector2Array([Vector2(-40, -28), Vector2(0, 4), Vector2(40, -28)]), Texto.TINTA, 3.0, true)
	d.draw_circle(Vector2(0, 4), 7.0, Color("#d8361f"))
	d.draw_set_transform_matrix(Transform2D.IDENTITY)


func _tela_tv(c: Vector2, k: float) -> void:
	var d := _desenho
	var r := Rect2(c + Vector2(-62, -46) * k, Vector2(124, 92) * k)
	d.draw_rect(r.grow(6 * k), Texto.TINTA, true)
	d.draw_rect(r, TV, true)
	d.draw_line(c + Vector2(-20, -46) * k, c + Vector2(-34, -66) * k, Texto.TINTA, 4.0, true)
	d.draw_line(c + Vector2(20, -46) * k, c + Vector2(34, -66) * k, Texto.TINTA, 4.0, true)
	var play := PackedVector2Array([c + Vector2(40, 24) * k, c + Vector2(40, 40) * k, c + Vector2(54, 32) * k])
	d.draw_colored_polygon(play, AMARELO)
