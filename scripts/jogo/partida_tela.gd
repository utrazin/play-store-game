class_name PartidaTela
extends Node2D
## O racha de verdade. Depois do BORA! abre esta tela por cima do campo (o campo
## continua rendendo atrás). Primeiro o "vs" com os dois times; aí você escolhe:
## - JOGAR: 3 ou 4 lances de ataque (falta, tabela, cruzamento, contra-ataque).
##   Arrasta da bola até um colega para passar; risca para cima para chutar, com o
##   dedo curvo para a bola fazer a curva. O adversário marca entre os lances, mas
##   nunca mais que o número de lances: quem faz todos no mínimo empata.
##   Empate vai para os pênaltis (3 cada, alternados, depois morte súbita).
## - SIMULAR: o telão corre os 90 minutos com os lances do jogo.
## No fim, `resposta` recebe {"venceu", "nos", "eles", "penaltis", "modo", "lances"}.

enum Fase { FECHADO, VS, SIMULANDO, ENTRE, INTRO, LANCE, PASSE, CHUTE, POS_LANCE, PEN_INTRO, PEN_NOS, PEN_ELES, PEN_BOLA, RESULTADO }

const COR_NOS := Color("#ffd23f")
const COR_ELES := Color("#ff5a3c")
const COR_GRAMA := Color("#5c9a3c")
const COR_GRAMA_ESC := Color("#4f8a33")
const COR_TERRA := Color("#a8814f")
const COR_GIZ := Color("#f6f1e4")
const COR_VERDE := Color("#2f8f3a")
const COR_MADEIRA := Color("#8a5a2b")
const NOMES_LANCE := {
	"falta": "FALTA NA ENTRADA DA ÁREA",
	"tabela": "TABELA PELO MEIO",
	"escanteio": "CRUZAMENTO NA ÁREA",
	"contra": "CONTRA-ATAQUE",
}
const DICAS_LANCE := {
	"falta": ["Risca pra cima pra chutar.", "Curva o dedo e a bola faz a curva."],
	"tabela": ["Arrasta até um colega pra tocar.", "Depois risca pra cima pra chutar."],
	"escanteio": ["Arrasta até o colega na área pra cruzar.", "Aí risca rápido pra cabecear."],
	"contra": ["Toca pro colega livre antes da zaga chegar.", "Depois risca pra cima pra chutar."],
}
const ALTURA_BOLEIRO := 1.8
const RAIO_TOQUE := 95.0

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var fase := Fase.FECHADO

## Os nossos que foram para a placa: [{"tier", "id", "nome"}].
var nossos: Array[Dictionary] = []
var rival_nome := "Rua de Cima FC"
## Uniforme do adversário (sorteado pelo nome dele quando a tela abre).
var _kit_rival: Dictionary = {}
var rival_forca := 4
var chance := 0.5
var premio_vitoria := 0.0
var premio_consolo := 0.0

var _resposta: Callable
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _escuro := 0.0
var _plano: Dictionary = {}
var _i := 0
var _nos := 0
var _eles := 0
var _minuto := 0
var _min_de := 0
var _min_ate := 0
var _gol_entre := false
var _modo := ""
var _lances_log: Array = []
var _pen_nos: Array = []
var _pen_eles: Array = []
var _pen_texto := ""
var _sim: Dictionary = {}
var _sim_mostrados := 0
var _chave_sim := ""
var _venceu := false

# lance
var _tipo := ""
var _cam: Dictionary = {}
var _atores: Array[Dictionary] = []
var _com_bola := -1
var _goleiro := -1
var _bola := Vector3.ZERO
var _caminho := PackedVector3Array()
var _caminho_t := 0.0
var _resultado := ""
var _barreira: Dictionary = {}
var _goleiro_de := 0.0
var _goleiro_alvo := 0.0
var _limite := 0.0
var _passe_de := Vector3.ZERO
var _passe_ate := Vector3.ZERO
var _passe_para := -1
var _passe_cortou := -1
var _passe_alto := false
var _passe_dur := 0.5
var _pen_canto := 0
var _pen_pulo := 0
var _pen_pulou := false
var _pen_hora := 2.2

# toque
var _tocando := false
var _risco := PackedVector2Array()
var _risco_ms := 0
var _dedo := Vector2.ZERO

# nós e textos
var _cena: Node2D
var _atores_no: Node2D
var _bola_no: Node2D
var _bola_sp: Sprite2D
var _hud: Node2D
var _telas: Node2D
var _textos_tela: Node2D
var _l_nome_nos: Label
var _l_nome_eles: Label
var _l_placar: Label
var _l_minuto: Label
var _l_dica1: Label
var _l_dica2: Label
var _l_msg: Label
var _l_sub: Label
var _botoes: Dictionary = {}
var _apertado := ""


func _ready() -> void:
	visible = false
	_rng.randomize()
	_cena = Node2D.new()
	_cena.draw.connect(_desenhar_cena)
	add_child(_cena)
	_atores_no = Node2D.new()
	_atores_no.y_sort_enabled = true
	add_child(_atores_no)
	_bola_no = Node2D.new()
	_bola_no.draw.connect(_desenhar_bola)
	_atores_no.add_child(_bola_no)
	_bola_sp = GameData.sprite("bola")
	_bola_no.add_child(_bola_sp)
	_hud = Node2D.new()
	_hud.draw.connect(_desenhar_hud)
	add_child(_hud)
	_l_nome_nos = _rot(_hud, "", Texto.BOWLBY, 30, COR_NOS, Vector2.ZERO, Texto.Ancora.MEIO, 8, 300.0)
	_l_nome_eles = _rot(_hud, "", Texto.BOWLBY, 30, COR_ELES, Vector2.ZERO, Texto.Ancora.MEIO, 8, 300.0)
	_l_placar = _rot(_hud, "", Texto.ANTON, 86, Texto.CREME, Vector2.ZERO, Texto.Ancora.MEIO, 12, 300.0)
	_l_minuto = _rot(_hud, "", Texto.ANTON, 34, COR_NOS, Vector2.ZERO, Texto.Ancora.MEIO, 8, 200.0)
	_l_dica1 = _rot(_hud, "", Texto.KALAM, 38, Texto.CREME, Vector2.ZERO, Texto.Ancora.MEIO, 10, 980.0)
	_l_dica2 = _rot(_hud, "", Texto.KALAM, 38, Texto.CREME, Vector2.ZERO, Texto.Ancora.MEIO, 10, 980.0)
	_l_msg = _rot(_hud, "", Texto.LUCKIEST, 110, COR_NOS, Vector2.ZERO, Texto.Ancora.MEIO, 16, 1000.0)
	_l_sub = _rot(_hud, "", Texto.BOWLBY, 44, Texto.CREME, Vector2.ZERO, Texto.Ancora.MEIO, 10, 1000.0)
	_telas = Node2D.new()
	_telas.draw.connect(_desenhar_telas)
	add_child(_telas)
	_textos_tela = Node2D.new()
	_telas.add_child(_textos_tela)


func _rot(pai: Node, texto: String, fonte: Font, tam: int, cor: Color, base: Vector2,
		ancora: Texto.Ancora = Texto.Ancora.MEIO, contorno: int = 0, largura: float = 800.0) -> Label:
	tam = _tam_que_cabe(texto, fonte, tam, largura - contorno)
	var l := Texto.rotulo(texto, fonte, tam, cor, base, ancora, contorno, Texto.TINTA, largura)
	pai.add_child(l)
	return l


## Maior tamanho (até `tam`) em que o texto cabe na largura: nome de time comprido encolhe.
func _tam_que_cabe(texto: String, fonte: Font, tam: int, largura: float) -> int:
	var t := tam
	while t > 14 and fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x > largura:
		t -= 2
	return t


func _encaixar(l: Label, tam: int) -> void:
	var fonte := l.get_theme_font("font")
	var contorno := l.get_theme_constant("outline_size")
	l.add_theme_font_size_override("font_size", _tam_que_cabe(l.text, fonte, tam, l.size.x - contorno))


## Põe a linha de base de um rótulo em `base` (o Texto.rotulo posiciona pela linha de base).
func _por(l: Label, base: Vector2) -> void:
	var fonte := l.get_theme_font("font")
	var tam := l.get_theme_font_size("font_size")
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_LEFT:
			l.position.x = base.x
		HORIZONTAL_ALIGNMENT_RIGHT:
			l.position.x = base.x - l.size.x
		_:
			l.position.x = base.x - l.size.x * 0.5
	l.position.y = base.y - fonte.get_ascent(tam)
	l.pivot_offset = Vector2(base.x - l.position.x, fonte.get_ascent(tam))


# ------------------------------------------------------------------ abrir e fechar

