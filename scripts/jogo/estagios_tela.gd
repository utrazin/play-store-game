class_name EstagiosTela
extends Node2D
## Botão Mapa: o caminho que sai do terrão da Várzea, passa pelo Estádio e pelo avião da
## Noite europeia e chega na taça da Copa. Cada mundo é um cartão com quantos craques de lá
## você já tem e quanto o campo de lá rende. Toca num mundo liberado para ir até ele.
## Quem aplica a troca é o main.

const PLACA := Vector2(720, 292)
const PASSO := 344.0
const DESVIO := 96.0
const COR_FUNDO := Color(0.03, 0.02, 0.01, 0.88)
const COR_OK := Color("#2f8f3a")
const COR_VOLTAR := Color("#8a5a2b")

## Id devolvido quando o jogador toca em TEMPORADA NOVA (main abre a Cerimônia do Rei).
const ID_TEMPORADA := -5

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
## Quanto cada estágio rende por segundo (o main preenche antes de abrir): id -> R$/s.
var rende: Dictionary = {}

var _resposta: Callable
var _apertado := -2
var _topo := 0.0
var _cx := 540.0
var _desenho: Node2D
var _textos: Node2D
var _placas: Node2D


func _ready() -> void:
	visible = false
	_desenho = Node2D.new()
	_desenho.draw.connect(_desenhar)
	add_child(_desenho)
	_placas = Node2D.new()
	add_child(_placas)
	_textos = Node2D.new()
	add_child(_textos)


## `resposta` recebe o id do estágio escolhido, ou 0 se voltou sem trocar.
func abrir(resposta: Callable) -> void:
	_resposta = resposta
	ativo = true
	visible = true
	_cx = area_tela.get_center().x
	_topo = area_tela.position.y + maxf(16.0, (area_tela.size.y - 1720.0) * 0.5)
	for c in _textos.get_children():
		c.queue_free()
	for c in _placas.get_children():
		c.queue_free()
	_rot("MAPA", Texto.LUCKIEST, 84, Color("#ffd23f"), Vector2(_cx, _topo + 90), 14, 900.0)
	for i in GameData.estagios.size():
		var e: Dictionary = GameData.estagios[i]
		var id := int(e["id"])
		var r := _placa(i)
		var f := GameData.estagio_faixa(id)
		var liberado := id <= Estado.estagio_max and GameData.estagio_pronto(id)
		var cor_txt := Texto.CREME
		var nome := String(e["nome"]).to_upper()
		var tam_nome := 56
		while tam_nome > 30 and Texto.BOWLBY.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_nome).x + 12 > 460.0:
			tam_nome -= 2
		_rot(nome, Texto.BOWLBY, tam_nome, cor_txt, Vector2(r.position.x + 470, r.position.y + 92), 10, 460.0)
		var tem := 0
		for t in range(f[0], f[1] + 1):
			if t in Estado.descobertos:
				tem += 1
		_rot("%d de %d craques" % [tem, f[1] - f[0] + 1], Texto.KALAM, 34, cor_txt, Vector2(r.position.x + 470, r.position.y + 142), 8, 460.0)
		var linha := ""
		if id == Estado.estagio:
			linha = "você está aqui"
		elif liberado:
			linha = "rende R$ %s por segundo" % Texto.dinheiro(float(rende.get(id, 0.0)))
		elif GameData.estagio_pronto(id):
			var topo := GameData.jogador_por_tier(f[0] - 1)
			linha = "junta dois %s pra subir" % GameData.nome_exibido(topo)
		else:
			linha = "chega numa próxima etapa"
		_rot(linha, Texto.KALAM, 32, Color("#ffd23f") if liberado else Color(cor_txt, 0.8), Vector2(r.position.x + 470, r.position.y + 194), 8, 470.0)
		if liberado and id != Estado.estagio:
			_rot("IR", Texto.BOWLBY, 48, Texto.CREME, Vector2(r.position.x + 470, r.end.y - 26), 10, 260.0)
		# a placa do estágio (a mesma pendurada no placar) como foto, à esquerda
		var nome_placa := GameData.prefixo_arte(id) + "placa_estagio"
		if GameData.estagio_pronto(id) and GameData.sprites.has(nome_placa):
			var sp := GameData.sprite(nome_placa)
			sp.scale = Vector2.ONE * 0.5
			sp.position = r.position + Vector2(18, 92)
			if not liberado:
				sp.modulate = Color(0.45, 0.45, 0.45)
			_placas.add_child(sp)
		else:
			_rot("?", Texto.LUCKIEST, 140, Color(1, 1, 1, 0.35), Vector2(r.position.x + 130, r.position.y + 210), 0, 240.0)
	_rot("VOLTAR", Texto.BOWLBY, 46, Texto.CREME, Vector2(_voltar().get_center().x, _voltar().get_center().y + 18), 8, 400.0)
	if Estado.pode_temporada_nova():
		var tn := _temporada()
		_rot("TEMPORADA NOVA", Texto.BOWLBY, 38, Texto.CREME, Vector2(tn.get_center().x, tn.get_center().y + 15), 8, 400.0)
	_desenho.queue_redraw()


