class_name ContratarTela
extends Node2D
## Botão Contratar: um cartão por nível do mundo na tela, com o preço e quantos você já contratou.
## Só dá para contratar até 3 níveis abaixo do seu melhor daquele mundo; os de cima aparecem
## em silhueta com o aviso de quando abrem. A loja da Várzea abre na primeira subida.
## O vídeo de contratação grátis é só desenho por enquanto (etapa 12 liga).
## Quem põe o contratado em campo é o main (pedir_contrato devolve true se deu certo).

const COLUNAS := 3
const CARTAO := Vector2(300, 352)
const ESPACO := Vector2(24, 26)
const COR_FUNDO := Color(0.03, 0.02, 0.01, 0.9)
const COR_CARTAO := Color("#f3e6c8")
const COR_PAPEL_FECHADO := Color("#6b5a45")
const AMARELO := Color("#ffd23f")

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
## Chamado com o nível escolhido; devolve true se contratou (o main confere vaga e dinheiro).
var pedir_contrato: Callable

var _cx := 540.0
var _topo := 0.0
var _tiers: Array = []
var _abertos: Array = []
var _apertado := -2
var _desenho: Node2D
var _conteudo: Node2D
var _saldo: Label


func _ready() -> void:
	visible = false
	_desenho = Node2D.new()
	_desenho.draw.connect(_desenhar)
	add_child(_desenho)
	_conteudo = Node2D.new()
	add_child(_conteudo)
	Estado.moedas_mudaram.connect(func(_v: float) -> void:
		if ativo:
			_atualizar_saldo())


func abrir() -> void:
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


func _montar() -> void:
	for c in _conteudo.get_children():
		c.queue_free()
	_cx = area_tela.get_center().x
	var f := GameData.estagio_faixa(Estado.estagio)
	_tiers = []
	for t in range(f[0], f[1] + 1):
		_tiers.append(t)
	_abertos = Estado.tiers_contrataveis()
	var linhas := ceili(_tiers.size() / float(COLUNAS))
	var alto := 250.0 + linhas * (CARTAO.y + ESPACO.y) + 230.0
	_topo = area_tela.position.y + maxf(16.0, (area_tela.size.y - alto) * 0.5)
	_rot("CONTRATAR", Texto.LUCKIEST, 80, AMARELO, Vector2(_cx, _topo + 84), 14, 900.0)
	var mundo := String(GameData.estagio(Estado.estagio).get("nome", ""))
	var sub := "Boleiros %s %s, até 3 níveis abaixo do seu melhor" % [GameData.preposicao(Estado.estagio), mundo]
	if _abertos.is_empty():
		if Estado.estagio == 1 and not (GameData.estagio_faixa(2)[0] in Estado.descobertos):
			sub = "A loja da Várzea abre quando você chegar no Estádio"
		else:
			sub = "Descobre um craque 3 níveis acima do primeiro daqui pra abrir a loja"
	_rot(sub, Texto.KALAM, 34, Texto.CREME, Vector2(_cx, _topo + 148), 8, 960.0)
	_saldo = _rot("", Texto.BOWLBY, 40, AMARELO, Vector2(_cx, _topo + 210), 10, 700.0)
	_atualizar_saldo()
	for i in _tiers.size():
		_montar_cartao(i)
	var v := _rect_video()
	_rot("Contratação grátis com vídeo", Texto.KALAM, 32, Texto.CREME, Vector2(v.get_center().x, v.position.y + 46), 8, v.size.x - 30)
	_rot("em breve", Texto.BOWLBY, 30, Color(Texto.CREME, 0.6), Vector2(v.get_center().x, v.position.y + 92), 6, v.size.x - 30)
	var r := _rect_voltar()
	_rot("VOLTAR", Texto.BOWLBY, 46, Texto.CREME, Vector2(r.get_center().x, r.get_center().y + 18), 8, 400.0)
	_desenho.queue_redraw()


func _montar_cartao(i: int) -> void:
	var t := int(_tiers[i])
	var r := _rect_cartao(i)
	var j := GameData.jogador_por_tier(t)
	var conhecido := t in Estado.descobertos
	var aberto := t in _abertos
	var sp := GameData.sprite("jogadores/%s_parado_d" % String(j.get("id", "leo_pele")))
	sp.scale = Vector2.ONE * 0.66
	sp.position = Vector2(r.get_center().x, r.position.y + 236)
	if not conhecido:
		sp.modulate = Color(0, 0, 0, 0.55)
	elif not aberto:
		sp.modulate = Color(0.5, 0.5, 0.5, 0.9)
	_conteudo.add_child(sp)
	var nome := GameData.nome_exibido(j) if conhecido else "???"
	_rot(nome, Texto.BOWLBY, 30, Texto.TINTA if aberto else Texto.CREME, Vector2(r.get_center().x, r.position.y + 274), 0 if aberto else 6, CARTAO.x - 24)
	_rot("nível %d" % t, Texto.KALAM, 28, Texto.TINTA if aberto else Color(Texto.CREME, 0.8), Vector2(r.get_center().x, r.position.y + 42), 0 if aberto else 5, CARTAO.x - 24)
	var linha := ""
	if aberto:
		linha = "R$ " + Economia.curto(Estado.preco_contrato(t))
	else:
		linha = "abre com o nível %d" % (t + int(GameData.bal("loja_distancia", 3)))
	_rot(linha, Texto.BOWLBY if aberto else Texto.KALAM, 34 if aberto else 27, Texto.TINTA if aberto else Texto.CREME,
		Vector2(r.get_center().x, r.end.y - 22), 0 if aberto else 5, CARTAO.x - 20)
	var n := int(Estado.contratados.get(str(t), 0))
	if aberto and n > 0:
		_rot("%dx" % n, Texto.BOWLBY, 26, Color("#2f8f3a"), Vector2(r.end.x - 40, r.position.y + 42), 0, 70.0)


