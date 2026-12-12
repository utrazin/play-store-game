class_name VoltaTela
extends Node2D
## "Enquanto você tava fora": abre quando a pessoa volta depois de 5 min ou mais.
## A Tia da cantina chacoalha a lata de goiabada cheia de moedas e conta o que rendeu:
## quanto tempo ficou fora, o cachê, quem espera no meio-fio, convite de racha e presente.
## O cachê já entrou no placar ao abrir (fechar o jogo aqui não perde nada); o x3 paga o
## dobro a mais por figurinhas. O x2 com vídeo é só desenho por enquanto (etapa 12 liga).

signal escolheu(mult: float)

const PAPEL := Vector2(900, 1180)
const COR_FUNDO := Color(0.03, 0.02, 0.01, 0.86)
const COR_PAPEL := Color("#f3e6c8")
const COR_FAIXA := Color("#b3001e")
const AMARELO := Color("#ffd23f")
const VERDE := Color("#2f8f3a")

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var info: Dictionary = {}
## Figurinhas que o x3 custa (data/retorno.json).
var preco_x3 := 15

var _cx := 540.0
var _topo := 0.0
var _t := 0.0
var _apertado := ""
var _desenho: Node2D
var _conteudo: Node2D
var _lata: Node2D


func _ready() -> void:
	visible = false
	_desenho = Node2D.new()
	_desenho.draw.connect(_desenhar)
	add_child(_desenho)
	_lata = Node2D.new()
	_lata.draw.connect(_desenhar_tia)
	add_child(_lata)
	_conteudo = Node2D.new()
	add_child(_conteudo)


## info: {"segundos", "ganho", "fila", "racha": bool, "presente": bool}
func abrir(dados: Dictionary) -> void:
	info = dados
	ativo = true
	visible = true
	_t = 0.0
	Juice.som("abrir")
	_montar()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


func fechar() -> void:
	if not ativo:
		return
	ativo = false
	visible = false
	Juice.som("fechar")


func _process(delta: float) -> void:
	if ativo:
		_t += delta
		_lata.queue_redraw()


func _montar() -> void:
	for c in _conteudo.get_children():
		c.queue_free()
	_cx = area_tela.get_center().x
	_topo = area_tela.position.y + maxf(20.0, (area_tela.size.y - PAPEL.y) * 0.5)
	_rot("ENQUANTO VOCÊ", Texto.LUCKIEST, 64, AMARELO, Vector2(_cx, _topo + 78), 12, 820.0)
	_rot("TAVA FORA", Texto.LUCKIEST, 64, AMARELO, Vector2(_cx, _topo + 148), 12, 820.0)
	_rot("Você ficou fora " + _duracao(float(info.get("segundos", 0.0))), Texto.KALAM, 36, Texto.TINTA, Vector2(_cx, _topo + 236), 0, 820.0)
	# a fala da tia fica do lado da lata
	_rot("A pelada rendeu:", Texto.KALAM, 34, Texto.TINTA, Vector2(_cx + 150, _topo + 330), 0, 460.0)
	_rot(Texto.dinheiro(float(info.get("ganho", 0.0))), Texto.BOWLBY, 64, VERDE, Vector2(_cx + 150, _topo + 420), 0, 470.0)
	_rot("guardado na lata da Tia", Texto.KALAM, 28, Color(Texto.TINTA, 0.75), Vector2(_cx + 150, _topo + 470), 0, 460.0)
	var linhas: Array[String] = []
	var fila := int(info.get("fila", 0))
	if fila > 0:
		linhas.append("%d %s no meio-fio" % [fila, "moleque esperando" if fila == 1 else "moleques esperando"])
	if bool(info.get("racha", false)):
		linhas.append("Tem convite de racha esperando")
	if bool(info.get("presente", false)):
		linhas.append("O presente do dia está pronto")
	if bool(info.get("bau", false)):
		linhas.append("O baú do vestiário abriu")
	for i in linhas.size():
		_rot("• " + linhas[i], Texto.KALAM, 34, Texto.TINTA, Vector2(_cx, _topo + 676 + i * 50), 0, 800.0)
	var rp := _rect_pegar()
	_rot("PEGAR", Texto.BOWLBY, 50, Texto.CREME, rp.get_center() + Vector2(0, 18), 8, rp.size.x - 30)
	var rv := _rect_video()
	_rot("x2 com vídeo", Texto.BOWLBY, 30, Texto.CREME, rv.get_center() + Vector2(0, -2), 6, rv.size.x - 24)
	_rot("em breve", Texto.KALAM, 26, Color(Texto.CREME, 0.7), rv.get_center() + Vector2(0, 36), 5, rv.size.x - 24)
	var r3 := _rect_x3()
	_rot("x3", Texto.BOWLBY, 44, Texto.TINTA, r3.get_center() + Vector2(0, 4), 0, r3.size.x - 24)
	_rot("por %d figurinhas" % preco_x3, Texto.KALAM, 26, Texto.TINTA, r3.get_center() + Vector2(0, 40), 0, r3.size.x - 24)
	_desenho.queue_redraw()


