class_name QuadroTela
extends Node2D
## A lousa do vestiário, com três quadros que abrem pelas laterais:
## - "presente": o calendário de 7 envelopes do presente da semana;
## - "missoes": as três missões do dia e o bônus de fazer todas;
## - "conquistas": marcos e segredos de pelada, que pagam figurinha.
## Quem decide o prêmio é o Estado; aqui só mostra e manda resgatar.
## `pegou` avisa o main para soltar o "+N" e as faíscas no lugar certo.

signal pegou(texto: String, onde: Vector2, figurinhas: int, cache: float)

const LOUSA := Vector2(980, 1500)
const COR_FUNDO := Color(0.03, 0.02, 0.01, 0.88)
const COR_LOUSA := Color("#1f3b2c")
const COR_MOLDURA := Color("#8a5a2b")
const GIZ := Color("#f6f1e4")
const AMARELO := Color("#ffd23f")
const VERDE := Color("#3fb24f")
const VERMELHO := Color("#e0241b")

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var modo := "presente"
## Cachê por segundo de agora, para mostrar quanto vale o envelope de cachê.
var producao: Callable

var _cx := 540.0
var _topo := 0.0
var _t := 0.0
var _botoes: Array[Dictionary] = []   # [{"r": Rect2, "acao": String, "cor": Color, "ligado": bool}]
var _barras: Array[Dictionary] = []   # [{"r": Rect2, "frac": float, "cor": Color}]
var _envelopes: Array[Dictionary] = [] # [{"r": Rect2, "estado": "aberto"/"hoje"/"futuro", "tipo"}]
var _cartoes: Array[Dictionary] = []  # [{"r": Rect2, "feito": bool}]
var _apertado := ""
var _desenho: Node2D
var _conteudo: Node2D


func _ready() -> void:
	visible = false
	_desenho = Node2D.new()
	_desenho.draw.connect(_desenhar)
	add_child(_desenho)
	_conteudo = Node2D.new()
	add_child(_conteudo)


func abrir(qual: String) -> void:
	modo = qual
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
		c.queue_free()
	_botoes.clear()
	_barras.clear()
	_envelopes.clear()
	_cartoes.clear()
	_cx = area_tela.get_center().x
	_topo = area_tela.position.y + maxf(16.0, (area_tela.size.y - LOUSA.y) * 0.5)
	match modo:
		"presente":
			_montar_presente()
		"missoes":
			_montar_missoes()
		"conquistas":
			_montar_conquistas()
	var rv := Rect2(_cx - 200, _topo + LOUSA.y - 150, 400, 110)
	_botoes.append({"r": rv, "acao": "voltar", "cor": COR_MOLDURA, "ligado": true})
	_rot("VOLTAR", Texto.BOWLBY, 44, Texto.CREME, rv.get_center() + Vector2(0, 16), 8, 360.0)
	_desenho.queue_redraw()


func _titulo(txt: String, sub: String) -> void:
	_rot(txt, Texto.LUCKIEST, 76, AMARELO, Vector2(_cx, _topo + 120), 12, 860.0)
	_rot(sub, Texto.KALAM, 32, GIZ, Vector2(_cx, _topo + 184), 6, 860.0)


# ------------------------------------------------------------------ presente da semana

func _montar_presente() -> void:
	_titulo("PRESENTE DA SEMANA", "Um envelope por dia. Faltou um dia? A sequência espera.")
	var dados := GameData.retorno
	var dia_atual := int(Estado.retorno["presente"]["dia"])
	var pronto := Estado.presente_pronto()
	var prod := float(producao.call()) if producao.is_valid() else 0.0
	for i in 7:
		var dia := i + 1
		var r := _rect_envelope(i)
		var p := Retorno.presente_do_dia(dados, dia)
		var estado := "futuro"
		if dia < dia_atual:
			estado = "aberto"
		if dia == dia_atual:
			estado = "hoje" if pronto else "amanha"
		_envelopes.append({"r": r, "estado": estado, "tipo": String(p.get("tipo", ""))})
		var cor_txt := Texto.TINTA if estado != "aberto" else Color(Texto.TINTA, 0.5)
		_rot("Dia %d" % dia, Texto.BOWLBY, 32, cor_txt, Vector2(r.get_center().x, r.position.y + 50), 0, r.size.x - 20)
		var premio := ""
		match String(p.get("tipo", "")):
			"cache":
				premio = Texto.dinheiro(Retorno.premio_cache(float(p.get("minutos", 20)), prod, float(dados.get("cache_min_premio", 100))))
			"figurinhas":
				premio = "%d figurinhas" % int(p.get("qtd", 10))
			"pacote":
				premio = "%d fig. + skin" % int(p.get("qtd", 25))
		_rot(premio, Texto.KALAM, 28, cor_txt, Vector2(r.get_center().x, r.end.y - 24), 0, r.size.x - 18)
	var rb := Rect2(_cx - 300, _topo + 1110, 600, 130)
	if pronto:
		_botoes.append({"r": rb, "acao": "abrir_presente", "cor": VERDE, "ligado": true})
		_rot("ABRIR O DE HOJE", Texto.BOWLBY, 46, Texto.CREME, rb.get_center() + Vector2(0, 17), 8, 560.0)
	else:
		_rot("Volta amanhã pro envelope do dia %d" % dia_atual, Texto.KALAM, 36, GIZ, rb.get_center() + Vector2(0, 12), 6, 860.0)


