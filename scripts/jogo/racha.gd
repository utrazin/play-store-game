class_name Racha
extends Node2D
## "Racha valendo": um time do bairro desafia a Várzea. A placa fica fincada no canto
## do campo; o jogador arrasta até 3 boleiros para ela, vê a chance de ganhar e toca
## em BORA! O jogo dura uns segundos; ganhando, leva cachê e um troféu (bônus fixo de
## cachê); perdendo, leva um consolo. Os boleiros sempre voltam.
## A posição é o pé da estaca (o campo ordena por y). Coordenadas do desenho em escala 1.

signal pediu_volta(boleiro: Boleiro)
signal comecou
## BORA! foi tocado: o campo abre a tela do racha (jogar ou simular) e chama `encerrar` no fim.
signal quer_jogar
signal acabou(venceu: bool, premio: float)
signal sumiu

enum Fase { ENTRANDO, ESPERANDO, NA_PARTIDA, JOGANDO, RESULTADO, SAINDO }

const ESCALA := 0.84
const QUADRO := Rect2(-174, -388, 348, 286)
const SLOTS: Array[Vector2] = [Vector2(-110, -284), Vector2(0, -284), Vector2(110, -284)]
const RAIO_SLOT := 38.0
const BORA := Rect2(-96, -78, 192, 62)
const COR_GIZ := Color("#f6f1e4")

var rival_nome := "Rua de Cima FC"
var rival_forca := 4
var fase: Fase = Fase.ENTRANDO
var boleiros: Array[Boleiro] = []
## Quem entrega o cachê por segundo do campo inteiro (para mostrar o prêmio).
var producao: Callable = func() -> float: return 0.0

var _t := 0.0
var _espera := 60.0
var _jogo := 18.0
var _venceu := false
var _gols_nos: Array[float] = []
var _gols_eles: Array[float] = []
var _premio := 0.0
var _rival: Label
var _linha1: Label
var _linha2: Label
var _linha3: Label
var _bora: Label
var _minis: Array[Sprite2D] = []
var _giz: Node2D


func _ready() -> void:
	scale = Vector2.ONE * ESCALA
	add_child(GameData.sprite("placa_racha"))
	# o que é desenhado a giz fica num nó por cima da madeira
	_giz = Node2D.new()
	_giz.draw.connect(_desenhar)
	add_child(_giz)
	_espera = float(GameData.racha("espera_s", 60.0))
	_jogo = float(GameData.racha("jogo_s", 18.0))
	var largura := QUADRO.size.x - 20.0
	_rival = Texto.rotulo("vs " + rival_nome, Texto.KALAM, 32, Color("#ffd23f"), Vector2(0, QUADRO.position.y + 40),
		Texto.Ancora.MEIO, 0, Texto.TINTA, largura)
	add_child(_rival)
	for i in SLOTS.size():
		var m := Sprite2D.new()
		m.centered = false
		m.visible = false
		add_child(m)
		_minis.append(m)
	_linha1 = Texto.rotulo("", Texto.KALAM, 30, COR_GIZ, Vector2(0, -212), Texto.Ancora.MEIO, 0, Texto.TINTA, largura)
	add_child(_linha1)
	_linha2 = Texto.rotulo("", Texto.KALAM, 24, Color(COR_GIZ, 0.85), Vector2(0, -176), Texto.Ancora.MEIO, 0, Texto.TINTA, largura)
	add_child(_linha2)
	_linha3 = Texto.rotulo("", Texto.KALAM, 22, Color(COR_GIZ, 0.6), Vector2(0, -122), Texto.Ancora.MEIO, 0, Texto.TINTA, largura)
	add_child(_linha3)
	_bora = Texto.rotulo("BORA!", Texto.ANTON, 42, Texto.CREME, Vector2(0, BORA.end.y - 14), Texto.Ancora.MEIO, 8, Texto.TINTA, BORA.size.x)
	add_child(_bora)
	# entra fincando no chão
	scale = Vector2(ESCALA, 0.1)
	modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE * ESCALA, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.15)
	tw.chain().tween_callback(func() -> void: fase = Fase.ESPERANDO)
	_atualizar_textos()


## Retângulo da placa (para soltar boleiro), em coordenadas do campo.
func area_placa() -> Rect2:
	return _no_campo(Rect2(-190, -466, 380, 400))


## Retângulo que os boleiros evitam ao passear. A posição do boleiro é o pé, e o corpo
## tem uns 60 px para cada lado: a margem dos lados é essa, para ninguém ficar com
## meio corpo atrás da placa. Em cima e embaixo a margem é curta, para não roubar campo.
func area_ocupada() -> Rect2:
	return _no_campo(Rect2(-210, -480, 420, 490)).grow_individual(62, 24, 62, 24)