func _duracao(s: float) -> String:
	var min_total := floori(s / 60.0)
	var h := floori(min_total / 60.0)
	var m := min_total % 60
	if h >= 24:
		return "%d dias e %d h" % [floori(h / 24.0), h % 24] if floori(h / 24.0) > 1 else "1 dia e %d h" % (h % 24)
	if h > 0:
		return "%d h %02d min" % [h, m] if m > 0 else ("%d h" % h)
	return "%d min" % m


func _rot(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.MEIO, contorno, Texto.TINTA, larg)
	_conteudo.add_child(l)
	return l


func _papel() -> Rect2:
	return Rect2(_cx - PAPEL.x * 0.5, _topo, PAPEL.x, PAPEL.y)


func _rect_pegar() -> Rect2:
	return Rect2(_cx - 380, _topo + PAPEL.y - 330, 760, 130)


func _rect_video() -> Rect2:
	return Rect2(_cx - 380, _topo + PAPEL.y - 176, 365, 130)


func _rect_x3() -> Rect2:
	return Rect2(_cx + 15, _topo + PAPEL.y - 176, 365, 130)


func pode_x3() -> bool:
	return Estado.figurinhas >= preco_x3


# ------------------------------------------------------------------ toque

func tocar(p: Vector2) -> void:
	_apertado = _item_em(p)
	_desenho.queue_redraw()


func soltar(p: Vector2) -> void:
	var era := _apertado
	_apertado = ""
	_desenho.queue_redraw()
	if era == "" or _item_em(p) != era:
		return
	escolher(era)


## "pegar", "video" ou "x3" (também usado pela captura).
func escolher(qual: String) -> void:
	match qual:
		"pegar":
			fechar()
			escolheu.emit(1.0)
		"video":
			Juice.som("sem_grana")
			_tremer()
		"x3":
			if not pode_x3():
				Juice.som("sem_grana")
				_tremer()
				return
			fechar()
			escolheu.emit(3.0)


func centro(qual: String) -> Vector2:
	match qual:
		"video":
			return _rect_video().get_center()
		"x3":
			return _rect_x3().get_center()
	return _rect_pegar().get_center()


func _tremer() -> void:
	Juice.vibrar(30, 0.35)
	var tw := create_tween()
	for k in 4:
		tw.tween_property(_conteudo, "position:x", 10.0 if k % 2 == 0 else -10.0, 0.04)
	tw.tween_property(_conteudo, "position:x", 0.0, 0.04)


func _item_em(p: Vector2) -> String:
	if _rect_pegar().has_point(p):
		return "pegar"
	if _rect_video().has_point(p):
		return "video"
	if _rect_x3().has_point(p):
		return "x3"
	return ""


# ------------------------------------------------------------------ desenho

func _desenhar() -> void:
	_desenho.draw_rect(area_tela, COR_FUNDO, true)
	var pr := _papel()
	_desenho.draw_rect(Rect2(pr.position + Vector2(10, 16), pr.size), Color(0, 0, 0, 0.5), true)
	_desenho.draw_rect(pr, COR_PAPEL, true)
	_desenho.draw_rect(Rect2(pr.position, Vector2(pr.size.x, 186)), COR_FAIXA, true)
	# serrilhado da faixa, como toldo de cantina
	var n := 18
	var passo := pr.size.x / n
	for i in n:
		var x0 := pr.position.x + i * passo
		_desenho.draw_colored_polygon(PackedVector2Array([Vector2(x0, pr.position.y + 186), Vector2(x0 + passo, pr.position.y + 186),
			Vector2(x0 + passo * 0.5, pr.position.y + 214)]), COR_FAIXA if i % 2 == 0 else Color("#e8e0cc"))
	_desenho.draw_rect(pr, Texto.TINTA, false, 7.0)
	_desenho.draw_line(Vector2(pr.position.x + 50, _topo + 620), Vector2(pr.end.x - 50, _topo + 620), Color(Texto.TINTA, 0.25), 3.0, true)
	_botao(_rect_pegar(), VERDE, "pegar")
	_botao(_rect_video(), Color("#4a4f57"), "video")
	_botao(_rect_x3(), AMARELO if pode_x3() else Color("#b9a874"), "x3")
	# triângulo de play no botão do vídeo
	var pc := _rect_video().position + Vector2(40, 65 if _apertado != "video" else 71)
	_desenho.draw_colored_polygon(PackedVector2Array([pc + Vector2(-12, -18), pc + Vector2(18, 0), pc + Vector2(-12, 18)]), Color(1, 1, 1, 0.5))