func abrir(resposta: Callable) -> void:
	_resposta = resposta
	ativo = true
	visible = true
	_nos = 0
	_eles = 0
	_minuto = 0
	_i = 0
	_lances_log = []
	_pen_nos = []
	_pen_eles = []
	_pen_texto = ""
	_modo = ""
	_t = 0.0
	_escuro = 0.0
	_kit_rival = MeuTime.kit(MeuTime.time_rival(rival_nome, Estado.meu_time))
	var tw := create_tween()
	tw.tween_property(self, "_escuro", 1.0, 0.25)
	_limpar_lance()
	_mostrar_vs()


func _fechar() -> void:
	ativo = false
	fase = Fase.FECHADO
	_limpar_lance()
	_limpar_textos_tela()
	var cb := _resposta
	_resposta = Callable()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0)
	if cb.is_valid():
		cb.call({"venceu": _venceu, "nos": _nos, "eles": _eles, "penaltis": _pen_texto, "modo": _modo, "lances": _lances_log})


func _limpar_textos_tela() -> void:
	for c in _textos_tela.get_children():
		_textos_tela.remove_child(c)
		c.queue_free()
	_botoes = {}
	_apertado = ""


func _cx() -> float:
	return area_tela.get_center().x


func _y(f: float) -> float:
	return area_tela.position.y + area_tela.size.y * f


func _horizonte() -> float:
	return _y(0.2)


# ------------------------------------------------------------------ VS

func _mostrar_vs() -> void:
	fase = Fase.VS
	_t = 0.0
	_limpar_textos_tela()
	_mostrar_hud(false)
	var cx := _cx()
	_rot(_textos_tela, "RACHA VALENDO", Texto.LUCKIEST, 76, COR_NOS, Vector2(cx, _y(0.1)), Texto.Ancora.MEIO, 14, 1000.0)
	_rot(_textos_tela, _nosso_nome().to_upper(), Texto.BOWLBY, 46, Texto.CREME, Vector2(cx - 250, _y(0.2)), Texto.Ancora.MEIO, 10, 470.0)
	_rot(_textos_tela, rival_nome.to_upper(), Texto.BOWLBY, 46, Texto.CREME, Vector2(cx + 250, _y(0.2)), Texto.Ancora.MEIO, 10, 470.0)
	_rot(_textos_tela, "VS", Texto.LUCKIEST, 120, Texto.CREME, Vector2(cx, _y(0.42)), Texto.Ancora.MEIO, 16, 300.0)
	# os nossos à esquerda, os deles à direita
	for i in nossos.size():
		var n: Dictionary = nossos[i]
		var y := _y(0.33 + i * 0.13)
		var sp := GameData.sprite("racha/%s_parado_d" % String(n["id"]))
		sp.position = Vector2(cx - 400, y)
		sp.scale = Vector2.ONE * 0.88
		_textos_tela.add_child(sp)
		_rot(_textos_tela, String(n["nome"]), Texto.KALAM, 34, Texto.CREME, Vector2(cx - 320, y - 60), Texto.Ancora.INICIO, 8, 250.0)
		_rot(_textos_tela, "nível %d" % int(n["tier"]), Texto.BOWLBY, 28, COR_NOS, Vector2(cx - 320, y - 20), Texto.Ancora.INICIO, 6, 250.0)
	for i in 3:
		var y := _y(0.33 + i * 0.13)
		var sp := GameData.sprite("racha/%s_parado_e" % _id_rival(i), _kit_rival)
		sp.position = Vector2(cx + 400, y)
		sp.scale = Vector2.ONE * 0.88
		_textos_tela.add_child(sp)
	_rot(_textos_tela, "força do time deles: %d" % rival_forca, Texto.KALAM, 32, Texto.CREME, Vector2(cx + 250, _y(0.255)), Texto.Ancora.MEIO, 8, 460.0)
	_rot(_textos_tela, "Chance de ganhar: " + Economia.porcento(chance), Texto.BOWLBY, 44, Texto.CREME, Vector2(cx, _y(0.71)), Texto.Ancora.MEIO, 10, 900.0)
	_rot(_textos_tela, "Vale R$ %s + troféu" % Economia.curto(premio_vitoria), Texto.KALAM, 38, COR_NOS, Vector2(cx, _y(0.75)), Texto.Ancora.MEIO, 8, 900.0)
	_botao("jogar", Rect2(cx - 330, _y(0.785), 660, 140), COR_VERDE, "JOGAR", "3 ou 4 lances, você bate")
	_botao("simular", Rect2(cx - 250, _y(0.885), 500, 96), Color("#7d6a5c"), "SIMULAR", "")


func _nosso_nome() -> String:
	return String(MeuTime.limpar(Estado.meu_time)["nome"])


func _id_rival(i: int) -> String:
	# rosto dos adversários: boleiros da Várzea perto da força deles, sempre os mesmos no mesmo racha
	var base := clampi(int(rival_forca / 3.0) - 1 + i, 1, 10)
	var j := GameData.jogador_por_tier(base)
	return String(j.get("id", "leo_pele"))


func _botao(id: String, r: Rect2, cor: Color, texto: String, sub: String) -> void:
	_botoes[id] = {"r": r, "cor": cor}
	var tam := 64 if r.size.y > 120 else 46
	var y := r.get_center().y + (6.0 if sub != "" else 18.0)
	_rot(_textos_tela, texto, Texto.BOWLBY, tam, Texto.CREME, Vector2(r.get_center().x, y), Texto.Ancora.MEIO, 10, r.size.x)
	if sub != "":
		_rot(_textos_tela, sub, Texto.KALAM, 30, Texto.CREME, Vector2(r.get_center().x, r.end.y - 16), Texto.Ancora.MEIO, 6, r.size.x)


func _botao_em(p: Vector2) -> String:
	for id: String in _botoes:
		var r: Rect2 = _botoes[id]["r"]
		if r.grow(14).has_point(p):
			return id
	return ""


# ------------------------------------------------------------------ toque (vem do main)

func tocar(p: Vector2) -> void:
	_dedo = p
	match fase:
		Fase.VS, Fase.RESULTADO:
			_apertado = _botao_em(p)
			_telas.queue_redraw()
		Fase.SIMULANDO:
			_t = maxf(_t, 99.0)      # um toque pula para o fim do telão
		Fase.LANCE, Fase.PEN_NOS:
			if _com_bola >= 0:
				var pe := _tela(_atores[_com_bola]["pos"])
				if p.distance_to(pe + Vector2(0, -40)) < RAIO_TOQUE * 1.6 or fase == Fase.PEN_NOS or _tipo == "falta":
					_tocando = true
					_risco = PackedVector2Array([p])
					_risco_ms = Time.get_ticks_msec()
		Fase.PEN_ELES:
			if not _pen_pulou:
				_pen_pulo = _zona_do_pulo(p)
				_pen_pulou = true
				_pen_hora = minf(_pen_hora, _t + 0.3)


## Espaço ou Enter no computador.
func tecla_acao() -> void:
	pass


func arrastar(p: Vector2) -> void:
	_dedo = p
	if _tocando:
		_risco.append(p)


func soltar(p: Vector2) -> void:
	_dedo = p
	match fase:
		Fase.VS:
			var b := _botao_em(p)
			if b != "" and b == _apertado:
				if b == "jogar":
					_comecar_jogo()
				else:
					_comecar_simulado()
			_apertado = ""
		Fase.RESULTADO:
			var b := _botao_em(p)
			if b == "voltar" and _apertado == "voltar":
				_fechar()
			_apertado = ""
		Fase.LANCE, Fase.PEN_NOS:
			if _tocando:
				_tocando = false
				_risco.append(p)
				_soltou_risco()


func _soltou_risco() -> void:
	if _com_bola < 0:
		return
	var fim := _risco[_risco.size() - 1]
	# soltou em cima de um colega: passe
	if fase == Fase.LANCE and _tipo != "falta":
		var alvo := _colega_em(fim)
		if alvo >= 0 and alvo != _com_bola:
			_passar(alvo)
			return
	var dur := float(Time.get_ticks_msec() - _risco_ms) / 1000.0
	_chutar(_risco, dur)


func _colega_em(p: Vector2) -> int:
	var melhor := -1
	var dist := RAIO_TOQUE
	for i in _atores.size():
		var a := _atores[i]
		if a["lado"] != "nos" or a["papel"] != "jogador":
			continue
		var c := _tela(a["pos"]) + Vector2(0, -60)
		var d := p.distance_to(c)
		if d < dist:
			dist = d
			melhor = i
	return melhor


# ------------------------------------------------------------------ simulado