func area_bora() -> Rect2:
	return _no_campo(BORA.grow(10))


func _no_campo(r: Rect2) -> Rect2:
	return Rect2(position + r.position * scale, r.size * scale)


func pode_receber() -> bool:
	return fase == Fase.ESPERANDO and boleiros.size() < int(GameData.racha("max_boleiros", 3))


func receber(b: Boleiro) -> void:
	boleiros.append(b)
	_atualizar_minis()
	_atualizar_textos()


## O boleiro sai da placa (o jogador tocou no espaço dele, ou o racha acabou).
func liberar(b: Boleiro) -> void:
	boleiros.erase(b)
	_atualizar_minis()
	_atualizar_textos()


func forca() -> int:
	var s := 0
	for b in boleiros:
		s += b.tier
	return s


func chance() -> float:
	return Economia.chance_racha(forca(), rival_forca, float(GameData.racha("chance_base", 0.5)),
		float(GameData.racha("chance_por_nivel", 0.1)), float(GameData.racha("chance_min", 0.1)),
		float(GameData.racha("chance_max", 0.95)))


func premio_vitoria() -> float:
	return float(GameData.racha("premio_s", 60.0)) * float(producao.call())


## Toque com a placa à mostra. Devolve true se o toque foi dela.
func tocar(p: Vector2) -> bool:
	if fase != Fase.ESPERANDO:
		return area_placa().has_point(p)
	if area_bora().has_point(p):
		if boleiros.is_empty():
			_balancar()
		else:
			_pedir_partida()
		return true
	for i in boleiros.size():
		var c := position + SLOTS[i] * scale
		if p.distance_to(c) < RAIO_SLOT * scale.x + 16.0:
			pediu_volta.emit(boleiros[i])
			return true
	return area_placa().has_point(p)


func _balancar() -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(self, "rotation", deg_to_rad(3.0 if i % 2 == 0 else -3.0), 0.05)
	tw.tween_property(self, "rotation", 0.0, 0.05)


func premio_consolo() -> float:
	return float(GameData.racha("consolo_s", 15.0)) * float(producao.call())


## Etapa 5: o racha virou partida de verdade, numa tela à parte. A placa espera o resultado
## (não vai embora enquanto o jogo rola).
func _pedir_partida() -> void:
	fase = Fase.NA_PARTIDA
	_t = 0.0
	comecou.emit()
	quer_jogar.emit()
	_atualizar_textos()


## Resultado que veio da tela do racha (jogado ou simulado).
func encerrar(venceu: bool, nos: int, eles: int) -> void:
	if fase != Fase.NA_PARTIDA and fase != Fase.JOGANDO:
		return
	_venceu = venceu
	_premio = premio_vitoria() if venceu else premio_consolo()
	_gols_nos = []
	_gols_eles = []
	for i in nos:
		_gols_nos.append(0.0)
	for i in eles:
		_gols_eles.append(0.0)
	fase = Fase.RESULTADO
	_t = 0.0
	acabou.emit(_venceu, _premio)
	_atualizar_textos()


## Racha antigo, sorteado no tempo (fica para quem não tiver a tela do racha).
func _comecar() -> void:
	fase = Fase.JOGANDO
	_t = 0.0
	_venceu = randf() < chance()
	_premio = premio_vitoria() if _venceu else premio_consolo()
	# placar sorteado coerente com o resultado, gols espalhados pelo tempo de jogo
	var nos := randi_range(1, 4)
	var eles := randi_range(0, nos - 1)
	if not _venceu:
		eles = randi_range(1, 4)
		nos = randi_range(0, eles - 1)
	_gols_nos = []
	_gols_eles = []
	for i in nos:
		_gols_nos.append(randf_range(0.1, 0.92) * _jogo)
	for i in eles:
		_gols_eles.append(randf_range(0.1, 0.92) * _jogo)
	comecou.emit()
	_atualizar_textos()


func _process(delta: float) -> void:
	_t += delta
	match fase:
		Fase.ESPERANDO:
			if _t >= _espera:
				_sair()
			elif int(_t * 4.0) != int((_t - delta) * 4.0):
				_atualizar_textos()
		Fase.JOGANDO:
			var antes := _placar_em(_t - delta)
			var agora := _placar_em(_t)
			if agora != antes:
				_pulsar(_linha1)
			if _t >= _jogo:
				fase = Fase.RESULTADO
				_t = 0.0
				acabou.emit(_venceu, _premio)
			_atualizar_textos()
		Fase.RESULTADO:
			if _t >= 2.6:
				_sair()
	if is_visible_in_tree():
		_giz.queue_redraw()


