class_name SubidaTela
extends Node2D
## Subida de estágio: festa com o craque novo e depois a escolha do time que sobe.
## O jogador fica com o time que montou ou veste a camisa de um dos 20 clubes de
## mentirinha da Série A (data/clubes.json). Só escolhe aqui; quem aplica é o main.

const COLUNAS := 4
const CARTA := Vector2(236, 212)
const ESCUDO_ALT := 118.0
const COR_FAIXA := Color("#1f8a3a")
const COR_OK := Color("#2f8f3a")
const COR_CARTA := Color("#f3e6c8")
const COR_SEL := Color("#ffd23f")
const PAPEL: Array[Color] = [Color("#ffd23f"), Color("#39b54a"), Color("#1d4f91"), Color.WHITE]

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
## "festa" (o craque novo) ou "time" (a grade de escudos).
var etapa := ""

var _tier := 11
var _estagio := 2
var _opcoes: Array[Dictionary] = []
var _escolha := 0
var _resposta: Callable
var _apertado := -2
var _t := 0.0
var _escuro := 0.0
var _topo := 0.0
var _cx := 540.0

var _desenho: Node2D
var _textos: Node2D
var _boleiro: Sprite2D
var _tw: Tween


func _ready() -> void:
	visible = false
	_desenho = Node2D.new()
	_desenho.draw.connect(_desenhar)
	add_child(_desenho)
	_boleiro = Sprite2D.new()
	_boleiro.centered = false
	add_child(_boleiro)
	_textos = Node2D.new()
	add_child(_textos)


## Abre a festa da subida para o `estagio` com o boleiro `tier`. `resposta` recebe o time escolhido.
func abrir(estagio: int, tier: int, resposta: Callable) -> void:
	_estagio = estagio
	_tier = tier
	_resposta = resposta
	_opcoes = [MeuTime.limpar(Estado.meu_time)]
	for c in GameData.clubes_do_estagio(estagio):
		if String(c["nome"]) != String(_opcoes[0]["nome"]):
			_opcoes.append(c)
	_escolha = 0
	ativo = true
	visible = true
	_t = 0.0
	_mostrar_festa()


func _mostrar_festa() -> void:
	etapa = "festa"
	_limpar_textos()
	_posicionar()
	var j := GameData.jogador_por_tier(_tier)
	GameData.aplicar(_boleiro, "jogadores/%s_celebrate_d" % String(j.get("id", "leo_pele")))
	_boleiro.visible = true
	var c := Vector2(_cx, area_tela.position.y + area_tela.size.y * 0.5)
	_boleiro.position = c + Vector2(0, 170)
	var nome_est := String(GameData.estagio(_estagio).get("placa", "ESTÁDIO"))
	_rot("SUBIU PRO", Texto.LUCKIEST, 70, Color("#ffd23f"), c + Vector2(0, -470), 14, 900.0)
	_rot(nome_est + "!", Texto.LUCKIEST, 112, Color("#ffd23f"), c + Vector2(0, -350), 16, 1000.0)
	_rot(GameData.nome_exibido(j), Texto.BOWLBY, 54, Texto.CREME, c + Vector2(0, 270), 10, 900.0)
	_rot("nível %d, o primeiro craque do %s" % [_tier, String(GameData.estagio(_estagio).get("nome", ""))],
		Texto.KALAM, 34, Texto.CREME, c + Vector2(0, 326), 8, 940.0)
	_rot("A Várzea continua jogando e rendendo enquanto você está lá.", Texto.KALAM, 32, Texto.CREME,
		c + Vector2(0, 382), 8, 940.0)
	_botao_txt("ESCOLHER O TIME", c + Vector2(0, 545))
	_escuro = 0.0
	_boleiro.scale = Vector2.ONE * 0.6
	_boleiro.modulate = Color(3, 3, 3, 1)
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "_escuro", 1.0, 0.2)
	_tw.tween_property(_boleiro, "scale", Vector2.ONE * 1.5, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_boleiro, "modulate", Color.WHITE, 0.4)
	Juice.som("subida")
	Juice.som("estouro", 1.0, -3.0)
	Juice.vibrar(220, 0.9)
	Juice.tremer(0.9)
	Faiscas.soltar(self, c + Vector2(-250, -200), Faiscas.Tipo.CONFETE, 30, 1.3)
	Faiscas.soltar(self, c + Vector2(250, -200), Faiscas.Tipo.CONFETE, 30, 1.3)