func _comecar_simulado() -> void:
	_modo = "simulou"
	var nomes: Array[String] = []
	for n in nossos:
		nomes.append(String(n["nome"]))
	_sim = Partida.simular(chance, nomes, _rng)
	_sim_mostrados = 0
	_chave_sim = ""
	_nos = 0
	_eles = 0
	fase = Fase.SIMULANDO
	_t = 0.0
	_limpar_textos_tela()


func _passo_simulado() -> void:
	var dur := 6.0
	_minuto = clampi(int(_t / dur * 90.0), 0, 90)
	var ev: Array = _sim["eventos"]
	while _sim_mostrados < ev.size() and int(ev[_sim_mostrados]["min"]) <= _minuto:
		var e: Dictionary = ev[_sim_mostrados]
		_sim_mostrados += 1
		if e["tipo"] == "gol" or e["tipo"] == "gol_contra":
			if e["lado"] == "nos":
				_nos += 1
			else:
				_eles += 1
	var chave := "%d|%d|%d|%d" % [_minuto, _sim_mostrados, _nos, _eles]
	if chave != _chave_sim:
		_chave_sim = chave
		_textos_simulado()
	if _t >= dur + 1.6:
		_nos = int(_sim["nos"])
		_eles = int(_sim["eles"])
		_pen_texto = String(_sim["penaltis"])
		_venceu = bool(_sim["venceu"])
		_mostrar_resultado()


func _textos_simulado() -> void:
	_limpar_textos_tela()
	var cx := _cx()
	_rot(_textos_tela, "TELÃO DA VÁRZEA", Texto.BOWLBY, 40, COR_NOS, Vector2(cx, _y(0.16)), Texto.Ancora.MEIO, 8, 900.0)
	_rot(_textos_tela, _nosso_nome().to_upper(), Texto.BOWLBY, 38, Texto.CREME, Vector2(cx - 230, _y(0.26)), Texto.Ancora.MEIO, 8, 420.0)
	_rot(_textos_tela, rival_nome.to_upper(), Texto.BOWLBY, 30, Texto.CREME, Vector2(cx + 230, _y(0.26)), Texto.Ancora.MEIO, 8, 420.0)
	_rot(_textos_tela, "%d  x  %d" % [_nos, _eles], Texto.ANTON, 150, COR_NOS, Vector2(cx, _y(0.37)), Texto.Ancora.MEIO, 14, 700.0)
	var fim := _minuto >= 90
	_rot(_textos_tela, "FIM DE JOGO" if fim else "%d'" % _minuto, Texto.ANTON, 56, Texto.CREME, Vector2(cx, _y(0.44)), Texto.Ancora.MEIO, 10, 600.0)
	var ev: Array = _sim["eventos"]
	var ini := maxi(0, _sim_mostrados - 6)
	for k in range(ini, _sim_mostrados):
		var e: Dictionary = ev[k]
		var y := _y(0.52 + (k - ini) * 0.055)
		var cor := COR_NOS if e["lado"] == "nos" else COR_ELES
		_rot(_textos_tela, "%d'" % int(e["min"]), Texto.ANTON, 40, cor, Vector2(cx - 400, y), Texto.Ancora.INICIO, 8, 120.0)
		_rot(_textos_tela, _texto_evento(e), Texto.KALAM, 36, Texto.CREME, Vector2(cx - 270, y), Texto.Ancora.INICIO, 8, 720.0)
	if fim and String(_sim["penaltis"]) != "":
		_rot(_textos_tela, "Pênaltis: %s" % String(_sim["penaltis"]), Texto.BOWLBY, 44, COR_NOS, Vector2(cx, _y(0.88)), Texto.Ancora.MEIO, 10, 900.0)
	if not fim:
		_rot(_textos_tela, "toca pra pular", Texto.KALAM, 30, Color(Texto.CREME, 0.6), Vector2(cx, _y(0.93)), Texto.Ancora.MEIO, 0, 600.0)


func _texto_evento(e: Dictionary) -> String:
	var time := _nosso_nome() if e["lado"] == "nos" else rival_nome
	var quem := String(e.get("quem", ""))
	match String(e["tipo"]):
		"gol":
			return ("GOL! %s" % quem) if quem != "" else "GOL do %s" % time
		"gol_contra":
			return ("Gol contra! Ponto pro %s" % _nosso_nome()) if e["lado"] == "nos" else ("Gol contra do %s..." % _nosso_nome())
		"amarelo":
			return "Amarelo pra %s" % (quem if quem != "" else "zaga do " + time)
		"vermelho":
			return "VERMELHO! %s pro chuveiro" % (quem if quem != "" else "um do " + time)
		"trave":
			return "Na trave! %s" % (quem if quem != "" else time)
		"defesa":
			return "Defesaça do goleiro do %s" % (_nosso_nome() if e["lado"] == "eles" else rival_nome)
	return String(e["tipo"])


# ------------------------------------------------------------------ jogo

func _comecar_jogo(plano: Dictionary = {}) -> void:
	_modo = "jogou"
	_limpar_textos_tela()
	_plano = plano if not plano.is_empty() else Partida.plano(chance, _rng)
	_i = 0
	_minuto = 0
	_nos = 0
	_eles = 0
	_lances_log = []
	_cam = Partida.camera()
	_mostrar_hud(true)
	_entre(0)


## Entre um lance e outro: o relógio corre e o adversário pode marcar.
func _entre(i: int) -> void:
	fase = Fase.ENTRE
	_t = 0.0
	_i = i
	var lances: Array = _plano["lances"]
	var minutos: Array = _plano["minutos"]
	_min_de = _minuto
	_min_ate = int(minutos[i]) if i < lances.size() else 90
	_gol_entre = int((_plano["gols_deles"] as Array)[i]) > 0
	_limpar_lance()
	_l_msg.text = ""
	_l_sub.text = ""
	_l_dica1.text = ""
	_l_dica2.text = ""


func _passo_entre() -> void:
	var dur := 2.2 if _gol_entre else 1.1
	_minuto = int(lerpf(_min_de, _min_ate, clampf(_t / dur, 0.0, 1.0)))
	if _gol_entre and _t >= dur * 0.45 and _l_msg.text == "":
		_eles += 1
		_mensagem("GOL DELES", COR_ELES, "%d' %s marcou" % [_minuto, rival_nome])
	if _t >= dur + (0.6 if _gol_entre else 0.0):
		var lances: Array = _plano["lances"]
		if _i < lances.size():
			_intro_lance()
		else:
			_fim_do_tempo()


func _intro_lance() -> void:
	var lances: Array = _plano["lances"]
	_tipo = String(lances[_i])
	_montar_lance(_tipo)
	fase = Fase.INTRO
	_t = 0.0
	_mensagem(NOMES_LANCE[_tipo], Texto.CREME, "lance %d de %d" % [_i + 1, lances.size()])
	_encaixar(_l_msg, 64)
	var d: Array = DICAS_LANCE[_tipo]
	_l_dica1.text = String(d[0])
	_l_dica2.text = String(d[1])


