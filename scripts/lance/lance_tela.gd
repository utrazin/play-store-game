class_name LanceTela
extends Node2D
## O racha novo: um lance de várzea com a câmera atrás de você. Desenha com o dedo da bola
## até o parceiro (passe), até o gol (chute) ou até o campo vazio (leva no pé).
## Arte provisória, toda desenhada aqui, só pra sentir o jogo. A final vem do GPT Image.
##
## Captura dos prints: godot --path . res://scenes/lance.tscn -- --captura=/pasta

const TERRA := Color("#c27a43")
const TERRA_ESC := Color("#b06a37")
const GRAMA := Color("#7aa23d")
const GRAMA_ESC := Color("#5f8a2e")
const CAL := Color(1.0, 0.98, 0.92, 0.88)
const AMARELO := Color("#ffd23f")
const VERDE := Color("#8cff6a")
const VERMELHO := Color("#ff5a3c")
const PELES: Array[Color] = [Color("#8d5524"), Color("#c68642"), Color("#e0ac69"), Color("#5c3a1e"), Color("#f1c27d")]
const CABELOS: Array[Color] = [Color("#1b1209"), Color("#2b1a0e"), Color("#3a2614"), Color("#0e0a06"), Color("#6b3e1c")]
const NOMES_ESTILO := {"curva": "COM CURVA!", "angulo": "NO ÂNGULO!", "chapeu": "CHAPÉU!", "cobertura": "DE COBERTURA!",
	"drible": "DRIBLE!", "pneu": "NO PNEU!"}
const NOME_FAIXA := {"normal": "PASSOU NA PENEIRA", "bom": "BOM DE BOLA!", "craque": "CRAQUE!"}

## A Peneira do olheiro. O campo pede com `pedido_peneira` ({"premios", "mundo", ...}) e,
## na volta, acha o resultado em `volta_peneira` ({"tier", "faixa", "pontos", ...}).
static var pedido_peneira: Dictionary = {}
static var volta_peneira: Dictionary = {}

var _fases: Array = []
var _i := 0
var _jogo: LanceJogo
var _tela := "fases"
var _zoom: Node2D
var _mundo: Node2D
var _desenho: CamadaMundo
var _hud: CamadaHud
var _tam := Vector2(1080, 1920)
var _t := 0.0

var _traco := PackedVector2Array()
var _traco_velho := PackedVector2Array()
var _t_velho := 0.0
var _cor_velho := Color.WHITE
var _desenhando := false
var _t_traco := 0.0
var _previsto := {}
var _rastro: Array[Vector2] = []
var _lenta := 1.0
var _dica := -1.0
var _primeiro_toque := true
var _flash := 0.0

var _botoes: Array[Dictionary] = []
var _apertado := ""
var _rotulos: Array[Node] = []
var _fim_t := 0.0
var _fim_estrelas: Array[bool] = []
var _fim_pop := 0
var _premio := {}
var _cores_nos: Array[Color] = []
var _cores_eles: Array[Color] = []
var _tufos: Array[Vector4] = []
var _casas: Array[Dictionary] = []

var _peneira := false
var _p_bola := 0
var _p_pontos := 0
var _p_melhor := 0
var _p_gols := 0
var _p_pneus := 0
var _p_marcas: Array[int] = []
var _p_premios := {"normal": 1, "bom": 2, "craque": 3}
var _p_lim: Array = [4, 10]
var _p_mundo := 1
var _p_tentativas := 0
var _pneu_bal := 0.0

var _captura := ""
var _t_renda := 0.0
var _vazamentos := 0


class CamadaMundo:
	extends Node2D
	var dono: LanceTela

	func _draw() -> void:
		dono._desenhar_mundo(self)


class CamadaHud:
	extends Node2D
	var dono: LanceTela

	func _draw() -> void:
		dono._desenhar_hud(self)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--captura="):
			_captura = a.trim_prefix("--captura=")
		if a == "--peneira":
			_peneira = true
			pedido_peneira = {"mundo": 1, "premios": {"normal": 1, "bom": 3, "craque": 5}}
	if _captura != "":
		Estado.novo_jogo()
	if not pedido_peneira.is_empty():
		_peneira = true
	if _peneira:
		_preparar_peneira()
	else:
		_fases = LanceJogo.carregar_fases()
		Estado.conferir_desafio()
		_fases.append(LanceJogo.desafio_do_dia(Estado.hoje()))
	_zoom = Node2D.new()
	add_child(_zoom)
	_mundo = Node2D.new()
	_zoom.add_child(_mundo)
	_desenho = CamadaMundo.new()
	_desenho.dono = self
	_mundo.add_child(_desenho)
	_hud = CamadaHud.new()
	_hud.dono = self
	add_child(_hud)
	Juice.alvo_tremor = _mundo
	_montar_cenario()
	_cores_time()
	get_viewport().size_changed.connect(_relayout)
	_relayout()
	if _peneira:
		_carregar_fase(0)
		_abrir_peneira_intro()
		if _captura != "":
			_rodar_captura_peneira.call_deferred()
		return
	_i = _primeira_sem_tres()
	_carregar_fase(_i)
	_abrir_fases()
	if _captura != "":
		_rodar_captura.call_deferred()


func _relayout() -> void:
	_tam = get_viewport_rect().size
	LanceFisica.cx = _tam.x * 0.5
	LanceFisica.oy = maxf(0.0, (_tam.y - 1920.0) * 0.5)
	Juice.base_mudou(Vector2.ZERO)
	match _tela:
		"fases":
			_abrir_fases()
		"intro":
			_abrir_intro()
		"jogo":
			_montar_jogo_ui()
		"fim":
			_montar_fim_ui()
		"p_intro":
			_abrir_peneira_intro()
		"p_fim":
			_montar_peneira_fim_ui()


func _primeira_sem_tres() -> int:
	for i in _fases.size():
		if int(Estado.lances.get(String(_fases[i]["id"]), 0)) < 3 and _liberada(i):
			return i
	return 0


func _liberada(i: int) -> bool:
	if i <= 0:
		return true
	if String(_fases[i]["id"]) == "dia":
		return int(Estado.lances.get(String(_fases[0]["id"]), 0)) > 0
	return int(Estado.lances.get(String(_fases[i - 1]["id"]), 0)) > 0


func _cores_time() -> void:
	var mt: Dictionary = Estado.meu_time
	var c1 := Color(String(mt.get("cor1", "#1f6b3a")))
	var c2 := Color(String(mt.get("cor2", "#ffffff")))
	_cores_nos = [c1, c2]


func _carregar_fase(i: int) -> void:
	_i = clampi(i, 0, _fases.size() - 1)
	_jogo = LanceJogo.new(_fases[_i])
	var cores: Array = _fases[_i].get("cores", ["#d63a2f", "#ffffff"])
	_cores_eles = [Color(String(cores[0])), Color(String(cores[1]))]
	_rastro.clear()
	_traco = PackedVector2Array()
	_traco_velho = PackedVector2Array()
	_lenta = 1.0
	_dica = -1.0
	_zoom.scale = Vector2.ONE
	_zoom.position = Vector2.ZERO


## Morro com casinhas atrás do muro e os tufos de grama do terrão. Sorteio fixo.
func _montar_cenario() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	_tufos.clear()
	for k in 70:
		var x := r.randf_range(-16.0, 16.0)
		var z := r.randf_range(-3.5, 30.0)
		# o meio do campo é careca de tanto jogo
		if absf(x) < 5.0 and z > 1.0 and z < 22.0 and r.randf() < 0.8:
			continue
		_tufos.append(Vector4(x, z, r.randf_range(0.5, 1.8), r.randf_range(0.3, 0.9)))
	_casas.clear()
	var cores := [Color("#e8b04a"), Color("#d9674c"), Color("#5d9bd6"), Color("#9bc46a"), Color("#e7e0d0"),
		Color("#c46aa0"), Color("#f08a3c"), Color("#7fc7c0")]
	var x0 := -40.0
	while x0 < 1120.0:
		var w := r.randf_range(90.0, 170.0)
		var h := r.randf_range(70.0, 160.0)
		_casas.append({"x": x0, "w": w, "h": h, "cor": cores[r.randi() % cores.size()], "andar": r.randf() < 0.5,
			"caixa": r.randf() < 0.3, "varal": r.randf() < 0.25, "jan": r.randi_range(1, 3)})
		x0 += w - r.randf_range(0.0, 20.0)


# ------------------------------------------------------------------ telas

func _limpar_ui() -> void:
	for l in _rotulos:
		if is_instance_valid(l):
			l.queue_free()
	_rotulos.clear()
	_botoes.clear()
	_apertado = ""


func _rotulo(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, larg: float,
		ancora: Texto.Ancora = Texto.Ancora.MEIO, contorno: int = 10) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, ancora, contorno, Texto.TINTA, larg)
	_hud.add_child(l)
	_rotulos.append(l)
	return l


func _botao(id: String, r: Rect2, texto: String, cor: Color, tam: int = 56) -> void:
	_botoes.append({"id": id, "r": r, "cor": cor})
	var l := _rotulo(texto, Texto.LUCKIEST, tam, Color.WHITE, Vector2(r.get_center().x, r.get_center().y + tam * 0.36),
		r.size.x - 30.0, Texto.Ancora.MEIO, 10)
	l.set_meta("botao", id)


func _abrir_fases() -> void:
	_tela = "fases"
	_limpar_ui()
	var cx := _tam.x * 0.5
	_rotulo("RACHA DA VÁRZEA", Texto.LUCKIEST, 92, AMARELO, Vector2(cx, 200), 980.0, Texto.Ancora.MEIO, 18)
	_rotulo("Escolhe o lance. Cada um vale até 3 estrelas.", Texto.KALAM, 40, Texto.CREME, Vector2(cx, 275), 960.0, Texto.Ancora.MEIO, 8)
	var y0 := 320.0
	var passo := minf(250.0, (_tam.y - y0 - 220.0) / maxf(1, _fases.size()))
	for i in _fases.size():
		var f: Dictionary = _fases[i]
		var r := Rect2(cx - 450, y0 + i * passo, 900, passo - 26)
		var livre := _liberada(i)
		var dia := String(f["id"]) == "dia"
		var fundo := Color("#14385e") if dia else Color("#2c1a10")
		_botoes.append({"id": "fase_%d" % i, "r": r, "cor": fundo if livre else Color("#3a3430"), "fase": i, "livre": livre})
		if dia:
			_rotulo("HOJE", Texto.LUCKIEST, 40, AMARELO if livre else Color("#8c8279"), Vector2(r.position.x + 80, r.get_center().y + 14), 120.0)
		else:
			_rotulo("%d" % (i + 1), Texto.LUCKIEST, 76, AMARELO if livre else Color("#8c8279"), Vector2(r.position.x + 80, r.get_center().y + 28), 120.0)
		_rotulo(String(f["nome"]), Texto.LUCKIEST, 50, Color.WHITE if livre else Color("#a69b90"),
			Vector2(r.position.x + 150, r.get_center().y - 6), 460.0, Texto.Ancora.INICIO, 8)
		var sub := String(f["objetivo"]["texto"]) if livre else ("Faça o primeiro gol" if dia else "Faça 1 estrela no lance de antes")
		var ls := _rotulo(sub, Texto.KALAM, 32, Texto.CREME if livre else Color("#a69b90"),
			Vector2(r.position.x + 150, r.get_center().y + 44), 460.0, Texto.Ancora.INICIO, 6)
		ls.set_meta("sub", true)
	_botao("sair", Rect2(cx - 220, _tam.y - 190, 440, 120), "VOLTAR AO CAMPO", Color("#6b4a32"), 44)