func _mostrar_time() -> void:
	etapa = "time"
	_limpar_textos()
	_posicionar()
	_boleiro.visible = false
	_rot("QUAL TIME SOBE?", Texto.LUCKIEST, 76, Color("#ffd23f"), Vector2(_cx, _topo + 96), 14, 1000.0)
	_rot("Fica com o seu time ou veste a camisa de um clube da Série A.", Texto.KALAM, 32, Texto.CREME,
		Vector2(_cx, _topo + 156), 8, 1000.0)
	for i in _opcoes.size():
		var r := _carta(i)
		var nome := "SEU TIME" if i == 0 else String(_opcoes[i]["nome"])
		var l := _rot(nome, Texto.ANTON, 26, Texto.TINTA, Vector2(r.get_center().x, r.position.y + 178), 0, CARTA.x - 16)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size.y = 80
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		if i == 0:
			l.add_theme_color_override("font_color", Color("#b3001e"))
	_botao_txt("É ESSE!", Vector2(_cx, _botao_rect().get_center().y + 20))
	_desenho.queue_redraw()


func _posicionar() -> void:
	_cx = area_tela.get_center().x
	_topo = area_tela.position.y + maxf(10.0, (area_tela.size.y - 1880.0) * 0.5)


func _carta(i: int) -> Rect2:
	var col := i % COLUNAS
	var lin := floori(i / float(COLUNAS))
	var x0 := _cx - CARTA.x * COLUNAS * 0.5 - 6.0 * (COLUNAS - 1) * 0.5
	return Rect2(x0 + col * (CARTA.x + 6.0), _topo + 200 + lin * (CARTA.y + 8.0), CARTA.x, CARTA.y)


func _botao_rect() -> Rect2:
	if etapa == "festa":
		var c := Vector2(_cx, area_tela.position.y + area_tela.size.y * 0.5)
		return Rect2(c.x - 330, c.y + 460, 660, 130)
	var fim := _carta(_opcoes.size() - 1).end.y
	return Rect2(_cx - 330, fim + 30, 660, 130)


# ------------------------------------------------------------------ toque

func tocar(p: Vector2) -> void:
	_apertado = _item_em(p)
	_desenho.queue_redraw()


func soltar(p: Vector2) -> void:
	var era := _apertado
	_apertado = -2
	_desenho.queue_redraw()
	if era == -2 or _item_em(p) != era:
		return
	if era == -1:
		if etapa == "festa":
			_mostrar_time()
		else:
			_fechar()
		return
	if etapa == "time":
		_escolha = era
		_desenho.queue_redraw()


## -1 = botão de baixo; 0.. = carta de time; -2 = nada.
func _item_em(p: Vector2) -> int:
	if _botao_rect().grow(14).has_point(p):
		return -1
	if etapa == "time":
		for i in _opcoes.size():
			if _carta(i).has_point(p):
				return i
	return -2


## Para a captura e os testes: escolhe a carta `i` e confirma.
func escolher(i: int) -> void:
	if etapa == "festa":
		_mostrar_time()
	_escolha = clampi(i, 0, _opcoes.size() - 1)
	_fechar()


func opcoes() -> Array[Dictionary]:
	return _opcoes


func _fechar() -> void:
	if not ativo:
		return
	ativo = false
	var t := _opcoes[_escolha]
	var cb := _resposta
	_resposta = Callable()
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 0.0, 0.2)
	_tw.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0
		_limpar_textos())
	if cb.is_valid():
		cb.call(t, _escolha == 0)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if etapa == "festa":
		_boleiro.rotation = sin(_t * 6.0) * 0.04
	_desenho.queue_redraw()