## O mapa sobe: a Várzea fica embaixo e a Copa em cima, os cartões alternando de lado.
func _placa(i: int) -> Rect2:
	var k := GameData.estagios.size() - 1 - i
	var lado := DESVIO if i % 2 == 1 else -DESVIO
	return Rect2(_cx - PLACA.x * 0.5 + lado, _topo + 160 + k * PASSO, PLACA.x, PLACA.y)


func _voltar() -> Rect2:
	var fim := _placa(0).end.y
	if Estado.pode_temporada_nova():
		return Rect2(_cx - 460, fim + 36, 420, 112)
	return Rect2(_cx - 220, fim + 36, 440, 112)


## Botão da Temporada nova (só depois que o Rei chegou): abre de novo a Cerimônia.
func _temporada() -> Rect2:
	var fim := _placa(0).end.y
	return Rect2(_cx + 40, fim + 36, 420, 112)


func _cor(id: int) -> Color:
	var pal: Dictionary = GameData.estagio(id).get("paleta", {})
	return Color(String(pal.get("primaria", "#555555")))


func _rot(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.MEIO, contorno, Texto.TINTA, larg)
	_textos.add_child(l)
	return l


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
		_fechar(0)
		return
	if era == -3:
		_fechar(ID_TEMPORADA)
		return
	var id := int(GameData.estagios[era]["id"])
	if id == Estado.estagio:
		_fechar(0)
	elif id <= Estado.estagio_max and GameData.estagio_pronto(id):
		_fechar(id)


func _item_em(p: Vector2) -> int:
	if _voltar().grow(14).has_point(p):
		return -1
	if Estado.pode_temporada_nova() and _temporada().grow(14).has_point(p):
		return -3
	for i in GameData.estagios.size():
		if _placa(i).has_point(p):
			return i
	return -2


func _fechar(id: int) -> void:
	if not ativo:
		return
	ativo = false
	visible = false
	var cb := _resposta
	_resposta = Callable()
	if cb.is_valid():
		cb.call(id)


# ------------------------------------------------------------------ desenho

func _desenhar() -> void:
	_desenho.draw_rect(area_tela, COR_FUNDO, true)
	_caminho()
	for i in GameData.estagios.size():
		var id := int(GameData.estagios[i]["id"])
		var r := _placa(i)
		var liberado := id <= Estado.estagio_max and GameData.estagio_pronto(id)
		var desce := 6.0 if _apertado == i and liberado else 0.0
		var rr := Rect2(r.position + Vector2(0, desce), r.size)
		_desenho.draw_rect(Rect2(r.position + Vector2(8, 12), r.size), Color(0, 0, 0, 0.5), true)
		var cor := _cor(id)
		if not liberado:
			cor = cor.darkened(0.55)
		_desenho.draw_rect(rr, cor, true)
		_desenho.draw_rect(Rect2(rr.position, Vector2(rr.size.x, 18)), Color(1, 1, 1, 0.14), true)
		_desenho.draw_rect(rr, Color("#ffd23f") if id == Estado.estagio else Texto.TINTA, false, 10.0 if id == Estado.estagio else 6.0)
		if liberado and id != Estado.estagio:
			var b := Rect2(rr.position.x + 350, rr.end.y - 76, 240, 64)
			_desenho.draw_rect(b, COR_OK, true)
			_desenho.draw_rect(b, Texto.TINTA, false, 5.0)
		if not liberado:
			_cadeado(rr.position + Vector2(rr.size.x - 70, 70))
	var v := _voltar()
	var dv := 6.0 if _apertado == -1 else 0.0
	_desenho.draw_rect(Rect2(v.position + Vector2(0, 10), v.size), Color(0, 0, 0, 0.45), true)
	var vv := Rect2(v.position + Vector2(0, dv), v.size)
	_desenho.draw_rect(vv, COR_VOLTAR, true)
	_desenho.draw_rect(vv, Texto.TINTA, false, 6.0)
	if Estado.pode_temporada_nova():
		var t := _temporada()
		var dt := 6.0 if _apertado == -3 else 0.0
		_desenho.draw_rect(Rect2(t.position + Vector2(0, 10), t.size), Color(0, 0, 0, 0.45), true)
		var tt := Rect2(t.position + Vector2(0, dt), t.size)
		_desenho.draw_rect(tt, Color("#b8860b"), true)
		_desenho.draw_rect(tt, Texto.TINTA, false, 6.0)