func _abrir_intro() -> void:
	_tela = "intro"
	_limpar_ui()
	var f: Dictionary = _fases[_i]
	var cx := _tam.x * 0.5
	var topo := _tam.y * 0.5 - 430.0
	_rotulo("LANCE %d" % (_i + 1) if String(f["id"]) != "dia" else "LANCE NOVO TODO DIA", Texto.LUCKIEST, 56, AMARELO, Vector2(cx, topo + 110), 800.0, Texto.Ancora.MEIO, 10)
	_rotulo(String(f["nome"]), Texto.LUCKIEST, 84, Color.WHITE, Vector2(cx, topo + 210), 820.0, Texto.Ancora.MEIO, 16)
	_rotulo("contra o " + String(f.get("rival", "time do bairro")), Texto.KALAM, 40, Texto.CREME, Vector2(cx, topo + 275), 820.0, Texto.Ancora.MEIO, 6)
	var metas := _metas()
	for k in 3:
		_rotulo(metas[k], Texto.ANTON, 44, Color.WHITE, Vector2(cx - 270, topo + 410 + k * 92), 640.0, Texto.Ancora.INICIO, 8)
	var fala := _rotulo("Seu Zé: \"" + String(f.get("fala", "")) + "\"", Texto.KALAM, 36, AMARELO,
		Vector2(cx, topo + 690), 780.0, Texto.Ancora.MEIO, 6)
	Texto.quebrar(fala, 110.0, 780.0)
	fala.position.y = topo + 650
	_botao("jogar", Rect2(cx - 260, topo + 790, 520, 140), "BORA!", Color("#2f9e44"), 72)
	_botao("fases", Rect2(cx - 160, topo + 950, 320, 96), "LANCES", Color("#6b4a32"), 40)


func _metas() -> Array[String]:
	var f: Dictionary = _fases[_i]
	return ["Faz o gol", String(f["objetivo"]["texto"]), "Gol bonito: 2 lances de estilo"]


func _comecar() -> void:
	_carregar_fase(_i)
	_tela = "jogo"
	_primeiro_toque = true
	_dica = 0.0 if int(Estado.lances.get(String(_fases[_i]["id"]), 0)) == 0 else -1.0
	_montar_jogo_ui()
	Juice.som("apito")


func _montar_jogo_ui() -> void:
	_limpar_ui()
	var f: Dictionary = _fases[_i]
	if _peneira:
		_botao("parar", Rect2(24, 36, 170, 104), "PARAR", Color("#6b4a32"), 40)
		_rotulo("BOLA %d DE %d" % [_p_bola + 1, _fases.size()], Texto.LUCKIEST, 50, Color.WHITE, Vector2(_tam.x * 0.5, 96), 520.0, Texto.Ancora.MEIO, 12)
		_rotulo(String(f["nome"]), Texto.KALAM, 34, AMARELO, Vector2(_tam.x * 0.5, 150), 520.0, Texto.Ancora.MEIO, 8)
		_rotulo("%d" % _p_pontos, Texto.LUCKIEST, 64, AMARELO, Vector2(_tam.x - 104, 108), 150.0, Texto.Ancora.MEIO, 12)
		_rotulo("PONTOS", Texto.KALAM, 26, Texto.CREME, Vector2(_tam.x - 104, 146), 150.0, Texto.Ancora.MEIO, 6)
		var barra := _barra_peneira()
		for k in 2:
			var x := barra.position.x + barra.size.x * float(_p_lim[k]) / float(_p_teto())
			_rotulo("BOM" if k == 0 else "CRAQUE", Texto.LUCKIEST, 26, VERDE if k == 0 else AMARELO, Vector2(x, barra.end.y + 40), 200.0, Texto.Ancora.MEIO, 6)
		if _p_bola == 0 and _p_tentativas == 0 and Estado.contagem.get("peneira_lance", 0) == 0:
			var l := _rotulo("Desenha da bola até o pneu", Texto.LUCKIEST, 44, Color.WHITE,
				Vector2(_tam.x * 0.5, _tam.y - 70), 1000.0, Texto.Ancora.MEIO, 12)
			l.set_meta("ajuda", true)
		return
	_botao("sair_jogo", Rect2(24, 36, 150, 104), "SAIR", Color("#6b4a32"), 40)
	_botao("dica", Rect2(_tam.x - 174, 36, 150, 104), "DICA", Color("#2f6fb0"), 40)
	_rotulo(String(f["nome"]), Texto.LUCKIEST, 50, Color.WHITE, Vector2(_tam.x * 0.5, 96), 560.0, Texto.Ancora.MEIO, 12)
	_rotulo(String(f["objetivo"]["texto"]), Texto.KALAM, 34, AMARELO, Vector2(_tam.x * 0.5, 150), 600.0, Texto.Ancora.MEIO, 8)
	if _primeiro_toque and int(Estado.lances.get(String(f["id"]), 0)) == 0:
		var l := _rotulo("Desenha com o dedo, saindo da bola", Texto.LUCKIEST, 44, Color.WHITE,
			Vector2(_tam.x * 0.5, _tam.y - 70), 1000.0, Texto.Ancora.MEIO, 12)
		l.set_meta("ajuda", true)


func _mostrar_fim() -> void:
	_tela = "fim"
	_fim_t = 0.0
	_fim_pop = 0
	_fim_estrelas = _jogo.estrelas()
	_premio = Estado.registrar_lance(String(_fases[_i]["id"]), _jogo.quantas_estrelas())
	if _captura == "":
		Estado.salvar()
	Juice.som("vitoria" if _jogo.resultado == "gol" else "derrota")
	_montar_fim_ui()


func _montar_fim_ui() -> void:
	_limpar_ui()
	var cx := _tam.x * 0.5
	var topo := _tam.y * 0.5 - 420.0
	var gol := _jogo.resultado == "gol"
	var titulo := "GOLAÇO!" if _jogo.quantas_estrelas() == 3 else ("GOL!" if gol else _frase_erro())
	_rotulo(titulo, Texto.LUCKIEST, 110 if gol else 80, AMARELO if gol else Color.WHITE, Vector2(cx, topo + 150), 840.0, Texto.Ancora.MEIO, 18)
	var metas := _metas()
	for k in 3:
		var l := _rotulo(metas[k], Texto.KALAM, 34, Texto.CREME if _fim_estrelas[k] else Color("#a69b90"),
			Vector2(cx - 250, topo + 470 + k * 62), 620.0, Texto.Ancora.INICIO, 6)
		l.set_meta("meta", k)
	if gol:
		var linha := "+%s de cachê" % Economia.curto(float(_premio.get("moedas", 0.0)))
		if int(_premio.get("figurinhas", 0)) > 0:
			linha += "   +%d figurinhas" % int(_premio["figurinhas"])
		_rotulo(linha, Texto.ANTON, 44, VERDE, Vector2(cx, topo + 700), 820.0, Texto.Ancora.MEIO, 8)
	else:
		_rotulo("Tenta de novo, o racha não acaba nunca.", Texto.KALAM, 38, Texto.CREME, Vector2(cx, topo + 700), 820.0, Texto.Ancora.MEIO, 6)
	var tem_prox := gol and _i < _fases.size() - 1
	if tem_prox:
		_botao("denovo", Rect2(cx - 420, topo + 760, 400, 130), "DE NOVO", Color("#6b4a32"), 52)
		_botao("proximo", Rect2(cx + 20, topo + 760, 400, 130), "PRÓXIMO", Color("#2f9e44"), 52)
	else:
		_botao("denovo", Rect2(cx - 260, topo + 760, 520, 130), "DE NOVO", Color("#2f9e44"), 56)
	_botao("fases", Rect2(cx - 160, topo + 910, 320, 92), "LANCES", Color("#4a3426"), 38)


func _frase_erro() -> String:
	match _jogo.resultado:
		"defesa":
			return "O GOLEIRO PEGOU"
		"trave":
			return "NA TRAVE!"
		"cortou":
			return "CORTARAM O PASSE"
		"roubou":
			return "ROUBARAM A BOLA"
	return "PRA FORA!"


# ------------------------------------------------------------------ peneira do olheiro

## Sorteia as 5 bolas e lê os prêmios. Na captura o sorteio é fixo.
func _preparar_peneira() -> void:
	var cfg: Dictionary = GameData.bal("peneira_lance", {})
	_p_lim = cfg.get("limiares", [4, 10])
	_p_mundo = int(pedido_peneira.get("mundo", 1))
	var pr: Dictionary = pedido_peneira.get("premios", {})
	if pr.is_empty():
		pr = Estado.premios_peneira(maxi(1, _p_mundo), GameData.bal("embaixadinha", {}))
	_p_premios = {"normal": int(pr.get("normal", 1)), "bom": int(pr.get("bom", 2)), "craque": int(pr.get("craque", 3))}
	var rng := RandomNumberGenerator.new()
	if _captura != "":
		rng.seed = 77
	else:
		rng.randomize()
	_fases.clear()
	for k in int(cfg.get("bolas", 5)):
		_fases.append(LanceJogo.bola_peneira(k, rng, _p_mundo))
	_p_bola = 0
	_p_pontos = 0
	_p_gols = 0
	_p_pneus = 0
	_p_marcas.clear()


## A barra de pontos vai até um pouco depois do craque.
func _p_teto() -> int:
	return maxi(int(_p_lim[1]) + 3, int(_p_lim[1] * 1.3))


func _barra_peneira() -> Rect2:
	return Rect2(_tam.x * 0.5 - 330, 200, 660, 30)


func _faixa_peneira(pts: int) -> String:
	if pts >= int(_p_lim[1]):
		return "craque"
	if pts >= int(_p_lim[0]):
		return "bom"
	return "normal"


func _nome_tier(tier: int) -> String:
	var jog := GameData.jogador_por_tier(tier)
	return GameData.nome_exibido(jog) if not jog.is_empty() else "nível %d" % tier


func _abrir_peneira_intro() -> void:
	_tela = "p_intro"
	_limpar_ui()
	var cx := _tam.x * 0.5
	var topo := _tam.y * 0.5 - 470.0
	_rotulo("PENEIRA DO OLHEIRO", Texto.LUCKIEST, 76, AMARELO, Vector2(cx, topo + 120), 840.0, Texto.Ancora.MEIO, 16)
	_rotulo("%d bolas. O olheiro anota tudo na prancheta." % _fases.size(), Texto.KALAM, 38, Texto.CREME, Vector2(cx, topo + 190), 820.0, Texto.Ancora.MEIO, 6)
	var regras := ["Gol vale 1 ponto", "Dentro do pneu vale mais 2", "Curva, ângulo ou cobertura: mais 1"]
	for k in regras.size():
		var l := _rotulo(regras[k], Texto.KALAM, 36, Color.WHITE, Vector2(cx - 330, topo + 290 + k * 62), 700.0, Texto.Ancora.INICIO, 6)
		l.set_meta("regra", k)
	var linhas := [["normal", "Até %d pontos" % (int(_p_lim[0]) - 1)], ["bom", "%d pontos" % int(_p_lim[0])], ["craque", "%d pontos" % int(_p_lim[1])]]
	for k in 3:
		var fx: String = linhas[k][0]
		var y := topo + 500 + k * 104
		_rotulo(String({"normal": "PASSOU", "bom": "BOM DE BOLA", "craque": "CRAQUE"}[fx]), Texto.LUCKIEST, 40,
			Color.WHITE, Vector2(cx - 370, y + 44), 330.0, Texto.Ancora.INICIO, 8)
		_rotulo(String(linhas[k][1]), Texto.KALAM, 28, Texto.CREME, Vector2(cx - 370, y + 80), 330.0, Texto.Ancora.INICIO, 6)
		_rotulo(_nome_tier(int(_p_premios[fx])), Texto.LUCKIEST, 42, Color.WHITE, Vector2(cx + 370, y + 62), 380.0, Texto.Ancora.FIM, 8)
	_botao("p_comecar", Rect2(cx - 260, topo + 880, 520, 140), "BORA!", Color("#2f9e44"), 72)


