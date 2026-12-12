class_name PainelUpgrades
extends Node2D
## Prancheta do "Treino do Prof." com a árvore de melhorias a giz: quatro ramos
## (Várzea, Cachê sem teto, Mundos que abrem com cada mundo, Treinos), quatro bolinhas em cada. Tocar numa bolinha mostra
## o detalhe embaixo; a placa de comprar compra a que está escolhida.
## Abre por cima do jogo (o jogo continua rodando atrás, escurecido).
## A geometria bate com tools/arte/gerar_arte.py (prancheta_arvore).

signal fechou

const LARG := 1000.0
const ALT := 1500.0
const QUADRO := Vector2(34, 130)
const QUADRO_LARG := 916.0
const COLUNAS: Array[float] = [150.0, 378.0, 606.0, 834.0]
const LINHAS: Array[float] = [388.0, 566.0, 744.0, 922.0]
const RAIO := 50.0
const CORES_RAMO: Array[Color] = [Color("#9fd8ff"), Color("#ffd23f"), Color("#ffa3b5"), Color("#ffb36b")]
const DETALHE := Rect2(60, 1066, 880, 330)
const PLACA := Vector2(686, 1102)        # canto da placa de comprar
const PLACA_TAM := Vector2(230, 104)
const PLACA_DENTRO := Vector2(10, 8)
const COR_GIZ := Color("#f6f1e4")
const AMARELO := Color("#ffd23f")
const VERDE := Color("#7fe08a")
## Nome curto embaixo de cada bolinha (o nome inteiro vai no detalhe).
const CURTO := {
	"kombi": "Kombi", "meio_fio": "Meio-fio", "campo_maior": "Prego", "olho_clinico": "Olho clínico",
	"vaquinha": "Vaquinha", "toque": "Toque", "gandula": "Gandula", "massagista": "Massagista",
	"fama": "Fama", "porteiro": "Porteiro", "ima": "Capitão", "caseiro": "Caseiro",
	"treino_chute": "Chute", "treino_passe": "Bobinho", "treino_goleiro": "Paredão", "peneira_calma": "Cronômetro",
}
## Quantos comprar por toque na placa: 1, 10 ou o máximo que dá.
const LOTES: Array[int] = [1, 10, -1]
const LOTE_X: Array[float] = [731.0, 811.0, 891.0]
const LOTE_Y := 1352.0

var aberto := false
var area_tela := Rect2(0, 0, 1080, 1920)
var escolhido := ""

var _fundo: Node2D
var _prancheta: Node2D
var _giz: Node2D
var _nos: Array[Dictionary] = []
var _saldo: Label
var _fechar: Sprite2D
var _d_nome: Label
var _d_nivel: Label
var _d_desc: Label
var _d_efeito: Label
var _d_icone: Sprite2D
var _placa: Node2D
var _placa_fundo: Sprite2D
var _preco: Label
var _tw: Tween
var _t := 0.0
var _lote := 0
var _lotes: Array[Label] = []


func _ready() -> void:
	visible = false
	_fundo = Node2D.new()
	_fundo.draw.connect(func() -> void: _fundo.draw_rect(area_tela, Color(0.08, 0.03, 0.01, 0.62)))
	add_child(_fundo)
	_prancheta = Node2D.new()
	add_child(_prancheta)
	_prancheta.add_child(GameData.sprite("upgrades/prancheta_arvore"))
	_giz = Node2D.new()
	_giz.draw.connect(_desenhar_giz)
	_prancheta.add_child(_giz)
	_saldo = Texto.rotulo("", Texto.MARKER, 40, AMARELO, QUADRO + Vector2(QUADRO_LARG - 40, 96), Texto.Ancora.FIM, 8, Texto.TINTA, 380.0)
	_prancheta.add_child(_saldo)
	_fechar = GameData.sprite("cartao_vermelho")
	_fechar.position = Vector2(LARG - 70, 92)
	_prancheta.add_child(_fechar)
	for d: Dictionary in GameData.upgrades:
		_nos.append(_montar_no(d))
	_montar_detalhe()
	Estado.moedas_mudaram.connect(func(_v: float) -> void:
		if aberto:
			atualizar())
	Estado.upgrades_mudaram.connect(func() -> void:
		if aberto:
			atualizar())


func _ramo(d: Dictionary) -> int:
	var i := 0
	for r: Dictionary in GameData.ramos:
		if String(r.get("id", "")) == String(d.get("ramo", "")):
			return i
		i += 1
	return 0