func _mensagem(txt: String, cor: Color, sub: String = "") -> void:
	_l_msg.text = txt
	_encaixar(_l_msg, 110 if txt.length() < 12 else 76)
	_l_msg.add_theme_color_override("font_color", cor)
	_l_sub.text = sub
	_encaixar(_l_sub, 44)
	_l_msg.scale = Vector2.ONE * 0.4
	var tw := _l_msg.create_tween()
	tw.tween_property(_l_msg, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _fim_do_lance(res: String) -> void:
	fase = Fase.POS_LANCE
	_t = 0.0
	_lances_log.append({"tipo": _tipo, "res": res})
	match res:
		"gol":
			_nos += 1
			_mensagem("GOOOL!", COR_NOS, String(_atores[_com_bola]["nome"]) if _com_bola >= 0 else "")
		"defendeu":
			_mensagem("DEFENDEU!", COR_ELES, "o goleiro deles pegou")
		"trave":
			_mensagem("NA TRAVE!", COR_ELES, "por pouco")
		"por_cima":
			_mensagem("POR CIMA!", COR_ELES, "risca mais curto pra bola ir baixa")
		"fora":
			_mensagem("PRA FORA!", COR_ELES, "")
		"barreira":
			_mensagem("NA BARREIRA!", COR_ELES, "curva o dedo pra passar por cima")
		"curto":
			_mensagem("FRACO!", COR_ELES, "risca mais longo")
		"cortou":
			_mensagem("CORTOU!", COR_ELES, "a zaga leu o passe")
		"desarme":
			_mensagem("DESARMOU!", COR_ELES, "demorou com a bola")
		"afastou":
			_mensagem("A ZAGA AFASTOU", COR_ELES, "risca logo depois do cruzamento")
		_:
			_mensagem("PERDEU!", COR_ELES, "")


func _fim_do_tempo() -> void:
	_minuto = 90
	if _nos > _eles:
		_venceu = true
		_mostrar_resultado()
	elif _nos < _eles:
		_venceu = false
		_mostrar_resultado()
	else:
		fase = Fase.PEN_INTRO
		_t = 0.0
		_mensagem("PÊNALTIS!", COR_NOS, "3 cobranças cada, você bate primeiro")


# ------------------------------------------------------------------ montar um lance

func _limpar_lance() -> void:
	for a in _atores:
		var sp: Sprite2D = a["sp"]
		if is_instance_valid(sp):
			sp.queue_free()
	_atores = []
	_com_bola = -1
	_goleiro = -1
	_barreira = {}
	_caminho = PackedVector3Array()
	_tocando = false
	_limite = 0.0
	_bola_no.visible = false


func _ator(lado: String, papel: String, pos: Vector3, tier: int, id: String, nome: String) -> int:
	var olhar := "e" if pos.x > 0.5 else "d"
	var sp := GameData.sprite("racha/%s_parado_%s" % [id, olhar], _kit_rival if lado == "eles" else {})
	_atores_no.add_child(sp)
	_atores.append({"lado": lado, "papel": papel, "pos": pos, "sp": sp, "tier": tier, "id": id, "nome": nome, "de": pos})
	return _atores.size() - 1


func _nosso(i: int) -> Dictionary:
	if nossos.is_empty():
		return {"tier": 1, "id": "leo_pele", "nome": "Léo Pelé"}
	return nossos[i % nossos.size()]


## Arruma o lance: câmera, nossos, zaga, goleiro e a bola.
func _montar_lance(tipo: String) -> void:
	_limpar_lance()
	# quem bate é o melhor nosso; os outros ajudam
	var ordem := nossos.duplicate()
	ordem.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tier"]) > int(b["tier"]))
	var n0: Dictionary = ordem[0] if ordem.size() > 0 else _nosso(0)
	var n1: Dictionary = ordem[1] if ordem.size() > 1 else n0
	var n2: Dictionary = ordem[2] if ordem.size() > 2 else n1
	match tipo:
		"falta":
			var lado := -1.0 if _rng.randf() < 0.5 else 1.0
			var bx := lado * _rng.randf_range(2.0, 6.5)
			_cam = Partida.camera(bx * 0.45, 2400.0)
			_bola = Vector3(bx, Partida.RAIO_BOLA, 12.0)
			_com_bola = _ator("nos", "jogador", Vector3(bx - 0.9, 0, 11.0), int(n0["tier"]), String(n0["id"]), String(n0["nome"]))
			_ator("nos", "enfeite", Vector3(bx + lado * 7.0, 0, 19.0), int(n1["tier"]), String(n1["id"]), String(n1["nome"]))
			_ator("nos", "enfeite", Vector3(-lado * 5.0, 0, 25.0), int(n2["tier"]), String(n2["id"]), String(n2["nome"]))
			# barreira tapando o canto do lado da bola, goleiro no outro
			var z_bar := 12.0 + 9.15
			var k := 9.15 / (Partida.GOL_Z - 12.0)
			var x_trave := lado * 2.6
			var x_meio := lerpf(bx, x_trave, k)
			var larg := 4 * 0.55
			for i in 4:
				_ator("eles", "barreira", Vector3(x_meio - larg * 0.5 + 0.275 + i * 0.55, 0, z_bar), 3, _id_rival(i % 3), "")
			_barreira = {"z": z_bar, "x_min": x_meio - larg * 0.5 - 0.15, "x_max": x_meio + larg * 0.5 + 0.15, "altura": 2.05}
			_goleiro = _ator("eles", "goleiro", Vector3(-lado * 0.9, 0, 34.6), 3, _id_rival(1), "")
		"tabela":
			_cam = Partida.camera(0.0, 2400.0)
			_bola = Vector3(-4.6, Partida.RAIO_BOLA, 11.7)
			_com_bola = _ator("nos", "jogador", Vector3(-5.0, 0, 11.0), int(n1["tier"]), String(n1["id"]), String(n1["nome"]))
			_ator("nos", "jogador", Vector3(5.5, 0, 18.0), int(n0["tier"]), String(n0["id"]), String(n0["nome"]))
			_ator("nos", "jogador", Vector3(-2.0, 0, 25.0), int(n2["tier"]), String(n2["id"]), String(n2["nome"]))
			_ator("eles", "zaga", Vector3(-3.3, 0, 18.5), 3, _id_rival(0), "")
			_ator("eles", "zaga", Vector3(2.0, 0, 26.0), 3, _id_rival(2), "")
			_goleiro = _ator("eles", "goleiro", Vector3(0, 0, 34.6), 3, _id_rival(1), "")
		"escanteio":
			_cam = Partida.camera(-5.0, 2100.0)
			_bola = Vector3(-16.6, Partida.RAIO_BOLA, 31.3)
			_com_bola = _ator("nos", "jogador", Vector3(-17.2, 0, 30.6), int(n2["tier"]), String(n2["id"]), String(n2["nome"]))
			_ator("nos", "jogador", Vector3(-1.5, 0, 27.0), int(n0["tier"]), String(n0["id"]), String(n0["nome"]))
			_ator("nos", "jogador", Vector3(4.0, 0, 29.5), int(n1["tier"]), String(n1["id"]), String(n1["nome"]))
			_ator("eles", "zaga", Vector3(3.2, 0, 30.6), 3, _id_rival(0), "")
			_ator("eles", "zaga", Vector3(-4.5, 0, 29.0), 3, _id_rival(2), "")
			_goleiro = _ator("eles", "goleiro", Vector3(-0.8, 0, 34.6), 3, _id_rival(1), "")
		_:
			_cam = Partida.camera(0.0, 2400.0)
			_bola = Vector3(0.4, Partida.RAIO_BOLA, 5.6)
			_com_bola = _ator("nos", "jogador", Vector3(0, 0, 5.0), int(n2["tier"]), String(n2["id"]), String(n2["nome"]))
			_ator("nos", "jogador", Vector3(-8.0, 0, 13.0), int(n1["tier"]), String(n1["id"]), String(n1["nome"]))
			_ator("nos", "jogador", Vector3(8.5, 0, 15.0), int(n0["tier"]), String(n0["id"]), String(n0["nome"]))
			_ator("eles", "zaga", Vector3(-3.0, 0, 15.5), 3, _id_rival(0), "")
			_ator("eles", "zaga", Vector3(4.5, 0, 20.0), 3, _id_rival(2), "")
			_goleiro = _ator("eles", "goleiro", Vector3(0, 0, 34.6), 3, _id_rival(1), "")
	_goleiro_de = float((_atores[_goleiro]["pos"] as Vector3).x)
	_goleiro_alvo = _goleiro_de
	_bola_no.visible = true
	_limite = 0.0


func _montar_penalti(nosso: bool) -> void:
	_limpar_lance()
	_cam = Partida.camera(0.0, 2600.0)
	_bola = Vector3(0, Partida.RAIO_BOLA, 24.0)
	var k := _pen_nos.size() if nosso else _pen_eles.size()
	if nosso:
		var n := _nosso(k)
		_com_bola = _ator("nos", "jogador", Vector3(-0.8, 0, 22.8), int(n["tier"]), String(n["id"]), String(n["nome"]))
		_goleiro = _ator("eles", "goleiro", Vector3(0, 0, 34.6), 3, _id_rival(1), "")
		_goleiro_de = [-1.4, 0.0, 1.4][_rng.randi() % 3]       # ele já sai adiantado pra um lado
	else:
		_com_bola = _ator("eles", "jogador", Vector3(-0.8, 0, 22.8), 3, _id_rival(k % 3), "")
		var g := _nosso(0)
		_goleiro = _ator("nos", "goleiro", Vector3(0, 0, 34.6), int(g["tier"]), String(g["id"]), String(g["nome"]))
		_goleiro_de = 0.0
		_pen_canto = Partida.canto_do_adversario(_rng)
		_pen_pulo = 0
		_pen_pulou = false
		_pen_hora = 2.2
	_goleiro_alvo = _goleiro_de
	_bola_no.visible = true


# ------------------------------------------------------------------ passe e chute

func _passar(alvo: int) -> void:
	var de := _atores[_com_bola]
	var para := _atores[alvo]
	_passe_de = _bola
	var pos_alvo: Vector3 = para["pos"]
	_passe_ate = Vector3(pos_alvo.x + 0.3, Partida.RAIO_BOLA, pos_alvo.z - 0.3)
	_passe_para = alvo
	_passe_alto = _tipo == "escanteio"
	_passe_dur = clampf(_passe_de.distance_to(_passe_ate) / (13.0 if _passe_alto else 17.0), 0.35, 1.4)
	_passe_cortou = -1
	# a zaga corta se estiver no caminho (no cruzamento, só quem marca de perto o colega)
	for i in _atores.size():
		var a := _atores[i]
		if a["lado"] != "eles" or a["papel"] != "zaga":
			continue
		var p: Vector3 = a["pos"]
		if _passe_alto:
			if Vector2(p.x, p.z).distance_to(Vector2(pos_alvo.x, pos_alvo.z)) < 1.6 and _rng.randf() < 0.6:
				_passe_cortou = i
		elif Partida.distancia_ao_passe(p, _passe_de, _passe_ate) < 1.15:
			_passe_cortou = i
	if _passe_cortou >= 0:
		var pc: Vector3 = _atores[_passe_cortou]["pos"]
		_passe_ate = Vector3(pc.x, Partida.RAIO_BOLA, pc.z - 0.3)
		_passe_dur *= 0.7
	de["tem_bola"] = false
	_com_bola = -1
	fase = Fase.PASSE
	_t = 0.0


func _chutar(pontos: PackedVector2Array, dur: float) -> void:
	var chutador := _atores[_com_bola]
	var origem := _bola
	var dist := Partida.GOL_Z - origem.z
	var base_ang := atan2(-origem.x, dist)
	var extra := clampf((int(chutador["tier"]) - 1) * 0.25, 0.0, 3.0)
	var c := Partida.chute_do_risco(pontos, dur, dist, extra, base_ang)
	if c.is_empty():
		return
	_caminho = Partida.trajetoria(origem, c["v"], float(c["curva"]))
	_resultado = Partida.onde_parou(_caminho)
	# barreira (na falta) e zagueiro no caminho
	if Partida.barreira_bloqueia(_caminho, _barreira):
		_resultado = "barreira"
		_cortar_caminho_em(float(_barreira["z"]))
	elif _resultado == "dentro" or _resultado == "trave":
		var cruza := _caminho[_caminho.size() - 1]
		var tempo := Partida.tempo_ate_gol(_caminho)
		var vel := 4.8 + clampf((rival_forca - _forca_nossa()) * 0.06, -0.7, 0.9)
		var reacao := 0.12 if fase == Fase.PEN_NOS else 0.28
		if _resultado == "dentro" and Partida.goleiro_pega(cruza, tempo, _goleiro_de, vel, reacao):
			_resultado = "defendeu"
			_goleiro_alvo = cruza.x
		else:
			var lado := signf(cruza.x - _goleiro_de)
			_goleiro_alvo = _goleiro_de + lado * minf(2.4, maxf(0.0, tempo - reacao) * vel)
	else:
		var cruza2 := _caminho[_caminho.size() - 1]
		_goleiro_alvo = clampf(cruza2.x, -2.0, 2.0) * 0.5
	if _resultado == "dentro":
		_resultado = "gol"
	_caminho_t = 0.0
	fase = Fase.PEN_BOLA if fase == Fase.PEN_NOS else Fase.CHUTE
	_t = 0.0


func _forca_nossa() -> int:
	var s := 0
	for n in nossos:
		s += int(n["tier"])
	return s


func _cortar_caminho_em(z: float) -> void:
	var novo := PackedVector3Array()
	for p in _caminho:
		novo.append(p)
		if p.z >= z:
			break
	# a bola bate e volta um pouco
	var ult := novo[novo.size() - 1]
	for i in range(1, 13):
		var q := ult + Vector3(0.05 * i, -0.08 * i, -0.18 * i)
		q.y = maxf(Partida.RAIO_BOLA, q.y)
		novo.append(q)
	_caminho = novo


# ------------------------------------------------------------------ laço

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	match fase:
		Fase.SIMULANDO:
			_passo_simulado()
		Fase.ENTRE:
			_passo_entre()
		Fase.INTRO:
			if _t >= 1.5:
				_l_msg.text = ""
				_l_sub.text = ""
				fase = Fase.LANCE
				_t = 0.0
		Fase.LANCE:
			_passo_lance(delta)
		Fase.PASSE:
			_passo_passe()
		Fase.CHUTE, Fase.PEN_BOLA:
			_passo_chute(delta)
		Fase.POS_LANCE:
			if _t >= 1.5:
				_entre(_i + 1)
		Fase.PEN_INTRO:
			if _t >= 1.6:
				_proximo_penalti()
		Fase.PEN_NOS:
			if _t >= 12.0:
				_tocando = false
				_resultado = "curto"
				_fim_do_penalti()
		Fase.PEN_ELES:
			_passo_penalti_deles()
		Fase.RESULTADO:
			pass
	_atualizar_atores(delta)
	_atualizar_hud()
	queue_redraw()
	_cena.queue_redraw()
	_hud.queue_redraw()
	_telas.queue_redraw()
	_bola_no.queue_redraw()


func _passo_lance(delta: float) -> void:
	if _com_bola < 0:
		return
	var carregador: Vector3 = _atores[_com_bola]["pos"]
	# a zaga aperta quem está com a bola (na falta não tem pressão)
	if _tipo != "falta" and _t > 0.7 and _limite <= 0.0:
		for a in _atores:
			if a["lado"] != "eles" or a["papel"] != "zaga":
				continue
			var p: Vector3 = a["pos"]
			var para := Vector3(carregador.x, 0, carregador.z) - p
			if para.length() > 0.05:
				p += para.normalized() * minf(para.length(), 2.1 * delta)
				a["pos"] = p
			if Vector2(p.x, p.z).distance_to(Vector2(carregador.x, carregador.z)) < 1.15 and not _tocando:
				_fim_do_lance("desarme")
				return
	# no cruzamento, quem recebe tem pouco tempo para cabecear
	if _limite > 0.0 and _t >= _limite and not _tocando:
		_fim_do_lance("afastou")
		return
	if _t > 15.0 and not _tocando:
		_fim_do_lance("desarme")


func _passo_passe() -> void:
	var k := clampf(_t / _passe_dur, 0.0, 1.0)
	_bola = _passe_de.lerp(_passe_ate, k)
	if _passe_alto:
		_bola.y = Partida.RAIO_BOLA + sin(k * PI) * 4.2 + k * 1.3
	if k >= 1.0:
		if _passe_cortou >= 0:
			_fim_do_lance("cortou")
			return
		_com_bola = _passe_para
		var p: Vector3 = _atores[_com_bola]["pos"]
		_bola = Vector3(p.x + 0.3, 1.5 if _passe_alto else Partida.RAIO_BOLA, p.z - 0.3)
		fase = Fase.LANCE
		_t = 0.0
		_limite = 1.9 if _passe_alto else 0.0
		if _passe_alto:
			_l_dica1.text = "RISCA AGORA pra cabecear!"
			_l_dica2.text = ""


func _passo_chute(_delta: float) -> void:
	var dt := 1.0 / 60.0
	var idx := int(_t / dt)
	if idx < _caminho.size():
		_bola = _caminho[idx]
	else:
		var ult := _caminho[_caminho.size() - 1]
		if _resultado == "gol":
			# entra e morre na rede
			_bola = ult + Vector3(0, -0.4 * minf(1.0, (_t - _caminho.size() * dt) * 2.0), minf(1.4, (_t - _caminho.size() * dt) * 6.0))
			_bola.y = maxf(Partida.RAIO_BOLA, _bola.y)
		elif _resultado == "defendeu":
			_bola = ult + Vector3(0, 0, -minf(3.0, (_t - _caminho.size() * dt) * 8.0))
		else:
			_bola = ult
	if _t >= _caminho.size() * dt + 0.45:
		if fase == Fase.PEN_BOLA:
			_fim_do_penalti()
		else:
			_fim_do_lance(_resultado)


func _atualizar_atores(delta: float) -> void:
	if _cam.is_empty():
		return
	if _goleiro >= 0:
		var g := _atores[_goleiro]
		var p: Vector3 = g["pos"]
		var alvo := _goleiro_alvo if fase in [Fase.CHUTE, Fase.PEN_BOLA] else _goleiro_de
		if fase == Fase.LANCE and _com_bola >= 0:
			# o goleiro acompanha a bola de leve
			alvo = _goleiro_de + clampf(_bola.x * 0.12, -1.2, 1.2)
		p.x = move_toward(p.x, alvo, 6.0 * delta)
		g["pos"] = p
	for a in _atores:
		var sp: Sprite2D = a["sp"]
		var p: Vector3 = a["pos"]
		sp.position = _tela(p)
		var h := float(sp.texture.get_height()) if sp.texture else 240.0
		var s := Partida.escala(p.z, _cam) * ALTURA_BOLEIRO / (h * 0.9)
		sp.scale = Vector2.ONE * s
	# a bola fica no pé de quem tem, quando não está voando
	if fase in [Fase.LANCE, Fase.INTRO, Fase.PEN_NOS, Fase.PEN_ELES] and _com_bola >= 0 and _limite <= 0.0:
		var pc: Vector3 = _atores[_com_bola]["pos"]
		if fase == Fase.LANCE and _tipo != "falta":
			_bola = Vector3(pc.x + 0.35, Partida.RAIO_BOLA, pc.z - 0.25)
	_bola_no.position = _tela(Vector3(_bola.x, 0, _bola.z))
	var esc := Partida.escala(_bola.z, _cam)
	var r := maxf(7.0, Partida.RAIO_BOLA * esc * 1.6)
	_bola_sp.scale = Vector2.ONE * (r * 2.0 / 48.0)
	_bola_sp.position = _tela(_bola) - _bola_no.position
	_bola_sp.rotation += delta * (8.0 if fase in [Fase.CHUTE, Fase.PASSE, Fase.PEN_BOLA] else 0.0)


func _tela(p: Vector3) -> Vector2:
	return Partida.projetar(p, _cam, _cx(), _horizonte())


# ------------------------------------------------------------------ pênaltis

func _proximo_penalti() -> void:
	var r := Partida.penaltis(_pen_nos, _pen_eles)
	if r != 0:
		_venceu = r > 0
		_pen_texto = "%d x %d" % [_pen_nos.count(true), _pen_eles.count(true)]
		_mostrar_resultado()
		return
	var nosso := _pen_nos.size() <= _pen_eles.size()
	_montar_penalti(nosso)
	_l_msg.text = ""
	_l_sub.text = ""
	_t = 0.0
	if nosso:
		fase = Fase.PEN_NOS
		_l_dica1.text = "Sua vez: risca pra cima e escolhe o canto."
		_l_dica2.text = "O goleiro deles já saiu pra um lado."
	else:
		fase = Fase.PEN_ELES
		_l_dica1.text = "DEFENDE! Toca no canto pra pular."
		_l_dica2.text = "esquerda, meio ou direita"


func _zona_do_pulo(p: Vector2) -> int:
	var meio := _tela(Vector3(0, 1.2, Partida.GOL_Z))
	var larg := Partida.escala(Partida.GOL_Z, _cam) * Partida.TRAVE_X * 2.0
	if p.x < meio.x - larg / 6.0:
		return -1
	if p.x > meio.x + larg / 6.0:
		return 1
	return 0


func _passo_penalti_deles() -> void:
	# ele corre depois de 2,2 s (ou logo depois de você escolher o canto)
	if _t < _pen_hora or not _caminho.is_empty():
		return
	_resultado = Partida.penalti_deles(_pen_canto, _pen_pulo, _rng)
	var x := float(_pen_canto) * 2.6
	var y := _rng.randf_range(0.3, 1.7)
	if _resultado == "fora":
		x = float(_pen_canto if _pen_canto != 0 else 1) * 4.6
		y = 1.0
	_caminho = PackedVector3Array()
	var n := 26
	for i in n + 1:
		var k := float(i) / n
		_caminho.append(Vector3(lerpf(0.0, x, k), lerpf(Partida.RAIO_BOLA, y, k) + sin(k * PI) * 0.3, lerpf(24.0, Partida.GOL_Z, k)))
	_goleiro_alvo = float(_pen_pulo) * 2.1
	if _resultado == "defendeu":
		_goleiro_alvo = x
	_resultado = {"gol": "gol", "defendeu": "defendeu", "fora": "fora"}[_resultado]
	fase = Fase.PEN_BOLA
	_t = 0.0


func _fim_do_penalti() -> void:
	var nosso: bool = _atores.size() > 0 and _com_bola >= 0 and _atores[_com_bola]["lado"] == "nos"
	if _com_bola < 0:
		nosso = _pen_nos.size() <= _pen_eles.size()
	var gol := _resultado == "gol"
	if nosso:
		_pen_nos.append(gol)
		_mensagem("GOOOL!" if gol else "PERDEU!", COR_NOS if gol else COR_ELES, "")
	else:
		_pen_eles.append(gol)
		_mensagem("DEFENDEU!" if _resultado == "defendeu" else ("PRA FORA!" if not gol else "GOL DELES"), COR_NOS if not gol else COR_ELES, "")
	fase = Fase.PEN_INTRO
	_t = 0.0


# ------------------------------------------------------------------ resultado

func _mostrar_resultado() -> void:
	fase = Fase.RESULTADO
	_t = 0.0
	_limpar_lance()
	_mostrar_hud(false)
	_limpar_textos_tela()
	var cx := _cx()
	var titulo := "GANHAMOS!" if _venceu else "PERDEMOS..."
	if _pen_texto != "":
		titulo = "GANHAMOS NOS PÊNALTIS!" if _venceu else "PERDEMOS NOS PÊNALTIS"
	_rot(_textos_tela, titulo, Texto.LUCKIEST, 84 if titulo.length() < 14 else 60, COR_NOS if _venceu else COR_ELES, Vector2(cx, _y(0.3)), Texto.Ancora.MEIO, 14, 1000.0)
	_rot(_textos_tela, "%s  %d  x  %d  %s" % [MeuTime.sigla(_nosso_nome()), _nos, _eles, rival_nome.to_upper()], Texto.BOWLBY, 40, Texto.CREME, Vector2(cx, _y(0.4)), Texto.Ancora.MEIO, 10, 1000.0)
	if _pen_texto != "":
		_rot(_textos_tela, "pênaltis %s" % _pen_texto, Texto.KALAM, 40, Texto.CREME, Vector2(cx, _y(0.45)), Texto.Ancora.MEIO, 8, 900.0)
	var premio := premio_vitoria if _venceu else premio_consolo
	_rot(_textos_tela, ("+R$ %s e um troféu" if _venceu else "+R$ %s de consolo") % Economia.curto(premio), Texto.BOWLBY, 56, COR_NOS, Vector2(cx, _y(0.54)), Texto.Ancora.MEIO, 10, 1000.0)
	_botao("voltar", Rect2(cx - 300, _y(0.66), 600, 130), COR_VERDE, "VOLTAR PRO CAMPO", "")


# ------------------------------------------------------------------ HUD

func _mostrar_hud(sim: bool) -> void:
	for l in [_l_nome_nos, _l_nome_eles, _l_placar, _l_minuto, _l_dica1, _l_dica2, _l_msg, _l_sub]:
		(l as Label).visible = sim
	if sim:
		_l_nome_nos.text = MeuTime.sigla(_nosso_nome())
		_l_nome_eles.text = rival_nome.to_upper()
		_encaixar(_l_nome_eles, 30)
		_l_msg.text = ""
		_l_sub.text = ""


func _atualizar_hud() -> void:
	if not _l_placar.visible:
		return
	var cx := _cx()
	var topo := area_tela.position.y
	_por(_l_nome_nos, Vector2(cx - 250, topo + 108))
	_por(_l_nome_eles, Vector2(cx + 250, topo + 108))
	_l_placar.text = "%d x %d" % [_nos, _eles]
	_por(_l_placar, Vector2(cx, topo + 146))
	var em_pen: bool = fase in [Fase.PEN_INTRO, Fase.PEN_NOS, Fase.PEN_ELES, Fase.PEN_BOLA]
	_l_minuto.text = "PÊNALTIS" if em_pen else "%d'" % _minuto
	_por(_l_minuto, Vector2(cx, topo + 196))
	_por(_l_dica1, Vector2(cx, _y(0.905)))
	_por(_l_dica2, Vector2(cx, _y(0.945)))
	_por(_l_msg, Vector2(cx, _y(0.43)))
	_por(_l_sub, Vector2(cx, _y(0.48)))


func _desenhar_hud() -> void:
	if not _l_placar.visible:
		return
	var cx := _cx()
	var topo := area_tela.position.y
	# placar de madeira pendurado
	var r := Rect2(cx - 470, topo + 40, 940, 180)
	_hud.draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.4), true)
	_hud.draw_rect(r, Color("#3a2414"), true)
	_hud.draw_rect(r, Texto.TINTA, false, 6.0)
	_hud.draw_rect(Rect2(cx - 150, topo + 60, 300, 112), Color("#120a05"), true)
	# os lances: bolinha cheia para gol, vazia para o que passou
	var lances: Array = _plano.get("lances", [])
	if not lances.is_empty() and _modo == "jogou":
		for i in lances.size():
			var c := Vector2(cx - (lances.size() - 1) * 26 + i * 52, topo + 250)
			var cor := Color(1, 1, 1, 0.35)
			if i < _lances_log.size():
				cor = COR_NOS if _lances_log[i]["res"] == "gol" else COR_ELES
			elif i == _i:
				cor = Texto.CREME
			_hud.draw_circle(c, 16.0, Texto.TINTA)
			_hud.draw_circle(c, 12.0, cor)
	if fase in [Fase.PEN_INTRO, Fase.PEN_NOS, Fase.PEN_ELES, Fase.PEN_BOLA]:
		_desenhar_bolinhas_pen(_pen_nos, cx - 250, topo + 250)
		_desenhar_bolinhas_pen(_pen_eles, cx + 250, topo + 250)
	# faixa das dicas embaixo
	if _l_dica1.text != "":
		_hud.draw_rect(Rect2(area_tela.position.x, _y(0.865), area_tela.size.x, _y(0.965) - _y(0.865)), Color(0, 0, 0, 0.45), true)
	# risco do dedo
	if _tocando and _risco.size() > 1:
		var alvo := -1
		if fase == Fase.LANCE and _tipo != "falta":
			alvo = _colega_em(_dedo)
		if alvo >= 0 and alvo != _com_bola:
			var de := _tela(_bola)
			var ate := _tela(_atores[alvo]["pos"]) + Vector2(0, -30)
			_tracejado(de, ate, Color(COR_NOS, 0.9), 8.0)
			_hud.draw_arc(ate, 46.0, 0.0, TAU, 32, COR_NOS, 6.0, true)
		else:
			for i in range(1, _risco.size()):
				var a := float(i) / _risco.size()
				_hud.draw_line(_risco[i - 1], _risco[i], Color(1, 1, 1, 0.25 + 0.6 * a), 4.0 + 10.0 * a, true)
	# relógio do cruzamento
	if fase == Fase.LANCE and _limite > 0.0 and _com_bola >= 0:
		var c2 := _tela(_atores[_com_bola]["pos"]) + Vector2(0, -260)
		var k := clampf(1.0 - _t / _limite, 0.0, 1.0)
		_hud.draw_arc(c2, 34.0, -PI / 2, -PI / 2 + TAU * k, 32, COR_NOS, 9.0, true)
	# cantos para pular no pênalti deles
	if fase == Fase.PEN_ELES and not _pen_pulou:
		var meio := _tela(Vector3(0, 1.22, Partida.GOL_Z))
		var esc := Partida.escala(Partida.GOL_Z, _cam)
		var larg := esc * Partida.TRAVE_X * 2.0
		var alt := esc * Partida.TRAVESSAO
		for z in 3:
			var x0 := meio.x - larg * 0.5 + larg * z / 3.0
			var rr := Rect2(x0 + 4, meio.y - alt * 0.5 + 4, larg / 3.0 - 8, alt - 8)
			var pulsa := 0.25 + 0.15 * sin(_t * 8.0 + z)
			_hud.draw_rect(rr, Color(COR_NOS, pulsa), true)
			_hud.draw_rect(rr, COR_NOS, false, 4.0)