func _comecar_peneira() -> void:
	_i = 0
	_p_bola = 0
	_carregar_fase(0)
	_tela = "jogo"
	_primeiro_toque = true
	_montar_jogo_ui()
	Juice.som("apito")


## A bola acabou: soma os pontos, comemora as faixas e passa para a próxima.
func _fim_bola_peneira() -> void:
	var pts := _jogo.pontos_peneira()
	var antes := _p_pontos
	_p_marcas.append(pts)
	_p_pontos += pts
	if _jogo.resultado == "gol":
		_p_gols += 1
	if "pneu" in _jogo.estilos:
		_p_pneus += 1
	var b := _barra_peneira()
	if pts > 0:
		Juice.som("acerto", 1.0 + pts * 0.08)
		_popup("+%d" % pts, Vector2(_tam.x - 104, 300), 90, VERDE, 0.5)
	for k in 2:
		var lim := int(_p_lim[k])
		if antes < lim and _p_pontos >= lim:
			var x := b.position.x + b.size.x * float(lim) / float(_p_teto())
			Juice.som("vitoria")
			Juice.vibrar(80, 0.9)
			Faiscas.soltar(_hud, Vector2(x, b.get_center().y), Faiscas.Tipo.CONFETE, 30, 1.2)
			_popup("BOM DE BOLA!" if k == 0 else "CRAQUE!", Vector2(_tam.x * 0.5, 420), 96, VERDE if k == 0 else AMARELO, 1.0)
	_p_bola += 1
	if _p_bola >= _fases.size():
		_mostrar_peneira_fim()
		return
	_i = _p_bola
	_carregar_fase(_i)
	_montar_jogo_ui()
	Juice.som("apito", 1.2)


func _mostrar_peneira_fim() -> void:
	_tela = "p_fim"
	_fim_t = 0.0
	_fim_pop = 0
	_p_melhor = maxi(_p_melhor, _p_pontos)
	var faixa := _faixa_peneira(_p_melhor)
	Estado.contar("peneira_lance")
	Estado.contar("peneira_gols", _p_gols)
	if _p_pontos > int(Estado.contagem.get("peneira_recorde", 0)):
		Estado.contagem["peneira_recorde"] = _p_pontos
	Juice.som("vitoria" if faixa != "normal" else "apito")
	if faixa == "craque":
		for k in 3:
			Faiscas.soltar(_hud, Vector2(_tam.x * (0.25 + k * 0.25), _tam.y * 0.5 - 380), Faiscas.Tipo.CONFETE, 26, 1.3)
	_montar_peneira_fim_ui()


func _montar_peneira_fim_ui() -> void:
	_limpar_ui()
	var cx := _tam.x * 0.5
	var topo := _tam.y * 0.5 - 470.0
	var faixa := _faixa_peneira(_p_melhor)
	var tier := int(_p_premios[faixa])
	_rotulo(String(NOME_FAIXA[faixa]), Texto.LUCKIEST, 92 if faixa != "normal" else 70, AMARELO if faixa == "craque" else (VERDE if faixa == "bom" else Color.WHITE),
		Vector2(cx, topo + 140), 840.0, Texto.Ancora.MEIO, 18)
	var linha := "%d pontos   |   %d gol%s, %d no pneu" % [_p_pontos, _p_gols, "" if _p_gols == 1 else "s", _p_pneus]
	if _p_tentativas > 0 and _p_melhor > _p_pontos:
		linha = "Vale a melhor: %d pontos" % _p_melhor
	_rotulo(linha, Texto.KALAM, 38, Texto.CREME, Vector2(cx, topo + 215), 820.0, Texto.Ancora.MEIO, 6)
	_rotulo("O olheiro leva pro seu time:", Texto.KALAM, 38, Texto.CREME, Vector2(cx, topo + 470), 820.0, Texto.Ancora.MEIO, 6)
	_rotulo(_nome_tier(tier), Texto.LUCKIEST, 64, Color.WHITE, Vector2(cx, topo + 555), 820.0, Texto.Ancora.MEIO, 12)
	_rotulo("nível %d" % tier, Texto.BOWLBY, 36, Color(1, 1, 1, 0.75), Vector2(cx, topo + 610), 400.0, Texto.Ancora.MEIO, 6)
	var prox := ""
	if _p_melhor < int(_p_lim[0]):
		prox = "Com %d pontos vinha um bom de bola: %s" % [int(_p_lim[0]), _nome_tier(int(_p_premios["bom"]))]
	elif _p_melhor < int(_p_lim[1]):
		prox = "Com %d pontos vinha um craque: %s" % [int(_p_lim[1]), _nome_tier(int(_p_premios["craque"]))]
	if prox != "":
		_rotulo(prox, Texto.KALAM, 32, AMARELO, Vector2(cx, topo + 680), 820.0, Texto.Ancora.MEIO, 6)
	_botao("p_levar", Rect2(cx - 330, topo + 760, 660, 140), "LEVAR PRO TIME", Color("#2f9e44"), 64)
	var preco := int(GameData.bal("peneira_lance", {}).get("nova_tentativa_figurinhas", 10))
	if faixa != "craque":
		_botao("p_denovo", Rect2(cx - 260, topo + 920, 520, 100), "DE NOVO (%d fig.)" % preco, Color("#2f6fb0"), 40)


func _sair_peneira() -> void:
	var faixa := _faixa_peneira(_p_melhor)
	volta_peneira = pedido_peneira.duplicate()
	volta_peneira["tier"] = int(_p_premios[faixa])
	volta_peneira["faixa"] = faixa
	volta_peneira["pontos"] = _p_melhor
	volta_peneira["gols"] = _p_gols
	pedido_peneira = {}
	if _captura != "":
		return
	Estado.salvar()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


# ------------------------------------------------------------------ dedo

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		if st.index != 0:
			return
		if st.pressed:
			_tocar(st.position)
		else:
			_soltar(st.position)
	elif ev is InputEventScreenDrag:
		var sd := ev as InputEventScreenDrag
		if sd.index == 0:
			_arrastar(sd.position)


func _botao_em(p: Vector2) -> Dictionary:
	for b in _botoes:
		if (b["r"] as Rect2).has_point(p):
			return b
	return {}


func _tocar(p: Vector2) -> void:
	var b := _botao_em(p)
	if not b.is_empty():
		_apertado = String(b["id"])
		Juice.som("toque")
		Juice.vibrar(10, 0.2)
		return
	if _tela != "jogo" or _jogo.estado != LanceJogo.Fase.MIRANDO:
		return
	var na_bola := LanceFisica.tela(_jogo.bola)
	if p.distance_to(na_bola) > 240.0:
		return
	_desenhando = true
	_t_traco = 0.0
	_traco = PackedVector2Array([na_bola])
	_dica = -1.0
	if _primeiro_toque:
		_primeiro_toque = false
		for l in _rotulos:
			if is_instance_valid(l) and l.has_meta("ajuda"):
				var tw := create_tween()
				tw.tween_property(l, "modulate:a", 0.0, 0.3)


func _arrastar(p: Vector2) -> void:
	if not _desenhando:
		return
	if _traco.size() < 160 and p.distance_to(_traco[_traco.size() - 1]) > 12.0:
		_traco.append(p)


func _soltar(p: Vector2) -> void:
	if _apertado != "":
		var b := _botao_em(p)
		var id := _apertado
		_apertado = ""
		if not b.is_empty() and String(b["id"]) == id:
			_acionar(id, b)
		return
	if not _desenhando:
		return
	_desenhando = false
	_arrastar(p)
	_lancar(_traco, _t_traco)


func _lancar(traco: PackedVector2Array, segundos: float) -> String:
	var prev := _jogo.prever(traco)
	var tp := _jogo.soltar(traco, segundos)
	_traco_velho = traco
	_t_velho = 0.0
	_cor_velho = _cor_do(String(prev.get("tipo", "")))
	_traco = PackedVector2Array()
	_previsto = {}
	if tp == "":
		_popup("Desenha mais comprido!", LanceFisica.tela(_jogo.bola) + Vector2(0, -260), 44, Color.WHITE, 1.0)
	return tp


func _acionar(id: String, b: Dictionary) -> void:
	match id:
		"sair", "sair_jogo":
			_sair()
		"parar":
			_mostrar_peneira_fim()
		"p_comecar":
			_comecar_peneira()
		"p_levar":
			_sair_peneira()
		"p_denovo":
			var preco := int(GameData.bal("peneira_lance", {}).get("nova_tentativa_figurinhas", 10))
			if Estado.gastar_figurinhas(preco):
				_p_tentativas += 1
				_preparar_peneira()
				_comecar_peneira()
			else:
				Juice.som("erro")
				_popup("Faltam figurinhas", (b["r"] as Rect2).get_center() + Vector2(0, -90), 44, Color.WHITE, 1.0)
		"jogar":
			_comecar()
		"fases":
			_carregar_fase(_i)
			_abrir_fases()
		"dica":
			if (_fases[_i].get("dica", []) as Array).size() < 2:
				_popup("O desafio do dia não tem dica!", Vector2(_tam.x * 0.5, 320), 44, Color.WHITE, 1.0)
			elif _jogo.toques > 0:
				_popup("A dica é do começo do lance", Vector2(_tam.x * 0.5, 320), 44, Color.WHITE, 1.0)
			else:
				_dica = 0.0
		"denovo":
			_comecar()
		"proximo":
			_i = mini(_i + 1, _fases.size() - 1)
			_carregar_fase(_i)
			_abrir_intro()
		_:
			if id.begins_with("fase_"):
				if not bool(b.get("livre", false)):
					Juice.som("erro")
					_popup("Faz 1 estrela no lance de antes", (b["r"] as Rect2).get_center(), 40, Color.WHITE, 1.2)
					return
				_carregar_fase(int(b["fase"]))
				_abrir_intro()


func _sair() -> void:
	if _captura != "":
		return
	Estado.salvar()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


# ------------------------------------------------------------------ tempo

func _process(delta: float) -> void:
	_t += delta
	# o campo continua rendendo enquanto você joga o racha
	_t_renda += delta
	if _t_renda >= 1.0 and _captura == "":
		Estado.ganhar(Estado.producao_total() * _t_renda)
		_t_renda = 0.0
	_t_velho += delta
	_flash = maxf(0.0, _flash - delta * 3.0)
	_pneu_bal = maxf(0.0, _pneu_bal - delta * 0.5)
	if _dica >= 0.0:
		_dica += delta
	if _desenhando:
		_t_traco += delta
		if _traco.size() >= 2:
			_previsto = _jogo.prever(_traco)
	if _tela in ["jogo", "fim"]:
		_passar_jogo(delta)
	elif _tela == "fim":
		pass
	if _tela == "fim":
		_fim_t += delta
		_estourar_estrelas()
	elif _tela == "p_fim":
		_fim_t += delta
		_estourar_marcas()
	_desenho.queue_redraw()
	_hud.queue_redraw()


func _passar_jogo(delta: float) -> void:
	var quer := 1.0
	var j := _jogo
	if j.estado == LanceJogo.Fase.BOLA and j.tipo == "chute" and bool(j.cruz.get("cruza", false)):
		var falta := (float(j.cruz["s"]) - j.s) / maxf(1.0, j.vel)
		if falta < 0.3 and LanceFisica.na_linha(float(j.cruz["x"]), float(j.cruz["y"])) != "fora":
			quer = 0.25
	elif j.estado == LanceJogo.Fase.FIM and j.t_fim < 0.25 and j.resultado in ["gol", "defesa", "trave"]:
		quer = 0.3
	_lenta = move_toward(_lenta, quer, delta * 7.0)
	var dt := delta * _lenta
	while dt > 0.0:
		var pedaco := minf(dt, 1.0 / 120.0)
		j.passo(pedaco)
		dt -= pedaco
	for e in j.tirar_eventos():
		_evento(e)
	if j.estado == LanceJogo.Fase.BOLA or (j.estado == LanceJogo.Fase.FIM and j.t_fim < 1.2):
		_rastro.append(_centro_bola())
		if _rastro.size() > 14:
			_rastro.pop_front()
	elif not _rastro.is_empty():
		_rastro.pop_front()
	# zoom de leve no gol quando o tempo fica lento
	var z := 1.0 + (1.0 - _lenta) * 0.1
	var pivo := LanceFisica.tela(Vector3(0, 1.4, 0))
	_zoom.scale = Vector2(z, z)
	_zoom.position = pivo - pivo * z
	if _tela == "jogo" and _peneira and j.estado == LanceJogo.Fase.FIM and j.t_fim > (1.5 if j.resultado == "gol" else 1.0):
		_fim_bola_peneira()
	elif _tela == "jogo" and j.estado == LanceJogo.Fase.FIM and j.t_fim > (1.9 if j.resultado == "gol" else 1.3):
		_mostrar_fim()


