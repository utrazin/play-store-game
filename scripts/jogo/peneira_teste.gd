class_name PeneiraTeste
extends Node2D
## O teste da Peneira: a prancheta do Seu Zé com a escada de boleiros à esquerda e o
## cronômetro à direita. O ponteiro gira; toque quando ele estiver na faixa verde.
## Cada acerto sobe um degrau, a faixa encolhe e o ponteiro acelera. Errou (ou deixou
## a volta fechar), leva o degrau em que está. O topo é o melhor boleiro que você já tem.
## O jogo continua rodando atrás: os boleiros seguem rendendo.

enum Fase { FECHADO, PREPARA, GIRANDO, PAUSA, FIM }

const LARG := 920.0
const ALT := 1180.0
const COR_MADEIRA := Color("#8a5a2b")
const COR_PAPEL := Color("#f3e6c8")
const COR_LAPIS := Color("#3b2a1e")
const COR_VERDE := Color("#2f8f3a")
const COR_VERMELHO := Color("#d8361f")
const COR_MARCA := Color("#ffd23f")
const CENTRO_DIAL := Vector2(160, -10)
const RAIO := 230.0
const LADO_X := -262.0
const DEGRAU_BAIXO := 532.0
const DEGRAU_PASSO := 190.0
## Botão grande embaixo do cronômetro (tocar em qualquer lugar também vale).
const BOTAO := Rect2(CENTRO_DIAL.x - 230, 400, 460, 120)

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var fase := Fase.FECHADO
var escada: Array[int] = []
var acertos := 0

var _cfg: Dictionary = {}
var _resposta: Callable
var _t := 0.0
var _escuro := 0.0
var _ponteiro := 0.0          # graus, 0 no topo, cresce no sentido do relógio
var _zona_ini := 0.0
var _zona_tam := 60.0
var _volta := 1.7
var _marca_y := 0.0           # onde está o marca-texto amarelo (y do degrau atual)
var _flash := 0.0
var _flash_cor := COR_VERDE
var _tremor := 0.0
var _prancheta: Node2D
var _retratos: Node2D
var _textos_degraus: Node2D
var _titulo: Label
var _contador: Label
var _instrucao1: Label
var _instrucao2: Label
var _grito: Label
var _txt_botao: Label
var _apertou := 0.0
var _rng := RandomNumberGenerator.new()
var _tw: Tween


func _ready() -> void:
	visible = false
	_rng.randomize()
	_prancheta = Node2D.new()
	_prancheta.draw.connect(_desenhar_prancheta)
	add_child(_prancheta)
	_retratos = Node2D.new()
	_prancheta.add_child(_retratos)
	_textos_degraus = Node2D.new()
	_prancheta.add_child(_textos_degraus)
	_titulo = Texto.rotulo("PENEIRA", Texto.LUCKIEST, 84, COR_MARCA, Vector2(0, -470), Texto.Ancora.MEIO, 14, Texto.TINTA, 800.0)
	_titulo.rotation = deg_to_rad(-2.0)
	_prancheta.add_child(_titulo)
	_contador = Texto.rotulo("", Texto.BOWLBY, 40, COR_LAPIS, CENTRO_DIAL + Vector2(0, -360), Texto.Ancora.MEIO, 0, Texto.TINTA, 560.0)
	_prancheta.add_child(_contador)
	_instrucao1 = Texto.rotulo("", Texto.KALAM, 38, COR_LAPIS, CENTRO_DIAL + Vector2(0, 306), Texto.Ancora.MEIO, 0, Texto.TINTA, 560.0)
	_prancheta.add_child(_instrucao1)
	_instrucao2 = Texto.rotulo("", Texto.KALAM, 38, COR_LAPIS, CENTRO_DIAL + Vector2(0, 352), Texto.Ancora.MEIO, 0, Texto.TINTA, 560.0)
	_prancheta.add_child(_instrucao2)
	_grito = Texto.rotulo("", Texto.LUCKIEST, 92, COR_VERDE, CENTRO_DIAL + Vector2(0, 34), Texto.Ancora.MEIO, 14, Texto.TINTA, 600.0)
	_grito.visible = false
	_prancheta.add_child(_grito)
	_txt_botao = Texto.rotulo("AGORA!", Texto.LUCKIEST, 64, Texto.CREME, BOTAO.get_center() + Vector2(0, 24), Texto.Ancora.MEIO, 10, Texto.TINTA, 440.0)
	_prancheta.add_child(_txt_botao)


