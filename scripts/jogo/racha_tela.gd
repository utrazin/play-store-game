class_name RachaTela
extends Node2D
## O racha novo (etapa 8). Três partes na mesma tela cheia:
## 1. Vestiário do racha (lobby): os convites guardados, o seu time de 5 e o Campeonato do Bairro.
## 2. Cartaz do VS colado no muro, com o dono do time rival provocando.
## 3. A partida: 5 contra 5 visto de cima, câmera fixa. O jogo corre sozinho e para nos
##    lances que importam (passe, drible, chute e defesa); o seu gesto decide o lance.
##    Gol tem câmera lenta, narrador e comemoração do craque. Empate vai para os pênaltis.
## As regras (janelas, roteiro, prêmios) ficam em RachaJogo; quem paga é a main.

enum Fase { FECHADO, LOBBY, VS, JOGO, LANCE, GOL, FIM }

const COR_TERRA := Color("#b5793f")
const COR_TERRA_ESC := Color("#9c6431")
const COR_GRAMA := Color("#5c9a3c")
const COR_GRAMA_ESC := Color("#4f8a33")
const COR_GIZ := Color("#f6f1e4")
const COR_VERDE := Color("#2f8f3a")
const COR_AMARELO := Color("#ffd23f")
const COR_VERMELHO := Color("#d8361f")
const COR_PAPEL := Color("#f3e6c8")
const COR_MADEIRA := Color("#8a5a2b")
const COR_CINZA := Color("#9a8f84")
## Tamanho do campo (em pixels do campo) e do gol.
const CAMPO_L := 900.0
const GOL_L := 300.0
const ESCALA_BOLEIRO := 0.62
const RAIO_TOQUE := 120.0
const NARRADOR := ["GOOOOOL!", "É GOL!", "GOLAÇO!", "LÁ DENTRO!"]
const FRASES_GOL := ["Chora, goleiro!", "Balançou a rede do bairro!", "Pode tirar a foto!", "No ângulo, onde a coruja dorme!", "Pra ver no replay!"]
const FRASES_DEFESA := ["Paredão!", "Espalmou!", "Fechou o gol!", "Pegou!"]
## Posições do time de baixo (o nosso, atacando pra cima), em frações do campo (u, v).
const FORMACAO: Array[Vector2] = [Vector2(0.5, 0.36), Vector2(0.2, 0.55), Vector2(0.8, 0.55), Vector2(0.5, 0.72), Vector2(0.5, 0.95)]

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var fase := Fase.FECHADO
## Robô da captura: se > 0, faz os gestos sozinho (1 = sempre certo, 0.5 = erra metade).
var robo := 0.0
var velocidade := 1.0
## Pediu para jogar o convite `i` (campeonato true = jogo do campeonato). Liga a main.
var pediu_jogo: Callable
## Fechou o vestiário do racha.
var fechou: Callable
## VALEU no fim da partida: a main reabre o vestiário com os dados novos.
var quer_lobby: Callable
## Placar e lances da partida (públicos para a captura e os testes).
var nos := 0
var eles := 0
var pen_nos := 0
var pen_eles := 0
var disputa := false
var lances_log: Array = []
var lance_atual: Dictionary = {}

var _dados: Dictionary = {}
var _info: Dictionary = {}
var _resposta: Callable
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _escuro := 0.0
var _apertado := ""
var _botoes: Dictionary = {}
var _relogio := 0.0
var _roteiro: Array = []
var _prox := 0
var _atores: Array[Dictionary] = []
var _posse := "nos"
var _com_bola := -1
var _t_passe := 0.8
var _bola := Vector2.ZERO
var _bola_alt := 0.0
var _bola_de := Vector2.ZERO
var _bola_ate := Vector2.ZERO
var _bola_t := 1.0
var _bola_dur := 0.4
var _bola_arco := 0.0
var _cam_foco := Vector2.ZERO
var _cam_zoom := 1.0
var _cam_foco_alvo := Vector2.ZERO
var _cam_zoom_alvo := 1.0
var _lento := 1.0
var _rede_t := 0.0
var _rede_lado := 0
var _torcida_t := 0.0
var _pior_saldo := 0
var _pen_cobradas_nos := 0
var _pen_cobradas_eles := 0
var _resultado: Dictionary = {}
var _linhas_fim: Array = []
var _gols_de: Dictionary = {}
var _espera := 0.0
var _depois: Callable
## Gesto em andamento.
var _dedo_ini := Vector2.ZERO
var _dedo := Vector2.ZERO
var _dedo_t := 0.0
var _tocando := false
var _robo_feito := false

var _lobby: Node2D
var _vs: Node2D
var _jogo: Node2D
var _campo: Node2D
var _chao: Node2D
var _gente: Node2D
var _bola_no: Node2D
var _marcas: Node2D
var _ui: Node2D
var _fim: Node2D
var _l_placar: Label
var _l_nomes: Label
var _l_relogio: Label
var _l_dica: Label
var _l_grito: Label
var _l_sub: Label
var _l_pen: Label


func _ready() -> void:
	visible = false
	_rng.randomize()
	_lobby = Node2D.new()
	_lobby.draw.connect(_desenhar_lobby)
	add_child(_lobby)
	_vs = Node2D.new()
	_vs.draw.connect(_desenhar_vs)
	add_child(_vs)
	_jogo = Node2D.new()
	add_child(_jogo)
	_campo = Node2D.new()
	_jogo.add_child(_campo)
	_chao = Node2D.new()
	_chao.draw.connect(_desenhar_chao)
	_campo.add_child(_chao)
	_marcas = Node2D.new()
	_marcas.draw.connect(_desenhar_marcas)
	_campo.add_child(_marcas)
	_gente = Node2D.new()
	_campo.add_child(_gente)
	_bola_no = Node2D.new()
	_bola_no.draw.connect(_desenhar_bola)
	_campo.add_child(_bola_no)
	_ui = Node2D.new()
	_ui.draw.connect(_desenhar_ui)
	_jogo.add_child(_ui)
	_fim = Node2D.new()
	_fim.draw.connect(_desenhar_fim)
	add_child(_fim)
	for n: Node2D in [_lobby, _vs, _jogo, _fim]:
		n.visible = false


func _rot(pai: Node, texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int = 0, larg: float = 800.0) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.MEIO, contorno, Texto.TINTA, larg)
	pai.add_child(l)
	return l


func _limpar_rotulos(pai: Node) -> void:
	for c in pai.get_children():
		if c is Label:
			pai.remove_child(c)
			c.queue_free()


func _cx() -> float:
	return area_tela.get_center().x


func _y(f: float) -> float:
	return area_tela.position.y + area_tela.size.y * f


func _mostrar(qual: Node2D) -> void:
	for n: Node2D in [_lobby, _vs, _jogo, _fim]:
		n.visible = n == qual
	_botoes.clear()


# ------------------------------------------------------------------ vestiário do racha (lobby)

## Abre (ou atualiza) o vestiário do racha. `dados`:
## {"convites": [{"nome", "time", "dono", "jeito_texto", "revanche"}], "proximo_s",
##  "escalacao": [{"tier", "id", "nome"}], "campeonato": {"nome", "rodada", "adversarios",
##  "fora", "campeao", "adversario"}}
func abrir_lobby(dados: Dictionary) -> void:
	_dados = dados
	if not ativo:
		ativo = true
		visible = true
		_escuro = 0.0
		Juice.entrar_no_campo()
		var tw := create_tween()
		tw.tween_property(self, "_escuro", 1.0, 0.2)
	fase = Fase.LOBBY
	_mostrar(_lobby)
	_limpar_rotulos(_lobby)
	for c in _lobby.get_children():
		_lobby.remove_child(c)
		c.queue_free()
	var cx := _cx()
	_rot(_lobby, "RACHA", Texto.LUCKIEST, 96, COR_AMARELO, Vector2(cx, _y(0.0) + 130), 14, 700.0)
	_rot(_lobby, "Os times do bairro te chamam. Escolhe um e bora!", Texto.KALAM, 34, Texto.CREME, Vector2(cx, _y(0.0) + 190), 6, 940.0)
	var y := _y(0.0) + 236.0
	var convites: Array = dados.get("convites", [])
	for i in 3:
		var r := Rect2(cx - 480, y + i * 176.0, 960, 160)
		if i < convites.size():
			var c: Dictionary = convites[i]
			_rot(_lobby, String(c["nome"]), Texto.BOWLBY, 40, Texto.TINTA, Vector2(r.position.x + 420, r.position.y + 62), 0, 470.0)
			_rot(_lobby, "%s  •  %s" % [String(c["dono"]), String(c["jeito_texto"])], Texto.KALAM, 26, Color(Texto.TINTA, 0.8), Vector2(r.position.x + 420, r.position.y + 106), 0, 470.0)
			if bool(c.get("revanche", false)):
				_rot(_lobby, "REVANCHE x2", Texto.ANTON, 26, Texto.CREME, Vector2(r.position.x + 420, r.position.y + 146), 0, 300.0)
			var bt := Rect2(r.end.x - 230, r.position.y + 30, 200, 100)
			_botoes["convite_%d" % i] = bt
			_rot(_lobby, "BORA", Texto.BOWLBY, 44, Texto.CREME, Vector2(bt.get_center().x, bt.get_center().y + 16), 8, 190.0)
		elif i == convites.size():
			var s := int(dados.get("proximo_s", 0))
			var txt := "Próximo convite em %s" % _relogio_txt(s) if s > 0 else "Esperando convite..."
			_rot(_lobby, txt, Texto.KALAM, 32, Color(Texto.CREME, 0.85), Vector2(cx, r.get_center().y + 12), 6, 900.0)
	# o seu time
	y += 3 * 176.0 + 20.0
	_rot(_lobby, "SEU TIME", Texto.ANTON, 34, COR_AMARELO, Vector2(cx, y + 30), 6, 600.0)
	var esc: Array = dados.get("escalacao", [])
	for i in esc.size():
		var e: Dictionary = esc[i]
		var x := cx - 384.0 + i * 192.0
		var sp := GameData.sprite("racha/%s_parado_d" % RachaTela.id_com_arte(String(e["id"])))
		sp.position = Vector2(x, y + 210)
		sp.scale = Vector2.ONE * 0.9
		_lobby.add_child(sp)
		_rot(_lobby, String(e["nome"]), Texto.KALAM, 26, Texto.CREME, Vector2(x, y + 248), 6, 184.0)
		_rot(_lobby, "nível %d" % int(e["tier"]), Texto.ANTON, 24, COR_AMARELO, Vector2(x, y + 280), 4, 184.0)
	# campeonato
	y += 310.0
	var camp: Dictionary = dados.get("campeonato", {})
	if not camp.is_empty():
		var r := Rect2(cx - 480, y, 960, 250)
		_rot(_lobby, String(camp["nome"]).to_upper(), Texto.BOWLBY, 40, Texto.TINTA, Vector2(cx, r.position.y + 58), 0, 900.0)
		var rodada := int(camp["rodada"])
		var adv: Array = camp["adversarios"]
		for k in 3:
			var x := r.position.x + 165.0 + k * 315.0
			var cor := Texto.TINTA if k == rodada else Color(Texto.TINTA, 0.55)
			_rot(_lobby, RachaJogo.RODADAS[k], Texto.ANTON, 28, cor, Vector2(x, r.position.y + 104), 0, 290.0)
			var quem := String(adv[k]) if k <= rodada else "?"
			if k < rodada:
				quem = "venceu " + String(adv[k])
			_rot(_lobby, quem, Texto.KALAM, 24, cor, Vector2(x, r.position.y + 142), 0, 290.0)
		var bt := Rect2(cx - 330, r.position.y + 162, 660, 74)
		var txt := ""
		if bool(camp["campeao"]):
			txt = "CAMPEÃO DA SEMANA!"
		elif bool(camp["fora"]):
			txt = "Caiu. Tabela nova na segunda."
		elif convites.is_empty():
			txt = "Jogar a %s (precisa de convite)" % RachaJogo.RODADAS[rodada].to_lower()
		else:
			txt = "JOGAR A %s" % RachaJogo.RODADAS[rodada].to_upper()
			_botoes["campeonato"] = bt
		_rot(_lobby, txt, Texto.BOWLBY if _botoes.has("campeonato") else Texto.KALAM, 34, Texto.CREME, Vector2(bt.get_center().x, bt.get_center().y + 13), 8, 640.0)
	var bv := Rect2(cx - 220, _y(1.0) - 150, 440, 100)
	_botoes["voltar"] = bv
	_rot(_lobby, "VOLTAR", Texto.BOWLBY, 44, Texto.CREME, Vector2(cx, bv.get_center().y + 16), 8, 420.0)
	_lobby.queue_redraw()