func _centro_bola() -> Vector2:
	var b := _jogo.bola
	return LanceFisica.tela(b + Vector3(0, 0.17, 0))


func _evento(e: Dictionary) -> void:
	var pos := LanceFisica.tela(e.get("pos", Vector3.ZERO) as Vector3)
	match String(e["tipo"]):
		"chute":
			Juice.som("chute")
			Juice.vibrar(25, 0.5)
			Juice.tremer(0.12)
			Faiscas.soltar(_mundo, pos, Faiscas.Tipo.CAL, 10, 0.8, Color("#e7c9a0"))
		"passe":
			Juice.som("passe", 0.9 if bool(e.get("alto", false)) else 1.05)
			Juice.vibrar(15, 0.3)
			if bool(e.get("alto", false)):
				_popup("POR CIMA!", pos + Vector2(0, -230), 46, Color.WHITE, 0.8)
		"conduzir":
			Juice.som("toque_bola")
		"dominio":
			Juice.som("toque_bola", 1.1)
			Faiscas.soltar(_mundo, pos, Faiscas.Tipo.CAL, 6, 0.5, Color("#e7c9a0"))
		"poca":
			Juice.som("bolha", 0.8)
			Faiscas.soltar(_mundo, pos, Faiscas.Tipo.CAL, 14, 1.0, Color("#9fd4ff"))
			_popup("POÇA!", pos + Vector2(0, -150), 46, Color("#9fd4ff"), 0.9)
		"corte":
			Juice.som("defesa")
			Juice.tremer(0.35)
			Juice.vibrar(40, 0.6)
			Faiscas.soltar(_mundo, pos, Faiscas.Tipo.ESTRELAS, 14, 1.0)
			_popup("ROUBOU!" if _jogo.resultado == "roubou" else "CORTOU!", pos + Vector2(0, -230), 80, VERMELHO, 1.2)
		"chapeu", "drible":
			Juice.som("acerto", 1.2)
			Faiscas.soltar(_mundo, pos, Faiscas.Tipo.ESTRELAS, 12, 0.9)
			_popup(String(NOMES_ESTILO[e["tipo"]]), pos + Vector2(0, -200), 60, AMARELO, 1.0)
		"gol":
			Juice.som("rede")
			Juice.som("torcida")
			Juice.tremer(0.8)
			Juice.vibrar(90, 0.9)
			_flash = 0.7
			var topo := LanceFisica.tela(Vector3(0, 3.2, 0))
			for k in 3:
				Faiscas.soltar(_mundo, topo + Vector2((k - 1) * 260.0, 0), Faiscas.Tipo.CONFETE, 26, 1.3)
			_popup("GOOOL!", Vector2(_tam.x * 0.5, LanceFisica.Y_LINHA + LanceFisica.oy + 380), 180, AMARELO, 1.6)
			var atraso := 0.45
			for st in _jogo.estilos:
				_popup_depois(String(NOMES_ESTILO.get(st, st)), atraso)
				atraso += 0.35
		"rede":
			Faiscas.soltar(_mundo, pos, Faiscas.Tipo.FAISCA, 10, 0.8, Color.WHITE)
		"pneu":
			_pneu_bal = 1.0
			Juice.som("acerto", 1.45)
			Juice.som("torcida", 1.1)
			Juice.vibrar(70, 0.9)
			Faiscas.soltar(_mundo, pos, Faiscas.Tipo.ESTRELAS, 22, 1.3)
		"defesa":
			Juice.som("defesa")
			Juice.som("uuh")
			Juice.tremer(0.45)
			Juice.vibrar(50, 0.7)
			Faiscas.soltar(_mundo, pos, Faiscas.Tipo.ESTRELAS, 16, 1.1)
			_popup("DEFENDEU!", pos + Vector2(0, -180), 96, Color.WHITE, 1.3)
		"trave":
			Juice.som("trave")
			Juice.som("uuh")
			Juice.tremer(0.55)
			Juice.vibrar(60, 0.8)
			Faiscas.soltar(_mundo, pos, Faiscas.Tipo.FAISCA, 16, 1.2, Color.WHITE)
			_popup("NA TRAVE!", pos + Vector2(0, -180), 96, Color.WHITE, 1.3)
		"fora":
			Juice.som("uuh")
			_popup("PRA FORA!", Vector2(_tam.x * 0.5, LanceFisica.Y_LINHA + LanceFisica.oy + 200), 96, Color.WHITE, 1.2)
		"quique":
			Juice.som("toque_bola", 0.8, -8.0)


func _popup(texto: String, onde: Vector2, tam: int, cor: Color, dura: float) -> void:
	var l := Texto.rotulo(texto, Texto.LUCKIEST, tam, cor, onde, Texto.Ancora.MEIO, maxi(8, tam / 9), Texto.TINTA, 1000.0)
	l.set_meta("pode_cortar", true)
	l.set_meta("popup", true)
	l.position.x = clampf(l.position.x, -l.size.x * 0.5 + 200.0, _tam.x - l.size.x * 0.5 - 200.0)
	l.position.y = maxf(l.position.y, 210.0)
	_hud.add_child(l)
	l.scale = Vector2(0.2, 0.2)
	l.rotation = randf_range(-0.12, 0.12)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(dura)
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 80.0, 0.35)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.set_parallel(false)
	tw.tween_callback(l.queue_free)


func _popup_depois(texto: String, atraso: float) -> void:
	get_tree().create_timer(atraso).timeout.connect(func() -> void:
		if _tela != "jogo" and _tela != "fim":
			return
		Juice.som("acerto", 1.3)
		_popup(texto, Vector2(_tam.x * 0.5 + randf_range(-120, 120), LanceFisica.Y_LINHA + LanceFisica.oy + 560 + randf_range(-30, 30)),
			64, Color.WHITE, 0.8))


func _estourar_estrelas() -> void:
	while _fim_pop < 3 and _fim_t > 0.35 + _fim_pop * 0.32:
		if _fim_estrelas[_fim_pop]:
			Juice.som("acerto", 1.0 + _fim_pop * 0.15)
			Juice.vibrar(20, 0.4)
			Faiscas.soltar(_hud, _pos_estrela(_fim_pop), Faiscas.Tipo.ESTRELAS, 16, 1.0)
		_fim_pop += 1


## Na prancheta do fim, cada bola aparece com um estalo.
func _estourar_marcas() -> void:
	while _fim_pop < _p_marcas.size() and _fim_t > 0.2 + _fim_pop * 0.18:
		var pts := _p_marcas[_fim_pop]
		var centro := Vector2(_tam.x * 0.5 + (_fim_pop - (_fases.size() - 1) * 0.5) * 140.0, _tam.y * 0.5 - 470.0 + 340)
		if pts > 0:
			Juice.som("acerto", 0.9 + pts * 0.1)
			Faiscas.soltar(_hud, centro, Faiscas.Tipo.ESTRELAS, 6 + pts * 3, 0.8)
		else:
			Juice.som("toque", 0.8)
		_fim_pop += 1


func _pos_estrela(k: int) -> Vector2:
	var topo := _tam.y * 0.5 - 420.0
	return Vector2(_tam.x * 0.5 + (k - 1) * 230.0, topo + 300.0 - (24.0 if k == 1 else 0.0))


# ------------------------------------------------------------------ desenho do mundo

func _desenhar_mundo(c: CanvasItem) -> void:
	_fundo(c)
	_chao(c)
	_linhas(c)
	_poca(c)
	_rede(c)
	var j := _jogo
	if j.bola.z < 0.0:
		_sombra_bola(c)
		_bola(c)
	_traves(c)
	_aneis(c)
	var lista: Array = []
	lista.append({"z": (j.goleiro["pos"] as Vector3).z, "a": j.goleiro, "k": "goleiro", "i": 0})
	for i in j.zagueiros.size():
		lista.append({"z": (j.zagueiros[i]["pos"] as Vector3).z, "a": j.zagueiros[i], "k": "zagueiro", "i": i})
	for i in j.nos.size():
		lista.append({"z": (j.nos[i]["pos"] as Vector3).z, "a": j.nos[i], "k": "nos", "i": i})
	if j.bola.z >= 0.0:
		lista.append({"z": j.bola.z - 0.05, "k": "bola"})
	if (j.fase.get("pneu", []) as Array).size() >= 3:
		lista.append({"z": 0.02, "k": "pneu"})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["z"]) < float(b["z"]))
	if j.bola.z >= 0.0:
		_sombra_bola(c)
	for it in lista:
		if String(it["k"]) == "bola":
			_desenhar_rastro(c)
			_bola(c)
		elif String(it["k"]) == "pneu":
			_pneu(c)
		else:
			_boneco(c, it["a"], String(it["k"]), int(it["i"]))
	_desenhar_dica(c)
	if _t_velho < 0.5 and _traco_velho.size() >= 2:
		var cv := _cor_velho
		cv.a = 1.0 - _t_velho / 0.5
		_desenhar_traco(c, _traco_velho, cv, "")
	if _desenhando and _traco.size() >= 2:
		var tp := String(_previsto.get("tipo", ""))
		_desenhar_traco(c, _traco, _cor_do(tp), _nome_do(tp))
	if _flash > 0.0:
		c.draw_rect(Rect2(Vector2(-200, -200), _tam + Vector2(400, 400)), Color(1, 1, 1, _flash * 0.6))


func _cor_do(tp: String) -> Color:
	match tp:
		"chute":
			return AMARELO
		"passe":
			return VERDE
	return Color.WHITE


func _nome_do(tp: String) -> String:
	match tp:
		"chute":
			return "CHUTE"
		"passe":
			if LanceFisica.rapidez(_traco, _t_traco) > LanceJogo.RAPIDO_PASSE_ALTO:
				return "PASSE POR CIMA"
			return "PASSE"
		"conduzir":
			return "LEVAR NO PÉ"
	return ""