## Abre o teste com a escada pronta. `resposta` recebe o nível que o Seu Zé trouxe.
func abrir(e: Array[int], resposta: Callable) -> void:
	escada = e.duplicate()
	if escada.is_empty():
		escada = [1]
	acertos = 0
	_cfg = GameData.bal("peneira_teste", {})
	_resposta = resposta
	ativo = true
	visible = true
	_montar_degraus()
	_marca_y = _y_degrau(0)
	_ponteiro = 0.0
	_nova_zona()
	_grito.visible = false
	_titulo.text = "PENEIRA"
	_prancheta.position = Vector2(area_tela.get_center().x, area_tela.position.y + area_tela.size.y * 0.47)
	_prancheta.scale = Vector2.ONE * 0.6
	_prancheta.modulate.a = 0.0
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "_escuro", 1.0, 0.2)
	_tw.tween_property(_prancheta, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_prancheta, "modulate:a", 1.0, 0.15)
	if escada.size() == 1:
		# só tem um degrau: não tem o que subir, o Seu Zé já traz o teto
		_terminar("TOPO!", COR_VERDE)
		return
	fase = Fase.PREPARA
	_t = 0.0
	_atualizar_textos()


## Toque em qualquer lugar da tela com o teste aberto.
func tocar() -> void:
	if fase != Fase.GIRANDO:
		return
	_apertou = 1.0
	if Peneira.acertou(_ponteiro, _zona_ini, _zona_tam, float(_cfg.get("folga_graus", 3.0))):
		_acertar()
	else:
		_errar("ERROU!")


func _acertar() -> void:
	acertos += 1
	# cada acerto sobe meio tom: a escada "canta" enquanto o boleiro sobe
	Juice.som("acerto", pow(2.0, (acertos - 1) * 2.0 / 12.0))
	Juice.vibrar(25, 0.4)
	Faiscas.soltar(_prancheta, CENTRO_DIAL + Vector2(0, -RAIO * 0.6), Faiscas.Tipo.ESTRELAS, 10, 0.8)
	_flash = 1.0
	_flash_cor = COR_VERDE
	var y_novo := _y_degrau(acertos)
	var tw := create_tween()
	tw.tween_property(self, "_marca_y", y_novo, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pular_retrato(acertos)
	if acertos >= escada.size() - 1:
		_terminar("CRAVOU!", COR_VERDE)
		Juice.som("vitoria")
		Juice.vibrar(120, 0.7)
		Juice.tremer(0.35)
		Faiscas.soltar(_prancheta, CENTRO_DIAL, Faiscas.Tipo.CONFETE, 28, 1.1)
		return
	_gritar(["BOA!", "ISSO!", "AÍ SIM!"][(acertos - 1) % 3], COR_VERDE)
	fase = Fase.PAUSA
	_t = 0.0
	_atualizar_textos()


func _errar(grito: String) -> void:
	Juice.som("erro")
	Juice.vibrar(90, 0.6)
	Juice.tremer(0.3)
	_flash = 1.0
	_flash_cor = COR_VERMELHO
	_tremor = 1.0
	_terminar(grito, COR_VERMELHO)


func _terminar(grito: String, cor: Color) -> void:
	fase = Fase.FIM
	_t = 0.0
	_gritar(grito, cor)
	_pular_retrato(acertos)
	_atualizar_textos()


func _fechar() -> void:
	ativo = false
	fase = Fase.FECHADO
	var cb := _resposta
	_resposta = Callable()
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "_escuro", 0.0, 0.2)
	_tw.tween_property(_prancheta, "scale", Vector2.ONE * 0.85, 0.2)
	_tw.tween_property(_prancheta, "modulate:a", 0.0, 0.2)
	_tw.chain().tween_callback(func() -> void: visible = false)
	if cb.is_valid():
		cb.call(Peneira.premio(escada, acertos), acertos)