func _montar_no(d: Dictionary) -> Dictionary:
	var c := Vector2(COLUNAS[_ramo(d)], LINHAS[clampi(int(d.get("linha", 0)), 0, LINHAS.size() - 1)])
	var id := String(d["id"])
	var no := Node2D.new()
	no.position = c
	_prancheta.add_child(no)
	var icone := GameData.sprite("upgrades/icone_" + String(d["icone"]))
	var tam := icone.texture.get_size()
	icone.scale = Vector2.ONE * minf(1.0, 74.0 / maxf(tam.x, tam.y))
	no.add_child(icone)
	var cadeado := GameData.sprite("upgrades/cadeado")
	cadeado.position = Vector2(34, 30)
	cadeado.scale = Vector2.ONE * 0.62
	no.add_child(cadeado)
	var nome := Texto.rotulo(String(CURTO.get(id, d["nome"])), Texto.KALAM, 30, COR_GIZ, Vector2(0, 84), Texto.Ancora.MEIO, 0, Texto.TINTA, 212.0)
	no.add_child(nome)
	var preco := Texto.rotulo("", Texto.KALAM, 27, AMARELO, Vector2(0, 114), Texto.Ancora.MEIO, 0, Texto.TINTA, 212.0)
	no.add_child(preco)
	# selo redondo com o nível, no canto de cima da bolinha
	var fundo_selo := Node2D.new()
	fundo_selo.draw.connect(func() -> void:
		var nv := Estado.nivel(id)
		if nv <= 0:
			return
		var cheio := Economia.no_maximo(d, nv)
		fundo_selo.draw_circle(Vector2(40, -40), 21.0, VERDE if cheio else AMARELO)
		fundo_selo.draw_arc(Vector2(40, -40), 21.0, 0.0, TAU, 24, Texto.TINTA, 3.0, true))
	no.add_child(fundo_selo)
	var selo := Texto.rotulo("", Texto.ANTON, 24, Texto.TINTA, Vector2(40, -30), Texto.Ancora.MEIO, 0, Texto.TINTA, 60.0)
	no.add_child(selo)
	return {"id": id, "no": no, "icone": icone, "cadeado": cadeado, "nome": nome, "preco": preco, "selo": selo,
		"fundo_selo": fundo_selo, "ramo": _ramo(d)}


func _montar_detalhe() -> void:
	var x := DETALHE.position.x + 128
	_d_icone = Sprite2D.new()
	_d_icone.centered = false
	_d_icone.position = Vector2(DETALHE.position.x + 60, DETALHE.position.y + 50)
	_prancheta.add_child(_d_icone)
	_d_nome = Texto.rotulo("", Texto.KALAM, 48, COR_GIZ, Vector2(x, DETALHE.position.y + 70), Texto.Ancora.INICIO, 0, Texto.TINTA, 490.0)
	_prancheta.add_child(_d_nome)
	var xd := DETALHE.position.x + 30
	_d_desc = Texto.rotulo("", Texto.KALAM, 31, Color(COR_GIZ, 0.88), Vector2(xd, DETALHE.position.y + 134), Texto.Ancora.INICIO, 0, Texto.TINTA, 600.0)
	Texto.quebrar(_d_desc, 108.0)
	_prancheta.add_child(_d_desc)
	# o verde clarinho sumia no quadro verde (o Enzo não conseguia ler): amarelo com contorno escuro
	_d_efeito = Texto.rotulo("", Texto.KALAM, 30, AMARELO, Vector2(xd, DETALHE.position.y + 258), Texto.Ancora.INICIO, 7, Texto.TINTA, 600.0)
	Texto.quebrar(_d_efeito, 84.0)
	_prancheta.add_child(_d_efeito)
	_placa = Node2D.new()
	_placa.position = PLACA
	_prancheta.add_child(_placa)
	_placa_fundo = GameData.sprite("upgrades/placa_amarela")
	_placa.add_child(_placa_fundo)
	_preco = Texto.rotulo("", Texto.ANTON, 40, Texto.TINTA, PLACA_DENTRO + PLACA_TAM * 0.5 + Vector2(0, 15), Texto.Ancora.MEIO, 0, Texto.TINTA, PLACA_TAM.x)
	_placa.add_child(_preco)
	# o nível fica embaixo da placa de comprar
	_d_nivel = Texto.rotulo("", Texto.KALAM, 32, AMARELO, PLACA + Vector2(PLACA_DENTRO.x + PLACA_TAM.x * 0.5, 172), Texto.Ancora.MEIO, 0, Texto.TINTA, 250.0)
	_prancheta.add_child(_d_nivel)
	# x1, x10, Máx a giz embaixo da placa
	for i in LOTES.size():
		var l := Texto.rotulo(["x1", "x10", "Máx"][i], Texto.KALAM, 34, COR_GIZ, Vector2(LOTE_X[i], LOTE_Y), Texto.Ancora.MEIO, 0, Texto.TINTA, 80.0)
		_prancheta.add_child(l)
		_lotes.append(l)