func _fundo(c: CanvasItem) -> void:
	var muro_base := LanceFisica.tela(Vector3(0, 0, -4)).y
	var muro_topo := LanceFisica.tela(Vector3(0, 2.6, -4)).y
	# céu de fim de tarde
	var ceu := PackedVector2Array([Vector2(0, -200), Vector2(_tam.x, -200), Vector2(_tam.x, muro_topo), Vector2(0, muro_topo)])
	c.draw_polygon(ceu, PackedColorArray([Color("#ff9a5a"), Color("#ff9a5a"), Color("#ffd9a0"), Color("#ffd9a0")]))
	c.draw_circle(Vector2(_tam.x * 0.78, muro_topo - 150), 70, Color("#fff1c4"))
	# o morro com as casinhas
	var base_morro := muro_topo + 6.0
	var escala_x := _tam.x / 1080.0
	for i in _casas.size():
		var k: Dictionary = _casas[i]
		var x := float(k["x"]) * escala_x
		var w := float(k["w"]) * escala_x
		var h := float(k["h"])
		var sobe := 40.0 + 30.0 * sin(x * 0.006 + 1.2)
		var y := base_morro - sobe
		var cor: Color = k["cor"]
		var r := Rect2(x, y - h, w, h + sobe)
		c.draw_rect(r.grow(3.0), Color("#3b2416"))
		c.draw_rect(r, cor)
		c.draw_rect(Rect2(x, y - h, w, 10), cor.darkened(0.25))
		for jn in int(k["jan"]):
			var jx := x + 18 + jn * (w - 40) / maxf(1, int(k["jan"]))
			c.draw_rect(Rect2(jx, y - h + 30, 26, 30), Color("#3b2416"))
			c.draw_rect(Rect2(jx + 3, y - h + 33, 20, 24), Color("#ffe8a8") if (i + jn) % 3 == 0 else Color("#5a7da8"))
		if bool(k["caixa"]):
			c.draw_rect(Rect2(x + w * 0.6, y - h - 34, 40, 34), Color("#3b2416"))
			c.draw_rect(Rect2(x + w * 0.6 + 3, y - h - 31, 34, 28), Color("#3d7fd1"))
		if bool(k["varal"]):
			c.draw_line(Vector2(x + 10, y - h - 6), Vector2(x + w - 10, y - h - 12), Color("#3b2416"), 2.0)
			for p in 3:
				var px := x + 25 + p * (w - 50) / 3.0
				c.draw_rect(Rect2(px, y - h - 8, 18, 22), [Color("#e8402a"), Color("#ffffff"), Color("#2a7bd8")][p])
	# o muro pintado
	c.draw_rect(Rect2(-200, muro_topo, _tam.x + 400, muro_base - muro_topo + 2), Color("#efe6d2"))
	c.draw_rect(Rect2(-200, muro_topo, _tam.x + 400, 8), Color("#cdbf9f"))
	var cx := _tam.x * 0.5
	var altura_muro := muro_base - muro_topo
	_placa(c, Rect2(cx - 470, muro_topo + altura_muro * 0.2, 300, altura_muro * 0.6), Color("#d63a2f"), "BAR DO ZÉ")
	_placa(c, Rect2(cx + 170, muro_topo + altura_muro * 0.2, 300, altura_muro * 0.6), Color("#2a7bd8"), "BORRACHARIA")
	# a torcida sentada no muro
	for i in 22:
		var tx := 20.0 + i * (_tam.x - 40.0) / 21.0 + sin(i * 7.3) * 12.0
		if absf(tx - cx) < 120.0:
			continue
		var pula := 0.0
		if _jogo.resultado == "gol" and _jogo.t_fim < 3.0:
			pula = absf(sin(_t * 12.0 + i)) * 22.0
		var ty := muro_topo - 4 - pula
		var pele := PELES[i % PELES.size()]
		var camisa: Color = [Color("#e8402a"), Color("#ffd23f"), Color("#2f8f3a"), Color("#ffffff"), Color("#2a7bd8")][i % 5]
		c.draw_rect(Rect2(tx - 15, ty - 34, 30, 36), Color("#3b2416"))
		c.draw_rect(Rect2(tx - 12, ty - 31, 24, 32), camisa)
		c.draw_circle(Vector2(tx, ty - 48), 15, Color("#3b2416"))
		c.draw_circle(Vector2(tx, ty - 48), 12, pele)
		if pula > 6.0:
			c.draw_line(Vector2(tx - 12, ty - 30), Vector2(tx - 24, ty - 62), Color("#3b2416"), 6)
			c.draw_line(Vector2(tx + 12, ty - 30), Vector2(tx + 24, ty - 62), Color("#3b2416"), 6)


func _placa(c: CanvasItem, r: Rect2, cor: Color, texto: String) -> void:
	c.draw_rect(r, cor)
	var tam := int(r.size.y * 0.55)
	var w := Texto.MARKER.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	while w > r.size.x - 24.0 and tam > 10:
		tam -= 2
		w = Texto.MARKER.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	c.draw_string(Texto.MARKER, Vector2(r.get_center().x - w * 0.5, r.get_center().y + tam * 0.35), texto,
		HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("#fff3dc"))


func _quad(c: CanvasItem, x0: float, x1: float, z0: float, z1: float, cor: Color) -> void:
	c.draw_polygon(PackedVector2Array([LanceFisica.tela(Vector3(x0, 0, z0)), LanceFisica.tela(Vector3(x1, 0, z0)),
		LanceFisica.tela(Vector3(x1, 0, z1)), LanceFisica.tela(Vector3(x0, 0, z1))]), PackedColorArray([cor]))


func _chao(c: CanvasItem) -> void:
	var y0 := LanceFisica.tela(Vector3(0, 0, -4)).y
	c.draw_rect(Rect2(-200, y0, _tam.x + 400, _tam.y - y0 + 400), TERRA)
	var z := -4.0
	var k := 0
	while z < 31.0:
		if k % 2 == 1:
			_quad(c, -40, 40, z, z + 2.5, TERRA_ESC)
		z += 2.5
		k += 1
	for tf in _tufos:
		_elipse_chao(c, Vector3(tf.x, 0, tf.y), tf.z, tf.w, GRAMA_ESC)
		_elipse_chao(c, Vector3(tf.x + 0.1, 0, tf.y + 0.05), tf.z * 0.8, tf.w * 0.75, GRAMA)
	# marcas do pé na terra perto do gol
	for i in 8:
		_elipse_chao(c, Vector3(-3.0 + i * 0.9, 0, 1.2 + (i % 3) * 0.7), 0.35, 0.18, TERRA_ESC.darkened(0.08))