## O boleiro tem arte do racha? (os craques de cima ganham na etapa 9)
static func id_com_arte(id: String) -> String:
	if GameData.sprites.has("racha/%s_parado_d" % id):
		return id
	return "romario"


func _relogio_txt(s: int) -> String:
	return "%d:%02d" % [floori(s / 60.0), s % 60]


func _desenhar_lobby() -> void:
	var cx := _cx()
	var y := _y(0.0) + 236.0
	var convites: Array = _dados.get("convites", [])
	for i in 3:
		var r := Rect2(cx - 480, y + i * 176.0, 960, 160)
		if i < convites.size():
			var c: Dictionary = convites[i]
			_papel(_lobby, r, COR_PAPEL)
			var time: Dictionary = c.get("time", {})
			if not time.is_empty():
				Escudo.desenhar(_lobby, r.position + Vector2(92, 80), 120.0, time)
			if bool(c.get("revanche", false)):
				_lobby.draw_rect(Rect2(r.position.x + 270, r.position.y + 118, 300, 36), COR_VERMELHO, true)
			_botao(_lobby, _botoes.get("convite_%d" % i, Rect2()), COR_VERDE, _apertado == "convite_%d" % i)
		else:
			_tracejado_ret(_lobby, r, Color(COR_GIZ, 0.5))
	y += 3 * 176.0 + 20.0 + 310.0
	var camp: Dictionary = _dados.get("campeonato", {})
	if not camp.is_empty():
		var r := Rect2(cx - 480, y, 960, 250)
		_papel(_lobby, r, Color("#e9d9a6"))
		var bt := Rect2(cx - 330, r.position.y + 162, 660, 74)
		_botao(_lobby, bt, Color("#e08a1f") if _botoes.has("campeonato") else COR_CINZA, _apertado == "campeonato")
	_botao(_lobby, _botoes.get("voltar", Rect2()), COR_MADEIRA, _apertado == "voltar")


func _papel(ci: CanvasItem, r: Rect2, cor: Color) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.35), true)
	ci.draw_rect(r, cor, true)
	ci.draw_rect(r, Texto.TINTA, false, 5.0)


func _tracejado_ret(ci: CanvasItem, r: Rect2, cor: Color) -> void:
	var cantos := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for k in 4:
		var a: Vector2 = cantos[k]
		var b: Vector2 = cantos[k + 1]
		var n := int(a.distance_to(b) / 28.0)
		for j in n:
			if j % 2 == 0:
				ci.draw_line(a.lerp(b, float(j) / n), a.lerp(b, float(j + 1) / n), cor, 4.0)


func _botao(ci: CanvasItem, r: Rect2, cor: Color, apertado: bool) -> void:
	if r.size == Vector2.ZERO:
		return
	var d := Vector2(0, 6.0 if apertado else 0.0)
	var caixa := StyleBoxFlat.new()
	caixa.set_corner_radius_all(22)
	caixa.bg_color = Color(0, 0, 0, 0.35)
	ci.draw_style_box(caixa, Rect2(r.position + Vector2(0, 9), r.size))
	caixa.bg_color = cor
	caixa.border_color = Texto.TINTA
	caixa.set_border_width_all(6)
	ci.draw_style_box(caixa, Rect2(r.position + d, r.size))


func _botao_em(p: Vector2) -> String:
	for id: String in _botoes:
		var r: Rect2 = _botoes[id]
		if r.grow(12).has_point(p):
			return id
	return ""


## Centro de um botão (para a captura tocar nele).
func centro_botao(id: String) -> Vector2:
	var r: Rect2 = _botoes.get(id, Rect2())
	return r.get_center()


# ------------------------------------------------------------------ cartaz do VS

## Começa a partida. `info`: {"nossos": [5 x {"tier","id","nome"}], "rival": {"nome","time","kit",
## "dono","fala","nivel","jeito_texto"}, "revanche", "rodada" (-1 = amistoso), "campeonato",
## "janelas": {"passe","drible","defesa"}, "cobre", "roteiro", "tempo_chute"}.
## `resposta(resultado)` devolve as linhas do prêmio para o cartão final.
func comecar_partida(info: Dictionary, resposta: Callable) -> void:
	_info = info
	_resposta = resposta
	nos = 0
	eles = 0
	pen_nos = 0
	pen_eles = 0
	_pen_cobradas_nos = 0
	_pen_cobradas_eles = 0
	disputa = false
	lances_log = []
	lance_atual = {}
	_gols_de = {}
	_pior_saldo = 0
	_roteiro = info.get("roteiro", [])
	_prox = 0
	_relogio = 0.0
	ativo = true
	visible = true
	_escuro = 1.0
	fase = Fase.VS
	_t = 0.0
	_mostrar(_vs)
	_limpar_rotulos(_vs)
	Juice.som("carimbo")
	Juice.tremer(0.35)
	Juice.vibrar(40, 0.5)
	var r := _cartaz()
	var cx := r.get_center().x
	var y0 := r.position.y
	var rival: Dictionary = info["rival"]
	var tinta := Texto.TINTA
	var cab := "A VÁRZEA APRESENTA"
	if int(info.get("rodada", -1)) >= 0:
		cab = "%s  •  %s" % [String(info.get("campeonato", "")).to_upper(), RachaJogo.RODADAS[int(info["rodada"])].to_upper()]
	_rot(_vs, cab, Texto.ANTON, 32, tinta, Vector2(cx, y0 + 60), 0, 880.0)
	_rot(_vs, "REVANCHE" if bool(info.get("revanche", false)) else "GRANDE RACHA", Texto.BOWLBY, 100, tinta, Vector2(cx, y0 + 170), 0, 880.0)
	_rot(_vs, "X", Texto.BOWLBY, 130, tinta, Vector2(cx, y0 + 420), 0, 200.0)
	_rot(_vs, _nosso_nome().to_upper(), Texto.ANTON, 44, tinta, Vector2(cx - 250, y0 + 520), 0, 400.0)
	_rot(_vs, String(rival["nome"]).to_upper(), Texto.ANTON, 44, tinta, Vector2(cx + 250, y0 + 520), 0, 400.0)
	_rot(_vs, "nível %.1f" % RachaJogo.media(_tiers_nossos()), Texto.KALAM, 30, Color(tinta, 0.75), Vector2(cx - 250, y0 + 562), 0, 300.0)
	_rot(_vs, "nível %d  •  %s" % [int(rival["nivel"]), String(rival.get("jeito_texto", ""))], Texto.KALAM, 30, Color(tinta, 0.75), Vector2(cx + 250, y0 + 562), 0, 400.0)
	# o dono do time rival provoca
	_rot(_vs, "%s:" % String(rival["dono"]), Texto.ANTON, 30, Texto.CREME, Vector2(cx, y0 + 650), 0, 860.0)
	_rot(_vs, "\"%s\"" % String(rival["fala"]), Texto.KALAM, 36, Texto.CREME, Vector2(cx, y0 + 700), 0, 860.0)
	var premio := String(info.get("valendo", ""))
	_rot(_vs, "VALENDO", Texto.ANTON, 30, COR_AMARELO, Vector2(cx, y0 + 790), 0, 600.0)
	_rot(_vs, premio, Texto.BOWLBY, 44, COR_AMARELO, Vector2(cx, y0 + 850), 0, 880.0)
	var bt := Rect2(cx - 330, _y(1.0) - 230, 660, 150)
	_botoes["jogar"] = bt
	_rot(_vs, "BORA JOGAR", Texto.BOWLBY, 62, Texto.CREME, Vector2(cx, bt.get_center().y + 22), 10, 640.0)
	_vs.queue_redraw()


func _cartaz() -> Rect2:
	var cx := _cx()
	return Rect2(cx - 480, _y(0.0) + 80, 960, 900)


