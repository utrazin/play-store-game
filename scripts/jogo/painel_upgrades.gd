class_name PainelUpgrades
extends Node2D
## Prancheta do "Treino do Prof." com os upgrades, escrita a giz.
## Abre por cima do jogo (o jogo continua rodando atrás, escurecido).

signal fechou

const LARG := 1000.0
const ALT := 1400.0
const QUADRO := Vector2(34, 130)        # canto do quadro-negro dentro da prancheta
const QUADRO_LARG := 916.0
const LINHA0 := 170.0                     # topo da primeira linha, a partir do quadro
const LINHA_ALT := 205.0
const PLACA := Vector2(680, -60)          # placa de comprar, relativa ao centro da linha
const PLACA_TAM := Vector2(230, 104)
const PLACA_DENTRO := Vector2(10, 8)

var aberto := false
var area_tela := Rect2(0, 0, 1080, 1920)

var _fundo: Node2D
var _prancheta: Node2D
var _linhas: Array[Dictionary] = []
var _saldo: Label
var _fechar: Sprite2D
var _tw: Tween


func _ready() -> void:
	visible = false
	_fundo = Node2D.new()
	_fundo.draw.connect(func() -> void: _fundo.draw_rect(area_tela, Color(0.08, 0.03, 0.01, 0.62)))
	add_child(_fundo)
	_prancheta = Node2D.new()
	add_child(_prancheta)
	_prancheta.add_child(GameData.sprite("upgrades/prancheta"))
	_saldo = Texto.rotulo("", Texto.MARKER, 40, Color("#ffd23f"), QUADRO + Vector2(QUADRO_LARG - 40, 96), Texto.Ancora.FIM, 8)
	_prancheta.add_child(_saldo)
	_fechar = GameData.sprite("cartao_vermelho")
	_fechar.position = Vector2(LARG - 70, 92)
	_prancheta.add_child(_fechar)
	var i := 0
	for d: Dictionary in GameData.upgrades:
		_linhas.append(_montar_linha(d, i))
		i += 1
	Estado.moedas_mudaram.connect(func(_v: float) -> void:
		if aberto:
			atualizar())
	Estado.upgrades_mudaram.connect(func() -> void:
		if aberto:
			atualizar())


func _centro_linha(i: int) -> float:
	return QUADRO.y + LINHA0 + LINHA_ALT * (i + 0.5)


func _montar_linha(d: Dictionary, i: int) -> Dictionary:
	var cy := _centro_linha(i)
	var no := Node2D.new()
	no.position = Vector2(0, cy)
	_prancheta.add_child(no)
	var icone := GameData.sprite("upgrades/icone_" + String(d["icone"]))
	icone.position = Vector2(QUADRO.x + 82, -6)
	no.add_child(icone)
	var x_txt := QUADRO.x + 160
	var nome := Texto.rotulo(String(d["nome"]), Texto.KALAM, 40, Texto.GIZ, Vector2(x_txt, -34), Texto.Ancora.INICIO, 0, Texto.TINTA, 500.0)
	no.add_child(nome)
	var desc := Texto.rotulo(String(d["descricao"]), Texto.KALAM, 25, Color(Texto.GIZ, 0.78), Vector2(x_txt, 4), Texto.Ancora.INICIO, 0, Texto.TINTA, 470.0)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size.y = 80
	no.add_child(desc)
	var nivel := Texto.rotulo("", Texto.KALAM, 26, Color("#ffd23f"), Vector2(x_txt, 74), Texto.Ancora.INICIO, 0, Texto.TINTA, 500.0)
	no.add_child(nivel)
	var placa := Node2D.new()
	placa.position = PLACA
	no.add_child(placa)
	var fundo_placa := GameData.sprite("upgrades/placa_amarela")
	placa.add_child(fundo_placa)
	var centro := PLACA_DENTRO + PLACA_TAM * 0.5
	var preco := Texto.rotulo("", Texto.ANTON, 40, Texto.TINTA, centro + Vector2(0, 15), Texto.Ancora.MEIO, 0, Texto.TINTA, 230.0)
	placa.add_child(preco)
	return {"id": String(d["id"]), "no": no, "placa": placa, "fundo": fundo_placa, "preco": preco, "nivel": nivel}


