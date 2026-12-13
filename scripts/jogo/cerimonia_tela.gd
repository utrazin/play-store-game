class_name CerimoniaTela
extends Node2D
## Cerimônia do Rei (etapa 14): o Pelé chegou ao campo da Final da Copa. Festa dourada,
## o resumo da temporada e a escolha da Temporada nova: o jogo recomeça do terrão, mas fica
## com figurinhas, skins, Almanaque, conquistas e recordes, e ganha cachê a mais para sempre.
## A Temporada nova pede dois toques (o segundo confirma), porque recomeçar não tem volta.

const CAIXA := Vector2(960, 1560)
const COR_FUNDO := Color(0.03, 0.02, 0.0, 0.9)
const OURO := Color("#ffd23f")
const OURO_ESCURO := Color("#b8860b")
const VINHO := Color("#5a1020")
const CREME := Color("#f6f1e4")
const VERDE := Color("#2f8f3a")
const CINZA := Color("#7d7468")

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
## "festa" (a cerimônia) ou "confirmar" (a última pergunta antes de recomeçar)
var etapa := "festa"

var _resposta: Callable
var _cx := 540.0
var _topo := 0.0
var _t := 0.0
var _botoes: Array[Dictionary] = []   # [{"r", "acao", "cor"}]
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


## `resposta` recebe "temporada" (recomeçar) ou "ficar".
func abrir(resposta: Callable) -> void:
	_resposta = resposta
	ativo = true
	visible = true
	etapa = "festa"
	_t = 0.0
	Juice.som("vitoria")
	Juice.som("torcida", 1.0, -2.0)
	_montar()
	Faiscas.soltar(self, Vector2(_cx, _topo + 420), Faiscas.Tipo.CONFETE, 40, 1.3)


func _process(delta: float) -> void:
	if ativo:
		_t += delta
		_desenho.queue_redraw()


func _montar() -> void:
	for c in _conteudo.get_children():
		_conteudo.remove_child(c)
		c.queue_free()
	_botoes.clear()
	_cx = area_tela.get_center().x
	_topo = area_tela.position.y + maxf(16.0, (area_tela.size.y - CAIXA.y) * 0.5)
	var rei := GameData.jogador_por_tier(Estado.topo_estagio(4))
	var temporada := Estado.temporada
	var bonus := int(round(Estado.bonus_temporada_por_vez() * 100.0))
	if etapa == "festa":
		_rot("O REI CHEGOU", Texto.LUCKIEST, 92, OURO, Vector2(_cx, _topo + 120), 14, 880.0)
		var sp := GameData.sprite("jogadores/%s_celebrate_d" % String(rei.get("id", "pele")))
		sp.position = Vector2(_cx, _topo + 640)
		sp.scale = Vector2.ONE * 1.45
		_conteudo.add_child(sp)
		_rot(GameData.nome_exibido(rei), Texto.LUCKIEST, 64, CREME, Vector2(_cx, _topo + 740), 12, 860.0)
		_rot("subiu da pelada até o topo do mundo", Texto.KALAM, 36, OURO, Vector2(_cx, _topo + 796), 8, 860.0)
		var linhas := [
			["Temporada", str(temporada)],
			["Tempo de jogo", _duracao(Estado.tempo_jogado)],
			["Junções", Economia.curto(float(Estado.fusoes))],
			["Troféus do racha", str(Estado.trofeus)],
			["Recorde da Peneira", str(int(Estado.contagem.get("embaixadinha_recorde", 0)))],
		]
		for i in linhas.size():
			var y := _topo + 880 + i * 52.0
			_rot(String(linhas[i][0]), Texto.KALAM, 34, CREME, Vector2(_cx - 200, y), 6, 380.0)
			_rot(String(linhas[i][1]), Texto.BOWLBY, 34, OURO, Vector2(_cx + 220, y), 6, 360.0)
		_rot("Temporada nova: recomeça no terrão com cachê +%d%% para sempre." % bonus, Texto.KALAM, 32, CREME,
			Vector2(_cx, _topo + 1176), 6, 860.0)
		_botao("temporada", "TEMPORADA NOVA", Rect2(_cx - 400, _topo + 1230, 800, 120), VERDE, 54)
		_botao("ficar", "FICAR NESTA TEMPORADA", Rect2(_cx - 400, _topo + 1380, 800, 100), CINZA, 40)
	else:
		_rot("TEMPORADA %d" % (temporada + 1), Texto.LUCKIEST, 88, OURO, Vector2(_cx, _topo + 140), 14, 880.0)
		_rot("Começa tudo de novo no terrão do Seu Zé.", Texto.KALAM, 38, CREME, Vector2(_cx, _topo + 230), 6, 860.0)
		var blocos := [
			["FICA COM VOCÊ", "Figurinhas, skins, Almanaque, conquistas, troféus, seu clube e os recordes.", OURO],
			["RECOMEÇA", "Os quatro campos, o cachê, as melhorias, o Entrosamento e as contratações.", Color("#ff9a7a")],
			["GANHA PARA SEMPRE", "Cachê de tudo +%d%% nesta temporada e mais %d%% a cada nova." % [bonus * temporada, bonus], Color("#8ff08a")],
		]
		for i in blocos.size():
			var y := _topo + 330 + i * 250.0
			_rot(String(blocos[i][0]), Texto.BOWLBY, 44, blocos[i][2], Vector2(_cx, y + 60), 8, 820.0)
			var l := _rot(String(blocos[i][1]), Texto.KALAM, 36, CREME, Vector2(_cx, y + 118), 6, 780.0)
			Texto.quebrar(l, 110.0)
		_rot("Não dá para voltar atrás.", Texto.KALAM, 36, Color("#ff9a7a"), Vector2(_cx, _topo + 1150), 6, 860.0)
		_botao("confirmar", "RECOMEÇAR", Rect2(_cx - 400, _topo + 1230, 800, 120), Color("#c8432b"), 56)
		_botao("voltar", "AGORA NÃO", Rect2(_cx - 400, _topo + 1380, 800, 100), CINZA, 40)
	_desenho.queue_redraw()