func _atualizar_saldo() -> void:
	if _saldo:
		_saldo.text = "R$ " + Economia.curto(Estado.moedas)
	_desenho.queue_redraw()


func _rect_cartao(i: int) -> Rect2:
	var col := i % COLUNAS
	var lin := floori(float(i) / COLUNAS)
	var largura := COLUNAS * CARTAO.x + (COLUNAS - 1) * ESPACO.x
	var x0 := _cx - largura * 0.5
	return Rect2(x0 + col * (CARTAO.x + ESPACO.x), _topo + 250.0 + lin * (CARTAO.y + ESPACO.y), CARTAO.x, CARTAO.y)


func _rect_video() -> Rect2:
	var fim := _rect_cartao(_tiers.size() - 1).end.y if not _tiers.is_empty() else _topo + 260.0
	var ultima_linha := _rect_cartao((ceili(_tiers.size() / float(COLUNAS)) - 1) * COLUNAS)
	fim = maxf(fim, ultima_linha.end.y)
	return Rect2(_cx - 440, fim + 30, 520, 120)


func _rect_voltar() -> Rect2:
	var v := _rect_video()
	return Rect2(v.end.x + 30, v.position.y + 2, 330, 116)


func _rot(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.MEIO, contorno, Texto.TINTA, larg)
	_conteudo.add_child(l)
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
		fechar()
		return
	if era == -3:
		Juice.som("sem_grana")
		return
	contratar(int(_tiers[era]))


## Tenta contratar o nível `t` (também usado pela captura). Devolve true se contratou.
func contratar(t: int) -> bool:
	var i := _tiers.find(t)
	if i < 0 or not (t in _abertos):
		_tremer(i)
		return false
	if pedir_contrato.is_valid() and bool(pedir_contrato.call(t)):
		Juice.som("compra")
		Juice.vibrar(14, 0.3)
		_montar()
		return true
	_tremer(i)
	return false


func centro_cartao(t: int) -> Vector2:
	var i := _tiers.find(t)
	return _rect_cartao(maxi(0, i)).get_center()


func _tremer(i: int) -> void:
	Juice.som("sem_grana")
	Juice.vibrar(30, 0.35)
	if i < 0:
		return
	var tw := create_tween()
	for k in 4:
		tw.tween_property(_conteudo, "position:x", 10.0 if k % 2 == 0 else -10.0, 0.04)
	tw.tween_property(_conteudo, "position:x", 0.0, 0.04)


func _item_em(p: Vector2) -> int:
	if _rect_voltar().grow(14).has_point(p):
		return -1
	if _rect_video().has_point(p):
		return -3
	for i in _tiers.size():
		if _rect_cartao(i).has_point(p):
			return i
	return -2


# ------------------------------------------------------------------ desenho

func _desenhar() -> void:
	_desenho.draw_rect(area_tela, COR_FUNDO, true)
	var pal: Dictionary = GameData.estagio(Estado.estagio).get("paleta", {})
	var cor_topo := Color(String(pal.get("primaria", "#2f8f3a")))
	for i in _tiers.size():
		var t := int(_tiers[i])
		var aberto := t in _abertos
		var r := _rect_cartao(i)
		var desce := 6.0 if _apertado == i and aberto else 0.0
		var rr := Rect2(r.position + Vector2(0, desce), r.size)
		_desenho.draw_rect(Rect2(r.position + Vector2(8, 12), r.size), Color(0, 0, 0, 0.5), true)
		var cor := COR_CARTAO if aberto else COR_PAPEL_FECHADO
		_desenho.draw_rect(rr, cor, true)
		_desenho.draw_rect(Rect2(rr.position, Vector2(rr.size.x, 70)), cor_topo if aberto else Color(0, 0, 0, 0.2), true)
		var pode := aberto and Estado.moedas >= Estado.preco_contrato(t)
		_desenho.draw_rect(rr, AMARELO if pode else Texto.TINTA, false, 8.0 if pode else 5.0)
	var v := _rect_video()
	_desenho.draw_rect(Rect2(v.position + Vector2(0, 10), v.size), Color(0, 0, 0, 0.45), true)
	_desenho.draw_rect(v, Color("#4a4f57"), true)
	_desenho.draw_rect(v, Texto.TINTA, false, 5.0)
	# triângulo de "play" a giz
	var pc := v.position + Vector2(44, v.size.y * 0.5)
	_desenho.draw_colored_polygon(PackedVector2Array([pc + Vector2(-14, -20), pc + Vector2(20, 0), pc + Vector2(-14, 20)]), Color(1, 1, 1, 0.5))
	var r2 := _rect_voltar()
	var dv := 6.0 if _apertado == -1 else 0.0
	_desenho.draw_rect(Rect2(r2.position + Vector2(0, 10), r2.size), Color(0, 0, 0, 0.45), true)
	var vv := Rect2(r2.position + Vector2(0, dv), r2.size)
	_desenho.draw_rect(vv, Color("#8a5a2b"), true)
	_desenho.draw_rect(vv, Texto.TINTA, false, 6.0)