func _desenhar_bolinhas_pen(lista: Array, x: float, y: float) -> void:
	var n := maxi(3, lista.size())
	for i in n:
		var c := Vector2(x - (n - 1) * 20 + i * 40, y)
		_hud.draw_circle(c, 15.0, Texto.TINTA)
		var cor := Color(1, 1, 1, 0.3)
		if i < lista.size():
			cor = COR_VERDE if lista[i] else COR_ELES
		_hud.draw_circle(c, 11.0, cor)


func _tracejado(a: Vector2, b: Vector2, cor: Color, larg: float) -> void:
	var n := int(a.distance_to(b) / 26.0)
	for k in n:
		if k % 2 == 0:
			_hud.draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), cor, larg, true)


# ------------------------------------------------------------------ desenho: telas cheias

func _draw() -> void:
	var cheia: bool = fase in [Fase.VS, Fase.SIMULANDO, Fase.RESULTADO]
	if cheia:
		draw_rect(area_tela, Color(0.06, 0.03, 0.01, 0.92 * _escuro), true)


func _desenhar_telas() -> void:
	var cx := _cx()
	match fase:
		Fase.VS:
			# metade nossa (amarela) e metade deles (vermelha), cortadas na diagonal
			var t0 := _y(0.14)
			var t1 := _y(0.66)
			_telas.draw_colored_polygon(PackedVector2Array([Vector2(area_tela.position.x, t0), Vector2(cx + 60, t0),
				Vector2(cx - 60, t1), Vector2(area_tela.position.x, t1)]), Color(COR_NOS, 0.22))
			_telas.draw_colored_polygon(PackedVector2Array([Vector2(cx + 60, t0), Vector2(area_tela.end.x, t0),
				Vector2(area_tela.end.x, t1), Vector2(cx - 60, t1)]), Color(COR_ELES, 0.22))
			_telas.draw_line(Vector2(cx + 60, t0), Vector2(cx - 60, t1), Texto.CREME, 6.0, true)
			for i in 3:
				var y := _y(0.33 + i * 0.13)
				_anel(_telas, Vector2(cx - 400, y), 70.0, COR_NOS)
				_anel(_telas, Vector2(cx + 400, y), 70.0, COR_ELES)
		Fase.SIMULANDO:
			var r := Rect2(cx - 480, _y(0.12), 960, _y(0.84) - _y(0.12))
			_telas.draw_rect(Rect2(r.position + Vector2(10, 12), r.size), Color(0, 0, 0, 0.5), true)
			_telas.draw_rect(r, Color("#0d0d0f"), true)
			_telas.draw_rect(r, Color("#3a3a40"), false, 14.0)
			for k in range(0, int(r.size.y), 8):
				_telas.draw_line(Vector2(r.position.x + 10, r.position.y + k), Vector2(r.end.x - 10, r.position.y + k), Color(1, 1, 1, 0.025), 2.0)
		Fase.RESULTADO:
			var r2 := Rect2(cx - 460, _y(0.2), 920, _y(0.78) - _y(0.2))
			var caixa := StyleBoxFlat.new()
			caixa.bg_color = Color(0, 0, 0, 0.4)
			caixa.set_corner_radius_all(30)
			_telas.draw_style_box(caixa, Rect2(r2.position + Vector2(10, 14), r2.size))
			caixa.bg_color = COR_MADEIRA
			caixa.border_color = Texto.TINTA
			caixa.set_border_width_all(6)
			_telas.draw_style_box(caixa, r2)
	for id: String in _botoes:
		var r3: Rect2 = _botoes[id]["r"]
		var cor: Color = _botoes[id]["cor"]
		var desce := 6.0 if _apertado == id else 0.0
		_telas.draw_rect(Rect2(r3.position + Vector2(0, 10), r3.size), Color(0, 0, 0, 0.45), true)
		var rr := Rect2(r3.position + Vector2(0, desce), r3.size)
		_telas.draw_rect(rr, cor, true)
		_telas.draw_rect(Rect2(rr.position, Vector2(rr.size.x, 16)), Color(1, 1, 1, 0.18), true)
		_telas.draw_rect(rr, Texto.TINTA, false, 6.0)