func _botao(acao: String, texto: String, r: Rect2, cor: Color, tam: int) -> void:
	_botoes.append({"r": r, "acao": acao, "cor": cor})
	_rot(texto, Texto.BOWLBY if tam < 50 else Texto.LUCKIEST, tam, CREME, r.get_center() + Vector2(0, tam * 0.36), 10, r.size.x - 40)


func _rot(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.MEIO, contorno, Texto.TINTA, larg)
	_conteudo.add_child(l)
	return l


static func _duracao(s: float) -> String:
	var h := int(s / 3600.0)
	if h >= 48:
		return "%d dias" % int(h / 24)
	if h >= 1:
		return "%d h %02d min" % [h, int(fmod(s, 3600.0) / 60.0)]
	return "%d min" % int(s / 60.0)


# ------------------------------------------------------------------ toque

func tocar(p: Vector2) -> void:
	_apertado = _acao_em(p)
	_desenho.queue_redraw()


func soltar(p: Vector2) -> void:
	var era := _apertado
	_apertado = ""
	_desenho.queue_redraw()
	if era != "" and _acao_em(p) == era:
		acionar(era)


## "temporada" (pede confirmação), "confirmar" (recomeça), "voltar" e "ficar".
func acionar(acao: String) -> void:
	match acao:
		"temporada":
			Juice.som("toque")
			etapa = "confirmar"
			_montar()
		"voltar":
			Juice.som("toque")
			etapa = "festa"
			_montar()
		"confirmar":
			_fechar("temporada")
		"ficar":
			_fechar("ficar")


func centro(acao: String) -> Vector2:
	for b: Dictionary in _botoes:
		if String(b["acao"]) == acao:
			return (b["r"] as Rect2).get_center()
	return Vector2(_cx, _topo + 600)


func _acao_em(p: Vector2) -> String:
	for b: Dictionary in _botoes:
		if (b["r"] as Rect2).grow(8).has_point(p):
			return String(b["acao"])
	return ""