func abrir() -> void:
	aberto = true
	Juice.som("abrir")
	visible = true
	if escolhido == "" or not Estado.pode_comprar(escolhido):
		escolhido = _sugestao()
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


## A melhoria mais barata que dá para comprar agora; senão, a mais barata liberada.
func _sugestao() -> String:
	var melhor := ""
	var custo := INF
	for pode_pagar: bool in [true, false]:
		for n: Dictionary in _nos:
			var id := String(n["id"])
			var ok := Estado.pode_comprar(id) if pode_pagar else (Estado.liberado(id) and not _no_max(id))
			if ok and Estado.custo_upgrade(id) < custo:
				custo = Estado.custo_upgrade(id)
				melhor = id
		if melhor != "":
			return melhor
	return String(_nos[0]["id"])


func fechar() -> void:
	if not aberto:
		return
	aberto = false
	Juice.som("fechar")
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(_fundo, "modulate:a", 0.0, 0.18)
	_tw.tween_property(_prancheta, "position:y", _prancheta.position.y + 220, 0.18).set_ease(Tween.EASE_IN)
	_tw.tween_property(_prancheta, "modulate:a", 0.0, 0.18)
	_tw.chain().tween_callback(func() -> void:
		visible = false
		fechou.emit())


func _no_max(id: String) -> bool:
	return Economia.no_maximo(GameData.upgrade(id), Estado.nivel(id))


## Quantos níveis o toque na placa compra agora (x1, x10 ou o máximo que dá para pagar).
func qtd_lote(id: String) -> int:
	var lote := LOTES[_lote]
	if lote == 1:
		return 1
	if lote < 0:
		return maxi(1, Estado.quantos_comprar(id, 100000))
	return maxi(1, Estado.quantos_comprar(id, lote, false))


func _preco_lote(id: String) -> float:
	return Economia.custo_lote(GameData.upgrade(id), Estado.nivel(id), qtd_lote(id))


func _pode_lote(id: String) -> bool:
	return Estado.pode_comprar(id) and Estado.moedas >= _preco_lote(id)


func _process(delta: float) -> void:
	if aberto:
		_t += delta
		_giz.queue_redraw()


func atualizar() -> void:
	_saldo.text = "R$ " + Economia.curto(Estado.moedas)
	for n: Dictionary in _nos:
		var id := String(n["id"])
		var nv := Estado.nivel(id)
		var livre := Estado.liberado(id)
		var maximo := _no_max(id)
		(n["cadeado"] as Sprite2D).visible = not livre
		(n["icone"] as Sprite2D).modulate = Color(1, 1, 1, 1.0 if livre else 0.32)
		(n["nome"] as Label).modulate.a = 1.0 if livre else 0.55
		var preco := n["preco"] as Label
		if maximo:
			preco.text = "MÁX"
			preco.add_theme_color_override("font_color", Color.WHITE)
		elif not livre:
			preco.text = "trancado"
			preco.add_theme_color_override("font_color", Color(COR_GIZ, 0.5))
		else:
			preco.text = "R$ " + Economia.curto(Estado.custo_upgrade(id))
			preco.add_theme_color_override("font_color", AMARELO if Estado.pode_comprar(id) else Color(COR_GIZ, 0.6))
		(n["selo"] as Label).text = str(nv) if nv > 0 else ""
		(n["fundo_selo"] as Node2D).queue_redraw()
	_atualizar_detalhe()
	_giz.queue_redraw()