func abrir() -> void:
	aberto = true
	visible = true
	_prancheta.position = Vector2((1080.0 - LARG) * 0.5, maxf(20.0, (area_tela.size.y - ALT) * 0.5 + 10.0))
	atualizar()
	if _tw:
		_tw.kill()
	_fundo.modulate.a = 0.0
	var destino := _prancheta.position
	_prancheta.position.y += 260
	_prancheta.rotation = deg_to_rad(3.0)
	_prancheta.modulate.a = 0.0
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(_fundo, "modulate:a", 1.0, 0.2)
	_tw.tween_property(_prancheta, "position", destino, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_prancheta, "rotation", 0.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_prancheta, "modulate:a", 1.0, 0.12)


func fechar() -> void:
	if not aberto:
		return
	aberto = false
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(_fundo, "modulate:a", 0.0, 0.18)
	_tw.tween_property(_prancheta, "position:y", _prancheta.position.y + 220, 0.18).set_ease(Tween.EASE_IN)
	_tw.tween_property(_prancheta, "modulate:a", 0.0, 0.18)
	_tw.chain().tween_callback(func() -> void:
		visible = false
		fechou.emit())


func atualizar() -> void:
	_saldo.text = "R$ " + Economia.curto(Estado.moedas)
	for l: Dictionary in _linhas:
		var id := String(l["id"])
		var d := GameData.upgrade(id)
		var nv := Estado.nivel(id)
		var maximo := Economia.no_maximo(d, nv)
		var preco := l["preco"] as Label
		var fundo := l["fundo"] as Sprite2D
		(l["nivel"] as Label).text = "nível %d  ·  %s" % [nv, _agora(id)]
		if maximo:
			GameData.aplicar(fundo, "upgrades/placa_verde")
			preco.text = "MÁX"
			preco.add_theme_color_override("font_color", Color.WHITE)
			preco.add_theme_color_override("font_outline_color", Texto.TINTA)
			preco.add_theme_constant_override("outline_size", 8)
		else:
			var pode := Estado.pode_comprar(id)
			GameData.aplicar(fundo, "upgrades/placa_amarela" if pode else "upgrades/placa_cinza")
			preco.text = "R$ " + Economia.curto(Estado.custo_upgrade(id))
			preco.add_theme_color_override("font_color", Texto.TINTA if pode else Color("#2b2b2b"))
			preco.add_theme_constant_override("outline_size", 0)


## O efeito atual do upgrade, em palavras.
func _agora(id: String) -> String:
	match id:
		"olheiro_rapido":
			return "um boleiro a cada %s" % Economia.segundos(Estado.intervalo_spawn())
		"cache_mult":
			return "cachê x%s" % _x(Estado.mult_cache())
		"toque":
			return "toque x%s" % _x(Estado.mult_toque())
		"campo_maior":
			return "%d vagas na tábua" % Estado.capacidade()
		"olheiro_esperto":
			return "a Kombi traz %s" % GameData.nome_exibido(GameData.jogador_por_tier(Estado.tier_spawn()))
	return ""


func _x(v: float) -> String:
	if v >= 100.0:
		return Economia.curto(v)
	return ("%.2f" % v).replace(".", ",").trim_suffix("0").trim_suffix(",0")


## Toque com o painel aberto. Devolve o id comprado, "" se nada, ou "fechar".
func tocar(p: Vector2) -> String:
	var local := p - _prancheta.position
	var caixa := Rect2(Vector2.ZERO, Vector2(LARG, ALT))
	if not caixa.has_point(local) or Rect2(_fechar.position - Vector2(70, 70), Vector2(140, 140)).has_point(local):
		fechar()
		return "fechar"
	for l: Dictionary in _linhas:
		var no := l["no"] as Node2D
		var placa := l["placa"] as Node2D
		var r := Rect2(no.position + placa.position + PLACA_DENTRO - Vector2(10, 14), PLACA_TAM + Vector2(20, 28))
		if r.has_point(local):
			var id := String(l["id"])
			if Estado.comprar(id):
				_animar_compra(placa)
				return id
			_negar(placa)
			return ""
	return ""


func centro_placa(id: String) -> Vector2:
	for l: Dictionary in _linhas:
		if String(l["id"]) == id:
			var no := l["no"] as Node2D
			var placa := l["placa"] as Node2D
			return _prancheta.position + no.position + placa.position + PLACA_DENTRO + PLACA_TAM * 0.5
	return Vector2.ZERO


func _animar_compra(placa: Node2D) -> void:
	placa.scale = Vector2(0.86, 0.86)
	var tw := placa.create_tween()
	tw.tween_property(placa, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _negar(placa: Node2D) -> void:
	var tw := placa.create_tween()
	for i in 4:
		tw.tween_property(placa, "position:x", PLACA.x + (10.0 if i % 2 == 0 else -10.0), 0.04)
	tw.tween_property(placa, "position:x", PLACA.x, 0.04)