func _nova_zona() -> void:
	var calma := Estado.nivel("peneira_calma")
	_zona_tam = Peneira.zona_graus(acertos, _cfg, calma)
	_zona_ini = Peneira.zona_inicio(_zona_tam, _rng.randf())
	_volta = Peneira.volta_s(acertos, _cfg, calma)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_flash = maxf(0.0, _flash - delta * 2.5)
	_apertou = maxf(0.0, _apertou - delta * 6.0)
	_txt_botao.position.y = BOTAO.get_center().y + 24.0 - Texto.LUCKIEST.get_ascent(64) + 6.0 * _apertou
	_txt_botao.modulate.a = 1.0 if fase == Fase.GIRANDO or fase == Fase.PREPARA else 0.45
	_tremor = maxf(0.0, _tremor - delta * 3.0)
	match fase:
		Fase.PREPARA:
			if _t >= float(_cfg.get("prepara_s", 0.9)):
				fase = Fase.GIRANDO
				_t = 0.0
				_atualizar_textos()
		Fase.GIRANDO:
			_ponteiro += 360.0 * delta / _volta
			if _ponteiro >= 360.0:
				_ponteiro = 360.0
				_errar("PASSOU!")
		Fase.PAUSA:
			if _t >= 0.55:
				_grito.visible = false
				_ponteiro = 0.0
				_nova_zona()
				fase = Fase.GIRANDO
				_t = 0.0
				_atualizar_textos()
		Fase.FIM:
			if _t >= 1.7:
				_fechar()
	_prancheta.position.x = area_tela.get_center().x + sin(_t * 70.0) * 10.0 * _tremor
	queue_redraw()
	_prancheta.queue_redraw()


func _atualizar_textos() -> void:
	var falta := escada.size() - 1
	_contador.text = "ACERTOS: %d DE %d" % [mini(acertos, falta), falta]
	match fase:
		Fase.PREPARA:
			_instrucao1.text = "Toca quando o ponteiro" if Tutorial.no_toque() else "Clica (ou espaço) quando o"
			_instrucao2.text = "entrar no verde" if Tutorial.no_toque() else "ponteiro entrar no verde"
		Fase.GIRANDO, Fase.PAUSA:
			_instrucao1.text = "Cada acerto sobe um degrau"
			_instrucao2.text = "e o ponteiro acelera"
		Fase.FIM:
			var t := Peneira.premio(escada, acertos)
			_instrucao1.text = "O Seu Zé trouxe:"
			_instrucao2.text = GameData.nome_exibido(GameData.jogador_por_tier(t))