func _elipse_chao(c: CanvasItem, centro: Vector3, rx: float, rz: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(LanceFisica.tela(centro + Vector3(cos(a) * rx, 0, sin(a) * rz)))
	c.draw_polygon(pts, PackedColorArray([cor]))


func _linha3(c: CanvasItem, pts: Array, largura_m: float, cor: Color) -> void:
	for i in range(1, pts.size()):
		var a: Vector3 = pts[i - 1]
		var b: Vector3 = pts[i]
		var w := largura_m * LanceFisica.escala((a.z + b.z) * 0.5)
		c.draw_line(LanceFisica.tela(a), LanceFisica.tela(b), cor, maxf(1.5, w), true)


func _reta(a: Vector3, b: Vector3, n: int) -> Array:
	var r := []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		# cal de várzea é torta
		p.x += sin(p.z * 1.7 + p.x) * 0.04
		p.z += sin(p.x * 1.3) * 0.04
		r.append(p)
	return r


func _linhas(c: CanvasItem) -> void:
	var w := 0.13
	_linha3(c, _reta(Vector3(-22, 0, 0), Vector3(22, 0, 0), 30), w, CAL)
	var pe := LanceFisica.GOL_MEIA + 4.0
	_linha3(c, _reta(Vector3(-pe, 0, 0), Vector3(-pe, 0, 4.5), 6), w, CAL)
	_linha3(c, _reta(Vector3(-pe, 0, 4.5), Vector3(pe, 0, 4.5), 16), w, CAL)
	_linha3(c, _reta(Vector3(pe, 0, 4.5), Vector3(pe, 0, 0), 6), w, CAL)
	var ga := LanceFisica.GOL_MEIA + 11.0
	_linha3(c, _reta(Vector3(-ga, 0, 0), Vector3(-ga, 0, 14), 12), w, CAL)
	_linha3(c, _reta(Vector3(-ga, 0, 14), Vector3(ga, 0, 14), 30), w, CAL)
	_linha3(c, _reta(Vector3(ga, 0, 14), Vector3(ga, 0, 0), 12), w, CAL)
	var arco := []
	for i in 21:
		var a := lerpf(0.62, PI - 0.62, float(i) / 20.0)
		arco.append(Vector3(cos(a) * 7.0, 0, 9.5 + sin(a) * 7.0))
	_linha3(c, arco, w, CAL)
	_elipse_chao(c, Vector3(0, 0, 9.5), 0.22, 0.22, CAL)


func _poca(c: CanvasItem) -> void:
	var r: Array = _jogo.fase.get("poca", [])
	if r.size() < 4:
		return
	var centro := Vector3((float(r[0]) + float(r[2])) * 0.5, 0, (float(r[1]) + float(r[3])) * 0.5)
	var rx := (float(r[2]) - float(r[0])) * 0.5
	var rz := (float(r[3]) - float(r[1])) * 0.5
	_elipse_chao(c, centro, rx + 0.25, rz + 0.25, TERRA_ESC.darkened(0.25))
	_elipse_chao(c, centro, rx, rz, Color("#6c8fa8"))
	_elipse_chao(c, centro + Vector3(-rx * 0.3, 0, -rz * 0.2), rx * 0.45, rz * 0.3, Color("#a9cde0"))
	var brilho := 0.5 + 0.5 * sin(_t * 2.0)
	_elipse_chao(c, centro + Vector3(rx * 0.2, 0, rz * 0.25), rx * 0.18, rz * 0.12, Color(1, 1, 1, 0.3 + 0.3 * brilho))


func _rede_ponto(x: float, y: float) -> Vector3:
	var j := _jogo
	var z := -LanceFisica.FUNDO_REDE
	if j.rede_forca > 0.0:
		var d := Vector2(x, y).distance_squared_to(j.rede)
		z -= 1.1 * j.rede_forca * exp(-d / 0.9) * (0.6 + 0.4 * sin(j.rede_forca * 18.0))
	return Vector3(x, y * 0.92, z)


func _rede(c: CanvasItem) -> void:
	var cor := Color(1, 1, 1, 0.42)
	var m := LanceFisica.GOL_MEIA
	var h := LanceFisica.GOL_ALT
	# fundo
	var x := -m
	while x <= m + 0.01:
		var pts := []
		var y := 0.0
		while y <= h + 0.01:
			pts.append(_rede_ponto(x, y))
			y += 0.3
		_linha3(c, pts, 0.025, cor)
		x += 0.45
	var y2 := 0.0
	while y2 <= h + 0.01:
		var pts2 := []
		var x2 := -m
		while x2 <= m + 0.01:
			pts2.append(_rede_ponto(x2, y2))
			x2 += 0.3
		_linha3(c, pts2, 0.025, cor)
		y2 += 0.45
	# lados e teto
	for lado in [-1.0, 1.0]:
		var zz := 0.0
		while zz >= -LanceFisica.FUNDO_REDE - 0.01:
			_linha3(c, [Vector3(lado * m, 0, zz), Vector3(lado * m, h - (h * 0.08) * (-zz / LanceFisica.FUNDO_REDE), zz)], 0.025, cor)
			zz -= 0.4
	var xt := -m
	while xt <= m + 0.01:
		_linha3(c, [Vector3(xt, h, 0), _rede_ponto(xt, h)], 0.025, cor)
		xt += 0.45
	# trave de trás, fininha
	var tras := Color("#d8d2c4")
	_linha3(c, [_rede_ponto(-m, 0), _rede_ponto(-m, h)], 0.07, tras)
	_linha3(c, [_rede_ponto(m, 0), _rede_ponto(m, h)], 0.07, tras)


func _traves(c: CanvasItem) -> void:
	var m := LanceFisica.GOL_MEIA
	var h := LanceFisica.GOL_ALT
	var w := LanceFisica.TRAVE * 2.0
	var sombra := Color(0.2, 0.1, 0.05, 0.25)
	_linha3(c, [Vector3(-m, 0, 0.05), Vector3(-m + 0.6, 0, 0.9)], 0.3, sombra)
	_linha3(c, [Vector3(m, 0, 0.05), Vector3(m + 0.6, 0, 0.9)], 0.3, sombra)
	if String(_previsto.get("tipo", "")) == "chute" and _desenhando:
		var a := 0.14 + 0.08 * sin(_t * 8.0)
		c.draw_polygon(PackedVector2Array([LanceFisica.tela(Vector3(-m, 0, 0)), LanceFisica.tela(Vector3(m, 0, 0)),
			LanceFisica.tela(Vector3(m, h, 0)), LanceFisica.tela(Vector3(-m, h, 0))]), PackedColorArray([Color(1, 0.85, 0.2, a)]))
	var contorno := Color("#3b2416")
	for lado in [-1.0, 1.0]:
		_linha3(c, [Vector3(lado * m, 0, 0), Vector3(lado * m, h, 0)], w + 0.06, contorno)
	_linha3(c, [Vector3(-m, h, 0), Vector3(m, h, 0)], w + 0.06, contorno)
	for lado in [-1.0, 1.0]:
		_linha3(c, [Vector3(lado * m, 0, 0), Vector3(lado * m, h, 0)], w, Color("#f7f2e6"))
		# tinta descascada
		for k in 4:
			var yy := 0.4 + k * 0.7
			_linha3(c, [Vector3(lado * m, yy, 0), Vector3(lado * m, yy + 0.18, 0)], w * 0.5, Color("#c9bfa8"))
	_linha3(c, [Vector3(-m, h, 0), Vector3(m, h, 0)], w, Color("#f7f2e6"))


func _aneis(c: CanvasItem) -> void:
	var j := _jogo
	if j.estado != LanceJogo.Fase.MIRANDO or _tela != "jogo":
		return
	var pulso := 0.5 + 0.5 * sin(_t * 6.0)
	var dono: Dictionary = j.nos[j.dono]
	_anel(c, dono["pos"], 0.62 + pulso * 0.08, AMARELO, 0.09)
	var alvo := int(_previsto.get("alvo", -1)) if String(_previsto.get("tipo", "")) == "passe" else -1
	for i in j.nos.size():
		if i == j.dono:
			continue
		var cor := VERDE if i == alvo else Color(0.55, 1.0, 0.45, 0.55)
		_anel(c, j.nos[i]["pos"], 0.7 + (0.15 if i == alvo else 0.0), cor, 0.07 if i != alvo else 0.12)


func _anel(c: CanvasItem, p: Vector3, r: float, cor: Color, w: float) -> void:
	var pts := []
	for i in 25:
		var a := TAU * i / 24.0
		pts.append(p + Vector3(cos(a) * r, 0, sin(a) * r * 0.9))
	_linha3(c, pts, w, cor)


## O pneu velho pendurado no travessão por uma corda. Balança quando a bola passa dentro.
func _pneu(c: CanvasItem) -> void:
	var p: Array = _jogo.fase.get("pneu", [])
	var px := float(p[0])
	var py := float(p[1])
	var r := float(p[2])
	var ang := sin(_t * 8.0) * 0.22 * _pneu_bal + sin(_t * 1.3) * 0.03
	var topo := Vector3(px, LanceFisica.GOL_ALT - 0.05, 0.02)
	var comp := topo.y - py
	var centro := topo + Vector3(sin(ang) * comp, -cos(ang) * comp, 0.0)
	var t0 := LanceFisica.tela(topo)
	var tc := LanceFisica.tela(centro)
	var rp := r * LanceFisica.escala(0.02)
	var dir := (tc - t0).normalized()
	var preso := tc - dir * rp * 1.05
	c.draw_line(t0, preso, Texto.TINTA, 7.0)
	c.draw_line(t0, preso, Color("#d8c08a"), 3.5)
	var larg := rp * 0.36
	var meio := rp - larg * 0.5
	c.draw_arc(tc + Vector2(6, 8), meio, 0.0, TAU, 48, Color(0, 0, 0, 0.25), larg)
	c.draw_arc(tc, rp + 3.0, 0.0, TAU, 48, Texto.TINTA, 6.0)
	c.draw_arc(tc, rp - larg - 2.0, 0.0, TAU, 48, Texto.TINTA, 5.0)
	c.draw_arc(tc, meio, 0.0, TAU, 48, Color("#2b2b2e"), larg)
	# brilho da borracha e as ranhuras
	c.draw_arc(tc, meio + larg * 0.18, PI * 1.1, PI * 1.6, 16, Color(1, 1, 1, 0.22), larg * 0.22)
	for k in 14:
		var a := k * TAU / 14.0 + ang
		var d := Vector2(cos(a), sin(a))
		c.draw_line(tc + d * (meio - larg * 0.3), tc + d * (meio + larg * 0.3), Color("#18181a"), 3.0)
	# faixa pintada de amarelo, coisa de várzea
	c.draw_arc(tc, meio, -0.6 + ang, 0.6 + ang, 16, AMARELO, larg * 0.28)


func _sombra_bola(c: CanvasItem) -> void:
	var b := _jogo.bola
	var k := clampf(1.0 - b.y / 9.0, 0.3, 1.0)
	_elipse_chao(c, Vector3(b.x, 0, b.z), 0.22 * k, 0.16 * k, Color(0.15, 0.07, 0.02, 0.35 * k))


func _bola(c: CanvasItem) -> void:
	var b := _jogo.bola
	var centro := _centro_bola()
	var r := maxf(7.0, 0.17 * LanceFisica.escala(b.z))
	c.draw_circle(centro, r + 3.0, Color("#1d0f07"))
	c.draw_circle(centro, r, Color("#fbfbf7"))
	for k in 3:
		var a := _jogo.giro + k * TAU / 3.0
		var p := centro + Vector2(cos(a), sin(a) * 0.8) * r * 0.5
		if p.distance_to(centro) < r * 0.75:
			c.draw_circle(p, r * 0.28, Color("#2a2a2a"))
	c.draw_circle(centro + Vector2(-r * 0.35, -r * 0.4), r * 0.22, Color(1, 1, 1, 0.9))


func _desenhar_rastro(c: CanvasItem) -> void:
	var n := _rastro.size()
	for i in range(1, n):
		var k := float(i) / n
		c.draw_line(_rastro[i - 1], _rastro[i], Color(1.0, 0.95, 0.7, 0.5 * k), 4.0 + 12.0 * k, true)


func _desenhar_traco(c: CanvasItem, tr: PackedVector2Array, cor: Color, nome: String) -> void:
	var sombra := Color(0.1, 0.05, 0.02, 0.45 * cor.a)
	c.draw_polyline(tr, sombra, 30.0, true)
	c.draw_polyline(tr, cor, 18.0, true)
	# tracinho branco no meio, giz em cima da cor
	var giz := Color(1, 1, 1, 0.75 * cor.a)
	for i in range(1, tr.size()):
		if i % 2 == 0:
			c.draw_line(tr[i - 1], tr[i], giz, 5.0, true)
	var fim := tr[tr.size() - 1]
	var dir := (fim - tr[maxi(0, tr.size() - 4)]).normalized()
	if dir != Vector2.ZERO:
		var lado := Vector2(-dir.y, dir.x)
		var ponta := PackedVector2Array([fim + dir * 34.0, fim - dir * 10.0 + lado * 26.0, fim - dir * 10.0 - lado * 26.0])
		c.draw_colored_polygon(ponta, sombra)
		c.draw_colored_polygon(PackedVector2Array([fim + dir * 26.0, fim - dir * 6.0 + lado * 19.0, fim - dir * 6.0 - lado * 19.0]), cor)
	if nome != "":
		var tam := 42
		var w := Texto.LUCKIEST.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var onde := Vector2(clampf(fim.x - w * 0.5, 20.0, _tam.x - w - 20.0), fim.y - 70.0)
		c.draw_string_outline(Texto.LUCKIEST, onde, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 12, Texto.TINTA)
		c.draw_string(Texto.LUCKIEST, onde, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _desenhar_dica(c: CanvasItem) -> void:
	if _dica < 0.0 or _tela != "jogo" or _jogo.estado != LanceJogo.Fase.MIRANDO:
		return
	var d: Array = _fases[_i].get("dica", [])
	if d.size() < 2 or _jogo.dono != 0 or _jogo.toques > 0:
		return
	var pts := PackedVector3Array()
	for p in d:
		pts.append(Vector3(float(p[0]), float(p[1]), float(p[2])))
	pts = LanceFisica.reamostrar(pts, 0.3)
	var a := clampf(_dica * 3.0, 0.0, 1.0) * (0.55 + 0.25 * sin(_t * 4.0))
	for i in range(1, pts.size()):
		if i % 2 == 0:
			c.draw_line(LanceFisica.tela(pts[i - 1]), LanceFisica.tela(pts[i]), Color(1, 1, 1, a), 10.0, true)
	# o dedinho fazendo o caminho
	var ciclo := fmod(_dica, 2.0) / 1.4
	if ciclo <= 1.0:
		var p := LanceFisica.tela(LanceFisica.ponto_em(pts, LanceFisica.comprimento3(pts) * ciclo))
		c.draw_circle(p, 30.0, Color(0.1, 0.05, 0.02, 0.4))
		c.draw_circle(p, 24.0, Color(1, 1, 1, 0.9))
		c.draw_circle(p, 10.0, AMARELO)


# ------------------------------------------------------------------ bonecos (provisórios)

func _boneco(c: CanvasItem, a: Dictionary, k: String, i: int) -> void:
	var pos: Vector3 = a["pos"]
	var esc := LanceFisica.escala(pos.z)
	var base := LanceFisica.tela(pos)
	var acao := String(a["acao"])
	var fase := float(a["passo"]) * 3.4
	var anda := absf(float(a["passo"])) > 0.0 and acao in ["corre", "carrinho"]
	var camisa: Color
	var calcao: Color
	var meia: Color
	var costas := k == "nos"
	var sem := i + (7 if k == "zagueiro" else 0) + (13 if k == "goleiro" else 0)
	var pele := PELES[sem % PELES.size()]
	var cabelo := CABELOS[sem % CABELOS.size()]
	match k:
		"nos":
			camisa = _cores_nos[0]
			calcao = _cores_nos[1]
			meia = _cores_nos[0]
		"zagueiro":
			camisa = _cores_eles[0]
			calcao = _cores_eles[1]
			meia = _cores_eles[0]
		_:
			camisa = Color("#ffcf2e")
			calcao = Color("#1d1d1d")
			meia = Color("#1d1d1d")
	var ang := 0.0
	var sobe := 0.0
	if k == "goleiro":
		var m := float(a.get("mergulho", 0.0))
		ang = float(a.get("lado", 1.0)) * 1.25 * m
		sobe = 0.55 * sin(m * PI * 0.5) * m
	elif acao == "carrinho":
		var sx := 1.0 if (i % 2 == 0) else -1.0
		ang = sx * 1.1 * clampf(float(a["t_acao"]) * 3.0, 0.0, 1.0)
	# idle: respira; chute: inclina
	var bob := sin(_t * 3.0 + sem) * 0.015
	if acao == "domina":
		bob += 0.08 * sin(float(a["t_acao"]) * 12.0)
	var giro := Transform2D(ang, base + Vector2(0, -sobe * esc))
	var P := func(lx: float, ly: float) -> Vector2:
		return giro * (Vector2(lx, -(ly + bob)) * esc)
	var tinta := Color("#1d0f07")
	var borda := maxf(3.0, 0.035 * esc)
	# sombra
	_elipse_chao(c, pos, 0.42 + sobe * 0.3, 0.16, Color(0.15, 0.07, 0.02, 0.33))
	# pernas
	var sw := sin(fase) * 0.13 if anda else 0.0
	var pe_e := Vector2(-0.12, 0.06 + maxf(0.0, sw) * 0.4)
	var pe_d := Vector2(0.12, 0.06 + maxf(0.0, -sw) * 0.4)
	if acao == "chuta":
		pe_d = Vector2(0.2, 0.5)
	var w_perna := 0.17
	for pe in [pe_e, pe_d]:
		var q: Vector2 = pe
		var quadril := Vector2(signf(q.x) * 0.11, 0.9)
		_osso(c, P.call(quadril.x, quadril.y), P.call(q.x, q.y), w_perna * esc + borda * 2.0, tinta)
	for pe in [pe_e, pe_d]:
		var q: Vector2 = pe
		var quadril := Vector2(signf(q.x) * 0.11, 0.9)
		_osso(c, P.call(quadril.x, quadril.y), P.call(q.x, q.y), w_perna * esc, pele)
		_osso(c, P.call(q.x, q.y + 0.38), P.call(q.x, q.y), w_perna * esc * 1.05, meia)
		c.draw_circle(P.call(q.x, q.y - 0.02), 0.1 * esc, tinta)
	# calção
	_poli(c, [P.call(-0.26, 1.0), P.call(0.26, 1.0), P.call(0.25, 0.74), P.call(-0.25, 0.74)], calcao, tinta, borda)
	# braços
	var bsw := -sin(fase) * 0.1 if anda else 0.0
	var mao_e := Vector2(-0.38, 1.0 + bsw)
	var mao_d := Vector2(0.38, 1.0 - bsw)
	if k == "goleiro" and float(a.get("mergulho", 0.0)) > 0.2:
		mao_e = Vector2(-0.3, 1.95)
		mao_d = Vector2(0.3, 1.95)
	elif k == "goleiro":
		mao_e = Vector2(-0.5, 1.25)
		mao_d = Vector2(0.5, 1.25)
	for mao in [mao_e, mao_d]:
		var mm: Vector2 = mao
		_osso(c, P.call(signf(mm.x) * 0.27, 1.42), P.call(mm.x, mm.y), 0.13 * esc + borda * 2.0, tinta)
	for mao in [mao_e, mao_d]:
		var mm: Vector2 = mao
		_osso(c, P.call(signf(mm.x) * 0.27, 1.42), P.call(mm.x, mm.y), 0.13 * esc, camisa)
		c.draw_circle(P.call(mm.x, mm.y), (0.085 if k == "goleiro" else 0.06) * esc, Color.WHITE if k == "goleiro" else pele)
	# camisa
	_poli(c, [P.call(-0.3, 1.46), P.call(0.3, 1.46), P.call(0.26, 0.95), P.call(-0.26, 0.95)], camisa, tinta, borda)
	if k != "goleiro":
		# faixa do uniforme
		_poli(c, [P.call(-0.07, 1.45), P.call(0.07, 1.45), P.call(0.06, 0.96), P.call(-0.06, 0.96)], calcao, Color(0, 0, 0, 0), 0.0)
	if costas:
		var num := str(10 if i == 0 else 7 + i)
		var tam := int(0.26 * esc)
		if tam >= 8:
			var w := Texto.ANTON.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			var onde: Vector2 = P.call(0.0, 1.13)
			c.draw_string_outline(Texto.ANTON, onde - Vector2(w * 0.5, 0), num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, maxi(2, tam / 6), tinta)
			c.draw_string(Texto.ANTON, onde - Vector2(w * 0.5, 0), num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)
	# cabeça
	var cab: Vector2 = P.call(0.0, 1.64)
	var rc := 0.15 * esc
	c.draw_circle(cab, rc + borda, tinta)
	c.draw_circle(cab, rc, pele)
	if costas:
		c.draw_circle(cab + Vector2(0, -rc * 0.12), rc * 0.92, cabelo)
	else:
		c.draw_circle(cab + Vector2(0, -rc * 0.55), rc * 0.72, cabelo)
		var olho := rc * 0.16
		c.draw_circle(cab + Vector2(-rc * 0.38, rc * 0.05), olho, tinta)
		c.draw_circle(cab + Vector2(rc * 0.38, rc * 0.05), olho, tinta)
		# sobrancelha brava de zagueiro
		var bw := maxf(2.0, rc * 0.12)
		c.draw_line(cab + Vector2(-rc * 0.6, -rc * 0.2), cab + Vector2(-rc * 0.15, -rc * 0.05), tinta, bw)
		c.draw_line(cab + Vector2(rc * 0.6, -rc * 0.2), cab + Vector2(rc * 0.15, -rc * 0.05), tinta, bw)
	# seta em cima de quem tem a bola
	if k == "nos" and i == _jogo.dono and _jogo.estado == LanceJogo.Fase.MIRANDO and _tela == "jogo":
		var topo := cab + Vector2(0, -rc - 40.0 - 12.0 * absf(sin(_t * 5.0)))
		c.draw_colored_polygon(PackedVector2Array([topo + Vector2(-26, -30), topo + Vector2(26, -30), topo]), tinta)
		c.draw_colored_polygon(PackedVector2Array([topo + Vector2(-18, -25), topo + Vector2(18, -25), topo + Vector2(0, -6)]), AMARELO)


func _osso(c: CanvasItem, a: Vector2, b: Vector2, w: float, cor: Color) -> void:
	c.draw_line(a, b, cor, w, true)
	c.draw_circle(a, w * 0.5, cor)
	c.draw_circle(b, w * 0.5, cor)


func _poli(c: CanvasItem, pts: Array, cor: Color, borda_cor: Color, borda: float) -> void:
	var pv := PackedVector2Array(pts)
	if borda > 0.0:
		var fechado := pv.duplicate()
		fechado.append(pv[0])
		c.draw_polyline(fechado, borda_cor, borda * 2.0, true)
	c.draw_colored_polygon(pv, cor)


# ------------------------------------------------------------------ hud

func _caixa(cor: Color, raio: int, borda: Color = Texto.TINTA, largura: int = 6, sombra: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(raio)
	sb.border_color = borda
	sb.set_border_width_all(largura)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = sombra
	sb.shadow_offset = Vector2(0, 8)
	sb.anti_aliasing = true
	return sb


func _desenhar_hud(c: CanvasItem) -> void:
	match _tela:
		"fases":
			c.draw_rect(Rect2(Vector2.ZERO, _tam), Color(0.08, 0.04, 0.02, 0.62))
		"intro":
			c.draw_rect(Rect2(Vector2.ZERO, _tam), Color(0.08, 0.04, 0.02, 0.5))
			var topo := _tam.y * 0.5 - 430.0
			c.draw_style_box(_caixa(Color("#3b2416"), 36, Color("#1d0f07"), 8, 18), Rect2(_tam.x * 0.5 - 450, topo, 900, 1080))
			c.draw_style_box(_caixa(Color("#2c1a10"), 24, Color("#1d0f07"), 4, 0), Rect2(_tam.x * 0.5 - 400, topo + 330, 800, 290))
			for k in 3:
				_estrela(c, Vector2(_tam.x * 0.5 - 330, topo + 395 + k * 92), 30.0, AMARELO, 1.0)
		"jogo":
			if _peneira:
				c.draw_style_box(_caixa(Color(0.11, 0.06, 0.03, 0.78), 28, Color("#1d0f07"), 4, 8), Rect2(_tam.x * 0.5 - 280, 34, 560, 150))
				c.draw_style_box(_caixa(Color(0.11, 0.06, 0.03, 0.78), 28, Color("#1d0f07"), 4, 8), Rect2(_tam.x - 184, 36, 160, 136))
				_desenhar_barra_peneira(c)
			else:
				c.draw_style_box(_caixa(Color(0.11, 0.06, 0.03, 0.78), 28, Color("#1d0f07"), 4, 8), Rect2(_tam.x * 0.5 - 330, 34, 660, 150))
		"p_intro":
			c.draw_rect(Rect2(Vector2.ZERO, _tam), Color(0.08, 0.04, 0.02, 0.55))
			var topo := _tam.y * 0.5 - 470.0
			c.draw_style_box(_caixa(Color("#3b2416"), 36, Color("#1d0f07"), 8, 18), Rect2(_tam.x * 0.5 - 450, topo, 900, 1060))
			c.draw_style_box(_caixa(Color("#2c1a10"), 24, Color("#1d0f07"), 4, 0), Rect2(_tam.x * 0.5 - 400, topo + 250, 800, 220))
			for k in 3:
				var cor: Color = [Color("#6b5a4a"), Color("#2f7a3a"), Color("#a3801a")][k]
				c.draw_style_box(_caixa(cor, 22, Color("#1d0f07"), 4, 0), Rect2(_tam.x * 0.5 - 400, topo + 500 + k * 104, 800, 94))
		"p_fim":
			var a := clampf(_fim_t * 4.0, 0.0, 1.0)
			c.draw_rect(Rect2(Vector2.ZERO, _tam), Color(0.08, 0.04, 0.02, 0.62 * a))
			var topo := _tam.y * 0.5 - 470.0
			c.draw_style_box(_caixa(Color("#3b2416"), 36, Color("#1d0f07"), 8, 18), Rect2(_tam.x * 0.5 - 450, topo, 900, 1060))
			# a prancheta do olheiro: uma marca por bola
			for k in _fases.size():
				var centro := Vector2(_tam.x * 0.5 + (k - (_fases.size() - 1) * 0.5) * 140.0, topo + 340)
				var aparece := clampf((_fim_t - 0.2 - k * 0.18) * 5.0, 0.0, 1.0)
				c.draw_circle(centro, 52.0, Color("#1d0f07"))
				c.draw_circle(centro, 46.0, Color("#2c1a10"))
				if k < _p_marcas.size() and aparece > 0.0:
					var pts := _p_marcas[k]
					var cor := Color("#5a4a3d") if pts == 0 else (AMARELO if pts >= 3 else VERDE)
					c.draw_circle(centro, 46.0 * aparece, cor)
					var f := Texto.LUCKIEST
					var txt := "%d" % pts if pts > 0 else "x"
					var tam := 48
					var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
					c.draw_string_outline(f, centro + Vector2(-w * 0.5, 18), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Texto.TINTA)
					c.draw_string(f, centro + Vector2(-w * 0.5, 18), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)
		"fim":
			var a := clampf(_fim_t * 4.0, 0.0, 1.0)
			c.draw_rect(Rect2(Vector2.ZERO, _tam), Color(0.08, 0.04, 0.02, 0.6 * a))
			var topo := _tam.y * 0.5 - 420.0
			c.draw_style_box(_caixa(Color("#3b2416"), 36, Color("#1d0f07"), 8, 18), Rect2(_tam.x * 0.5 - 450, topo, 900, 1040))
			for k in 3:
				var vale := _fim_estrelas[k]
				var aparece := clampf((_fim_t - 0.35 - k * 0.32) * 5.0, 0.0, 1.0)
				var tam := 86.0 if k == 1 else 72.0
				_estrela(c, _pos_estrela(k), tam, Color("#5a4a3d"), 1.0)
				if vale and aparece > 0.0:
					var pulo := 1.0 + 0.35 * sin(aparece * PI)
					_estrela(c, _pos_estrela(k), tam * aparece * pulo, AMARELO, 1.0)
			for k in 3:
				_estrela(c, Vector2(_tam.x * 0.5 - 290, topo + 455 + k * 62), 20.0, AMARELO if _fim_estrelas[k] else Color("#5a4a3d"), 1.0)
	for b in _botoes:
		var r: Rect2 = b["r"]
		var cor: Color = b["cor"]
		var baixo := 6.0 if _apertado == String(b["id"]) else 0.0
		if String(b["id"]).begins_with("fase_"):
			c.draw_style_box(_caixa(cor, 28, Color("#1d0f07"), 6, 10), Rect2(r.position + Vector2(0, baixo), r.size))
			var i := int(b["fase"])
			var tem := int(Estado.lances.get(String(_fases[i]["id"]), 0))
			for k in 3:
				_estrela(c, Vector2(r.end.x - 205 + k * 66, r.get_center().y + baixo), 27.0, AMARELO if k < tem else Color("#5a4a3d"), 1.0)
			continue
		c.draw_style_box(_caixa(cor.darkened(0.35), 30, Color("#1d0f07"), 6, 0), Rect2(r.position + Vector2(0, 10), r.size))
		c.draw_style_box(_caixa(cor, 30, Color("#1d0f07"), 6, 6), Rect2(r.position + Vector2(0, baixo), r.size - Vector2(0, 4)))
		c.draw_rect(Rect2(r.position + Vector2(18, 12 + baixo), Vector2(r.size.x - 36, 10)), Color(1, 1, 1, 0.18))
	# os rótulos dos botões afundam junto
	for l in _rotulos:
		if is_instance_valid(l) and l.has_meta("botao"):
			(l as Label).modulate = Color(1, 1, 1, 0.85) if _apertado == String(l.get_meta("botao")) else Color.WHITE


func _desenhar_barra_peneira(c: CanvasItem) -> void:
	var b := _barra_peneira()
	c.draw_style_box(_caixa(Color("#2c1a10"), 15, Color("#1d0f07"), 5, 6), b.grow(4))
	var frac := clampf(float(_p_pontos) / float(_p_teto()), 0.0, 1.0)
	if frac > 0.0:
		var cor := AMARELO if _p_pontos >= int(_p_lim[1]) else (VERDE if _p_pontos >= int(_p_lim[0]) else Color("#e7c9a0"))
		c.draw_style_box(_caixa(cor, 12, Color(0, 0, 0, 0), 0, 0), Rect2(b.position, Vector2(maxf(24.0, b.size.x * frac), b.size.y)))
	for k in 2:
		var x := b.position.x + b.size.x * float(_p_lim[k]) / float(_p_teto())
		c.draw_line(Vector2(x, b.position.y - 8), Vector2(x, b.end.y + 8), Texto.TINTA, 7.0)
		c.draw_line(Vector2(x, b.position.y - 6), Vector2(x, b.end.y + 6), VERDE if k == 0 else AMARELO, 3.0)


func _estrela(c: CanvasItem, centro: Vector2, r: float, cor: Color, _a: float) -> void:
	if r <= 1.0:
		return
	var pts := PackedVector2Array()
	for k in 10:
		var ang := -PI * 0.5 + k * PI / 5.0
		var rr := r if k % 2 == 0 else r * 0.45
		pts.append(centro + Vector2(cos(ang), sin(ang)) * rr)
	var fora := PackedVector2Array()
	for k in 10:
		var ang := -PI * 0.5 + k * PI / 5.0
		var rr := (r if k % 2 == 0 else r * 0.45) + 7.0
		fora.append(centro + Vector2(cos(ang), sin(ang)) * rr)
	c.draw_colored_polygon(fora, Texto.TINTA)
	c.draw_colored_polygon(pts, cor)
	if cor == AMARELO:
		c.draw_circle(centro + Vector2(-r * 0.2, -r * 0.2), r * 0.16, Color(1, 1, 1, 0.6))


# ------------------------------------------------------------------ captura

func _rodar_captura() -> void:
	DirAccess.make_dir_recursive_absolute(_captura)
	await _esperar(0.4)
	print("captura: lance tem fases = ", _fases.size() >= 5)
	await _print("lance_01_fases")
	_carregar_fase(0)
	_abrir_intro()
	await _esperar(0.3)
	await _print("lance_02_intro")
	_comecar()
	await _esperar(0.9)
	await _print("lance_03_dica")
	# desenhando o chute no canto
	var de := LanceFisica.tela(_jogo.bola)
	var canto := LanceFisica.tela(Vector3(-3.9, 1.9, 0))
	_traco = PackedVector2Array()
	for k in 25:
		var u := k / 24.0
		_traco.append(de.lerp(canto, u) + Vector2(-60.0 * sin(u * PI), 0))
	_desenhando = true
	_t_traco = 0.4
	_previsto = _jogo.prever(_traco)
	await _esperar(0.1)
	await _print("lance_04_desenhando")
	print("captura: lance traço vira chute = ", String(_previsto.get("tipo", "")) == "chute")
	_desenhando = false
	_lancar(_traco.duplicate(), 0.4)
	await _esperar_ate(func() -> bool: return _lenta < 0.6, 3.0)
	await _print("lance_05_chute")
	await _esperar_ate(func() -> bool: return _jogo.estado == LanceJogo.Fase.FIM, 3.0)
	await _esperar(0.25)
	await _print("lance_06_gol")
	print("captura: lance chute no canto é gol = ", _jogo.resultado == "gol", " | ", _jogo.resultado)
	await _esperar_ate(func() -> bool: return _tela == "fim", 5.0)
	await _esperar(1.6)
	await _print("lance_07_estrelas")
	print("captura: lance deu estrelas = ", int(Estado.lances.get("primeiro_gol", 0)) >= 2)
	print("captura: lance pagou cachê = ", float(_premio.get("moedas", 0.0)) > 0.0)
	# tabela: passe e chute do parceiro
	_carregar_fase(1)
	_comecar()
	await _esperar(0.3)
	de = LanceFisica.tela(_jogo.bola)
	var parceiro := LanceFisica.tela(_jogo.nos[1]["pos"])
	var meio := LanceFisica.tela(Vector3(1.2, 0, 13.0))
	var tr := PackedVector2Array()
	for k in 25:
		var u := k / 24.0
		tr.append(de.lerp(meio, u).lerp(meio.lerp(parceiro, u), u))
	_lancar(tr, 0.7)
	await _esperar(0.25)
	await _print("lance_08_passe")
	await _esperar_ate(func() -> bool: return _jogo.estado != LanceJogo.Fase.BOLA, 3.0)
	print("captura: lance passe chegou = ", _jogo.dono == 1 and _jogo.estado == LanceJogo.Fase.MIRANDO)
	await _esperar(0.3)
	de = LanceFisica.tela(_jogo.bola)
	_lancar(PackedVector2Array([de, de.lerp(LanceFisica.tela(Vector3(2.0, 1.2, 0)), 0.5), LanceFisica.tela(Vector3(-1.6, 2.4, 0))]), 0.3)
	await _esperar_ate(func() -> bool: return _jogo.estado == LanceJogo.Fase.FIM, 3.0)
	await _esperar(0.2)
	await _print("lance_09_chute_do_parceiro")
	print("captura: lance chute do parceiro terminou = ", _jogo.resultado != "")
	# lençol: passe por cima
	_carregar_fase(3)
	_comecar()
	await _esperar(0.3)
	de = LanceFisica.tela(_jogo.bola)
	parceiro = LanceFisica.tela(_jogo.nos[1]["pos"])
	_lancar(PackedVector2Array([de, de.lerp(parceiro, 0.5), parceiro]), 0.12)
	await _esperar(0.32)
	await _print("lance_10_lencol")
	await _esperar_ate(func() -> bool: return _jogo.estado != LanceJogo.Fase.BOLA, 3.0)
	print("captura: lance chapéu contou = ", "chapeu" in _jogo.estilos)
	# defesa do goleiro
	_carregar_fase(0)
	_comecar()
	await _esperar(0.3)
	de = LanceFisica.tela(_jogo.bola)
	_lancar(PackedVector2Array([de, de.lerp(LanceFisica.tela(Vector3(0.3, 1.0, 0)), 0.5), LanceFisica.tela(Vector3(0.3, 1.0, 0))]), 0.6)
	await _esperar_ate(func() -> bool: return _jogo.estado == LanceJogo.Fase.FIM, 3.0)
	await _esperar(0.2)
	await _print("lance_11_defesa")
	print("captura: lance goleiro pegou o do meio = ", _jogo.resultado in ["defesa", "cortou"], " | ", _jogo.resultado)
	await _esperar_ate(func() -> bool: return _tela == "fim", 5.0)
	await _esperar(1.4)
	await _print("lance_12_errou")
	_carregar_fase(_i)
	_abrir_fases()
	await _esperar(0.3)
	await _print("lance_13_fases_com_estrelas")
	print("captura: lance segunda fase liberou = ", _liberada(1))
	print("captura: lance desafio do dia liberou = ", _liberada(_fases.size() - 1) and String(_fases[_fases.size() - 1]["id"]) == "dia")
	_carregar_fase(_fases.size() - 1)
	_comecar()
	await _esperar(0.5)
	await _print("lance_14_desafio_do_dia")
	print("captura: lance textos vazando = ", _vazamentos)
	get_tree().quit()


func _rodar_captura_peneira() -> void:
	DirAccess.make_dir_recursive_absolute(_captura)
	await _esperar(0.4)
	await _print("peneira_01_intro")
	print("captura: peneira tem 5 bolas = ", _fases.size() == 5)
	_comecar_peneira()
	await _esperar(0.6)
	await _print("peneira_02_bola1")
	var feitos := 0
	for k in _fases.size():
		await _esperar_ate(func() -> bool: return _tela == "jogo" and _jogo.estado == LanceJogo.Fase.MIRANDO and _p_bola == k, 4.0)
		await _esperar(0.3)
		var p: Array = _jogo.fase["pneu"]
		var de := LanceFisica.tela(_jogo.bola)
		var alvo := LanceFisica.tela(Vector3(float(p[0]), float(p[1]), 0.0))
		var tr := PackedVector2Array()
		# na barreira, sobe por cima e cai no pneu
		var arco := -260.0 if k == 3 else 0.0
		for i in 25:
			var u := i / 24.0
			tr.append(de.lerp(alvo, u) + Vector2(0, arco * sin(u * PI)))
		_lancar(tr, 0.35)
		await _esperar_ate(func() -> bool: return _jogo.estado == LanceJogo.Fase.FIM, 3.0)
		print("captura: peneira bola ", k + 1, " = ", _jogo.resultado, " | estilos ", _jogo.estilos, " | pontos ", _jogo.pontos_peneira())
		if _jogo.resultado == "gol":
			feitos += 1
		if k == 0:
			await _esperar(0.15)
			await _print("peneira_03_no_pneu")
		if k == 3:
			await _print("peneira_04_barreira")
	await _esperar_ate(func() -> bool: return _tela == "p_fim", 4.0)
	await _esperar(1.4)
	await _print("peneira_05_fim")
	print("captura: peneira primeira bola no pneu = ", _p_marcas.size() > 0 and _p_marcas[0] >= 3)
	print("captura: peneira somou pontos = ", _p_pontos > 0 and _p_pontos == _soma(_p_marcas), " | ", _p_pontos, " | gols ", feitos)
	print("captura: peneira deu faixa = ", _faixa_peneira(_p_melhor) != "", " | ", _faixa_peneira(_p_melhor))
	_sair_peneira()
	print("captura: peneira devolveu o nível = ", int(volta_peneira.get("tier", 0)) == int(_p_premios[_faixa_peneira(_p_melhor)]))
	print("captura: lance textos vazando = ", _vazamentos)
	get_tree().quit()


func _soma(a: Array[int]) -> int:
	var n := 0
	for v in a:
		n += v
	return n


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _esperar_ate(cond: Callable, limite: float) -> void:
	var t0 := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t0 < int(limite * 1000.0):
		await get_tree().process_frame


func _print(nome: String) -> void:
	_conferir_textos(nome)
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_captura.path_join(nome + ".png"))
	print("print: ", nome)


func _conferir_textos(nome: String) -> void:
	var tela := Rect2(Vector2.ZERO, _tam)
	for n in _hud.get_children():
		if not n is Label:
			continue
		var l := n as Label
		if not l.visible or l.text.strip_edges() == "" or l.modulate.a < 0.15 or l.has_meta("pode_cortar"):
			continue
		if l is RotuloSeguro:
			var rs := l as RotuloSeguro
			rs.encaixar()
			if rs.estourou:
				_vazamentos += 1
				print("vazou [", nome, "] não cabe: ", l.text)
				continue
		var fonte := l.get_theme_font("font")
		var w := fonte.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF and w > l.size.x + 1.0:
			_vazamentos += 1
			print("vazou [", nome, "] largo: ", l.text)
			continue
		var r := l.get_global_rect()
		var meio := r.get_center()
		if not tela.has_point(meio):
			_vazamentos += 1
			print("vazou [", nome, "] fora da tela: ", l.text)