func _rect_envelope(i: int) -> Rect2:
	var tam := Vector2(208, 300)
	if i < 4:
		var x0 := _cx - (4 * tam.x + 3 * 18) * 0.5
		return Rect2(x0 + i * (tam.x + 18), _topo + 260, tam.x, tam.y)
	var x1 := _cx - (3 * tam.x + 2 * 18) * 0.5
	return Rect2(x1 + (i - 4) * (tam.x + 18), _topo + 600, tam.x, tam.y)


# ------------------------------------------------------------------ missões do dia

func _montar_missoes() -> void:
	_titulo("MISSÕES DO DIA", "Cada uma vale %d figurinhas. Fez as três? Ganha mais %d." % [
		int(GameData.retorno.get("missao_figurinhas", 5)), int(GameData.retorno.get("missoes_bonus_figurinhas", 10))])
	var lista := Estado.missoes()
	for i in lista.size():
		var m: Dictionary = lista[i]
		var r := Rect2(_cx - 440, _topo + 270 + i * 230, 880, 200)
		_cartoes.append({"r": r, "feito": bool(m["pego"])})
		var prog := Retorno.progresso_missao(m, Estado.contagem)
		var meta := int(m["meta"])
		_rot(Retorno.texto_missao(GameData.retorno, m), Texto.BOWLBY, 36, Texto.TINTA, Vector2(r.position.x + 300, r.position.y + 66), 0, 540.0)
		var barra := Rect2(r.position.x + 40, r.position.y + 112, 520, 34)
		_barras.append({"r": barra, "frac": float(prog) / float(maxi(1, meta)), "cor": VERDE})
		_rot("%d de %d" % [prog, meta], Texto.KALAM, 28, Texto.TINTA, Vector2(barra.get_center().x, barra.end.y + 36), 0, 400.0)
		var rb := Rect2(r.end.x - 270, r.position.y + 45, 230, 110)
		if bool(m["pego"]):
			_rot("Feito!", Texto.BOWLBY, 40, Color("#1a6b2a"), rb.get_center() + Vector2(0, 14), 0, 220.0)
		else:
			var pronta := Retorno.missao_pronta(m, Estado.contagem)
			_botoes.append({"r": rb, "acao": "missao_%d" % i, "cor": AMARELO if pronta else Color("#b9a874"), "ligado": pronta})
			_rot("PEGAR", Texto.BOWLBY, 38, Texto.TINTA, rb.get_center() + Vector2(0, 2), 0, 210.0)
			_rot("+%d fig." % int(GameData.retorno.get("missao_figurinhas", 5)), Texto.KALAM, 26, Texto.TINTA, rb.get_center() + Vector2(0, 38), 0, 210.0)
	var rbon := Rect2(_cx - 340, _topo + 990, 680, 130)
	if bool(Estado.retorno["missoes"]["bonus"]):
		_rot("Bônus do dia pego. Amanhã tem mais!", Texto.KALAM, 36, GIZ, rbon.get_center() + Vector2(0, 12), 6, 860.0)
	else:
		var ok := Retorno.bonus_pronto(Estado.retorno)
		_botoes.append({"r": rbon, "acao": "bonus", "cor": VERDE if ok else Color("#5b6b5e"), "ligado": ok})
		_rot("BÔNUS DAS TRÊS: +%d" % int(GameData.retorno.get("missoes_bonus_figurinhas", 10)), Texto.BOWLBY, 40, Texto.CREME, rbon.get_center() + Vector2(0, 15), 8, 640.0)


# ------------------------------------------------------------------ conquistas