# ------------------------------------------------------------------ desenho

func _limpar_textos() -> void:
	for c in _textos.get_children():
		c.queue_free()


func _rot(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.MEIO, contorno, Texto.TINTA, larg)
	_textos.add_child(l)
	return l


func _botao_txt(texto: String, base: Vector2) -> void:
	_rot(texto, Texto.BOWLBY, 54, Texto.CREME, base, 10, 640.0)


func _desenhar() -> void:
	_desenho.draw_rect(area_tela, Color(0.02, 0.06, 0.03, 0.82 * _escuro if etapa == "festa" else 0.9), true)
	if etapa == "festa":
		var c := _boleiro.position + Vector2(0, -150)
		var n := 16
		for i in n:
			var ang := _t * 0.7 + TAU * i / n
			var p1 := c + Vector2.from_angle(ang - 0.08) * 760.0
			var p2 := c + Vector2.from_angle(ang + 0.08) * 760.0
			var cor := Color("#ffd23f") if i % 2 == 0 else Color("#39b54a")
			_desenho.draw_colored_polygon(PackedVector2Array([c, p1, p2]), Color(cor, 0.2 * _escuro))
		# papel picado caindo
		for i in 60:
			var x := fposmod(i * 137.0 + sin(_t + i) * 40.0, area_tela.size.x) + area_tela.position.x
			var y := fposmod(i * 211.0 + _t * (120.0 + (i % 5) * 30.0), area_tela.size.y) + area_tela.position.y
			var cor_p: Color = PAPEL[i % PAPEL.size()]
			_desenho.draw_set_transform(Vector2(x, y), _t * 3.0 + i, Vector2.ONE)
			_desenho.draw_rect(Rect2(-7, -4, 14, 8), Color(cor_p, _escuro))
		_desenho.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# faixa verde atrás do título
		var fy := area_tela.position.y + area_tela.size.y * 0.5 - 400
		var pts := PackedVector2Array([Vector2(_cx - 520, fy - 70), Vector2(_cx + 520, fy - 90), Vector2(_cx + 480, fy + 70), Vector2(_cx - 500, fy + 84)])
		_desenho.draw_colored_polygon(pts, Color(COR_FAIXA, _escuro))
		var fecha := pts.duplicate()
		fecha.append(pts[0])
		_desenho.draw_polyline(fecha, Color(Texto.TINTA, _escuro), 6.0)
	else:
		for i in _opcoes.size():
			var r := _carta(i)
			var sel := i == _escolha
			var desce := 4.0 if i == _apertado else 0.0
			var rr := Rect2(r.position + Vector2(0, desce), r.size)
			_desenho.draw_rect(Rect2(r.position + Vector2(5, 8), r.size), Color(0, 0, 0, 0.45), true)
			_desenho.draw_rect(rr, COR_CARTA if not sel else Color("#fff6d0"), true)
			_desenho.draw_rect(rr, COR_SEL if sel else Texto.TINTA, false, 10.0 if sel else 4.0)
			Escudo.desenhar(_desenho, rr.position + Vector2(rr.size.x * 0.5, 80), ESCUDO_ALT, _opcoes[i])
	var b := _botao_rect()
	var desce_b := 6.0 if _apertado == -1 else 0.0
	_desenho.draw_rect(Rect2(b.position + Vector2(0, 10), b.size), Color(0, 0, 0, 0.45), true)
	var bb := Rect2(b.position + Vector2(0, desce_b), b.size)
	_desenho.draw_rect(bb, COR_OK, true)
	_desenho.draw_rect(Rect2(bb.position, Vector2(bb.size.x, 16)), Color(1, 1, 1, 0.18), true)
	_desenho.draw_rect(bb, Texto.TINTA, false, 6.0)