func _atualizar_detalhe() -> void:
	var id := escolhido
	var d := GameData.upgrade(id)
	var nv := Estado.nivel(id)
	var maximo := _no_max(id)
	GameData.aplicar(_d_icone, "upgrades/icone_" + String(d["icone"]))
	var tam := _d_icone.texture.get_size()
	_d_icone.scale = Vector2.ONE * minf(1.0, 96.0 / maxf(tam.x, tam.y))
	_d_nome.text = String(d["nome"])
	var mx := Economia.maximo(d)
	_d_nivel.text = ("nível %d de %d" % [nv, mx]) if mx < 10000 else ("nível %d, sem teto" % nv)
	for i in _lotes.size():
		_lotes[i].add_theme_color_override("font_color", AMARELO if i == _lote else Color(COR_GIZ, 0.55))
		_lotes[i].visible = not maximo and mx > 1
	_d_desc.text = String(d["descricao"])
	var pendente := Estado.requisito_pendente(id)
	if pendente != "":
		_d_efeito.text = "Precisa: " + pendente
		_d_efeito.add_theme_color_override("font_color", Color("#ffc2cd"))
	elif maximo:
		_d_efeito.text = "Agora: %s. No máximo!" % _efeito_texto(id, nv)
		_d_efeito.add_theme_color_override("font_color", AMARELO)
	else:
		_d_efeito.text = "Agora: %s. Próximo: %s" % [_efeito_texto(id, nv), _efeito_texto(id, nv + 1)]
		_d_efeito.add_theme_color_override("font_color", AMARELO)
	if maximo:
		GameData.aplicar(_placa_fundo, "upgrades/placa_verde")
		_preco.text = "MÁX"
		_preco.add_theme_color_override("font_color", Color.WHITE)
		_preco.add_theme_color_override("font_outline_color", Texto.TINTA)
		_preco.add_theme_constant_override("outline_size", 8)
	else:
		var pode := _pode_lote(id)
		GameData.aplicar(_placa_fundo, "upgrades/placa_amarela" if pode else "upgrades/placa_cinza")
		_preco.text = "R$ " + Economia.curto(_preco_lote(id))
		_preco.add_theme_color_override("font_color", Texto.TINTA if pode else Color("#2b2b2b"))
		_preco.add_theme_constant_override("outline_size", 0)


## O efeito da melhoria num nível, em poucas palavras.
func _efeito_texto(id: String, nv: int) -> String:
	var d := GameData.upgrade(id)
	var e: Dictionary = d.get("efeito", {})
	var fator := float(e.get("fator", 1.0))
	var soma := float(e.get("soma", 0.0))
	match id:
		"kombi":
			var tab: Array = e.get("tabela", [10])
			return "moleque a cada %s" % Economia.segundos(float(tab[clampi(nv, 0, tab.size() - 1)]))
		"meio_fio":
			return "%d lugares no meio-fio" % (int(GameData.bal("meio_fio_inicial", 4)) + int(soma) * nv)
		"fama":
			var tf: Array = e.get("tabela", [1])
			var nc := int(tf[clampi(nv, 0, tf.size() - 1)])
			return "moleque chega no nível 1" if nc <= 1 else "moleque chega no nível %d" % nc
		"porteiro":
			return "entra sozinho" if nv > 0 else "você põe em campo"
		"caseiro":
			return "rende %d h fora, %s do cachê" % [int(float(GameData.bal("offline_horas_base", 2)) + soma * nv),
				Economia.porcento(minf(1.0, float(GameData.bal("offline_taxa", 0.5)) + float(GameData.bal("caseiro_taxa", 0.1)) * nv))]
		"olho_clinico":
			return "%s de sorte" % Economia.porcento(float(GameData.bal("sorte_base", 0.03)) + soma * nv)
		"vaquinha":
			return "cachê x%s" % _x(pow(fator, nv))
		"toque":
			return "toque x%s" % _x(pow(fator, nv))
		"massagista":
			return "poder dura %s" % Economia.segundos(float(GameData.bal("poder_dura_s", 15.0)) * pow(fator, nv))
		"campo_maior":
			return "%d vagas" % (int(GameData.bal("capacidade_campo_inicial", 6)) + int(soma) * nv)
		"gandula":
			if nv <= 0:
				return "sem gandula"
			var tab: Array = GameData.bal("gandula_atraso_s", [6.0, 4.0, 2.0])
			return "pega moeda em %d s" % int(tab[mini(nv, tab.size()) - 1])
		"ima":
			if nv <= 0:
				return "sem capitão"
			return "junta a cada %d s" % int(roundf(float(GameData.bal("ima_intervalo_s", 30.0)) * pow(float(GameData.bal("ima_fator", 0.8)), nv - 1)))
		"treino_chute":
			if nv <= 0:
				return "sem treino de chute"
			return "chute %s mais certeiro" % Economia.porcento(minf(0.85, 0.025 * nv / 0.2))
		"treino_passe":
			if nv <= 0:
				return "sem treino de passe"
			return "zaga corta %s menos" % Economia.porcento(0.06 * nv / 0.75)
		"treino_goleiro":
			return "pega %s no canto certo" % Economia.porcento(Partida.pega_do_goleiro(nv))
		"peneira_calma":
			return "verde +%d%%, ponteiro %d%% mais lento" % [8 * nv, 7 * nv]
	return ""