func _montar_conquistas() -> void:
	var lista: Array = GameData.retorno.get("conquistas", [])
	var feitas := 0
	for c: Variant in lista:
		if Estado.retorno["conquistas"].has(String((c as Dictionary)["id"])):
			feitas += 1
	_titulo("CONQUISTAS", "%d de %d. Os segredos só aparecem quando você descobre." % [feitas, lista.size()])
	# o cartão encolhe para todas caberem acima do VOLTAR
	var linhas := ceili(lista.size() / 2.0)
	var passo := minf(154.0, (LOUSA.y - 150.0 - 236.0 - 16.0) / maxf(1.0, linhas))
	var tam := Vector2(440, passo - 12.0)
	var k := tam.y / 142.0
	for i in lista.size():
		var c: Dictionary = lista[i]
		var col := i % 2
		var lin := floori(i / 2.0)
		var r := Rect2(_cx - tam.x - 10 + col * (tam.x + 20), _topo + 236 + lin * passo, tam.x, tam.y)
		var resgatada: bool = Estado.retorno["conquistas"].has(String(c["id"]))
		var prog := Retorno.progresso_conquista(c, Estado.contagem)
		var meta := int(c.get("meta", 1))
		var escondida: bool = String(c.get("tipo", "")) == "segredo" and prog < meta and not resgatada
		_cartoes.append({"r": r, "feito": resgatada})
		var nome := "Segredo de pelada" if escondida else String(c.get("nome", ""))
		var texto := "???" if escondida else String(c.get("texto", ""))
		_rot(nome, Texto.BOWLBY, 26, Texto.TINTA, Vector2(r.position.x + 165, r.position.y + 38 * k), 0, 300.0)
		_rot(texto, Texto.KALAM, 22, Texto.TINTA, Vector2(r.position.x + 165, r.position.y + 72 * k), 0, 300.0)
		if not escondida and meta > 1:
			_barras.append({"r": Rect2(r.position.x + 24, r.position.y + 86 * k, 280, 18 * k), "frac": float(prog) / float(meta), "cor": AMARELO})
			_rot("%s de %s" % [Economia.milhar(float(prog)), Economia.milhar(float(meta))], Texto.KALAM, 20, Texto.TINTA, Vector2(r.position.x + 165, r.position.y + 126 * k), 0, 280.0)
		var lado := 98.0 * k
		var rb := Rect2(r.end.x - 14 - lado, r.position.y + (tam.y - lado) * 0.5, lado, lado)
		if resgatada:
			_rot("Feita", Texto.BOWLBY, 28, Color("#1a6b2a"), rb.get_center() + Vector2(0, 12), 0, 96.0)
		else:
			var pronta := Retorno.conquista_pronta(Estado.retorno, c, Estado.contagem)
			_botoes.append({"r": rb, "acao": "conquista_" + String(c["id"]), "cor": AMARELO if pronta else Color("#b9a874"), "ligado": pronta})
			_rot("+%d" % int(c.get("figurinhas", 5)), Texto.BOWLBY, 32, Texto.TINTA, rb.get_center() + Vector2(0, 2), 0, 88.0)
			_rot("fig.", Texto.KALAM, 20, Texto.TINTA, rb.get_center() + Vector2(0, 30 * k), 0, 88.0)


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


