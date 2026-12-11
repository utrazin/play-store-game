class_name Confirmar
extends Node2D
## Plaquinha de confirmação no meio da tela, pregada numa tábua: escurece o campo e
## pergunta antes de uma coisa que não dá pra desfazer (hoje: dispensar um boleiro).
## Tocar fora da plaquinha conta como "não".

const LARG := 760.0
const ALT := 560.0
const COR_MADEIRA := Color("#8a5a2b")
const COR_MADEIRA_ESC := Color("#5e3a19")
const COR_PAPEL := Color("#f3e6c8")
const COR_FAIXA := Color("#b3001e")
const COR_SIM := Color("#d8361f")
const COR_NAO := Color("#2f8f3a")
## Botões, relativos ao centro da plaquinha.
const BOTAO_NAO := Rect2(-340, 150, 320, 112)
const BOTAO_SIM := Rect2(20, 150, 320, 112)

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
## Como a última resposta veio: "sim", "nao" (botão da esquerda) ou "fora" (tocou fora da plaquinha).
var ultimo := ""

var _escuro := 0.0
var _placa: Node2D
var _foto: Sprite2D
var _titulo: Label
var _nome: Label
var _linha: Label
var _ganho: Label
var _linha3: Label
var _com_foto := true
var _cor_nao := COR_NAO
var _cor_sim := COR_SIM
var _txt_nao: Label
var _txt_sim: Label
var _apertado := ""
var _resposta: Callable
var _tw: Tween


func _ready() -> void:
	visible = false
	_placa = Node2D.new()
	_placa.draw.connect(_desenhar_placa)
	add_child(_placa)
	_foto = Sprite2D.new()
	_foto.centered = false
	_foto.position = Vector2(-238, 96)
	_foto.scale = Vector2.ONE * 0.78
	_placa.add_child(_foto)
	_titulo = Texto.rotulo("DISPENSAR?", Texto.LUCKIEST, 64, Color("#ffd23f"), Vector2(0, -222), Texto.Ancora.MEIO, 12, Texto.TINTA, 700.0)
	_placa.add_child(_titulo)
	_nome = Texto.rotulo("", Texto.BOWLBY, 46, Texto.TINTA, Vector2(-100, -84), Texto.Ancora.INICIO, 0, Texto.TINTA, 440.0)
	_placa.add_child(_nome)
	_linha = Texto.rotulo("vai embora com o Seu Zé", Texto.KALAM, 34, Texto.TINTA, Vector2(-100, -26), Texto.Ancora.INICIO, 0, Texto.TINTA, 440.0)
	_placa.add_child(_linha)
	_ganho = Texto.rotulo("", Texto.KALAM, 36, Color("#1a6b2a"), Vector2(-100, 30), Texto.Ancora.INICIO, 0, Texto.TINTA, 440.0)
	_placa.add_child(_ganho)
	_linha3 = Texto.rotulo("e a vaga fica livre", Texto.KALAM, 34, Texto.TINTA, Vector2(-100, 82), Texto.Ancora.INICIO, 0, Texto.TINTA, 440.0)
	_placa.add_child(_linha3)
	_txt_nao = Texto.rotulo("FICA!", Texto.BOWLBY, 46, Texto.CREME, BOTAO_NAO.get_center() + Vector2(0, 17), Texto.Ancora.MEIO, 8, Texto.TINTA, 300.0)
	_placa.add_child(_txt_nao)
	_txt_sim = Texto.rotulo("DISPENSA", Texto.BOWLBY, 42, Texto.CREME, BOTAO_SIM.get_center() + Vector2(0, 16), Texto.Ancora.MEIO, 8, Texto.TINTA, 300.0)
	_placa.add_child(_txt_sim)


## Pergunta se dispensa o boleiro do `tier`. `resposta` recebe true (dispensa) ou false (fica).
func perguntar_dispensa(tier: int, nome: String, valor: float, resposta: Callable) -> void:
	var j := GameData.jogador_por_tier(tier)
	GameData.aplicar(_foto, "jogadores/%s_parado_d" % String(j.get("id", "leo_pele")))
	_abrir("DISPENSAR?", nome, "vai embora com o Seu Zé", "+R$ %s de volta" % Texto.dinheiro(valor),
		"e a vaga fica livre", "FICA!", "DISPENSA", true, resposta)
	_cor_nao = COR_NAO
	_cor_sim = COR_SIM


## Plaquinha dos Ajustes: por enquanto só o relatório da jogatina.
func perguntar_relatorio(resposta: Callable) -> void:
	_abrir("AJUSTES", "Time e relatório", "MEU TIME: nome, escudo e cores.",
		"COPIAR: o relatório da jogatina,", "pra colar no chat do Claude.", "MEU TIME", "COPIAR", false, resposta)
	_cor_nao = Color("#d8861f")
	_cor_sim = COR_NAO