func _gritar(txt: String, cor: Color) -> void:
	_grito.text = txt
	_grito.add_theme_color_override("font_color", cor)
	_grito.visible = true
	_grito.scale = Vector2.ONE * 0.4
	_grito.rotation = deg_to_rad(_rng.randf_range(-6.0, 6.0))
	var tw := _grito.create_tween()
	tw.tween_property(_grito, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ escada

func _y_degrau(i: int) -> float:
	return DEGRAU_BAIXO - DEGRAU_PASSO * i


func _montar_degraus() -> void:
	for pai: Node in [_retratos, _textos_degraus]:
		for c in pai.get_children():
			pai.remove_child(c)
			c.queue_free()
	for i in escada.size():
		var j := GameData.jogador_por_tier(escada[i])
		var sp := GameData.sprite("jogadores/%s_parado_d" % String(j.get("id", "leo_pele")))
		sp.position = Vector2(LADO_X - 52, _y_degrau(i) - 6)
		sp.scale = Vector2.ONE * 0.56
		_retratos.add_child(sp)
		var nome := GameData.nome_exibido(j)
		_textos_degraus.add_child(Texto.rotulo(nome, Texto.KALAM, 25, COR_LAPIS, Vector2(LADO_X + 4, _y_degrau(i) - 92), Texto.Ancora.INICIO, 0, Texto.TINTA, 136.0))
		_textos_degraus.add_child(Texto.rotulo("nível %d" % escada[i], Texto.BOWLBY, 24, Color(COR_LAPIS, 0.7), Vector2(LADO_X + 4, _y_degrau(i) - 56), Texto.Ancora.INICIO, 0, Texto.TINTA, 136.0))
		if i == escada.size() - 1:
			_textos_degraus.add_child(Texto.rotulo("seu melhor", Texto.MARKER, 24, COR_VERMELHO, Vector2(LADO_X + 4, _y_degrau(i) - 124), Texto.Ancora.INICIO, 0, Texto.TINTA, 136.0))


func _pular_retrato(i: int) -> void:
	var n := _retratos.get_child_count()
	if i < 0 or i >= n:
		return
	var sp := _retratos.get_child(i) as Sprite2D
	if sp == null:
		return
	var tw := sp.create_tween()
	tw.tween_property(sp, "scale", Vector2.ONE * 0.7, 0.1)
	tw.tween_property(sp, "scale", Vector2.ONE * 0.56, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ desenho

func _draw() -> void:
	draw_rect(area_tela, Color(0.08, 0.03, 0.0, 0.6 * _escuro), true)


func _desenhar_prancheta() -> void:
	var p := _prancheta
	var r := Rect2(-LARG * 0.5, -ALT * 0.5, LARG, ALT)
	# sombra e madeira da prancheta, com cantos redondos
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0, 0, 0, 0.4)
	caixa.set_corner_radius_all(34)
	p.draw_style_box(caixa, Rect2(r.position + Vector2(12, 16), r.size))
	caixa.bg_color = COR_MADEIRA
	caixa.border_color = Texto.TINTA
	caixa.set_border_width_all(6)
	p.draw_style_box(caixa, r)
	for i in 9:
		var y := r.position.y + 70.0 + i * 128.0
		p.draw_line(Vector2(r.position.x + 30 + (i % 3) * 70, y), Vector2(r.end.x - 40 - (i % 2) * 120, y + 6), Color("#5e3a19", 0.3), 2.0)
	# papel
	var papel := Rect2(r.position + Vector2(36, 150), Vector2(LARG - 72, ALT - 186))
	p.draw_rect(Rect2(papel.position + Vector2(4, 6), papel.size), Color(0, 0, 0, 0.18), true)
	p.draw_rect(papel, COR_PAPEL, true)
	for i in range(1, 16):
		var y := papel.position.y + 120.0 + i * 58.0
		if y < papel.end.y - 10:
			p.draw_line(Vector2(papel.position.x + 14, y), Vector2(papel.end.x - 14, y), Color("#9fb7d6", 0.35), 2.0)
	p.draw_line(Vector2(papel.position.x + 250, papel.position.y + 10), Vector2(papel.position.x + 250, papel.end.y - 10), Color("#e08a8a", 0.5), 2.0)
	# presilha de metal
	var pres := Rect2(-170, r.position.y - 30, 340, 116)
	p.draw_rect(Rect2(pres.position + Vector2(6, 8), pres.size), Color(0, 0, 0, 0.35), true)
	p.draw_rect(pres, Color("#b8bec6"), true)
	p.draw_rect(Rect2(pres.position, Vector2(pres.size.x, 20)), Color(1, 1, 1, 0.35), true)
	p.draw_rect(pres, Texto.TINTA, false, 5.0)
	p.draw_circle(Vector2(0, pres.position.y + 4), 26.0, Texto.TINTA)
	p.draw_circle(Vector2(0, pres.position.y + 4), 16.0, COR_MADEIRA)
	# faixa vermelha do título
	p.draw_set_transform(Vector2(0, -492), deg_to_rad(-2.0), Vector2.ONE)
	p.draw_rect(Rect2(-300, -58, 600, 104), Color(0, 0, 0, 0.3), true)
	p.draw_rect(Rect2(-306, -66, 600, 104), Color("#b3001e"), true)
	p.draw_rect(Rect2(-306, -66, 600, 104), Texto.TINTA, false, 5.0)
	p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_desenhar_escada(p)
	_desenhar_cronometro(p)
	_desenhar_botao(p)


func _desenhar_escada(p: Node2D) -> void:
	for i in escada.size():
		var y := _y_degrau(i)
		var caixa := _caixa_degrau(y)
		p.draw_rect(caixa, Color(1, 1, 1, 0.35), true)
		p.draw_rect(caixa, COR_LAPIS, false, 3.0)
		# degraus passados ganham um certinho a caneta
		if i < acertos:
			var c := Vector2(caixa.end.x - 30, y - 30)
			p.draw_polyline(PackedVector2Array([c + Vector2(-14, 0), c + Vector2(-4, 12), c + Vector2(16, -16)]), COR_VERDE, 6.0, true)
	# marca-texto amarelo no degrau atual
	var m := _caixa_degrau(_marca_y).grow(9)
	p.draw_rect(m, Color(COR_MARCA, 0.35), true)
	p.draw_rect(m, Color("#e0a800"), false, 6.0)
	# setinha apontando o degrau atual
	var s := Vector2(m.position.x - 4, _marca_y - 76)
	p.draw_colored_polygon(PackedVector2Array([s + Vector2(-26, -20), s, s + Vector2(-26, 20)]), COR_VERMELHO)


func _desenhar_botao(p: Node2D) -> void:
	var vivo := fase == Fase.GIRANDO or fase == Fase.PREPARA
	var d := Vector2(0, 6.0 * _apertou)
	var caixa := StyleBoxFlat.new()
	caixa.set_corner_radius_all(26)
	caixa.bg_color = Color(0, 0, 0, 0.35)
	p.draw_style_box(caixa, Rect2(BOTAO.position + Vector2(0, 10), BOTAO.size))
	caixa.bg_color = COR_VERMELHO if vivo else Color("#9a8f84")
	caixa.border_color = Texto.TINTA
	caixa.set_border_width_all(6)
	p.draw_style_box(caixa, Rect2(BOTAO.position + d, BOTAO.size))
	p.draw_rect(Rect2(BOTAO.position + d + Vector2(20, 12), Vector2(BOTAO.size.x - 40, 14)), Color(1, 1, 1, 0.25), true)


## Páginas do "como funciona" da primeira Peneira.
static func paginas_tutorial() -> Array:
	var toque := Tutorial.no_toque()
	return [
		{"titulo": "A PENEIRA DO SEU ZÉ", "desenho": _tut_dial,
			"linhas": ["O ponteiro gira no cronômetro.",
				"Toca quando ele estiver no verde." if toque else "Clica (ou aperta espaço ou Enter)",
				"" if toque else "quando ele estiver no verde."]},
		{"titulo": "SUBA A ESCADA", "desenho": _tut_escada,
			"linhas": ["Cada acerto sobe um degrau na escada.", "O verde encolhe e o ponteiro acelera.",
				"Errou? O Seu Zé traz o degrau em que parou."]},
	]


static func _tut_dial(ci: CanvasItem, area: Rect2, t: float) -> void:
	ci.draw_rect(area, COR_PAPEL, true)
	var c := area.get_center() + Vector2(-110, 0)
	var r := 200.0
	var volta := 2.2
	var ang := fmod(t, volta) / volta * 360.0
	var z0 := 200.0
	var z1 := 250.0
	ci.draw_circle(c, r + 18, Texto.TINTA)
	ci.draw_circle(c, r + 12, Color("#9aa3ad"))
	ci.draw_circle(c, r, Texto.TINTA)
	var dentro := ang >= z0 and ang <= z1
	ci.draw_circle(c, r - 6, COR_PAPEL.lerp(COR_VERDE, 0.35 if dentro else 0.0))
	ci.draw_arc(c, r - 44, deg_to_rad(z0 - 90.0), deg_to_rad(z1 - 90.0), 24, COR_VERDE, 64.0, false)
	var a := deg_to_rad(ang - 90.0)
	var d := Vector2(cos(a), sin(a))
	ci.draw_line(c - d * 40.0, c + d * (r - 20.0), COR_VERMELHO, 11.0, true)
	ci.draw_circle(c, 22.0, Texto.TINTA)
	ci.draw_circle(c, 15.0, COR_VERMELHO)
	# dedo (ou clique) apertando quando entra no verde
	var dedo := area.get_center() + Vector2(220, 60)
	var aperta := 1.0 if dentro else 0.0
	ci.draw_circle(dedo + Vector2(0, 8), 64.0, Color(0, 0, 0, 0.25))
	ci.draw_circle(dedo + Vector2(0, 8.0 * aperta), 64.0, Texto.TINTA)
	ci.draw_circle(dedo + Vector2(0, 8.0 * aperta), 56.0, COR_VERMELHO if dentro else Color("#9a8f84"))
	Tutorial.escrever(ci, "AGORA!" if dentro else "...", dedo + Vector2(0, 22.0 + 8.0 * aperta), 44, Texto.CREME, Texto.LUCKIEST, 8)
	if dentro:
		Tutorial.escrever(ci, "ISSO!", c + Vector2(0, -r - 34), 56, COR_VERDE, Texto.LUCKIEST, 10)


static func _tut_escada(ci: CanvasItem, area: Rect2, t: float) -> void:
	ci.draw_rect(area, COR_PAPEL, true)
	var n := 4
	var subiu := int(fmod(t, 4.0) / 0.9)
	subiu = mini(subiu, n - 1)
	for i in n:
		var cx := Rect2(area.position.x + 150 + i * 120, area.end.y - 140 - i * 110, 200, 100)
		ci.draw_rect(cx, Color(1, 1, 1, 0.5), true)
		ci.draw_rect(cx, COR_LAPIS, false, 4.0)
		Tutorial.escrever(ci, "nível %d" % (2 + i * 2), cx.get_center() + Vector2(0, 14), 34, COR_LAPIS, Texto.BOWLBY)
		if i < subiu:
			var k := cx.position + Vector2(cx.size.x - 30, 30)
			ci.draw_polyline(PackedVector2Array([k + Vector2(-14, 0), k + Vector2(-4, 12), k + Vector2(16, -16)]), COR_VERDE, 6.0, true)
		if i == subiu:
			ci.draw_rect(cx.grow(8), Color(COR_MARCA, 0.4), true)
			ci.draw_rect(cx.grow(8), Color("#e0a800"), false, 6.0)
	Tutorial.escrever(ci, "DEGRAU!", area.position + Vector2(160, 90), 60, COR_VERDE, Texto.LUCKIEST, 10)


func _caixa_degrau(y: float) -> Rect2:
	return Rect2(LADO_X - 120, y - 160, 262, 168)


func _desenhar_cronometro(p: Node2D) -> void:
	var c := CENTRO_DIAL
	# coroa e botões do cronômetro
	p.draw_rect(Rect2(c + Vector2(-30, -RAIO - 62), Vector2(60, 44)), Color("#9aa3ad"), true)
	p.draw_rect(Rect2(c + Vector2(-30, -RAIO - 62), Vector2(60, 44)), Texto.TINTA, false, 4.0)
	p.draw_rect(Rect2(c + Vector2(-46, -RAIO - 82), Vector2(92, 26)), Color("#c5ccd4"), true)
	p.draw_rect(Rect2(c + Vector2(-46, -RAIO - 82), Vector2(92, 26)), Texto.TINTA, false, 4.0)
	# caixa de metal e mostrador
	p.draw_circle(c + Vector2(8, 12), RAIO + 26, Color(0, 0, 0, 0.3))
	p.draw_circle(c, RAIO + 26, Texto.TINTA)
	p.draw_circle(c, RAIO + 20, Color("#9aa3ad"))
	p.draw_arc(c, RAIO + 12, deg_to_rad(200), deg_to_rad(320), 24, Color(1, 1, 1, 0.45), 8.0, true)
	p.draw_circle(c, RAIO, Texto.TINTA)
	var fundo := COR_PAPEL.lerp(_flash_cor, 0.35 * _flash)
	p.draw_circle(c, RAIO - 6, fundo)
	# faixa verde (com a beirada clara para ler melhor)
	var a0 := deg_to_rad(_zona_ini - 90.0)
	var a1 := deg_to_rad(_zona_ini + _zona_tam - 90.0)
	var pulsa: float = 1.0
	if fase == Fase.GIRANDO:
		pulsa = 0.85 + 0.15 * sin(_t * 10.0)
	p.draw_arc(c, RAIO - 50, a0, a1, 32, Color(COR_VERDE, pulsa), 72.0, false)
	p.draw_arc(c, RAIO - 16, a0, a1, 32, Color("#7fe08a"), 6.0, false)
	for a: float in [a0, a1]:
		p.draw_line(c + Vector2(cos(a), sin(a)) * (RAIO - 88), c + Vector2(cos(a), sin(a)) * (RAIO - 12), Texto.TINTA, 4.0, true)
	# marquinhas
	for i in 60:
		var a := deg_to_rad(i * 6.0 - 90.0)
		var dentro := RAIO - (34.0 if i % 5 == 0 else 20.0)
		p.draw_line(c + Vector2(cos(a), sin(a)) * dentro, c + Vector2(cos(a), sin(a)) * (RAIO - 10), COR_LAPIS, 5.0 if i % 5 == 0 else 2.0, true)
	# ponteiro
	var ap := deg_to_rad(_ponteiro - 90.0)
	var dir := Vector2(cos(ap), sin(ap))
	p.draw_line(c - dir * 46.0 + Vector2(4, 6), c + dir * (RAIO - 22) + Vector2(4, 6), Color(0, 0, 0, 0.25), 12.0, true)
	p.draw_line(c - dir * 46.0, c + dir * (RAIO - 22), COR_VERMELHO, 12.0, true)
	p.draw_circle(c, 26.0, Texto.TINTA)
	p.draw_circle(c, 18.0, COR_VERMELHO)
	p.draw_circle(c, 7.0, Color("#cfd3d8"))