func _nosso_nome() -> String:
	return String(MeuTime.limpar(Estado.meu_time)["nome"])


func _tiers_nossos() -> Array:
	var t: Array = []
	for n: Dictionary in _info.get("nossos", []):
		t.append(int(n["tier"]))
	return t


func _desenhar_vs() -> void:
	var r := _cartaz()
	# cartaz lambe-lambe: faixas de papel colorido e letra preta
	_vs.draw_rect(Rect2(r.position + Vector2(12, 14), r.size), Color(0, 0, 0, 0.4), true)
	_vs.draw_rect(Rect2(r.position, Vector2(r.size.x, 240)), COR_AMARELO, true)
	_vs.draw_rect(Rect2(r.position + Vector2(0, 240), Vector2(r.size.x, 360)), Color("#f2efe6"), true)
	_vs.draw_rect(Rect2(r.position + Vector2(0, 600), Vector2(r.size.x, 140)), Color("#1f1a17"), true)
	_vs.draw_rect(Rect2(r.position + Vector2(0, 740), Vector2(r.size.x, 160)), Color("#1f1a17"), true)
	_vs.draw_line(r.position + Vector2(0, 740), r.position + Vector2(r.size.x, 740), COR_AMARELO, 4.0)
	_vs.draw_rect(r, Texto.TINTA, false, 6.0)
	var rival: Dictionary = _info.get("rival", {})
	var nosso := MeuTime.limpar(Estado.meu_time)
	nosso["estrelas"] = int(Estado.contagem.get("campeao_bairro", 0))
	Escudo.desenhar(_vs, Vector2(r.get_center().x - 250, r.position.y + 370), 190.0, nosso)
	var time: Dictionary = rival.get("time", {})
	if not time.is_empty():
		Escudo.desenhar(_vs, Vector2(r.get_center().x + 250, r.position.y + 370), 190.0, time)
	_botao(_vs, _botoes.get("jogar", Rect2()), COR_VERDE, _apertado == "jogar")


# ------------------------------------------------------------------ a partida

func _comecar_jogo() -> void:
	fase = Fase.JOGO
	_mostrar(_jogo)
	_limpar_rotulos(_ui)
	var cx := _cx()
	var top := _y(0.0)
	_l_nomes = _rot(_ui, "%s   x   %s" % [MeuTime.sigla(_nosso_nome()), MeuTime.sigla(String(_info["rival"]["nome"]))], Texto.ANTON, 34, Texto.CREME, Vector2(cx, top + 74), 6, 600.0)
	_l_placar = _rot(_ui, "0 x 0", Texto.BOWLBY, 76, COR_AMARELO, Vector2(cx, top + 160), 12, 420.0)
	_l_relogio = _rot(_ui, "0'", Texto.ANTON, 40, Texto.CREME, Vector2(cx + 330, top + 150), 6, 160.0)
	_l_pen = _rot(_ui, "", Texto.KALAM, 30, Texto.CREME, Vector2(cx - 330, top + 150), 6, 220.0)
	_l_dica = _rot(_ui, "", Texto.KALAM, 40, Texto.CREME, Vector2(cx, _y(1.0) - 70), 8, 1000.0)
	_l_grito = _rot(_ui, "", Texto.LUCKIEST, 110, COR_AMARELO, Vector2(cx, _y(0.42)), 18, 1000.0)
	_l_sub = _rot(_ui, "", Texto.LUCKIEST, 52, Texto.CREME, Vector2(cx, _y(0.42) + 90), 10, 1000.0)
	_l_grito.visible = false
	_l_sub.visible = false
	_montar_campo()
	_montar_atores()
	_saida("nos")
	Juice.som("apito")


func _altura_campo() -> float:
	return clampf(area_tela.size.y - 560.0, 1060.0, 1500.0)


## Onde o campo fica na tela (sem câmera).
func _campo_na_tela() -> Rect2:
	var h := _altura_campo()
	return Rect2(_cx() - CAMPO_L * 0.5, _y(0.0) + 250.0 + (area_tela.size.y - 560.0 - h) * 0.5, CAMPO_L, h)


func _px(u: float, v: float) -> Vector2:
	return Vector2(u * CAMPO_L, v * _altura_campo())


func _montar_campo() -> void:
	_cam_foco = Vector2(CAMPO_L * 0.5, _altura_campo() * 0.5)
	_cam_foco_alvo = _cam_foco
	_cam_zoom = 1.0
	_cam_zoom_alvo = 1.0
	_aplicar_camera()
	_chao.queue_redraw()


func _aplicar_camera() -> void:
	var r := _campo_na_tela()
	_campo.scale = Vector2.ONE * _cam_zoom
	_campo.position = r.get_center() - _cam_foco * _cam_zoom


## Ponto da tela para ponto do campo.
func _no_campo(p: Vector2) -> Vector2:
	return (p - _campo.position) / _cam_zoom


## Ponto do campo para ponto da tela.
func na_tela(p: Vector2) -> Vector2:
	return _campo.position + p * _cam_zoom


func _montar_atores() -> void:
	for c in _gente.get_children():
		_gente.remove_child(c)
		c.queue_free()
	_atores.clear()
	var nossos: Array = _info["nossos"]
	var rival: Dictionary = _info["rival"]
	var kit: Dictionary = rival.get("kit", {})
	for i in 5:
		var n: Dictionary = nossos[i]
		_novo_ator("nos", i, int(n["tier"]), String(n["id"]), String(n["nome"]), {})
	var ids_rival: Array = rival.get("ids", [])
	for i in 5:
		var id := String(ids_rival[i]) if i < ids_rival.size() else "romario"
		_novo_ator("eles", i, int(rival["nivel"]), id, "", kit)


func _novo_ator(lado: String, i: int, tier: int, id: String, nome: String, kit: Dictionary) -> void:
	var base := FORMACAO[i]
	if lado == "eles":
		base = Vector2(base.x, 1.0 - base.y)
	var arte := RachaTela.id_com_arte(id)
	var sp := GameData.sprite("racha/%s_parado_%s" % [arte, "d"], kit)
	sp.scale = Vector2.ONE * ESCALA_BOLEIRO
	_gente.add_child(sp)
	var p := _px(base.x, base.y)
	_atores.append({"lado": lado, "i": i, "tier": tier, "id": arte, "nome": nome, "sp": sp, "base": base,
		"pos": p, "alvo": p, "pose": "parado", "pose_t": 0.0, "olhar": "d" if lado == "nos" else "e", "anda": 0.0, "kit": kit})
	sp.position = p


func _ator(lado: String, i: int) -> int:
	for k in _atores.size():
		if _atores[k]["lado"] == lado and int(_atores[k]["i"]) == i:
			return k
	return -1


func _goleiro(lado: String) -> int:
	return _ator(lado, 4)


## Bola com o time `lado` no meio de campo.
func _saida(lado: String) -> void:
	for a in _atores:
		var b: Vector2 = a["base"]
		a["pos"] = _px(b.x, b.y)
		a["alvo"] = a["pos"]
		(a["sp"] as Sprite2D).position = a["pos"]
	_posse = lado
	_com_bola = _ator(lado, 0)
	_bola = _atores[_com_bola]["pos"]
	_bola_alt = 0.0
	_bola_t = 1.0
	_t_passe = 0.9


# ------------------------------------------------------------------ toque

func tocar(p: Vector2) -> void:
	_dedo_ini = p
	_dedo = p
	_dedo_t = _t
	_tocando = true
	var b := _botao_em(p)
	if b != "" and fase in [Fase.LOBBY, Fase.VS, Fase.FIM]:
		_apertado = b
		_redesenhar()
		return
	if fase == Fase.LANCE:
		_gesto_tocar(p)


func arrastar(p: Vector2) -> void:
	_dedo = p
	if fase == Fase.LANCE:
		_gesto_arrastar(p)


func soltar(p: Vector2) -> void:
	_dedo = p
	_tocando = false
	if _apertado != "":
		var era := _apertado
		_apertado = ""
		_redesenhar()
		if _botao_em(p) == era:
			acionar(era)
		return
	if fase == Fase.LANCE:
		_gesto_soltar(p)


## Espaço ou Enter.
func tecla() -> void:
	match fase:
		Fase.VS:
			acionar("jogar")
		Fase.FIM:
			acionar("valeu")


## Aperta um botão pelo nome (o toque usa; a captura também).
func acionar(id: String) -> void:
	Juice.som("toque")
	if id == "voltar" and fase == Fase.LOBBY:
		_fechar()
		if fechou.is_valid():
			fechou.call()
	elif id.begins_with("convite_") and fase == Fase.LOBBY:
		if pediu_jogo.is_valid():
			pediu_jogo.call(int(id.trim_prefix("convite_")), false)
	elif id == "campeonato" and fase == Fase.LOBBY:
		if pediu_jogo.is_valid():
			pediu_jogo.call(0, true)
	elif id == "jogar" and fase == Fase.VS:
		_comecar_jogo()
	elif id == "valeu" and fase == Fase.FIM:
		_jogo.visible = false
		if quer_lobby.is_valid():
			quer_lobby.call()
		else:
			_fechar()


func _redesenhar() -> void:
	for n: Node2D in [_lobby, _vs, _fim]:
		if n.visible:
			n.queue_redraw()


func _fechar() -> void:
	ativo = false
	Juice.sair_do_campo()
	fase = Fase.FECHADO
	var tw := create_tween()
	tw.tween_property(self, "_escuro", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		if not ativo:
			visible = false)
	for n: Node2D in [_lobby, _vs, _jogo, _fim]:
		n.visible = false


## Fecha de vez (a main chama depois do VALEU, ou ao trocar de mundo).
func fechar() -> void:
	if ativo:
		_fechar()


# ------------------------------------------------------------------ o jogo correndo sozinho

func _process(delta: float) -> void:
	if not ativo:
		return
	var dt := delta * velocidade
	_t += dt
	if fase == Fase.VS:
		_vs.queue_redraw()
	if fase in [Fase.JOGO, Fase.LANCE, Fase.GOL]:
		_passo_partida(dt)
	queue_redraw()