## Caminho tracejado a giz ligando os mundos, com o avião no meio e a taça no fim.
func _caminho() -> void:
	var giz := Color("#f6f1e4", 0.55)
	var n := GameData.estagios.size()
	for i in n - 1:
		var a := _placa(i)
		var b := _placa(i + 1)
		# sai de cima de um cartão e chega embaixo do próximo, fazendo curva
		var p0 := Vector2(a.get_center().x - signf(a.get_center().x - _cx) * 220.0, a.position.y)
		var p1 := Vector2(b.get_center().x - signf(b.get_center().x - _cx) * 220.0, b.end.y)
		var pts := PackedVector2Array()
		for k in 17:
			var t := k / 16.0
			var meio := (p0 + p1) * 0.5 + Vector2(signf(a.get_center().x - _cx) * 120.0, 0)
			pts.append(p0.lerp(meio, t).lerp(meio.lerp(p1, t), t))
		for k in range(0, pts.size() - 1, 2):
			_desenho.draw_line(pts[k], pts[k + 1], giz, 7.0, true)
		var m := pts[8]
		if i == 1:
			_aviao(m)
	var topo := _placa(n - 1)
	_taca(Vector2(topo.end.x - 60, topo.position.y - 4))


func _aviao(c: Vector2) -> void:
	var cor := Color("#f6f1e4", 0.85)
	var corpo := PackedVector2Array([c + Vector2(-40, 4), c + Vector2(30, -6), c + Vector2(44, 0), c + Vector2(30, 6), c + Vector2(-40, 4)])
	_desenho.draw_polyline(corpo, cor, 5.0, true)
	_desenho.draw_line(c + Vector2(0, -2), c + Vector2(-16, -30), cor, 5.0, true)
	_desenho.draw_line(c + Vector2(0, 4), c + Vector2(-16, 30), cor, 5.0, true)
	_desenho.draw_line(c + Vector2(-34, 2), c + Vector2(-44, -14), cor, 5.0, true)


func _taca(c: Vector2) -> void:
	var ouro := Color("#ffd23f")
	var copo := PackedVector2Array([c + Vector2(-26, -60), c + Vector2(26, -60), c + Vector2(18, -26), c + Vector2(6, -16),
		c + Vector2(6, -4), c + Vector2(18, 4), c + Vector2(-18, 4), c + Vector2(-6, -4), c + Vector2(-6, -16), c + Vector2(-18, -26)])
	_desenho.draw_colored_polygon(copo, ouro)
	_desenho.draw_polyline(copo + PackedVector2Array([copo[0]]), Texto.TINTA, 4.0, true)
	_desenho.draw_arc(c + Vector2(-26, -46), 12.0, PI * 0.5, PI * 1.5, 10, ouro, 5.0, true)
	_desenho.draw_arc(c + Vector2(26, -46), 12.0, -PI * 0.5, PI * 0.5, 10, ouro, 5.0, true)


func _cadeado(c: Vector2) -> void:
	_desenho.draw_arc(c + Vector2(0, -10), 20.0, PI, TAU, 16, Texto.TINTA, 12.0)
	_desenho.draw_arc(c + Vector2(0, -10), 20.0, PI, TAU, 16, Color("#cfd3d8"), 6.0)
	_desenho.draw_rect(Rect2(c + Vector2(-30, -10), Vector2(60, 46)), Color("#cfd3d8"), true)
	_desenho.draw_rect(Rect2(c + Vector2(-30, -10), Vector2(60, 46)), Texto.TINTA, false, 5.0)
	_desenho.draw_circle(c + Vector2(0, 10), 7.0, Texto.TINTA)