func _abrir(titulo: String, nome: String, l1: String, l2: String, l3: String,
		nao: String, sim: String, com_foto: bool, resposta: Callable) -> void:
	_titulo.text = titulo
	_nome.text = nome
	_linha.text = l1
	_ganho.text = l2
	_linha3.text = l3
	_txt_nao.text = nao
	_txt_sim.text = sim
	_com_foto = com_foto
	_foto.visible = com_foto
	var x := -100.0 if com_foto else -310.0
	var larg := 440.0 if com_foto else 620.0
	for l: Label in [_nome, _linha, _ganho, _linha3]:
		l.position.x = x
		l.size.x = larg
	_ganho.add_theme_color_override("font_color", Color("#1a6b2a") if com_foto else Texto.TINTA)
	_resposta = resposta
	_apertado = ""
	ativo = true
	visible = true
	_placa.position = Vector2(area_tela.get_center().x, area_tela.position.y + area_tela.size.y * 0.46)
	_placa.scale = Vector2.ONE * 0.6
	_placa.rotation = deg_to_rad(-2.0)
	_placa.modulate.a = 0.0
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "_escuro", 1.0, 0.15)
	_tw.tween_property(_placa, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_placa, "modulate:a", 1.0, 0.12)
	_tw.tween_property(_placa, "rotation", deg_to_rad(1.0), 0.28)
	queue_redraw()


## Toque com a plaquinha aberta. Só responde quando o dedo sobe no mesmo botão.
func tocar(p: Vector2) -> void:
	_apertado = _botao_em(p)
	if _apertado == "":
		ultimo = "fora"
		_responder(false)
		return
	_placa.queue_redraw()


func soltar(p: Vector2) -> void:
	if _apertado == "":
		return
	var b := _botao_em(p)
	var era := _apertado
	_apertado = ""
	_placa.queue_redraw()
	if b == era:
		ultimo = era
		_responder(era == "sim")


func _botao_em(p: Vector2) -> String:
	var local := (p - _placa.position).rotated(-_placa.rotation)
	if BOTAO_SIM.grow(16).has_point(local):
		return "sim"
	if BOTAO_NAO.grow(16).has_point(local):
		return "nao"
	if Rect2(-LARG * 0.5, -ALT * 0.5, LARG, ALT).grow(10).has_point(local):
		return "placa"
	return ""


func _responder(sim: bool) -> void:
	if not ativo:
		return
	ativo = false
	var cb := _resposta
	_resposta = Callable()
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "_escuro", 0.0, 0.15)
	_tw.tween_property(_placa, "scale", Vector2.ONE * 0.8, 0.15)
	_tw.tween_property(_placa, "modulate:a", 0.0, 0.15)
	_tw.chain().tween_callback(func() -> void: visible = false)
	if cb.is_valid():
		cb.call(sim)


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	draw_rect(area_tela, Color(0.08, 0.03, 0.0, 0.55 * _escuro), true)


func _desenhar_placa() -> void:
	var r := Rect2(-LARG * 0.5, -ALT * 0.5, LARG, ALT)
	# sombra e tábua com três réguas
	_placa.draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.4), true)
	_placa.draw_rect(r, COR_MADEIRA, true)
	for i in range(1, 3):
		var y := r.position.y + r.size.y * i / 3.0
		_placa.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), COR_MADEIRA_ESC, 4.0)
	for i in 7:
		var y := r.position.y + 30.0 + i * 76.0
		_placa.draw_line(Vector2(r.position.x + 40 + (i % 3) * 90, y), Vector2(r.position.x + 260 + (i % 2) * 140, y + 4), Color(COR_MADEIRA_ESC, 0.35), 2.0)
	_placa.draw_rect(r, Texto.TINTA, false, 6.0)
	# faixa vermelha do título, meio torta
	_placa.draw_set_transform(Vector2(0, -238), deg_to_rad(-1.5), Vector2.ONE)
	_placa.draw_rect(Rect2(-330, -52, 660, 96), Color(0, 0, 0, 0.35), true)
	_placa.draw_rect(Rect2(-336, -60, 660, 96), COR_FAIXA, true)
	_placa.draw_rect(Rect2(-336, -60, 660, 96), Texto.TINTA, false, 5.0)
	_placa.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# papel com o boleiro e o texto
	var papel := Rect2(-340, -150, 680, 270)
	_placa.draw_rect(papel, COR_PAPEL, true)
	_placa.draw_rect(papel, Color(Texto.TINTA, 0.6), false, 3.0)
	if _com_foto:
		_placa.draw_circle(Vector2(-238, 0), 104.0, Color("#e8d6ae"))
	# pregos
	for c in [Vector2(-350, -250), Vector2(350, -250), Vector2(-350, 250), Vector2(350, 250)]:
		_placa.draw_circle(c, 9.0, Texto.TINTA)
		_placa.draw_circle(c, 6.0, Color("#cfd3d8"))
	_botao(BOTAO_NAO, _cor_nao, _apertado == "nao")
	_botao(BOTAO_SIM, _cor_sim, _apertado == "sim")
	_txt_nao.position.y = BOTAO_NAO.get_center().y + 17 - Texto.BOWLBY.get_ascent(46) + (6 if _apertado == "nao" else 0)
	_txt_sim.position.y = BOTAO_SIM.get_center().y + 16 - Texto.BOWLBY.get_ascent(42) + (6 if _apertado == "sim" else 0)


func _botao(r: Rect2, cor: Color, apertado: bool) -> void:
	var desce := 6.0 if apertado else 0.0
	_placa.draw_rect(Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, 0.45), true)
	var rr := Rect2(r.position + Vector2(0, desce), r.size)
	_placa.draw_rect(rr, cor, true)
	_placa.draw_rect(Rect2(rr.position, Vector2(rr.size.x, 14)), Color(1, 1, 1, 0.18), true)
	_placa.draw_rect(rr, Texto.TINTA, false, 5.0)