func _passo_partida(dt: float) -> void:
	var d := dt * _lento
	_torcida_t = maxf(0.0, _torcida_t - dt)
	_rede_t = maxf(0.0, _rede_t - dt)
	if _espera > 0.0:
		_espera -= dt
		if _espera <= 0.0 and _depois.is_valid():
			var f := _depois
			_depois = Callable()
			f.call()
	if fase == Fase.JOGO:
		var minutos := float(_info.get("minutos", 20))
		_relogio += d * minutos / float(_info.get("jogo_s", 45.0))
		_auto_jogo(d)
		if _prox < _roteiro.size() and _relogio >= float(_roteiro[_prox]["minuto"]):
			_comecar_lance(_roteiro[_prox])
			_prox += 1
		elif _relogio >= minutos and _espera <= 0.0:
			_fim_do_tempo()
	elif fase == Fase.LANCE and not lance_atual.is_empty() and lance_atual.has("t"):
		_passo_lance(d)
	_mover_bola(d)
	_mover_atores(d)
	_cam_foco = _cam_foco.lerp(_cam_foco_alvo, minf(1.0, dt * 5.0))
	_cam_zoom = lerpf(_cam_zoom, _cam_zoom_alvo, minf(1.0, dt * 5.0))
	_aplicar_camera()
	_atualizar_ui()
	_marcas.queue_redraw()
	_bola_no.queue_redraw()
	_chao.queue_redraw()
	_ui.queue_redraw()


## Bola rodando de pé em pé, com o time todo acompanhando.
func _auto_jogo(d: float) -> void:
	if _com_bola >= 0 and _bola_t >= 1.0:
		_t_passe -= d
		var dono: Dictionary = _atores[_com_bola]
		# quem tem a bola avança um pouco pro gol de lá
		var dir := -1.0 if _posse == "nos" else 1.0
		dono["alvo"] = Vector2(dono["alvo"].x, clampf(dono["alvo"].y + dir * 60.0 * d, _altura_campo() * 0.2, _altura_campo() * 0.8))
		if _t_passe <= 0.0:
			_t_passe = _rng.randf_range(0.7, 1.1)
			var perde := _rng.randf() < 0.2
			var lado := _posse
			if perde:
				lado = "eles" if _posse == "nos" else "nos"
			var opcoes: Array = []
			for k in _atores.size():
				if _atores[k]["lado"] == lado and k != _com_bola and int(_atores[k]["i"]) != 4:
					opcoes.append(k)
			var para := int(opcoes[_rng.randi() % opcoes.size()])
			_posse = lado
			_passar_bola(para, 0.45, 0.0)
			Juice.som("toque_bola", _rng.randf_range(0.9, 1.1), -8.0)
	_formar()


## Todo mundo vai pra posição, puxado pra perto da bola.
func _formar() -> void:
	var h := _altura_campo()
	var bv := _bola.y / h
	var bu := _bola.x / CAMPO_L
	for k in _atores.size():
		var a: Dictionary = _atores[k]
		if k == _com_bola:
			continue
		var b: Vector2 = a["base"]
		var u := b.x + (bu - 0.5) * 0.25
		var v := b.y
		if int(a["i"]) != 4:
			v = b.y + (bv - 0.5) * 0.35
		a["alvo"] = _px(clampf(u, 0.08, 0.92), clampf(v, 0.04, 0.96))


func _passar_bola(para: int, dur: float, arco: float) -> void:
	_bola_de = _bola
	_bola_ate = _atores[para]["pos"]
	_bola_t = 0.0
	_bola_dur = dur
	_bola_arco = arco
	_com_bola = para


func _chutar_para(alvo: Vector2, dur: float, arco: float) -> void:
	_bola_de = _bola
	_bola_ate = alvo
	_bola_t = 0.0
	_bola_dur = dur
	_bola_arco = arco
	_com_bola = -1


func _mover_bola(d: float) -> void:
	if _bola_t < 1.0:
		_bola_t = minf(1.0, _bola_t + d / maxf(0.05, _bola_dur))
		var alvo := _bola_ate
		if _com_bola >= 0:
			alvo = _atores[_com_bola]["pos"]
		_bola = _bola_de.lerp(alvo, _bola_t)
		_bola_alt = sin(_bola_t * PI) * _bola_arco
	elif _com_bola >= 0:
		var a: Dictionary = _atores[_com_bola]
		var lado := 1.0 if a["olhar"] == "d" else -1.0
		_bola = (a["pos"] as Vector2) + Vector2(18.0 * lado, 4.0)
		_bola_alt = 0.0


func _mover_atores(d: float) -> void:
	for a in _atores:
		var p: Vector2 = a["pos"]
		var alvo: Vector2 = a["alvo"]
		var vel := 230.0 if fase == Fase.LANCE else 150.0
		var novo := p.move_toward(alvo, vel * d)
		var mov := novo - p
		a["pos"] = novo
		a["pose_t"] = maxf(0.0, float(a["pose_t"]) - d)
		if absf(mov.x) > 0.4:
			a["olhar"] = "d" if mov.x > 0 else "e"
		var pose := String(a["pose"])
		if float(a["pose_t"]) <= 0.0:
			if mov.length() > 0.5:
				a["anda"] = float(a["anda"]) + d * 7.0
				pose = "run" if int(a["anda"]) % 2 == 0 else "run2"
			else:
				pose = "goleiro" if int(a["i"]) == 4 else "parado"
			a["pose"] = pose
		var sp: Sprite2D = a["sp"]
		var nome := "racha/%s_%s_%s" % [String(a["id"]), pose, String(a["olhar"])]
		if sp.get_meta("arte", "") != nome:
			sp.set_meta("arte", nome)
			GameData.aplicar(sp, nome)
		sp.position = novo
		_festejar(a, sp, d)
	# quem está mais embaixo fica na frente
	var ordem := _atores.duplicate()
	ordem.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (x["pos"] as Vector2).y < (y["pos"] as Vector2).y)
	for k in ordem.size():
		_gente.move_child(ordem[k]["sp"], k)


## Comemoração do gol escolhida no Vestiário (só mexe no sprite; a pose é a de comemorar).
func _festejar(a: Dictionary, sp: Sprite2D, d: float) -> void:
	var f := float(a.get("festa", 0.0))
	if f <= 0.0:
		if sp.rotation != 0.0:
			sp.rotation = 0.0
		return
	f = maxf(0.0, f - d)
	a["festa"] = f
	var tt := 2.2 - f
	var lado := 1.0 if a["olhar"] == "d" else -1.0
	var meio := Vector2(0, -70)
	match String(a.get("festa_tipo", "braco")):
		"aviao":
			sp.rotation = sin(tt * 6.0) * 0.3
			sp.position += Vector2(sin(tt * 3.0) * 70.0, -absf(sin(tt * 6.0)) * 8.0)
		"cambalhota":
			var k := clampf(tt / 0.7, 0.0, 1.0)
			sp.rotation = k * TAU * lado
			sp.position += meio - meio.rotated(sp.rotation) + Vector2(0, -sin(k * PI) * 90.0)
		"joelho":
			var k := clampf(tt / 0.6, 0.0, 1.0)
			sp.position += Vector2((1.0 - pow(1.0 - k, 2.0)) * 150.0 * lado, 10.0 * k)
			sp.rotation = -0.18 * lado * k
		"danca":
			sp.position += Vector2(sin(tt * 10.0) * 14.0, -absf(sin(tt * 10.0)) * 24.0)
			sp.rotation = sin(tt * 10.0) * 0.16
		_:
			sp.position += Vector2(0, -absf(sin(tt * 7.0)) * 30.0)
	if f <= 0.0:
		sp.rotation = 0.0


func _pose(k: int, pose: String, dur: float) -> void:
	if k < 0:
		return
	_atores[k]["pose"] = pose
	_atores[k]["pose_t"] = dur


func _atualizar_ui() -> void:
	if _l_placar == null:
		return
	_l_placar.text = "%d x %d" % [nos, eles]
	_l_relogio.text = "%d'" % mini(int(_info.get("minutos", 20)), int(_relogio))
	_l_pen.text = ("pênaltis %d x %d" % [pen_nos, pen_eles]) if disputa else ""


func _dica(txt: String) -> void:
	if _l_dica:
		_l_dica.text = txt