func _anel(no: Node2D, c: Vector2, r: float, cor: Color) -> void:
	no.draw_set_transform(c, 0.0, Vector2(1.0, 0.3))
	no.draw_circle(Vector2.ZERO, r, Color(cor, 0.35))
	no.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, cor, 6.0, true)
	no.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------------ desenho: o campo do lance

func _desenhar_cena() -> void:
	if _cam.is_empty() or fase in [Fase.VS, Fase.SIMULANDO, Fase.RESULTADO, Fase.FECHADO]:
		return
	var a := area_tela
	var hz := _horizonte()
	var c := _cena
	# céu e casinhas do bairro atrás do muro
	c.draw_rect(Rect2(a.position, Vector2(a.size.x, hz - a.position.y + 200)), Color("#8fcfee"), true)
	c.draw_rect(Rect2(a.position.x, hz - 60, a.size.x, 260), Color("#b9e2f2"), true)
	var muro_base := _tela(Vector3(0, 0, 41.0)).y
	var muro_topo := _tela(Vector3(0, 3.0, 41.0)).y
	var casas := [Color("#d9a066"), Color("#c96f53"), Color("#e8d3a1"), Color("#9fb98a"), Color("#d4847a"), Color("#e2c27a")]
	var x := a.position.x - 40.0
	var i := 0
	while x < a.end.x:
		var larg := 120.0 + float((i * 37) % 70)
		var alt := 70.0 + float((i * 53) % 90)
		var cor: Color = casas[i % casas.size()]
		c.draw_rect(Rect2(x, muro_topo - alt, larg, alt + 20), cor, true)
		c.draw_rect(Rect2(x, muro_topo - alt, larg, alt + 20), Color(Texto.TINTA, 0.35), false, 3.0)
		c.draw_rect(Rect2(x + larg * 0.3, muro_topo - alt * 0.7, larg * 0.22, alt * 0.25), Color("#4a6b8a"), true)
		if i % 3 == 0:
			c.draw_line(Vector2(x + larg * 0.8, muro_topo - alt), Vector2(x + larg * 0.8, muro_topo - alt - 60), Texto.TINTA, 3.0)
		x += larg + 6.0
		i += 1
	# muro com propaganda pintada
	c.draw_rect(Rect2(a.position.x, muro_topo, a.size.x, muro_base - muro_topo + 2), Color("#d8d0bf"), true)
	c.draw_rect(Rect2(a.position.x, muro_topo, a.size.x, 10), Color("#b9b0a0"), true)
	var faixa := (muro_base - muro_topo)
	c.draw_rect(Rect2(a.position.x, muro_base - faixa * 0.32, a.size.x, faixa * 0.32), Color("#3f7a4a"), true)
	# gramado em perspectiva, com faixas
	var fundo := _tela(Vector3(0, 0, 41.0)).y
	c.draw_rect(Rect2(a.position.x, fundo, a.size.x, a.end.y - fundo), COR_GRAMA, true)
	var z := 41.0
	var k := 0
	while z > -12.0:
		var z2 := z - 4.0
		if k % 2 == 0:
			_quad_chao(Vector2(-80, z2), Vector2(80, z), COR_GRAMA_ESC)
		z = z2
		k += 1
	# terrão: as partes carecas do campo
	_mancha(Vector3(0, 0, 33.5), 4.5, 2.0, COR_TERRA)
	_mancha(Vector3(0, 0, 24.0), 2.2, 1.4, COR_TERRA)
	_mancha(Vector3(-6, 0, 14.0), 3.5, 2.2, Color(COR_TERRA, 0.7))
	_mancha(Vector3(9, 0, 22.0), 2.5, 1.6, Color(COR_TERRA, 0.6))
	# linhas de cal
	var giz := Color(COR_GIZ, 0.9)
	_linha_chao(Vector3(-60, 0, Partida.GOL_Z), Vector3(60, 0, Partida.GOL_Z), giz)
	_linha_chao(Vector3(-20.16, 0, Partida.GOL_Z), Vector3(-20.16, 0, 18.5), giz)
	_linha_chao(Vector3(20.16, 0, Partida.GOL_Z), Vector3(20.16, 0, 18.5), giz)
	_linha_chao(Vector3(-20.16, 0, 18.5), Vector3(20.16, 0, 18.5), giz)
	_linha_chao(Vector3(-9.16, 0, Partida.GOL_Z), Vector3(-9.16, 0, 29.5), giz)
	_linha_chao(Vector3(9.16, 0, Partida.GOL_Z), Vector3(9.16, 0, 29.5), giz)
	_linha_chao(Vector3(-9.16, 0, 29.5), Vector3(9.16, 0, 29.5), giz)
	var pts := PackedVector2Array()
	for s in 17:
		var ang := deg_to_rad(-127.0 + s * (254.0 / 16.0))
		var p := Vector3(sin(ang) * 9.15, 0, 24.0 - cos(ang) * 9.15)
		if p.z <= 18.5:
			pts.append(_tela(p))
	if pts.size() > 1:
		c.draw_polyline(pts, giz, maxf(2.0, Partida.escala(15.0, _cam) * 0.12), true)
	var mc := _tela(Vector3(0, 0, 24.0))
	c.draw_circle(mc, maxf(3.0, Partida.escala(24.0, _cam) * 0.15), giz)
	_desenhar_gol()
	# anéis dos jogadores no chão
	for idx in _atores.size():
		var at := _atores[idx]
		var pos: Vector3 = at["pos"]
		var e := Partida.escala(pos.z, _cam)
		var cor := COR_NOS if at["lado"] == "nos" else COR_ELES
		if at["papel"] == "enfeite":
			cor = Color(COR_NOS, 0.4)
		var pe := _tela(pos)
		c.draw_set_transform(pe, 0.0, Vector2(1.0, 0.32))
		var raio := e * (0.75 if idx == _com_bola else 0.55)
		c.draw_circle(Vector2.ZERO, raio, Color(cor, 0.28))
		c.draw_arc(Vector2.ZERO, raio, 0.0, TAU, 32, cor, maxf(3.0, e * 0.07), true)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# setinha em cima de quem está com a bola
	if _com_bola >= 0 and fase in [Fase.LANCE, Fase.PEN_NOS, Fase.INTRO]:
		var pc: Vector3 = _atores[_com_bola]["pos"]
		var topo := _tela(Vector3(pc.x, ALTURA_BOLEIRO + 0.45 + 0.08 * sin(_t * 6.0), pc.z))
		c.draw_colored_polygon(PackedVector2Array([topo + Vector2(-18, -22), topo + Vector2(18, -22), topo]), COR_NOS)