## Executa uma ação da lousa ("voltar", "abrir_presente", "missao_0", "bonus", "conquista_<id>").
## Devolve true se deu algum prêmio. Também usado pela captura.
func acionar(acao: String) -> bool:
	if acao == "voltar":
		fechar()
		return false
	var onde := centro(acao)
	var fig := 0
	var cache := 0.0
	var texto := ""
	if acao == "abrir_presente":
		var prod := float(producao.call()) if producao.is_valid() else 0.0
		var r := Estado.abrir_presente(prod)
		if r.is_empty():
			return _negar()
		fig = int(r["figurinhas"])
		cache = float(r["cache"])
		texto = "+" + Texto.dinheiro(cache) if cache > 0.0 else "+%d figurinhas" % fig
		if String(r.get("skin", "")) != "":
			texto += " e skin nova no Vestiário!"
	elif acao.begins_with("missao_"):
		fig = Estado.pegar_missao(int(acao.trim_prefix("missao_")))
		texto = "+%d figurinhas" % fig
	elif acao == "bonus":
		fig = Estado.pegar_bonus_missoes()
		texto = "Bônus! +%d figurinhas" % fig
	elif acao.begins_with("conquista_"):
		fig = Estado.resgatar_conquista(acao.trim_prefix("conquista_"))
		texto = "+%d figurinhas" % fig
	if fig <= 0 and cache <= 0.0:
		return _negar()
	Juice.som("compra")
	Juice.vibrar(24, 0.45)
	pegou.emit(texto, onde, fig, cache)
	_montar()
	return true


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
	_desenho.draw_rect(area_tela, COR_FUNDO, true)
	var lousa := Rect2(_cx - LOUSA.x * 0.5, _topo, LOUSA.x, LOUSA.y)
	_desenho.draw_rect(Rect2(lousa.position + Vector2(10, 16), lousa.size), Color(0, 0, 0, 0.5), true)
	_desenho.draw_rect(lousa.grow(22), COR_MOLDURA, true)
	_desenho.draw_rect(lousa.grow(22), Texto.TINTA, false, 6.0)
	_desenho.draw_rect(lousa, COR_LOUSA, true)
	_desenho.draw_rect(lousa, Texto.TINTA, false, 4.0)
	# marcas de apagador, para a lousa não ficar lisa demais
	for i in 6:
		var y := _topo + 220 + i * 190
		_desenho.draw_line(Vector2(lousa.position.x + 40 + i * 30, y), Vector2(lousa.end.x - 80 - i * 20, y + 24), Color(1, 1, 1, 0.035), 40.0, true)
	for e: Dictionary in _envelopes:
		_desenhar_envelope(e)
	for c: Dictionary in _cartoes:
		var r: Rect2 = c["r"]
		_desenho.draw_rect(Rect2(r.position + Vector2(6, 10), r.size), Color(0, 0, 0, 0.4), true)
		_desenho.draw_rect(r, Color("#f3e6c8") if not bool(c["feito"]) else Color("#d7e8cf"), true)
		_desenho.draw_rect(r, Texto.TINTA, false, 5.0)
	for b: Dictionary in _barras:
		var r: Rect2 = b["r"]
		_desenho.draw_rect(r, Color(0, 0, 0, 0.18), true)
		_desenho.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(b["frac"]), 0.0, 1.0), r.size.y)), b["cor"], true)
		_desenho.draw_rect(r, Texto.TINTA, false, 3.0)
	for b: Dictionary in _botoes:
		var r: Rect2 = b["r"]
		var desce := 6.0 if _apertado == String(b["acao"]) else 0.0
		_desenho.draw_rect(Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, 0.45), true)
		var rr := Rect2(r.position + Vector2(0, desce), r.size)
		_desenho.draw_rect(rr, b["cor"], true)
		if bool(b["ligado"]) and String(b["acao"]) != "voltar":
			var brilho := 0.5 + 0.5 * sin(_t * 5.0)
			_desenho.draw_rect(rr.grow(4 + brilho * 4), Color(AMARELO, 0.35), false, 4.0)
		_desenho.draw_rect(rr, Texto.TINTA, false, 6.0)


func _desenhar_envelope(e: Dictionary) -> void:
	var r: Rect2 = e["r"]
	var estado := String(e["estado"])
	var cor := Color("#f3e6c8")
	match String(e["tipo"]):
		"figurinhas":
			cor = Color("#ffe58a")
		"pacote":
			cor = Color("#ffc2cd")
	if estado == "aberto":
		cor = cor.darkened(0.45)
	var sobe := 0.0
	if estado == "hoje":
		sobe = -absf(sin(_t * 3.0)) * 8.0
		_desenho.draw_rect(r.grow(10 + sin(_t * 5.0) * 3.0), Color(AMARELO, 0.3), true)
	var rr := Rect2(r.position + Vector2(0, sobe), r.size)
	_desenho.draw_rect(Rect2(r.position + Vector2(6, 10), r.size), Color(0, 0, 0, 0.45), true)
	_desenho.draw_rect(rr, cor, true)
	# a aba do envelope
	_desenho.draw_colored_polygon(PackedVector2Array([rr.position + Vector2(0, 80), rr.position + Vector2(rr.size.x, 80),
		rr.position + Vector2(rr.size.x * 0.5, 150)]), cor.darkened(0.12))
	_desenho.draw_polyline(PackedVector2Array([rr.position + Vector2(0, 80), rr.position + Vector2(rr.size.x * 0.5, 150),
		rr.position + Vector2(rr.size.x, 80)]), Texto.TINTA, 3.0, true)
	_desenho.draw_rect(rr, AMARELO if estado == "hoje" else Texto.TINTA, false, 7.0 if estado == "hoje" else 5.0)
	var c := rr.position + Vector2(rr.size.x * 0.5, 190)
	if estado == "aberto":
		_desenho.draw_polyline(PackedVector2Array([c + Vector2(-30, 0), c + Vector2(-8, 22), c + Vector2(34, -26)]), Color("#1a6b2a"), 10.0, true)
	else:
		# selo do envelope: bola de futebol de giz
		_desenho.draw_circle(c, 26.0, Color("#fffdf6"))
		_desenho.draw_arc(c, 26.0, 0.0, TAU, 24, Texto.TINTA, 3.0, true)
		var pent := PackedVector2Array()
		for k in 5:
			pent.append(c + Vector2.from_angle(-PI / 2 + TAU * k / 5.0) * 10.0)
		_desenho.draw_colored_polygon(pent, Texto.TINTA)