func _fechar(escolha: String) -> void:
	if not ativo:
		return
	ativo = false
	visible = false
	Juice.som("fechar")
	var cb := _resposta
	_resposta = Callable()
	if cb.is_valid():
		cb.call(escolha)


# ------------------------------------------------------------------ desenho

func _desenhar() -> void:
	var d := _desenho
	d.draw_rect(area_tela, COR_FUNDO, true)
	var bx := Rect2(_cx - CAIXA.x * 0.5, _topo, CAIXA.x, CAIXA.y)
	d.draw_rect(Rect2(bx.position + Vector2(10, 16), bx.size), Color(0, 0, 0, 0.5), true)
	d.draw_rect(bx.grow(16), Texto.TINTA, true)
	d.draw_rect(bx, VINHO, true)
	# raios dourados girando atrás do Rei
	var centro_raio := Vector2(_cx, _topo + 520)
	if etapa == "festa":
		for k in 16:
			var a := _t * 0.25 + k * TAU / 16.0
			var a2 := a + TAU / 32.0
			var raio := 560.0
			var pts := PackedVector2Array([centro_raio, centro_raio + Vector2(cos(a), sin(a)) * raio, centro_raio + Vector2(cos(a2), sin(a2)) * raio])
			var cor := Color(OURO, 0.16) if k % 2 == 0 else Color(OURO_ESCURO, 0.1)
			d.draw_colored_polygon(_cortar(pts, bx.grow(-8)), cor)
		# pódio
		var podio := Rect2(_cx - 200, _topo + 650, 400, 40)
		d.draw_rect(podio, OURO_ESCURO, true)
		d.draw_rect(podio, Texto.TINTA, false, 5.0)
		# taça pequena ao lado
		_taca(Vector2(_cx + 300, _topo + 600), 1.4)
		_taca(Vector2(_cx - 300, _topo + 600), 1.4)
	else:
		for i in 3:
			var r := Rect2(_cx - 420, _topo + 330 + i * 250.0, 840, 220)
			d.draw_rect(r, Color(0, 0, 0, 0.25), true)
			d.draw_rect(r, Color(OURO, 0.5), false, 3.0)
	# faixa dourada em cima e embaixo
	d.draw_rect(Rect2(bx.position, Vector2(bx.size.x, 20)), OURO, true)
	d.draw_rect(Rect2(Vector2(bx.position.x, bx.end.y - 20), Vector2(bx.size.x, 20)), OURO, true)
	d.draw_rect(bx, Texto.TINTA, false, 6.0)
	for b: Dictionary in _botoes:
		var r: Rect2 = b["r"]
		var desce := 6.0 if _apertado == String(b["acao"]) else 0.0
		d.draw_rect(Rect2(r.position + Vector2(0, 8), r.size), Color(0, 0, 0, 0.45), true)
		var rr := Rect2(r.position + Vector2(0, desce), r.size)
		d.draw_rect(rr, b["cor"], true)
		d.draw_rect(rr, Texto.TINTA, false, 6.0)


## Corta um triângulo de raio na caixa (para não vazar para fora do quadro).
func _cortar(pts: PackedVector2Array, caixa: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(clampf(p.x, caixa.position.x, caixa.end.x), clampf(p.y, caixa.position.y, caixa.end.y)))
	return out


func _taca(c: Vector2, k: float) -> void:
	var d := _desenho
	var copo := PackedVector2Array()
	for p: Vector2 in [Vector2(-26, -60), Vector2(26, -60), Vector2(18, -26), Vector2(6, -16), Vector2(6, -4),
			Vector2(18, 4), Vector2(-18, 4), Vector2(-6, -4), Vector2(-6, -16), Vector2(-18, -26)]:
		copo.append(c + p * k)
	d.draw_colored_polygon(copo, OURO)
	copo.append(copo[0])
	d.draw_polyline(copo, Texto.TINTA, 5.0)
	d.draw_rect(Rect2(c + Vector2(-26, 4) * k, Vector2(52, 14) * k), OURO_ESCURO, true)
	d.draw_rect(Rect2(c + Vector2(-26, 4) * k, Vector2(52, 14) * k), Texto.TINTA, false, 4.0)