func _quad_chao(a: Vector2, b: Vector2, cor: Color) -> void:
	# a e b são (x, z) dos cantos opostos
	var pts := PackedVector2Array([_tela(Vector3(a.x, 0, a.y)), _tela(Vector3(b.x, 0, a.y)),
		_tela(Vector3(b.x, 0, b.y)), _tela(Vector3(a.x, 0, b.y))])
	_cena.draw_colored_polygon(pts, cor)


func _mancha(centro: Vector3, rx: float, rz: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var ang := TAU * i / 20.0
		var w := 1.0 + 0.12 * sin(ang * 3.0 + centro.x)
		pts.append(_tela(centro + Vector3(cos(ang) * rx * w, 0, sin(ang) * rz * w)))
	_cena.draw_colored_polygon(pts, cor)


func _linha_chao(a: Vector3, b: Vector3, cor: Color) -> void:
	var n := 10
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		var larg := maxf(2.0, Partida.escala((p.z + q.z) * 0.5, _cam) * 0.12)
		_cena.draw_line(_tela(p), _tela(q), cor, larg, true)


func _desenhar_gol() -> void:
	var c := _cena
	var tx := Partida.TRAVE_X
	var tb := Partida.TRAVESSAO
	var gz := Partida.GOL_Z
	var fz := gz + 2.0
	var rede := Color(1, 1, 1, 0.45)
	# rede: fundo, lados e teto
	for i in 13:
		var x := lerpf(-tx, tx, i / 12.0)
		c.draw_line(_tela(Vector3(x, 0, fz)), _tela(Vector3(x, tb * 0.8, fz)), rede, 2.0, true)
		c.draw_line(_tela(Vector3(x, tb, gz)), _tela(Vector3(x, tb * 0.8, fz)), rede, 2.0, true)
	for i in 7:
		var y := lerpf(0.0, tb * 0.8, i / 6.0)
		c.draw_line(_tela(Vector3(-tx, y, fz)), _tela(Vector3(tx, y, fz)), rede, 2.0, true)
	for lado in [-1.0, 1.0]:
		for i in 5:
			var zz := lerpf(gz, fz, i / 4.0)
			var hh := lerpf(tb, tb * 0.8, i / 4.0)
			c.draw_line(_tela(Vector3(lado * tx, 0, zz)), _tela(Vector3(lado * tx, hh, zz)), rede, 2.0, true)
	# traves e travessão
	var e := Partida.escala(gz, _cam)
	var larg := maxf(5.0, e * 0.14)
	var sombra := Color(0, 0, 0, 0.25)
	c.draw_line(_tela(Vector3(-tx, 0, gz)) + Vector2(4, 0), _tela(Vector3(-tx, tb, gz)) + Vector2(4, 0), sombra, larg, true)
	c.draw_line(_tela(Vector3(tx, 0, gz)) + Vector2(4, 0), _tela(Vector3(tx, tb, gz)) + Vector2(4, 0), sombra, larg, true)
	c.draw_line(_tela(Vector3(-tx, 0, gz)), _tela(Vector3(-tx, tb, gz)), Color.WHITE, larg, true)
	c.draw_line(_tela(Vector3(tx, 0, gz)), _tela(Vector3(tx, tb, gz)), Color.WHITE, larg, true)
	c.draw_line(_tela(Vector3(-tx - 0.06, tb, gz)), _tela(Vector3(tx + 0.06, tb, gz)), Color.WHITE, larg, true)


func _desenhar_bola() -> void:
	if not _bola_no.visible:
		return
	var e := Partida.escala(_bola.z, _cam)
	var r := maxf(7.0, Partida.RAIO_BOLA * e * 1.6)
	var some := clampf(1.0 - _bola.y / 6.0, 0.3, 1.0)
	_bola_no.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	_bola_no.draw_circle(Vector2.ZERO, r * 1.2, Color(0, 0, 0, 0.35 * some))
	_bola_no.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