func _gritar(txt: String, sub: String, cor: Color, dur: float) -> void:
	_l_grito.text = txt
	_l_grito.add_theme_color_override("font_color", cor)
	_l_grito.visible = true
	_l_grito.scale = Vector2.ONE * 0.4
	_l_sub.text = sub
	_l_sub.visible = sub != ""
	var tw := create_tween()
	tw.tween_property(_l_grito, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(dur / velocidade)
	tw.tween_callback(func() -> void:
		_l_grito.visible = false
		_l_sub.visible = false)


func _esperar(s: float, depois: Callable) -> void:
	_espera = s
	_depois = depois


# ------------------------------------------------------------------ lances decisivos

## Para o jogo e monta o lance: o time se arruma, a câmera chega perto e o jogo pede um gesto.
func _comecar_lance(l: Dictionary) -> void:
	fase = Fase.LANCE
	lance_atual = l.duplicate()
	lance_atual["etapa"] = String(l["jogada"])
	lance_atual["t"] = 0.0
	lance_atual["pronto"] = false
	_robo_feito = false
	_lento = 1.0
	_bola_t = 1.0
	Juice.som("apito", 1.3, -6.0)
	match String(l["jogada"]):
		"passe":
			_montar_passe()
		"drible":
			_montar_drible()
		"chute":
			_montar_chute(_ator("nos", 0), Vector2(0.5 + _rng.randf_range(-0.15, 0.15), 0.27))
		"defesa":
			_montar_defesa(Vector2(0.5 + _rng.randf_range(-0.1, 0.1), 0.72))


func _posicionar(k: int, u: float, v: float) -> void:
	_atores[k]["alvo"] = _px(u, v)


## Tira de perto quem não está no lance.
func _arrumar_resto(usados: Array) -> void:
	for k in _atores.size():
		if k in usados:
			continue
		var a: Dictionary = _atores[k]
		var b: Vector2 = a["base"]
		if int(a["i"]) == 4:
			_posicionar(k, 0.5, b.y)
		else:
			_posicionar(k, b.x, clampf(b.y + (0.12 if a["lado"] == "nos" else -0.12), 0.1, 0.9))


func _montar_passe() -> void:
	var c := _ator("nos", 3)
	var recebem := [_ator("nos", 0), _ator("nos", 1), _ator("nos", 2)]
	var livre := _rng.randi_range(0, 2)
	var spots := [Vector2(0.2, 0.3), Vector2(0.5, 0.22), Vector2(0.8, 0.3)]
	_embaralhar(recebem)
	_posicionar(c, 0.5, 0.55)
	_com_bola = c
	_posse = "nos"
	var marcadores := [_ator("eles", 1), _ator("eles", 2), _ator("eles", 3)]
	var m := 0
	for k in 3:
		var s: Vector2 = spots[k]
		_posicionar(recebem[k], s.x, s.y)
		if k != livre:
			_posicionar(marcadores[m], s.x + (0.05 if s.x < 0.5 else -0.05), s.y + 0.06)
			m += 1
	_posicionar(marcadores[2], 0.5, 0.47)
	_posicionar(_ator("eles", 0), 0.5, 0.62)
	_posicionar(_goleiro("eles"), 0.5, 0.03)
	_arrumar_resto([c] + recebem + marcadores + [_ator("eles", 0), _goleiro("eles")])
	lance_atual["quem"] = c
	lance_atual["recebem"] = recebem
	lance_atual["livre"] = recebem[livre]
	lance_atual["marcadores"] = marcadores
	lance_atual["janela"] = float(_info["janelas"]["passe"])
	_focar(Vector2(0.5, 0.4), 1.15)
	_dica("Toca no companheiro LIVRE!")


func _montar_drible() -> void:
	var c := _ator("nos", _rng.randi_range(0, 2))
	var z := _ator("eles", 3)
	_posicionar(c, 0.5, 0.62)
	_atores[c]["pos"] = _atores[c]["alvo"]
	_com_bola = c
	_posse = "nos"
	_posicionar(z, 0.5, 0.36)
	_posicionar(_goleiro("eles"), 0.5, 0.03)
	_arrumar_resto([c, z, _goleiro("eles")])
	lance_atual["quem"] = c
	lance_atual["zagueiro"] = z
	lance_atual["bote"] = _rng.randf_range(0.9, 1.4)
	lance_atual["janela"] = float(_info["janelas"]["drible"])
	_focar(Vector2(0.5, 0.48), 1.3)
	_dica("Desliza pro lado na hora do bote!")


func _montar_chute(quem: int, spot: Vector2) -> void:
	for k: String in ["fim", "res", "mirando", "mira_x", "boteou", "chutou"]:
		lance_atual.erase(k)
	lance_atual["etapa"] = "chute"
	lance_atual["t"] = 0.0
	lance_atual["pronto"] = false
	lance_atual["quem"] = quem
	lance_atual["mira"] = INF
	_robo_feito = false
	_posicionar(quem, spot.x, spot.y)
	_com_bola = quem
	_posse = "nos"
	var gk := _goleiro("eles")
	_posicionar(gk, 0.5, 0.025)
	if not disputa:
		_posicionar(_ator("eles", 3), clampf(spot.x + 0.12, 0.1, 0.9), spot.y - 0.06)
	lance_atual["cobre"] = float(_info.get("cobre", 0.4))
	lance_atual["janela"] = float(_info.get("tempo_chute", 4.0))
	_focar(Vector2(0.5, 0.18), 1.25)
	_dica("Arrasta pra mirar e solta. Foge do goleiro!")


func _montar_defesa(spot: Vector2) -> void:
	for k: String in ["fim", "res", "chutou"]:
		lance_atual.erase(k)
	lance_atual["etapa"] = "defesa"
	lance_atual["t"] = 0.0
	lance_atual["pronto"] = false
	_robo_feito = false
	var r := _ator("eles", 0)
	_posicionar(r, spot.x, spot.y)
	_atores[r]["pos"] = _atores[r]["alvo"]
	_com_bola = r
	_posse = "eles"
	_bola = _atores[r]["pos"]
	_posicionar(_goleiro("nos"), 0.5, 0.975)
	if not disputa:
		_arrumar_resto([r, _goleiro("nos")])
	lance_atual["quem"] = r
	lance_atual["lado_chute"] = "d" if _rng.randf() < 0.5 else "e"
	lance_atual["chute_em"] = _rng.randf_range(0.8, 1.3)
	lance_atual["janela"] = float(_info["janelas"]["defesa"])
	lance_atual["pulo"] = ""
	lance_atual["pulo_t"] = -1.0
	_focar(Vector2(0.5, 0.86), 1.3)
	_dica("Toca no lado em que o goleiro pula!")


func _focar(uv: Vector2, zoom: float) -> void:
	_cam_foco_alvo = _px(uv.x, uv.y)
	_cam_zoom_alvo = zoom


func _embaralhar(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


func _passo_lance(d: float) -> void:
	var l := lance_atual
	l["t"] = float(l["t"]) + d
	var t := float(l["t"])
	if not bool(l["pronto"]):
		if t >= 0.6:
			l["pronto"] = true
			l["t"] = 0.0
		return
	if _robo_ligado():
		_robo(t)
	if l.has("fim"):
		return
	match String(l["etapa"]):
		"passe":
			if t > float(l["janela"]):
				_perder_lance("passe", "demorou", "DEMOROU!", "A zaga chegou antes.")
		"drible":
			var z := int(l["zagueiro"])
			var c := int(l["quem"])
			var bote := float(l["bote"])
			# o moleque corre pra cima do zagueiro; o zagueiro agacha e dá o bote
			_atores[c]["alvo"] = _atores[c]["pos"] + Vector2(0, -150.0)
			if t >= bote - 0.35 and t < bote:
				_pose(z, "goleiro", 0.1)
			if t >= bote and not l.has("boteou"):
				l["boteou"] = true
				_pose(z, "mergulho", 0.8)
				_atores[z]["alvo"] = _atores[c]["pos"]
				Juice.som("pegar", 0.8)
			if t > bote + float(l["janela"]) and not l.has("fim"):
				l["fim"] = true
				_perder_lance("drible", "desarmado", "DESARMADO!", "Tem que desviar na hora do bote.")
		"chute":
			# o goleiro deles não para quieto: o chute bom é na hora em que ele sai do canto
			var gk := _goleiro("eles")
			var vai := CAMPO_L * 0.5 + sin(t * float(_info.get("goleiro_vel", 2.6))) * 0.45 * GOL_L * 0.5
			_atores[gk]["alvo"] = Vector2(vai, (_atores[gk]["pos"] as Vector2).y)
			if t > float(l["janela"]) and float(l["mira"]) == INF and not _tocando:
				_perder_lance("chute", "travado", "TRAVARAM!", "Demorou pra chutar.")
		"defesa":
			var r := int(l["quem"])
			var em := float(l["chute_em"])
			if t < em:
				_atores[r]["alvo"] = _px(_atores[r]["alvo"].x / CAMPO_L, 0.82)
				if t >= em - 0.3:
					_atores[r]["olhar"] = String(l["lado_chute"])
			elif not l.has("chutou"):
				l["chutou"] = true
				_pose(r, "chute", 0.6)
				Juice.som("chute")
				var gx := CAMPO_L * 0.5 + (GOL_L * 0.36 if String(l["lado_chute"]) == "d" else -GOL_L * 0.36)
				_chutar_para(Vector2(gx, _altura_campo() + 6.0), float(l["janela"]), 30.0)
			if l.has("chutou") and t >= em + float(l["janela"]) and not l.has("fim"):
				l["fim"] = true
				_julgar_defesa()


func _robo_ligado() -> bool:
	return robo > 0.0


## A captura joga sozinha: faz o gesto certo (ou erra de propósito) pelo mesmo caminho do toque.
func _robo(t: float) -> void:
	if _robo_feito:
		return
	var l := lance_atual
	var acerta := _rng.randf() < robo
	match String(l["etapa"]):
		"passe":
			if t > 0.35:
				_robo_feito = true
				var k := int(l["livre"])
				if not acerta:
					for r: int in l["recebem"]:
						if r != k:
							k = r
							break
				var p := na_tela(_atores[k]["pos"] + Vector2(0, -40))
				tocar(p)
				soltar(p)
		"drible":
			if t >= float(l["bote"]) + 0.04:
				_robo_feito = true
				if acerta:
					var p := na_tela(_atores[int(l["quem"])]["pos"])
					tocar(p)
					arrastar(p + Vector2(140, 0))
					soltar(p + Vector2(140, 0))
		"chute":
			if t > 0.5:
				_robo_feito = true
				var gk := _mira_goleiro()
				var alvo := 0.85 if gk < 0.0 else -0.85
				if not acerta:
					alvo = gk
				var q: Vector2 = _atores[int(l["quem"])]["pos"]
				var de := na_tela(q)
				var gx := CAMPO_L * 0.5 + alvo * GOL_L * 0.5
				var ate := de + Vector2((gx - q.x) * _cam_zoom / 2.0, -200)
				tocar(de)
				arrastar(de + Vector2(0, -60))
				arrastar(ate)
				soltar(ate)
		"defesa":
			if l.has("chutou"):
				_robo_feito = true
				var lado := String(l["lado_chute"])
				if not acerta:
					lado = "e" if lado == "d" else "d"
				var p := Vector2(_cx() + (300.0 if lado == "d" else -300.0), _y(0.7))
				tocar(p)
				soltar(p)


## Onde está o goleiro deles agora, de -1 (trave esquerda) a 1 (trave direita).
func _mira_goleiro() -> float:
	var gk := _goleiro("eles")
	return ((_atores[gk]["pos"] as Vector2).x - CAMPO_L * 0.5) / (GOL_L * 0.5)


func _gesto_tocar(p: Vector2) -> void:
	var l := lance_atual
	if not bool(l["pronto"]):
		return
	match String(l["etapa"]):
		"passe":
			if l.has("fim"):
				return
			var q := _no_campo(p)
			var melhor := -1
			var dist := RAIO_TOQUE
			for k: int in l["recebem"]:
				var c: Vector2 = (_atores[k]["pos"] as Vector2) + Vector2(0, -40)
				if c.distance_to(q) < dist:
					dist = c.distance_to(q)
					melhor = k
			if melhor >= 0:
				l["fim"] = true
				_fazer_passe(melhor)
		"defesa":
			if l.has("fim") or String(l["pulo"]) != "":
				return
			l["pulo"] = "d" if p.x >= _cx() else "e"
			l["pulo_t"] = float(l["t"])
			var gk := _goleiro("nos")
			_pose(gk, "mergulho", 1.0)
			_atores[gk]["olhar"] = String(l["pulo"])
			_atores[gk]["alvo"] = _atores[gk]["pos"] + Vector2(GOL_L * 0.36 * (1.0 if l["pulo"] == "d" else -1.0), 0)
			if not l.has("chutou"):
				_dica("Pulou antes!")


func _gesto_arrastar(p: Vector2) -> void:
	var l := lance_atual
	if not bool(l["pronto"]) or l.has("fim"):
		return
	match String(l["etapa"]):
		"drible":
			var dx := p.x - _dedo_ini.x
			if absf(dx) >= 70.0 and absf(dx) > absf(p.y - _dedo_ini.y):
				l["fim"] = true
				_fazer_drible(1.0 if dx > 0 else -1.0)
		"chute":
			var dy := p.y - _dedo_ini.y
			if dy < -40.0:
				l["mirando"] = true
				l["mira_x"] = _mira_do_dedo(p)


## Onde o dedo está mirando, de -1 (trave esquerda) a 1 (trave direita); passa de 1 = fora.
func _mira_do_dedo(p: Vector2) -> float:
	var q: Vector2 = _atores[int(lance_atual["quem"])]["pos"]
	var gx := q.x + (p.x - _dedo_ini.x) / _cam_zoom * 2.0
	return (gx - CAMPO_L * 0.5) / (GOL_L * 0.5)


func _gesto_soltar(p: Vector2) -> void:
	var l := lance_atual
	if not bool(l["pronto"]) or l.has("fim"):
		return
	if String(l["etapa"]) == "chute" and bool(l.get("mirando", false)):
		l["fim"] = true
		l["mira"] = _mira_do_dedo(p)
		_fazer_chute(float(l["mira"]))
	elif String(l["etapa"]) == "drible":
		var dx := p.x - _dedo_ini.x
		if absf(dx) >= 70.0:
			l["fim"] = true
			_fazer_drible(1.0 if dx > 0 else -1.0)


func _fazer_passe(k: int) -> void:
	var l := lance_atual
	var c := int(l["quem"])
	_pose(c, "passe", 0.4)
	Juice.som("passe")
	if k == int(l["livre"]):
		_passar_bola(k, 0.35, 20.0)
		_registrar("passe", "certo")
		_gritar("", "", COR_VERDE, 0.1)
		_esperar(0.45, func() -> void:
			var s: Vector2 = _atores[k]["pos"]
			_montar_chute(k, Vector2(s.x / CAMPO_L, s.y / _altura_campo())))
	else:
		var marc := -1
		var melhor := INF
		for m: int in l["marcadores"]:
			var dd := (_atores[m]["pos"] as Vector2).distance_to(_atores[k]["pos"])
			if dd < melhor:
				melhor = dd
				marc = m
		_passar_bola(marc, 0.3, 10.0)
		_posse = "eles"
		_perder_lance("passe", "cortou", "CORTOU!", "Ele estava marcado.")


func _fazer_drible(lado: float) -> void:
	var l := lance_atual
	var t := float(l["t"])
	var bote := float(l["bote"])
	var c := int(l["quem"])
	if RachaJogo.no_tempo(t - bote, float(l["janela"]), 0.12):
		_atores[c]["alvo"] = _atores[c]["pos"] + Vector2(110.0 * lado, -160.0)
		_atores[c]["pos"] = _atores[c]["pos"] + Vector2(60.0 * lado, 0)
		Juice.som("acerto")
		Juice.vibrar(25, 0.4)
		_registrar("drible", "certo")
		_gritar("OLÉ!", "", COR_VERDE, 0.5)
		_esperar(0.55, func() -> void:
			var s: Vector2 = _atores[c]["alvo"]
			_montar_chute(c, Vector2(clampf(s.x / CAMPO_L, 0.2, 0.8), clampf(s.y / _altura_campo(), 0.2, 0.32))))
	else:
		_pose(int(l["zagueiro"]), "mergulho", 0.8)
		_atores[int(l["zagueiro"])]["alvo"] = _atores[c]["pos"]
		_perder_lance("drible", "cedo", "CEDO DEMAIS!", "Ele leu o drible.")


func _fazer_chute(mira: float) -> void:
	var l := lance_atual
	var q := int(l["quem"])
	var gk := _goleiro("eles")
	var res := RachaJogo.julgar_chute(mira, _mira_goleiro(), float(l["cobre"]))
	l["res"] = res
	_pose(q, "chute", 0.6)
	Juice.som("chute")
	var alvo := Vector2(CAMPO_L * 0.5 + mira * GOL_L * 0.5, -10.0)
	_chutar_para(alvo, 0.42, 70.0)
	_pose(gk, "mergulho", 1.0)
	_atores[gk]["olhar"] = "d" if mira > _mira_goleiro() else "e"
	if res == "defendeu":
		_atores[gk]["alvo"] = Vector2(alvo.x, _atores[gk]["pos"].y)
	else:
		var dir := 1.0 if _rng.randf() < 0.5 else -1.0
		_atores[gk]["alvo"] = _atores[gk]["pos"] + Vector2(dir * 60.0, 0)
	_lento = 0.35
	_esperar(0.5, func() -> void:
		_lento = 1.0
		if disputa:
			_resolver_pen_nosso(res == "gol")
		elif res == "gol":
			_gol("nos", q)
		else:
			Juice.som("uuh" if res == "fora" else "defesa")
			_registrar("chute", res)
			_mensagem("PRA FORA!" if res == "fora" else "DEFENDEU!", "Quase!" if res == "fora" else "Mira longe do goleiro.", COR_VERMELHO))


func _julgar_defesa() -> void:
	var l := lance_atual
	var pulo := String(l["pulo"])
	var em := float(l["chute_em"])
	var pt := float(l["pulo_t"])
	var pegou := pulo == String(l["lado_chute"]) and (pt < em or RachaJogo.no_tempo(pt - em, float(l["janela"]), 0.4))
	var gk := _goleiro("nos")
	if disputa:
		_resolver_pen_deles(not pegou)
		return
	if pegou:
		_bola_t = 1.0
		_com_bola = gk
		Juice.som("defesa")
		Juice.vibrar(30, 0.5)
		_registrar("defesa", "pegou")
		_mensagem(String(FRASES_DEFESA[_rng.randi() % FRASES_DEFESA.size()]).to_upper(), "", COR_VERDE)
	else:
		_gol("eles", int(l["quem"]))


func _registrar(jogada: String, res: String) -> void:
	lances_log.append({"jogada": jogada, "res": res, "minuto": int(_relogio)})


## O lance acabou sem gol: mensagem e o jogo segue.
func _perder_lance(jogada: String, res: String, grito: String, sub: String) -> void:
	lance_atual["fim"] = true
	_registrar(jogada, res)
	Juice.som("erro")
	if disputa:
		_resolver_pen_nosso(false)
		return
	_mensagem(grito, sub, COR_VERMELHO)


func _mensagem(grito: String, sub: String, cor: Color) -> void:
	_gritar(grito, sub, cor, 0.9)
	_esperar(1.2, _voltar_ao_jogo)


func _voltar_ao_jogo() -> void:
	_dica("")
	_focar(Vector2(0.5, 0.5), 1.0)
	_lento = 1.0
	fase = Fase.JOGO
	lance_atual = {}
	if _com_bola < 0:
		_saida("eles" if _posse == "nos" else "nos")


# ------------------------------------------------------------------ gol

func _gol(lado: String, quem: int) -> void:
	fase = Fase.GOL
	if lado == "nos":
		nos += 1
		_gols_de[quem] = int(_gols_de.get(quem, 0)) + 1
		_registrar("chute", "gol")
	else:
		eles += 1
		_registrar("defesa", "gol_deles")
	_pior_saldo = mini(_pior_saldo, nos - eles)
	_rede_t = 1.2
	_rede_lado = -1 if lado == "nos" else 1
	if lado == "nos":
		_lento = 0.3
		_torcida_t = 2.4
		_pose(quem, "comemora", 2.2)
		_atores[quem]["festa"] = 2.2
		_atores[quem]["festa_tipo"] = String(Estado.skin("comemoracao").get("pose", "braco"))
		for k in _atores.size():
			if _atores[k]["lado"] == "nos" and k != quem and int(_atores[k]["i"]) != 4:
				_atores[k]["alvo"] = (_atores[quem]["pos"] as Vector2) + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(30, 90))
		var nome := String(_atores[quem]["nome"])
		Juice.som("rede")
		Juice.som("torcida")
		Juice.tremer(0.5)
		Juice.vibrar(80, 0.8)
		_gritar(String(NARRADOR[_rng.randi() % NARRADOR.size()]), "%s! %s" % [nome, String(FRASES_GOL[_rng.randi() % FRASES_GOL.size()])], COR_AMARELO, 1.8)
		_esperar(2.4, func() -> void:
			_lento = 1.0
			_saida("eles")
			_voltar_ao_jogo())
	else:
		Juice.som("rede", 0.85)
		Juice.som("uuh")
		_gritar("GOL DELES", "Bora buscar!", COR_VERMELHO, 1.0)
		_esperar(1.5, func() -> void:
			_saida("nos")
			_voltar_ao_jogo())


# ------------------------------------------------------------------ fim e pênaltis

func _fim_do_tempo() -> void:
	Juice.som("apito_fim")
	if nos == eles:
		disputa = true
		fase = Fase.LANCE
		lance_atual = {}
		_gritar("PÊNALTIS!", "Empate no racha vai pra marca da cal.", COR_AMARELO, 1.2)
		_esperar(1.6, _proxima_cobranca)
	else:
		_acabar()


func _proxima_cobranca() -> void:
	var decidiu := RachaJogo.penaltis_decidiu(pen_nos, pen_eles, _pen_cobradas_nos, _pen_cobradas_eles)
	if decidiu != "" or _pen_cobradas_nos >= 10:
		_acabar()
		return
	fase = Fase.LANCE
	_robo_feito = false
	lance_atual = {"jogada": "penalti", "etapa": "", "t": 0.0, "pronto": false}
	_com_bola = -1
	if _pen_cobradas_nos <= _pen_cobradas_eles:
		var batedor := _ator("nos", _pen_cobradas_nos % 4)
		_montar_chute(batedor, Vector2(0.5, 0.2))
		lance_atual["janela"] = float(_info.get("tempo_chute", 4.0))
		_dica("Pênalti! Arrasta e solta longe do goleiro.")
	else:
		var r := _ator("eles", _pen_cobradas_eles % 4)
		_montar_defesa(Vector2(0.5, 0.8))
		lance_atual["quem"] = r
		_atores[r]["alvo"] = _px(0.5, 0.8)
		_atores[r]["pos"] = _atores[r]["alvo"]
		_com_bola = r
		_dica("Pênalti deles! Toca no lado do pulo.")
	var batedor_k := int(lance_atual.get("quem", -1))
	for k in _atores.size():
		var a: Dictionary = _atores[k]
		if int(a["i"]) != 4 and k != batedor_k:
			var b: Vector2 = a["base"]
			a["alvo"] = _px(b.x, 0.5 + (0.04 if a["lado"] == "nos" else -0.04))


func _resolver_pen_nosso(gol: bool) -> void:
	_pen_cobradas_nos += 1
	if gol:
		pen_nos += 1
		Juice.som("rede")
		_gritar("GOL!", "", COR_VERDE, 0.6)
	else:
		Juice.som("uuh")
		_gritar("PERDEU!", "", COR_VERMELHO, 0.6)
	_registrar("penalti", "gol" if gol else "perdeu")
	_esperar(1.0, _proxima_cobranca)


func _resolver_pen_deles(gol: bool) -> void:
	_pen_cobradas_eles += 1
	if gol:
		pen_eles += 1
		Juice.som("rede", 0.85)
		_gritar("GOL DELES", "", COR_VERMELHO, 0.6)
	else:
		Juice.som("defesa")
		_gritar("PEGOU!", "", COR_VERDE, 0.6)
	_registrar("penalti_deles", "gol" if gol else "pegou")
	_esperar(1.0, _proxima_cobranca)


func _acabar() -> void:
	var venceu := nos > eles or (nos == eles and pen_nos > pen_eles)
	var craque := -1
	var gols_max := 0
	for k: Variant in _gols_de:
		if int(_gols_de[k]) > gols_max:
			gols_max = int(_gols_de[k])
			craque = int(k)
	if craque < 0:
		craque = _ator("nos", 4) if lances_log.any(func(x: Dictionary) -> bool: return x["res"] == "pegou") else _ator("nos", 0)
	var info_craque: Dictionary = _info["nossos"][int(_atores[craque]["i"])]
	_resultado = {"venceu": venceu, "nos": nos, "eles": eles, "penaltis": ("%d x %d" % [pen_nos, pen_eles]) if disputa else "",
		"lances": lances_log.duplicate(), "virada": venceu and _pior_saldo < 0, "craque": info_craque,
		"rival": String(_info["rival"]["nome"]), "revanche": bool(_info.get("revanche", false)), "rodada": int(_info.get("rodada", -1))}
	Juice.som("vitoria" if venceu else "derrota")
	if venceu:
		Juice.som("torcida")
		_torcida_t = 3.0
	_linhas_fim = []
	if _resposta.is_valid():
		var r: Variant = _resposta.call(_resultado)
		if r is Array:
			_linhas_fim = r
	_mostrar_fim()


## Resultado da última partida (para a captura e os testes).
func resultado() -> Dictionary:
	return _resultado


func _mostrar_fim() -> void:
	fase = Fase.FIM
	_fim.visible = true
	_jogo.visible = true
	_limpar_rotulos(_fim)
	_botoes.clear()
	var cx := _cx()
	var r := _cartao_fim()
	var venceu := bool(_resultado["venceu"])
	_rot(_fim, "VITÓRIA!" if venceu else "NÃO FOI DESSA VEZ", Texto.LUCKIEST, 76 if venceu else 58, COR_VERDE if venceu else COR_VERMELHO, Vector2(cx, r.position.y + 100), 12, 860.0)
	_rot(_fim, "%s  %d x %d  %s" % [MeuTime.sigla(_nosso_nome()), nos, eles, MeuTime.sigla(String(_info["rival"]["nome"]))], Texto.BOWLBY, 60, Texto.TINTA, Vector2(cx, r.position.y + 200), 0, 860.0)
	var y := r.position.y + 250.0
	if disputa:
		_rot(_fim, "nos pênaltis: %d x %d" % [pen_nos, pen_eles], Texto.KALAM, 34, Texto.TINTA, Vector2(cx, y), 0, 800.0)
	y += 70.0
	for linha: Variant in _linhas_fim:
		_rot(_fim, String(linha), Texto.KALAM, 32, Texto.TINTA, Vector2(cx, y), 0, 820.0)
		y += 52.0
	var bt := Rect2(cx - 300, r.end.y - 140, 600, 110)
	_botoes["valeu"] = bt
	_rot(_fim, "VALEU!", Texto.BOWLBY, 56, Texto.CREME, Vector2(cx, bt.get_center().y + 20), 10, 580.0)
	_dica("")
	_fim.queue_redraw()


func _cartao_fim() -> Rect2:
	return Rect2(_cx() - 450, _y(0.5) - 460, 900, 920)


func _desenhar_fim() -> void:
	var r := _cartao_fim()
	_fim.draw_rect(area_tela, Color(0, 0, 0, 0.45), true)
	_papel(_fim, r, COR_PAPEL)
	_botao(_fim, _botoes.get("valeu", Rect2()), COR_VERDE, _apertado == "valeu")


# ------------------------------------------------------------------ desenho

func _draw() -> void:
	if _escuro > 0.0:
		draw_rect(area_tela, Color(0.06, 0.04, 0.03, 0.88 * _escuro), true)
	if fase == Fase.LOBBY:
		draw_rect(area_tela, Color("#3b2414", 0.6 * _escuro), true)


func _desenhar_chao() -> void:
	var h := _altura_campo()
	var varzea := Estado.estagio <= 1
	var base := COR_TERRA if varzea else COR_GRAMA
	var esc := COR_TERRA_ESC if varzea else COR_GRAMA_ESC
	# arquibancada de tijolo e a torcida pequena dos dois lados
	_chao.draw_rect(Rect2(-90, -120, CAMPO_L + 180, h + 240), Color("#6e3f22"), true)
	_chao.draw_rect(Rect2(-20, -60, CAMPO_L + 40, h + 120), base, true)
	if varzea:
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for i in 26:
			_chao.draw_circle(Vector2(rng.randf_range(0, CAMPO_L), rng.randf_range(0, h)), rng.randf_range(30, 90), Color(esc, 0.45))
	else:
		for i in 10:
			if i % 2 == 0:
				_chao.draw_rect(Rect2(0, i * h / 10.0, CAMPO_L, h / 10.0), esc, true)
	var giz := Color(COR_GIZ, 0.85)
	_chao.draw_rect(Rect2(0, 0, CAMPO_L, h), giz, false, 6.0)
	_chao.draw_line(Vector2(0, h * 0.5), Vector2(CAMPO_L, h * 0.5), giz, 5.0)
	_chao.draw_arc(Vector2(CAMPO_L * 0.5, h * 0.5), 110.0, 0, TAU, 48, giz, 5.0)
	for topo: bool in [true, false]:
		var ya := 0.0 if topo else h
		var dy := 1.0 if topo else -1.0
		_chao.draw_rect(Rect2(CAMPO_L * 0.22, minf(ya, ya + dy * h * 0.16), CAMPO_L * 0.56, h * 0.16), giz, false, 5.0)
		_chao.draw_circle(Vector2(CAMPO_L * 0.5, ya + dy * h * 0.12), 6.0, giz)
	_desenhar_gol(true)
	_desenhar_gol(false)
	_desenhar_torcida(h)


func _desenhar_gol(topo: bool) -> void:
	var h := _altura_campo()
	var x0 := CAMPO_L * 0.5 - GOL_L * 0.5
	var y := 0.0 if topo else h
	var fundo := -56.0 if topo else 56.0
	var balanca := 0.0
	if _rede_t > 0.0 and ((topo and _rede_lado < 0) or (not topo and _rede_lado > 0)):
		balanca = sin(_rede_t * 30.0) * 14.0 * _rede_t
	var cores_rede := _cores_rede()
	for i in 11:
		var x := x0 + GOL_L * i / 10.0
		_chao.draw_line(Vector2(x, y), Vector2(x, y + fundo + balanca * sin(i * 0.6)), cores_rede[i % 2], 2.5)
	for j in 5:
		var yy := y + fundo * j / 4.0 + balanca * 0.5
		_chao.draw_line(Vector2(x0, yy), Vector2(x0 + GOL_L, yy), cores_rede[(j + 1) % 2], 2.5)
	_chao.draw_rect(Rect2(x0 - 8, y - 8, 16, 16), Color.WHITE, true)
	_chao.draw_rect(Rect2(x0 + GOL_L - 8, y - 8, 16, 16), Color.WHITE, true)
	_chao.draw_line(Vector2(x0, y), Vector2(x0 + GOL_L, y), Color.WHITE, 8.0)


## As duas cores da rede (skin do Vestiário). "time" usa as cores do seu time.
func _cores_rede() -> Array[Color]:
	var s := Estado.skin("rede")
	var c := String(s.get("cor", "#ffffff"))
	if c == "time":
		var t := MeuTime.limpar(Estado.meu_time)
		return [Color(Color(String(t["cor1"])), 0.8), Color(Color(String(t["cor2"])), 0.8)]
	var a := Color(Color(c), 0.55 if c.to_lower() == "#ffffff" else 0.8)
	var b := Color(Color(String(s.get("cor2", c))), a.a)
	return [a, b]


func _desenhar_torcida(h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var cores := [Color("#ffd23f"), Color("#e2573a"), Color("#3a7bd5"), Color("#f2efe6"), Color("#2f8f3a")]
	for lado: float in [-62.0, CAMPO_L + 62.0]:
		var n := int(h / 70.0)
		for i in n:
			var pulo := 0.0
			if _torcida_t > 0.0:
				pulo = -absf(sin(_t * 12.0 + i)) * 16.0
			var p := Vector2(lado + rng.randf_range(-12, 12), 40.0 + i * 70.0 + pulo)
			_chao.draw_circle(p + Vector2(0, 18), 20.0, cores[rng.randi() % cores.size()])
			_chao.draw_circle(p, 13.0, Color("#8d5524") if rng.randf() < 0.5 else Color("#e0ac69"))


func _desenhar_bola() -> void:
	if not _jogo.visible:
		return
	_bola_no.draw_circle(_bola + Vector2(4, 6), 13.0, Color(0, 0, 0, 0.3))
	var p := _bola + Vector2(0, -_bola_alt)
	_bola_no.draw_circle(p, 15.0, Texto.TINTA)
	_bola_no.draw_circle(p, 12.0, GameData.cor_skin("bola", Color("#f6f1e4")))
	_bola_no.draw_circle(p + Vector2(-3, -3), 4.0, Color("#2b2b2b"))


## Marcas do lance: anel no jogador com a bola, mira do chute, alcance do goleiro, o "!" do bote.
func _desenhar_marcas() -> void:
	if fase != Fase.LANCE or lance_atual.is_empty() or not bool(lance_atual.get("pronto", false)):
		return
	var l := lance_atual
	var etapa := String(l.get("etapa", ""))
	if l.has("quem") and int(l["quem"]) >= 0:
		var q: Vector2 = _atores[int(l["quem"])]["pos"]
		_marcas.draw_arc(q + Vector2(0, 4), 44.0, 0, TAU, 32, Color(COR_AMARELO, 0.9), 5.0)
	match etapa:
		"drible":
			var z: Vector2 = _atores[int(l["zagueiro"])]["pos"]
			var t := float(l["t"])
			var bote := float(l["bote"])
			if t >= bote - 0.35 and t < bote + float(l["janela"]):
				var forte := t >= bote
				_marcas.draw_circle(z + Vector2(0, -130), 30.0, Texto.TINTA)
				_marcas.draw_circle(z + Vector2(0, -130), 25.0, COR_VERMELHO if forte else COR_AMARELO)
				_marcas.draw_rect(Rect2(z + Vector2(-4, -146), Vector2(8, 20)), Texto.CREME, true)
				_marcas.draw_rect(Rect2(z + Vector2(-4, -122), Vector2(8, 7)), Texto.CREME, true)
		"chute":
			var x0 := CAMPO_L * 0.5
			var gk := _mira_goleiro()
			var alc := float(l["cobre"])
			var a := x0 + (gk - alc) * GOL_L * 0.5
			var b := x0 + (gk + alc) * GOL_L * 0.5
			_marcas.draw_rect(Rect2(a, -14, b - a, 28), Color(COR_VERMELHO, 0.35), true)
			if bool(l.get("mirando", false)) and not l.has("res"):
				var mira := float(l.get("mira_x", 0.0))
				var alvo := Vector2(x0 + mira * GOL_L * 0.5, 0)
				var q: Vector2 = _atores[int(l["quem"])]["pos"]
				var fora := absf(mira) > 1.0
				var dentro := RachaJogo.julgar_chute(mira, gk, alc) == "gol"
				var cor := COR_VERMELHO if fora else (COR_VERDE if dentro else COR_AMARELO)
				var n := 14
				for i in n:
					if i % 2 == 0:
						_marcas.draw_line(q.lerp(alvo, float(i) / n), q.lerp(alvo, float(i + 1) / n), cor, 6.0)
				_marcas.draw_line(alvo + Vector2(-16, -16), alvo + Vector2(16, 16), cor, 7.0)
				_marcas.draw_line(alvo + Vector2(-16, 16), alvo + Vector2(16, -16), cor, 7.0)
		"passe":
			if not l.has("fim"):
				for k: int in l["recebem"]:
					var c: Vector2 = _atores[k]["pos"]
					_marcas.draw_arc(c + Vector2(0, 4), 40.0, 0, TAU, 28, Color(COR_GIZ, 0.6), 3.0)


func _desenhar_ui() -> void:
	var cx := _cx()
	var top := _y(0.0)
	# placar de madeira no alto
	_papel(_ui, Rect2(cx - 450, top + 26, 900, 172), Color("#5a3a22"))
	if fase == Fase.LANCE and not lance_atual.is_empty() and bool(lance_atual.get("pronto", false)) and not lance_atual.has("fim"):
		var jan := float(lance_atual.get("janela", 1.0))
		var t := float(lance_atual["t"])
		var etapa := String(lance_atual.get("etapa", ""))
		var resta := 1.0
		if etapa in ["passe", "chute"]:
			resta = clampf(1.0 - t / jan, 0.0, 1.0)
		elif etapa == "drible":
			resta = clampf(1.0 - t / (float(lance_atual["bote"]) + jan), 0.0, 1.0)
		elif etapa == "defesa":
			resta = clampf(1.0 - t / (float(lance_atual["chute_em"]) + jan), 0.0, 1.0)
		var r := Rect2(cx - 350, _y(1.0) - 150, 700, 26)
		_ui.draw_rect(r.grow(5), Texto.TINTA, true)
		_ui.draw_rect(Rect2(r.position, Vector2(r.size.x * resta, r.size.y)), COR_AMARELO if resta > 0.3 else COR_VERMELHO, true)


# ------------------------------------------------------------------ como funciona (primeira vez)

static func paginas_tutorial() -> Array:
	var toque := Tutorial.no_toque()
	return [
		{"titulo": "RACHA DO BAIRRO", "desenho": _tut_convite,
			"linhas": ["Os times do bairro te chamam pro racha.",
				"O convite aparece lá em cima. Cabem 3 guardados.",
				"Seus 5 melhores do campo entram em campo."]},
		{"titulo": "OS LANCES", "desenho": _tut_lances,
			"linhas": ["Passe: %s no companheiro livre." % ("toca" if toque else "clica"),
				"Drible: arrasta pro lado quando o zagueiro vier.",
				"Chute: arrasta pra cima, mira e solta. Defesa: %s no lado do chute." % ("toca" if toque else "clica")]},
		{"titulo": "VALENDO", "desenho": _tut_premio,
			"linhas": ["Ganhou: cachê e a torcida dobra o cachê por 10 min.",
				"Perdeu: fica a revanche, que vale o dobro.",
				"Ganhe as 3 fases do campeonato e leve o troféu."]},
	]


static func _tut_convite(ci: CanvasItem, area: Rect2, t: float) -> void:
	ci.draw_rect(area, COR_PAPEL, true)
	var c := area.get_center()
	var pulo := absf(sin(t * 3.0)) * 10.0
	var r := Rect2(c.x - 300, c.y - 60 - pulo, 600, 90)
	ci.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.3), true)
	ci.draw_rect(r, Color("#f6e7b8"), true)
	ci.draw_rect(r, Texto.TINTA, false, 5.0)
	Tutorial.escrever(ci, "Unidos do Brejo te chamou!", r.get_center() + Vector2(0, 12), 34, Texto.TINTA, Texto.BOWLBY)
	var n := 1 + int(fmod(t, 3.0))
	for i in 3:
		var bc := Vector2(c.x - 90 + i * 90, c.y + 110)
		ci.draw_circle(bc, 30.0, Texto.TINTA)
		ci.draw_circle(bc, 25.0, COR_VERMELHO if i < n else COR_CINZA)
	Tutorial.escrever(ci, "%d de 3" % n, c + Vector2(0, 190), 36, Texto.TINTA, Texto.ANTON)