func _botao(r: Rect2, cor: Color, id: String) -> void:
	var desce := 6.0 if _apertado == id else 0.0
	_desenho.draw_rect(Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, 0.45), true)
	var rr := Rect2(r.position + Vector2(0, desce), r.size)
	_desenho.draw_rect(rr, cor, true)
	_desenho.draw_rect(rr, Texto.TINTA, false, 6.0)


## A Tia da cantina: touca, avental e a lata de goiabada que chacoalha.
func _desenhar_tia() -> void:
	if not ativo:
		return
	var base := Vector2(_cx - 260, _topo + 600)
	var balanco := sin(_t * 9.0) * 6.0 * clampf(2.2 - _t, 0.0, 1.0)
	# corpo e avental
	var corpo := PackedVector2Array([base + Vector2(-110, 0), base + Vector2(-90, -170), base + Vector2(90, -170), base + Vector2(110, 0)])
	_lata.draw_colored_polygon(corpo, Color("#5aa0c8"))
	_lata.draw_polyline(corpo, Texto.TINTA, 5.0, true)
	var avental := PackedVector2Array([base + Vector2(-60, 0), base + Vector2(-50, -130), base + Vector2(50, -130), base + Vector2(60, 0)])
	_lata.draw_colored_polygon(avental, Color("#fff8ea"))
	_lata.draw_polyline(avental, Texto.TINTA, 4.0, true)
	# cabeça, touca e sorriso
	var cab := base + Vector2(0, -230)
	_lata.draw_circle(cab, 62.0, Color("#b97a4e"))
	_lata.draw_arc(cab, 62.0, 0.0, TAU, 40, Texto.TINTA, 5.0, true)
	_lata.draw_circle(cab + Vector2(0, -40), 52.0, Color("#f6f1e4"))
	_lata.draw_arc(cab + Vector2(0, -40), 52.0, PI * 0.95, PI * 2.05, 24, Texto.TINTA, 4.0, true)
	_lata.draw_circle(cab + Vector2(-22, 2), 6.0, Texto.TINTA)
	_lata.draw_circle(cab + Vector2(22, 2), 6.0, Texto.TINTA)
	_lata.draw_arc(cab + Vector2(0, 16), 22.0, 0.2, PI - 0.2, 12, Texto.TINTA, 4.0, true)
	_lata.draw_circle(cab + Vector2(-36, 18), 10.0, Color(0.9, 0.4, 0.4, 0.45))
	_lata.draw_circle(cab + Vector2(36, 18), 10.0, Color(0.9, 0.4, 0.4, 0.45))
	# a lata de goiabada nas mãos, chacoalhando
	var lc := base + Vector2(0 + balanco, -100)
	var lr := Rect2(lc + Vector2(-70, -60), Vector2(140, 120))
	_lata.draw_rect(lr, Color("#c8102e"), true)
	_lata.draw_rect(Rect2(lr.position + Vector2(0, 38), Vector2(lr.size.x, 44)), Color("#ffd23f"), true)
	_lata.draw_rect(lr, Texto.TINTA, false, 5.0)
	_lata.draw_rect(Rect2(lr.position + Vector2(-6, -12), Vector2(lr.size.x + 12, 16)), Color("#d9d9d9"), true)
	_lata.draw_rect(Rect2(lr.position + Vector2(-6, -12), Vector2(lr.size.x + 12, 16)), Texto.TINTA, false, 4.0)
	_lata.draw_string(Texto.BOWLBY, lr.position + Vector2(8, 72), "GOIABADA", HORIZONTAL_ALIGNMENT_CENTER, lr.size.x - 16, 20, Texto.TINTA)
	# moedas pulando da lata
	for i in 5:
		var fase := fmod(_t * 1.3 + i * 0.2, 1.0)
		var mp := lc + Vector2(-40 + i * 20, -70 - fase * 90.0 + fase * fase * 60.0)
		_lata.draw_circle(mp, 13.0, Color(AMARELO, 1.0 - fase))
		_lata.draw_arc(mp, 13.0, 0.0, TAU, 16, Color(Texto.TINTA, 1.0 - fase), 3.0, true)
	# mãos
	_lata.draw_circle(lc + Vector2(-76, 10), 18.0, Color("#b97a4e"))
	_lata.draw_circle(lc + Vector2(76, 10), 18.0, Color("#b97a4e"))