func _placar_em(t: float) -> Vector2i:
	var a := 0
	var b := 0
	for g in _gols_nos:
		if g <= t:
			a += 1
	for g in _gols_eles:
		if g <= t:
			b += 1
	return Vector2i(a, b)


func _pulsar(l: Label) -> void:
	l.scale = Vector2.ONE * 1.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Fecha o racha antes de começar (o time trocou de estágio): os escalados voltam.
func cancelar() -> void:
	_sair()


## Ainda dá para cancelar sem perder nada (ninguém apertou BORA!)?
func esperando() -> bool:
	return fase in [Fase.ENTRANDO, Fase.ESPERANDO, Fase.SAINDO]


func _sair() -> void:
	if fase == Fase.SAINDO:
		return
	fase = Fase.SAINDO
	for b in boleiros.duplicate():
		pediu_volta.emit(b)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(ESCALA, 0.1), 0.3).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(func() -> void:
		sumiu.emit()
		queue_free())


func _atualizar_minis() -> void:
	for i in _minis.size():
		var m := _minis[i]
		if i < boleiros.size():
			var nome := "jogadores/%s_parado_d" % boleiros[i].id_jogador
			GameData.aplicar(m, nome)
			m.scale = Vector2.ONE * 0.31
			m.position = SLOTS[i] + Vector2(0, RAIO_SLOT - 4)
			m.visible = true
		else:
			m.visible = false


func _atualizar_textos() -> void:
	match fase:
		Fase.ENTRANDO, Fase.ESPERANDO:
			if boleiros.is_empty():
				_linha1.text = "Arrasta até 3 boleiros"
				_linha2.text = "Ganhou: cachê e troféu"
			else:
				_linha1.text = "Chance de ganhar: " + Economia.porcento(chance())
				_linha2.text = "Vale R$ %s + troféu" % Economia.curto(premio_vitoria())
			_linha3.text = "o time vai embora em %d s" % maxi(0, int(ceilf(_espera - _t)))
			_bora.visible = true
		Fase.NA_PARTIDA:
			_linha1.text = "Racha rolando!"
			_linha2.text = "vs " + rival_nome
			_linha3.text = ""
			_bora.visible = false
		Fase.JOGANDO:
			var pl := _placar_em(_t)
			_linha1.text = "Várzea %d x %d" % [pl.x, pl.y]
			_linha2.text = "Rolando a bola..."
			_linha3.text = "falta %d s" % maxi(0, int(ceilf(_jogo - _t)))
			_bora.visible = false
		Fase.RESULTADO, Fase.SAINDO:
			var pl := _placar_em(_jogo)
			var titulo := "Ganhamos %d x %d!" if _venceu else ("Empatamos %d x %d" if pl.x == pl.y else "Perdemos %d x %d")
			_linha1.text = titulo % [pl.x, pl.y]
			_linha2.text = ("+R$ %s e um troféu" if _venceu else "+R$ %s de consolo") % Economia.curto(_premio)
			_linha3.text = "os boleiros voltam pro campo"
			_bora.visible = false


func _desenhar() -> void:
	# espaços dos boleiros, a giz
	for i in SLOTS.size():
		var c := SLOTS[i]
		var cheio := i < boleiros.size()
		_giz.draw_circle(c, RAIO_SLOT, Color(0, 0, 0, 0.25))
		_giz.draw_arc(c, RAIO_SLOT, 0.0, TAU, 40, Color(COR_GIZ, 0.9 if cheio else 0.45), 4.0, true)
		if not cheio:
			_giz.draw_line(c + Vector2(-12, 0), c + Vector2(12, 0), Color(COR_GIZ, 0.45), 4.0, true)
			_giz.draw_line(c + Vector2(0, -12), c + Vector2(0, 12), Color(COR_GIZ, 0.45), 4.0, true)
	# BORA! pregado na estaca
	if _bora.visible:
		var pronto := not boleiros.is_empty()
		var cor := Color("#e4002b") if pronto else Color("#7d6a5c")
		var r := BORA
		if pronto:
			var p := 1.0 + 0.04 * sin(_t * 7.0)
			r = Rect2(r.get_center() - r.size * 0.5 * p, r.size * p)
		_giz.draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.35), true)
		_giz.draw_rect(r, cor, true)
		_giz.draw_rect(r, Texto.TINTA, false, 5.0)
		_bora.modulate.a = 1.0 if pronto else 0.7