static func _tut_lances(ci: CanvasItem, area: Rect2, t: float) -> void:
	ci.draw_rect(area, COR_GRAMA, true)
	var c := area.get_center()
	var ciclo := fmod(t, 6.0)
	var bola := c + Vector2(0, 120)
	if ciclo < 2.0:
		# passe: dois marcados (vermelho) e um livre (verde)
		for i in 3:
			var p := c + Vector2(-220 + i * 220, -60)
			ci.draw_circle(p, 34.0, Texto.TINTA)
			ci.draw_circle(p, 28.0, COR_VERDE if i == 2 else COR_VERMELHO)
		var f := clampf(ciclo / 1.6, 0.0, 1.0)
		bola = bola.lerp(c + Vector2(220, -20), f)
		Tutorial.escrever(ci, "PASSE", c + Vector2(0, -150), 56, COR_GIZ, Texto.LUCKIEST, 10)
	elif ciclo < 4.0:
		var f := (ciclo - 2.0) / 2.0
		ci.draw_circle(c + Vector2(0, -40), 34.0, Texto.TINTA)
		ci.draw_circle(c + Vector2(0, -40), 28.0, COR_VERMELHO)
		bola = c + Vector2(lerpf(0.0, 200.0, f), 80)
		ci.draw_line(c + Vector2(0, 160), c + Vector2(lerpf(0.0, 220.0, f), 160), COR_GIZ, 10.0, true)
		Tutorial.escrever(ci, "DRIBLE", c + Vector2(0, -150), 56, COR_GIZ, Texto.LUCKIEST, 10)
	else:
		var f := (ciclo - 4.0) / 2.0
		ci.draw_rect(Rect2(c.x - 200, c.y - 170, 400, 20), COR_GIZ, true)
		ci.draw_circle(c + Vector2(sin(t * 2.2) * 120.0, -130), 30.0, COR_AMARELO)
		bola = (c + Vector2(0, 140)).lerp(c + Vector2(150, -150), f)
		Tutorial.escrever(ci, "CHUTE", c + Vector2(0, 40), 56, COR_GIZ, Texto.LUCKIEST, 10)
	ci.draw_circle(bola, 22.0, Texto.TINTA)
	ci.draw_circle(bola, 18.0, COR_GIZ)


static func _tut_premio(ci: CanvasItem, area: Rect2, t: float) -> void:
	ci.draw_rect(area, COR_PAPEL, true)
	var c := area.get_center()
	var s := 1.0 + absf(sin(t * 2.0)) * 0.08
	Tutorial.escrever(ci, "VITÓRIA!", c + Vector2(0, -60), int(80 * s), COR_VERDE, Texto.LUCKIEST, 12)
	Tutorial.escrever(ci, "CACHÊ x2", c + Vector2(0, 40), 54, COR_AMARELO, Texto.LUCKIEST, 10)
	Tutorial.escrever(ci, "TROFÉU NA ESTANTE", c + Vector2(0, 130), 40, Texto.TINTA, Texto.BOWLBY)