func _pct1(v: float) -> String:
	return ("%.1f%%" % (v * 100.0)).replace(".", ",")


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
	for n: Dictionary in _nos:
		var no := n["no"] as Node2D
		if local.distance_to(no.position) < RAIO + 26.0 or Rect2(no.position + Vector2(-106, 50), Vector2(212, 74)).has_point(local):
			escolher(String(n["id"]))
			return ""
	for i in LOTES.size():
		if _lotes[i].visible and Rect2(Vector2(LOTE_X[i] - 40, LOTE_Y - 50), Vector2(80, 64)).has_point(local):
			_lote = i
			Juice.som("toque", 1.2)
			atualizar()
			return ""
	var r := Rect2(PLACA + PLACA_DENTRO - Vector2(10, 14), PLACA_TAM + Vector2(20, 28))
	if r.has_point(local):
		if _pode_lote(escolhido) and Estado.comprar_varios(escolhido, qtd_lote(escolhido)) > 0:
			_animar_compra()
			return escolhido
		_negar()
	return ""


func escolher(id: String) -> void:
	if id != escolhido:
		Juice.som("toque", 1.15)
		Juice.vibrar(8, 0.15)
	escolhido = id
	for n: Dictionary in _nos:
		if String(n["id"]) == id:
			var no := n["no"] as Node2D
			no.scale = Vector2.ONE * 0.9
			no.create_tween().tween_property(no, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	atualizar()


func centro_placa(_id: String = "") -> Vector2:
	return _prancheta.position + PLACA + PLACA_DENTRO + PLACA_TAM * 0.5


func _animar_compra() -> void:
	_placa.scale = Vector2(0.86, 0.86)
	var tw := _placa.create_tween()
	tw.tween_property(_placa, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for n: Dictionary in _nos:
		if String(n["id"]) == escolhido:
			var no := n["no"] as Node2D
			no.scale = Vector2.ONE * 1.25
			no.create_tween().tween_property(no, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Centro do ícone da melhoria escolhida, no mesmo espaço de centro_placa.
func centro_no(id: String) -> Vector2:
	for n: Dictionary in _nos:
		if String(n["id"]) == id:
			return _prancheta.position + (n["no"] as Node2D).position
	return centro_placa(id)


func _negar() -> void:
	Juice.som("sem_grana")
	Juice.vibrar(30, 0.35)
	Juice.tremer(0.1)
	var tw := _placa.create_tween()
	for i in 4:
		tw.tween_property(_placa, "position:x", PLACA.x + (10.0 if i % 2 == 0 else -10.0), 0.04)
	tw.tween_property(_placa, "position:x", PLACA.x, 0.04)


func _desenhar_giz() -> void:
	for n: Dictionary in _nos:
		var id := String(n["id"])
		var c := (n["no"] as Node2D).position
		var cor_ramo: Color = CORES_RAMO[int(n["ramo"])]
		var livre := Estado.liberado(id)
		var d := GameData.upgrade(id)
		var nv := Estado.nivel(id)
		var mx := mini(maxi(1, Economia.maximo(d)), 10000)
		var sem_teto := Economia.maximo(d) >= 10000
		if not sem_teto and nv >= mx:
			_giz.draw_arc(c, RAIO - 2, 0.0, TAU, 48, VERDE, 7.0, true)
		elif Estado.pode_comprar(id):
			var p := 0.5 + 0.5 * sin(_t * 5.0)
			_giz.draw_circle(c, RAIO + 4 + p * 4, Color(AMARELO, 0.16))
			_giz.draw_arc(c, RAIO - 2, 0.0, TAU, 48, AMARELO, 7.0, true)
		elif livre:
			_giz.draw_arc(c, RAIO - 2, 0.0, TAU, 48, Color(cor_ramo, 0.75), 5.0, true)
		# quanto do máximo já foi comprado, em volta da bolinha
		if nv > 0 and nv < mx and not sem_teto:
			_giz.draw_arc(c, RAIO + 6, -PI / 2, -PI / 2 + TAU * float(nv) / float(mx), 40, Color(cor_ramo, 0.9), 4.0, true)
		if id == escolhido:
			var k := 1.0 + 0.03 * sin(_t * 6.0)
			for i in 12:
				var a0 := TAU * i / 12.0 + _t * 0.6
				_giz.draw_arc(c, (RAIO + 13) * k, a0, a0 + TAU / 24.0, 6, COR_GIZ, 4.0, true)

