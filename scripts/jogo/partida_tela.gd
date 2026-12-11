class_name PartidaTela
extends Node2D
## O racha de verdade. Depois do BORA! abre esta tela por cima do campo (o campo
## continua rendendo atrás). Primeiro o "vs" com os dois times; aí você escolhe:
## - JOGAR: os melhores momentos, 3 ou 4 lances (falta, tabela, escanteio, contra-ataque
##   e, às vezes, um pênalti a favor ou contra; no máximo um por racha).
##   Risca da bola até o gol para chutar: a bola segue o risco (curva, cavadinha).
##   Arrasta da bola até um colega para tocar. Toca num colega e depois num lugar do
##   campo para ele correr pra lá (a tabela). No pênalti contra, toca no canto para pular.
##   O adversário marca entre os lances, mas nunca mais que o número de lances: quem faz
##   todos no mínimo empata. Empate fica empate.
## - SIMULAR: o telão corre os 90 minutos com os lances do jogo.
## A câmera muda conforme o lance, como na TV: de lado e alta para tocar, atrás de quem
## chuta na hora do chute, atrás do nosso gol no pênalti contra.
## No fim, `resposta` recebe {"venceu", "nos", "eles", "penaltis", "modo", "lances"}.

enum Fase { FECHADO, VS, SIMULANDO, ENTRE, INTRO, LANCE, PASSE, CHUTE, POS_LANCE, PEN_ELES, RESULTADO }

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
	"escanteio": "ESCANTEIO",
	"contra": "CONTRA-ATAQUE",
	"penalti": "PÊNALTI PRA NÓS!",
}
const ALTURA_BOLEIRO := 1.8
const RAIO_TOQUE := 95.0
## Quanto o dedo pode andar e ainda contar como um toque (e não um risco).
const TOQUE_CURTO := 28.0
const CORRIDA := 6.5
const CORRIDA_ZAGA := 4.3

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var fase := Fase.FECHADO
## Quem mostra o "como funciona" (o main liga): func(paginas: Array, resposta: Callable).
var abrir_tutorial: Callable

## Os nossos que foram para a placa: [{"tier", "id", "nome"}].
var nossos: Array[Dictionary] = []
var rival_nome := "Rua de Cima FC"
## Uniforme e escudo do adversário (sorteados pelo nome dele quando a tela abre).
var _time_rival: Dictionary = {}
var _kit_rival: Dictionary = {}
var rival_forca := 4
## O clube de mentirinha do rival (estágio 2 em diante). Vazio: time do bairro inventado pelo nome.
var rival_time: Dictionary = {}
var chance := 0.5
var premio_vitoria := 0.0
var premio_consolo := 0.0

var _resposta: Callable
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _relogio := 0.0
var _escuro := 0.0
var _plano: Dictionary = {}
var _i := 0
var _nos := 0
var _eles := 0
var _minuto := 0
var _min_de := 0
var _min_ate := 0
var _gol_entre := false
var _pen_entre := false
var _modo := ""
var _lances_log: Array = []
var _pen_texto := ""
var _sim: Dictionary = {}
var _sim_mostrados := 0
var _chave_sim := ""
var _venceu := false

# lance
var _tipo := ""
var _cam: Dictionary = {}
var _cam_de: Dictionary = {}
var _cam_para: Dictionary = {}
var _cam_t := 1.0
var _atores: Array[Dictionary] = []
var _com_bola := -1
var _goleiro := -1
var _chutador := -1
var _bola := Vector3.ZERO
var _caminho := PackedVector3Array()
var _resultado := ""
var _barreira: Dictionary = {}
var _goleiro_de := 0.0
var _goleiro_alvo := 0.0
var _goleiro_lado := 0.0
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
var _pen_hora := 2.4
var _escolhido := -1
var _depois_pen := false
# disputa de pênaltis (empate no fim): gols e cobranças de cada lado
var _disputa := false
var _dp_nos := 0
var _dp_eles := 0
var _dp_bn := 0
var _dp_be := 0
var _dp_log: Array = []
var _dp_batedor: Dictionary = {}
# rastro da bola no chute (posições no mundo)
var _rastro := PackedVector3Array()

# toque
var _tocando := false
var _apertou_em := Vector2.ZERO
var _apertou_ms := 0
var _risco := PackedVector2Array()
var _risco_ms := 0
var _dedo := Vector2.ZERO

# nós e textos
var _cena: Node2D
## O que muda todo quadro em cima do campo (anéis no pé e setinha). O cenário (_cena) só
## é redesenhado quando a câmera anda ou a rede está balançando.
var _cena_viva: Node2D
var _chave_cena := 0
var _chave_telas := 0
## Rede estufando depois do gol: tempo que falta (s) e onde a bola bateu.
var _rede_t := 0.0
var _rede_p := Vector3.ZERO
var _flash := 0.0
## A bola já chegou no fim do caminho do chute (o "impacto" só toca uma vez).
var _bateu := false
var _atores_no: Node2D
var _bola_no: Node2D
var _bola_sp: Sprite2D
var _hud: Node2D
var _telas: Node2D
var _textos_tela: Node2D
var _poster: Node2D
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
	_cena_viva = Node2D.new()
	_cena_viva.draw.connect(_desenhar_cena_viva)
	add_child(_cena_viva)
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
	_l_minuto = _rot(_hud, "", Texto.ANTON, 34, COR_NOS, Vector2.ZERO, Texto.Ancora.MEIO, 8, 320.0)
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
	_pen_texto = ""
	_modo = ""
	_t = 0.0
	_escuro = 0.0
	_time_rival = MeuTime.uniforme_visitante(rival_time, Estado.meu_time) if not rival_time.is_empty() \
		else MeuTime.time_rival(rival_nome, Estado.meu_time)
	_kit_rival = MeuTime.kit(_time_rival)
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
	return _y(float(_cam.get("hz", 0.2)))


# ------------------------------------------------------------------ VS

func _mostrar_vs() -> void:
	fase = Fase.VS
	_t = 0.0
	# o cartaz bate no muro: pá!
	Juice.som("carimbo")
	Juice.tremer(0.35)
	Juice.vibrar(40, 0.5)
	_limpar_textos_tela()
	_mostrar_hud(false)
	# A tela do VS é um cartaz de lambe-lambe colado no muro, como os de jogo e de baile
	# que a gente vê nos postes do bairro: faixas de papel colorido e letra preta grossa.
	_poster = Node2D.new()
	_textos_tela.add_child(_poster)
	var r := _cartaz()
	var cx := r.get_center().x
	var h := r.size.y
	var y0 := r.position.y
	var tinta := Texto.TINTA
	_rot(_poster, "A VÁRZEA APRESENTA", Texto.ANTON, 34, tinta, Vector2(cx, y0 + h * 0.052), Texto.Ancora.MEIO, 0, 800.0)
	_rot(_poster, "GRANDE RACHA", Texto.BOWLBY, 108, tinta, Vector2(cx, y0 + h * 0.145), Texto.Ancora.MEIO, 0, r.size.x - 70)
	_rot(_poster, "X", Texto.BOWLBY, 150, tinta, Vector2(cx, y0 + h * 0.37), Texto.Ancora.MEIO, 0, 200.0)
	_rot(_poster, _nosso_nome().to_upper(), Texto.ANTON, 48, tinta, Vector2(cx - 245, y0 + h * 0.462), Texto.Ancora.MEIO, 0, 400.0)
	_rot(_poster, rival_nome.to_upper(), Texto.ANTON, 48, tinta, Vector2(cx + 245, y0 + h * 0.462), Texto.Ancora.MEIO, 0, 400.0)
	_rot(_poster, "força %d" % _forca_nossa(), Texto.KALAM, 32, Color(tinta, 0.75), Vector2(cx - 245, y0 + h * 0.5), Texto.Ancora.MEIO, 0, 300.0)
	_rot(_poster, "força %d" % rival_forca, Texto.KALAM, 32, Color(tinta, 0.75), Vector2(cx + 245, y0 + h * 0.5), Texto.Ancora.MEIO, 0, 300.0)
	# os boleiros, em pé na faixa amarela: os nossos à esquerda olhando pro meio
	var piso := y0 + h * 0.735
	var n := mini(3, nossos.size())
	for i in n:
		var nd: Dictionary = nossos[i]
		var x := cx - 380.0 + i * 120.0
		var sp := GameData.sprite("racha/%s_parado_d" % String(nd["id"]))
		sp.position = Vector2(x, piso)
		sp.scale = Vector2.ONE * 1.0
		_poster.add_child(sp)
		_rot(_poster, String(nd["nome"]), Texto.KALAM, 25, tinta, Vector2(x, piso + 36), Texto.Ancora.MEIO, 0, 125.0)
		_rot(_poster, "nível %d" % int(nd["tier"]), Texto.ANTON, 24, tinta, Vector2(x, piso + 66), Texto.Ancora.MEIO, 0, 125.0)
	for i in 3:
		var x := cx + 380.0 - i * 120.0
		var sp := GameData.sprite("racha/%s_parado_e" % _id_rival(i), _kit_rival)
		sp.position = Vector2(x, piso)
		sp.scale = Vector2.ONE * 1.0
		_poster.add_child(sp)
		_rot(_poster, "nível %d" % _tier_rival(i), Texto.ANTON, 24, tinta, Vector2(x, piso + 66), Texto.Ancora.MEIO, 0, 125.0)
	# a faixa preta de baixo: a chance e o prêmio, em amarelo
	var amarelo := Color("#ffe234")
	_rot(_poster, "CHANCE", Texto.ANTON, 30, amarelo, Vector2(r.position.x + 165, y0 + h * 0.86), Texto.Ancora.MEIO, 0, 260.0)
	_rot(_poster, Economia.porcento(chance), Texto.ANTON, 92, amarelo, Vector2(r.position.x + 165, y0 + h * 0.945), Texto.Ancora.MEIO, 0, 260.0)
	_rot(_poster, "VALENDO", Texto.ANTON, 30, amarelo, Vector2(cx + 140, y0 + h * 0.86), Texto.Ancora.MEIO, 0, 560.0)
	_rot(_poster, "R$ %s + TROFÉU" % Economia.curto(premio_vitoria), Texto.BOWLBY, 52, amarelo, Vector2(cx + 140, y0 + h * 0.925), Texto.Ancora.MEIO, 0, 560.0)
	_rot(_poster, "entrada franca  •  traga a chuteira", Texto.KALAM, 26, Color(Texto.CREME, 0.8), Vector2(cx + 140, y0 + h * 0.972), Texto.Ancora.MEIO, 0, 560.0)
	var bx := _cx()
	_botao("jogar", Rect2(bx - 330, _y(0.735), 660, 150), COR_VERDE, "JOGAR", "você risca os lances")
	_botao("simular", Rect2(bx - 260, _y(0.835), 520, 110), COR_MADEIRA, "SIMULAR", "")
	_mexer_cartaz()


## Onde fica o cartaz (sem a animação).
func _cartaz() -> Rect2:
	var cx := _cx()
	return Rect2(cx - 470, _y(0.035), 940, _y(0.705) - _y(0.035))


## A transformação do cartaz: ele chega "batido" no muro (grande e torto) e assenta.
func _xf_cartaz() -> Transform2D:
	var r := _cartaz()
	var k := clampf(_t / 0.42, 0.0, 1.0)
	var e := 1.0 + 2.70158 * pow(k - 1.0, 3) + 1.70158 * pow(k - 1.0, 2)   # sai e volta (ease out back)
	var esc := lerpf(1.3, 1.0, e)
	var giro := lerpf(-0.12, -0.012, e)
	var pivo := r.get_center()
	return Transform2D(giro, Vector2(esc, esc), 0.0, pivo) * Transform2D(0.0, -pivo)


func _mexer_cartaz() -> void:
	if is_instance_valid(_poster):
		_poster.transform = _xf_cartaz()


func _tier_rival(i: int) -> int:
	var f := GameData.estagio_faixa(Estado.estagio)
	return clampi(int(rival_forca / 3.0) - 1 + i, f[0], f[1])


func _nosso_nome() -> String:
	return String(MeuTime.limpar(Estado.meu_time)["nome"])


func _id_rival(i: int) -> String:
	# rosto dos adversários: boleiros do estágio perto da força deles, sempre os mesmos no mesmo racha
	var j := GameData.jogador_por_tier(_tier_rival(i))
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


func _forca_nossa() -> int:
	var s := 0
	for n in nossos:
		s += int(n["tier"])
	return s


# ------------------------------------------------------------------ toque (vem do main)

func tocar(p: Vector2) -> void:
	_dedo = p
	_apertou_em = p
	_apertou_ms = Time.get_ticks_msec()
	match fase:
		Fase.VS, Fase.RESULTADO:
			_apertado = _botao_em(p)
			if _apertado != "":
				Juice.som("toque")
				Juice.vibrar(10, 0.2)
			_telas.queue_redraw()
		Fase.SIMULANDO:
			_t = maxf(_t, 99.0)      # um toque pula para o fim do telão
		Fase.INTRO:
			_t = maxf(_t, 1.4)
		Fase.LANCE:
			if _com_bola >= 0 and _perto_da_bola(p):
				_tocando = true
				_risco = PackedVector2Array([p])
				_risco_ms = Time.get_ticks_msec()
		Fase.PEN_ELES:
			if not _pen_pulou:
				_pen_pulo = _zona_do_pulo(p)
				_pen_pulou = true
				_pen_hora = minf(_pen_hora, _t + 0.35)


## Espaço ou Enter no computador: o botão principal de cada tela.
func tecla_acao() -> void:
	match fase:
		Fase.VS:
			_comecar_jogo()
		Fase.RESULTADO:
			_fechar()
		Fase.SIMULANDO:
			_t = maxf(_t, 99.0)
		Fase.INTRO:
			_t = maxf(_t, 1.4)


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
		Fase.LANCE:
			var curto := p.distance_to(_apertou_em) < TOQUE_CURTO and Time.get_ticks_msec() - _apertou_ms < 450
			if _tocando:
				_tocando = false
				_risco.append(p)
				if not curto:
					_soltou_risco()
					return
			if curto:
				_toque_no_campo(p)


## O dedo começou na bola (ou em quem está com ela)? Na falta e no pênalti vale em qualquer lugar.
func _perto_da_bola(p: Vector2) -> bool:
	if _tipo == "falta" or _tipo == "penalti":
		return true
	var pe := _tela(_atores[_com_bola]["pos"])
	return p.distance_to(_tela(_bola)) < RAIO_TOQUE * 1.5 or p.distance_to(pe + Vector2(0, -60)) < RAIO_TOQUE * 1.5


## Um toque (sem risco): escolhe um colega e depois o lugar para onde ele corre.
func _toque_no_campo(p: Vector2) -> void:
	if _tipo == "falta" or _tipo == "penalti":
		return
	var c := _colega_em(p)
	if c >= 0 and c != _com_bola:
		_escolhido = -1 if _escolhido == c else c
		return
	if _escolhido >= 0:
		var q := Partida.no_chao(p, _cam, _cx(), _horizonte())
		var carregador: Vector3 = _atores[_com_bola]["pos"] if _com_bola >= 0 else Vector3.ZERO
		q.x = clampf(q.x, -19.0, 19.0)
		q.z = clampf(q.z, carregador.z - 3.0, Partida.GOL_Z - 2.5)
		_atores[_escolhido]["alvo"] = q
		_atores[_escolhido]["marca"] = q
		_atores[_escolhido]["marca_t"] = 0.6
		_escolhido = -1


func _soltou_risco() -> void:
	if _com_bola < 0:
		return
	var fim := _risco[_risco.size() - 1]
	# soltou em cima de um colega: passe (risco em arco: passe pelo alto)
	if _tipo != "falta" and _tipo != "penalti":
		var alvo := _colega_do_risco(_risco)
		if alvo >= 0 and alvo != _com_bola:
			_passar(alvo, _risco_em_arco(_risco))
			return
	var dur := float(Time.get_ticks_msec() - _risco_ms) / 1000.0
	_chutar(_risco, dur)


## O risco sobe bem acima da reta entre o começo e o fim? (para o passe pelo alto)
func _risco_em_arco(r: PackedVector2Array) -> bool:
	if r.size() < 3:
		return false
	var a := r[0]
	var b := r[r.size() - 1]
	var corda := b - a
	if corda.length() < 40.0:
		return false
	var maior := 0.0
	for p in Partida.suavizar(r, 16):
		var t := clampf((p - a).dot(corda) / corda.length_squared(), 0.0, 1.0)
		maior = maxf(maior, (a + corda * t).y - p.y)
	return maior > maxf(60.0, corda.length() * 0.18)


## Para quem é o passe? Com folga, para um leigo acertar: vale soltar perto do colega
## (bem mais que o tamanho dele) ou riscar na direção dele, mesmo terminando antes.
## Risco que termina na boca do gol é chute, não passe.
func _colega_do_risco(r: PackedVector2Array) -> int:
	if r.size() < 2 or _com_bola < 0:
		return -1
	var fim := r[r.size() - 1]
	var em_cima := _colega_em(fim)
	if em_cima >= 0 and em_cima != _com_bola:
		return em_cima
	if _no_gol_da_tela(fim):
		return -1
	var perto := _colega_em(fim, 1.9)
	if perto >= 0 and perto != _com_bola:
		return perto
	var de := _tela(_bola)
	var dir := fim - r[0]
	if dir.length() < 60.0:
		return -1
	var melhor := -1
	var menor := deg_to_rad(24.0)
	for i in _atores.size():
		var a := _atores[i]
		if a["lado"] != "nos" or a["papel"] != "jogador" or i == _com_bola:
			continue
		var c := _tela(a["pos"]) + Vector2(0, -0.45 * ALTURA_BOLEIRO * Partida.escala(a["pos"], _cam))
		var para := c - de
		if para.length() < 40.0 or dir.length() < para.length() * 0.35:
			continue
		var ang := absf(dir.angle_to(para))
		if ang < menor:
			menor = ang
			melhor = i
	return melhor


## O ponto da tela está na boca do gol (com uma folguinha)?
func _no_gol_da_tela(p: Vector2) -> bool:
	if _cam.is_empty():
		return false
	var q := Partida.no_gol(p, _cam, _cx(), _horizonte())
	return absf(q.x) < Partida.TRAVE_X + 1.2 and q.y > 0.0 and q.y < Partida.TRAVESSAO + 1.5 and \
		Partida.profundidade(Vector3(0, 0, Partida.GOL_Z), _cam) > 1.0


func _colega_em(p: Vector2, folga: float = 1.0) -> int:
	var melhor := -1
	var dist := INF
	for i in _atores.size():
		var a := _atores[i]
		if a["lado"] != "nos" or a["papel"] != "jogador":
			continue
		var e := Partida.escala(a["pos"], _cam)
		var c := _tela(a["pos"]) + Vector2(0, -0.45 * ALTURA_BOLEIRO * e)
		var d := p.distance_to(c)
		if d < maxf(RAIO_TOQUE, 0.6 * ALTURA_BOLEIRO * e) * folga and d < dist:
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
	if not Estado.viu_tutorial("racha") and abrir_tutorial.is_valid() and plano.is_empty():
		abrir_tutorial.call(PartidaTela.paginas_tutorial(), func() -> void:
			Estado.marcar_tutorial("racha")
			_comecar_jogo_de_fato(plano))
		return
	_comecar_jogo_de_fato(plano)


func _comecar_jogo_de_fato(plano: Dictionary) -> void:
	_modo = "jogou"
	Juice.som("apito")
	fase = Fase.ENTRE
	_limpar_textos_tela()
	_plano = plano if not plano.is_empty() else Partida.plano(chance, _rng)
	if not _plano.has("penalti_deles"):
		_plano["penalti_deles"] = -1
	_i = 0
	_minuto = 0
	_nos = 0
	_eles = 0
	_lances_log = []
	_disputa = false
	_dp_log = []
	_pen_texto = ""
	_cam = Partida.camera()
	_cam_t = 1.0
	_mostrar_hud(true)
	_entre(0)


## Entre um lance e outro: o relógio corre e o adversário pode marcar (ou ganhar um pênalti).
func _entre(i: int) -> void:
	fase = Fase.ENTRE
	_t = 0.0
	_i = i
	var lances: Array = _plano["lances"]
	var minutos: Array = _plano["minutos"]
	_min_de = _minuto
	_min_ate = int(minutos[i]) if i < lances.size() else 90
	_pen_entre = int(_plano.get("penalti_deles", -1)) == i
	_gol_entre = int((_plano["gols_deles"] as Array)[i]) > 0 and not _pen_entre
	_limpar_lance()
	_l_msg.text = ""
	_l_sub.text = ""
	_l_dica1.text = ""
	_l_dica2.text = ""


func _passo_entre() -> void:
	var dur := 2.2 if _gol_entre or _pen_entre else 1.1
	_minuto = int(lerpf(_min_de, _min_ate, clampf(_t / dur, 0.0, 1.0)))
	if _gol_entre and _t >= dur * 0.45 and _l_msg.text == "":
		_eles += 1
		_mensagem("GOL DELES", COR_ELES, "%d' %s marcou" % [_minuto, rival_nome])
	if _pen_entre and _t >= dur * 0.45 and _l_msg.text == "":
		_mensagem("PÊNALTI PRA ELES", COR_ELES, "%d' agora é com o goleiro" % _minuto)
	if _t >= dur + (0.6 if _gol_entre or _pen_entre else 0.0):
		if _pen_entre:
			_pen_entre = false
			_montar_penalti_deles()
			return
		_seguir_depois_do_entre()


func _seguir_depois_do_entre() -> void:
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
	_mensagem(NOMES_LANCE.get(_tipo, "LANCE"), Texto.CREME, "lance %d de %d" % [_i + 1, lances.size()])
	_encaixar(_l_msg, 64)
	_dicas()


## As duas linhas de ajuda embaixo, conforme o lance e o que já aconteceu nele.
func _dicas() -> void:
	var toque := Tutorial.no_toque()
	var risca := "Risca" if toque else "Arrasta"
	match _tipo:
		"falta", "penalti":
			_l_dica1.text = "%s até o gol: a bola vai onde seu dedo parar." % risca
			_l_dica2.text = "No canto, longe do goleiro, entra. No meio ele pega."
		"escanteio":
			_l_dica1.text = "%s da bola até um colega na área pra cruzar." % risca
			_l_dica2.text = "Toca num colega e depois num lugar: ele corre pra lá."
		_:
			_l_dica1.text = "%s na direção de um colega pra tocar, ou até o gol pra chutar." % risca
			_l_dica2.text = "Sem pressa: ninguém toma a bola enquanto você pensa."
	_encaixar(_l_dica1, 36)
	_encaixar(_l_dica2, 34)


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
	_tocando = false
	_escolhido = -1
	if _disputa:
		_dp_bn += 1
		var fez := res == "gol"
		_dp_nos += 1 if fez else 0
		_dp_log.append({"lado": "nos", "gol": fez})
		_l_dica1.text = ""
		_l_dica2.text = ""
		var quem2 := _chutador if _chutador >= 0 else _com_bola
		if fez:
			Faiscas.soltar(self, Vector2(_cx(), _y(0.32)), Faiscas.Tipo.CONFETE, 26, 1.2)
			_mensagem("GOOOL!", COR_NOS, String(_atores[quem2]["nome"]) if quem2 >= 0 else "")
			if quem2 >= 0:
				_pose(_atores[quem2], "comemora", 9.0)
		else:
			_mensagem("PERDEU!" if res != "defendeu" else "DEFENDEU!", COR_ELES, "pênaltis %d x %d" % [_dp_nos, _dp_eles])
		return
	_lances_log.append({"tipo": _tipo, "res": res})
	_l_dica1.text = ""
	_l_dica2.text = ""
	match res:
		"gol":
			_nos += 1
			Faiscas.soltar(self, Vector2(_cx(), _y(0.32)), Faiscas.Tipo.CONFETE, 34, 1.3)
			var quem := _chutador if _chutador >= 0 else _com_bola
			_mensagem("GOOOL!", COR_NOS, String(_atores[quem]["nome"]) if quem >= 0 else "")
			if quem >= 0:
				_pose(_atores[quem], "comemora", 9.0)
		"defendeu":
			_mensagem("DEFENDEU!", COR_ELES, "o goleiro deles pegou")
		"trave":
			_mensagem("NA TRAVE!", COR_ELES, "por pouco")
		"por_cima":
			_mensagem("POR CIMA!", COR_ELES, "termina o risco dentro do gol")
		"fora":
			_mensagem("PRA FORA!", COR_ELES, "termina o risco dentro do gol")
		"barreira":
			_mensagem("NA BARREIRA!", COR_ELES, "curva o risco ou faz um arco por cima")
		"curto":
			_mensagem("FRACO!", COR_ELES, "risca até o gol")
		"cortou":
			Juice.som("defesa", 0.85, -4.0)
			Juice.vibrar(30, 0.4)
			_mensagem("CORTOU!", COR_ELES, "a zaga leu o passe")
		"desarme":
			Juice.som("defesa", 0.85, -4.0)
			Juice.vibrar(30, 0.4)
			_mensagem("DESARMOU!", COR_ELES, "demorou com a bola")
		"afastou":
			_mensagem("A ZAGA AFASTOU", COR_ELES, "risca logo depois do cruzamento")
		_:
			_mensagem("PERDEU!", COR_ELES, "")


func _fim_do_tempo() -> void:
	_minuto = 90
	Juice.som("apito_fim")
	if _nos == _eles:
		_comecar_disputa()
		return
	_venceu = _nos > _eles
	_mostrar_resultado()


## Empate no fim: pênaltis. 3 cobranças para cada lado, alternando (nós primeiro);
## empatou de novo, alternadas até um errar. Os batedores se repetem pela ordem.
func _comecar_disputa() -> void:
	_disputa = true
	_dp_nos = 0
	_dp_eles = 0
	_dp_bn = 0
	_dp_be = 0
	_dp_log = []
	_limpar_lance()
	_tipo = ""
	Juice.som("apito")
	Juice.vibrar(40, 0.4)
	_mensagem("PÊNALTIS!", COR_NOS, "%d x %d no tempo: 3 pra cada, depois alternadas" % [_nos, _eles])
	_encaixar(_l_sub, 40)
	fase = Fase.POS_LANCE
	_t = -0.6


func _proxima_cobranca() -> void:
	_l_msg.text = ""
	_l_sub.text = ""
	if Partida.disputa_acabou(_dp_nos, _dp_eles, _dp_bn, _dp_be):
		_venceu = _dp_nos > _dp_eles
		_pen_texto = "%d x %d" % [_dp_nos, _dp_eles]
		_mostrar_resultado()
		return
	if _dp_bn <= _dp_be:
		var ordem := _nossos_por_tier()
		_dp_batedor = ordem[_dp_bn % ordem.size()]
		_tipo = "penalti"
		_montar_lance("penalti")
		fase = Fase.INTRO
		_t = 0.0
		_mensagem("COBRANÇA %d" % (_dp_bn + 1), Texto.CREME, "%s na bola" % String(_dp_batedor["nome"]))
		_dicas()
	else:
		_montar_penalti_deles()
		_mensagem("ELES BATEM", COR_ELES, "cobrança %d: escolhe o canto" % (_dp_be + 1))
		_encaixar(_l_msg, 76)


# ------------------------------------------------------------------ montar um lance

func _limpar_lance() -> void:
	for a in _atores:
		var sp: Sprite2D = a["sp"]
		if is_instance_valid(sp):
			sp.queue_free()
	_atores = []
	_com_bola = -1
	_goleiro = -1
	_chutador = -1
	_barreira = {}
	_caminho = PackedVector3Array()
	_tocando = false
	_escolhido = -1
	_limite = 0.0
	_goleiro_lado = 0.0
	_bola_no.visible = false


func _ator(lado: String, papel: String, pos: Vector3, tier: int, id: String, nome: String) -> int:
	var kit: Dictionary = _kit_rival if lado == "eles" else {}
	var sp := GameData.sprite("racha/%s_parado_d" % id, kit)
	_atores_no.add_child(sp)
	var h0 := float(sp.texture.get_height()) if sp.texture else 160.0
	_atores.append({"lado": lado, "papel": papel, "pos": pos, "sp": sp, "tier": tier, "id": id, "nome": nome,
		"de": pos, "alvo": pos, "pose": "", "pose_ate": 0.0, "arte": "", "h0": h0, "andou": 0.0, "marca": Vector3.ZERO, "marca_t": 0.0})
	return _atores.size() - 1


func _nosso(i: int) -> Dictionary:
	if nossos.is_empty():
		return {"tier": 1, "id": "leo_pele", "nome": "Léo Pelé"}
	return nossos[i % nossos.size()]


func _nossos_por_tier() -> Array[Dictionary]:
	var ordem: Array[Dictionary] = []
	for n in nossos:
		ordem.append(n)
	ordem.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tier"]) > int(b["tier"]))
	while ordem.size() < 3:
		ordem.append(ordem[ordem.size() - 1] if not ordem.is_empty() else _nosso(0))
	return ordem


## Arruma o lance: posições, zaga, goleiro, a bola e a câmera de abertura.
func _montar_lance(tipo: String) -> void:
	_limpar_lance()
	var ordem := _nossos_por_tier()
	var n0: Dictionary = ordem[0]
	var n1: Dictionary = ordem[1]
	var n2: Dictionary = ordem[2]
	var estilo := "tv"
	match tipo:
		"falta":
			var lado := -1.0 if _rng.randf() < 0.5 else 1.0
			var bx := lado * _rng.randf_range(2.0, 6.5)
			_bola = Vector3(bx, Partida.RAIO_BOLA, 12.0)
			_com_bola = _ator("nos", "jogador", Vector3(bx - 0.6, 0, 11.0), int(n0["tier"]), String(n0["id"]), String(n0["nome"]))
			_ator("nos", "enfeite", Vector3(bx + lado * 7.0, 0, 19.0), int(n1["tier"]), String(n1["id"]), String(n1["nome"]))
			_ator("nos", "enfeite", Vector3(-lado * 5.0, 0, 25.0), int(n2["tier"]), String(n2["id"]), String(n2["nome"]))
			# barreira tapando o canto do lado da bola, goleiro no outro
			var z_bar := 12.0 + 9.15
			var k := 9.15 / (Partida.GOL_Z - 12.0)
			var x_meio := lerpf(bx, lado * 2.6, k)
			var larg := 4 * 0.55
			for i in 4:
				_ator("eles", "barreira", Vector3(x_meio - larg * 0.5 + 0.275 + i * 0.55, 0, z_bar), 3, _id_rival(i % 3), "")
			_barreira = {"z": z_bar, "x_min": x_meio - larg * 0.5 - 0.15, "x_max": x_meio + larg * 0.5 + 0.15, "altura": 2.05}
			_goleiro = _ator("eles", "goleiro", Vector3(-lado * 0.9, 0, 34.6), 3, _id_rival(1), "")
			estilo = "tv2" if lado < 0.0 else "tv"
		"penalti":
			var bat: Dictionary = _dp_batedor if _disputa and not _dp_batedor.is_empty() else n0
			_bola = Vector3(0, Partida.RAIO_BOLA, 24.0)
			_com_bola = _ator("nos", "jogador", Vector3(-0.7, 0, 22.9), int(bat["tier"]), String(bat["id"]), String(bat["nome"]))
			_goleiro = _ator("eles", "goleiro", Vector3(0, 0, 34.6), 3, _id_rival(1), "")
			estilo = "tv"
		"tabela":
			_bola = Vector3(-4.6, Partida.RAIO_BOLA, 11.7)
			_com_bola = _ator("nos", "jogador", Vector3(-5.0, 0, 11.0), int(n1["tier"]), String(n1["id"]), String(n1["nome"]))
			_ator("nos", "jogador", Vector3(5.5, 0, 18.0), int(n0["tier"]), String(n0["id"]), String(n0["nome"]))
			_ator("nos", "jogador", Vector3(-2.0, 0, 25.0), int(n2["tier"]), String(n2["id"]), String(n2["nome"]))
			_ator("eles", "zaga", Vector3(-3.3, 0, 18.5), 3, _id_rival(0), "")
			_ator("eles", "zaga", Vector3(2.0, 0, 26.0), 3, _id_rival(2), "")
			_goleiro = _ator("eles", "goleiro", Vector3(0, 0, 34.6), 3, _id_rival(1), "")
			estilo = "tv" if _rng.randf() < 0.5 else "tv2"
		"escanteio":
			var lado2 := -1.0 if _rng.randf() < 0.5 else 1.0
			_bola = Vector3(lado2 * 16.6, Partida.RAIO_BOLA, 31.3)
			_com_bola = _ator("nos", "jogador", Vector3(lado2 * 17.2, 0, 30.6), int(n2["tier"]), String(n2["id"]), String(n2["nome"]))
			_ator("nos", "jogador", Vector3(lado2 * 1.5, 0, 27.0), int(n0["tier"]), String(n0["id"]), String(n0["nome"]))
			_ator("nos", "jogador", Vector3(-lado2 * 4.0, 0, 29.5), int(n1["tier"]), String(n1["id"]), String(n1["nome"]))
			_ator("eles", "zaga", Vector3(-lado2 * 3.2, 0, 30.6), 3, _id_rival(0), "")
			_ator("eles", "zaga", Vector3(lado2 * 4.5, 0, 29.0), 3, _id_rival(2), "")
			_goleiro = _ator("eles", "goleiro", Vector3(lado2 * 0.8, 0, 34.6), 3, _id_rival(1), "")
			estilo = "canto"
		_:
			_bola = Vector3(0.4, Partida.RAIO_BOLA, 5.6)
			_com_bola = _ator("nos", "jogador", Vector3(0, 0, 5.0), int(n2["tier"]), String(n2["id"]), String(n2["nome"]))
			_ator("nos", "jogador", Vector3(-8.0, 0, 13.0), int(n1["tier"]), String(n1["id"]), String(n1["nome"]))
			_ator("nos", "jogador", Vector3(8.5, 0, 15.0), int(n0["tier"]), String(n0["id"]), String(n0["nome"]))
			_ator("eles", "zaga", Vector3(-3.0, 0, 15.5), 3, _id_rival(0), "")
			_ator("eles", "zaga", Vector3(4.5, 0, 20.0), 3, _id_rival(2), "")
			_goleiro = _ator("eles", "goleiro", Vector3(0, 0, 34.6), 3, _id_rival(1), "")
			estilo = "alta"
	_goleiro_de = float((_atores[_goleiro]["pos"] as Vector3).x)
	if tipo == "penalti":
		_goleiro_de = [-1.3, 0.0, 1.3][_rng.randi() % 3]       # ele já sai adiantado pra um lado
	_goleiro_alvo = _goleiro_de
	_bola_no.visible = true
	_limite = 0.0
	_cam = {}
	_mudar_camera(estilo, true)


## O pênalti contra: o batedor deles na marca e o nosso goleiro (o melhor da placa) no gol.
func _montar_penalti_deles() -> void:
	_limpar_lance()
	_tipo = "penalti_deles"
	_bola = Vector3(0, Partida.RAIO_BOLA, 24.0)
	_com_bola = _ator("eles", "jogador", Vector3(0.7, 0, 22.6), 3, _id_rival(_rng.randi() % 3), "")
	var g := _nossos_por_tier()[0]
	_goleiro = _ator("nos", "goleiro", Vector3(0, 0, 34.6), int(g["tier"]), String(g["id"]), String(g["nome"]))
	_goleiro_de = 0.0
	_goleiro_alvo = 0.0
	_pen_canto = Partida.canto_do_adversario(_rng)
	_pen_pulo = 0
	_pen_pulou = false
	_pen_hora = 2.4
	_resultado = ""
	_bola_no.visible = true
	_cam = {}
	_mudar_camera("goleiro", true)
	fase = Fase.PEN_ELES
	_t = 0.0
	_l_msg.text = ""
	_l_sub.text = ""
	_l_dica1.text = "DEFENDE! Toca no canto pra pular." if Tutorial.no_toque() else "DEFENDE! Clica no canto pra pular."
	_l_dica2.text = "esquerda, meio ou direita, antes do chute"


# ------------------------------------------------------------------ câmera

## Troca a câmera do lance (suave, ou de uma vez no corte de cena).
func _mudar_camera(estilo: String, corte: bool = false) -> void:
	var pts := PackedVector3Array([_bola])
	for a in _atores:
		if a["papel"] == "enfeite" and estilo != "tv" and estilo != "tv2":
			continue
		var p: Vector3 = a["pos"]
		pts.append(p)
		pts.append(p + Vector3(0, ALTURA_BOLEIRO, 0))
	for x in [-Partida.TRAVE_X, Partida.TRAVE_X]:
		pts.append(Vector3(x, 0, Partida.GOL_Z))
		pts.append(Vector3(x, Partida.TRAVESSAO, Partida.GOL_Z))
	if estilo == "chute":
		pts = PackedVector3Array([_bola, Vector3(_bola.x, 0, _bola.z)])
		for x in [-Partida.TRAVE_X, Partida.TRAVE_X]:
			pts.append(Vector3(x, 0, Partida.GOL_Z))
			pts.append(Vector3(x, Partida.TRAVESSAO + 0.6, Partida.GOL_Z))
	var bola_chao := Vector3(_bola.x, 0, _bola.z)
	var cam := Partida.camera_do_lance(estilo, bola_chao, pts)
	var topo := 0.3 if estilo == "chute" else 0.24
	var caixa := Rect2(area_tela.position.x + 60, _y(topo), area_tela.size.x - 120, _y(0.82) - _y(topo))
	cam = Partida.enquadrar(cam, pts, caixa, area_tela, 2400.0)
	if corte or _cam.is_empty():
		_cam = cam
		_cam_t = 1.0
	else:
		_cam_de = _cam.duplicate()
		_cam_para = cam
		_cam_t = 0.0


func _atualizar_camera(delta: float) -> void:
	if _cam_t >= 1.0:
		return
	_cam_t = minf(1.0, _cam_t + delta / 0.55)
	_cam = Partida.camera_misturar(_cam_de, _cam_para, smoothstep(0.0, 1.0, _cam_t))


# ------------------------------------------------------------------ passe e chute

func _passar(alvo: int, alto: bool) -> void:
	var de := _atores[_com_bola]
	var para := _atores[alvo]
	_passe_de = _bola
	_passe_alto = alto or _tipo == "escanteio"
	var pos_alvo: Vector3 = para["pos"]
	var dist0 := _passe_de.distance_to(pos_alvo)
	_passe_dur = clampf(dist0 / (13.0 if _passe_alto else 17.0), 0.35, 1.5)
	# quem está correndo recebe lá na frente
	var indo: Vector3 = para["alvo"]
	var falta := indo - pos_alvo
	falta.y = 0.0
	if falta.length() > 0.1:
		pos_alvo += falta.normalized() * minf(falta.length(), CORRIDA * _passe_dur)
	_passe_ate = Vector3(pos_alvo.x + 0.3, Partida.RAIO_BOLA, pos_alvo.z - 0.3)
	_passe_para = alvo
	_passe_cortou = -1
	var entrosa := float(Estado.nivel("treino_passe")) * 0.12
	# a zaga corta se estiver no caminho (pelo alto, só quem marca de perto quem recebe)
	for i in _atores.size():
		var a := _atores[i]
		if a["lado"] != "eles" or a["papel"] != "zaga":
			continue
		var p: Vector3 = a["pos"]
		if _passe_alto:
			if Vector2(p.x, p.z).distance_to(Vector2(pos_alvo.x, pos_alvo.z)) < 1.1 and _rng.randf() < 0.4 - entrosa:
				_passe_cortou = i
		elif Partida.distancia_ao_passe(p, _passe_de, _passe_ate) < 0.75 - entrosa * 0.5:
			_passe_cortou = i
	if _passe_cortou >= 0:
		var pc: Vector3 = _atores[_passe_cortou]["pos"]
		_passe_ate = Vector3(pc.x, Partida.RAIO_BOLA, pc.z - 0.3)
		_passe_dur *= 0.7
	_pose(de, "passe", 0.45)
	Juice.som("passe", 0.95 if _passe_alto else 1.05)
	Juice.vibrar(10, 0.25)
	_com_bola = -1
	fase = Fase.PASSE
	_t = 0.0


func _chutar(pontos: PackedVector2Array, dur: float) -> void:
	var chutador := _atores[_com_bola]
	var tier := int(chutador["tier"])
	var nivel := Estado.nivel("treino_chute")
	var forca := clampf((tier - 1) * 0.25, 0.0, 3.0) + nivel * 0.6
	var mira := maxf(0.03, 0.2 - tier * 0.012 - nivel * 0.025)
	var erro := Vector2(_rng.randfn(0.0, mira), _rng.randfn(0.0, mira * 0.6))
	var c := Partida.chute_do_desenho(pontos, dur, _bola, _cam, _cx(), _horizonte(), forca, erro)
	if c.is_empty():
		return
	_caminho = c["caminho"]
	_resultado = Partida.onde_parou(_caminho)
	if Partida.barreira_bloqueia(_caminho, _barreira):
		_resultado = "barreira"
		_cortar_caminho_em(float(_barreira["z"]))
	elif _resultado == "dentro" or _resultado == "trave":
		var cruza := _caminho[_caminho.size() - 1]
		var tempo := Partida.tempo_ate_gol(_caminho)
		var vel := 4.8 + clampf((rival_forca - _forca_nossa()) * 0.06, -0.7, 0.9)
		var reacao := 0.2 if _tipo == "penalti" else 0.3
		# cavadinha: o goleiro sai do gol e fica vendido
		if float(c["cavadinha"]) > 1.0:
			reacao += 0.25
		if _resultado == "dentro" and Partida.goleiro_pega(cruza, tempo, _goleiro_de, vel, reacao):
			_resultado = "defendeu"
			_goleiro_alvo = cruza.x
		else:
			var lado := signf(cruza.x - _goleiro_de)
			_goleiro_alvo = _goleiro_de + lado * minf(1.7, maxf(0.0, tempo - reacao) * vel)
	else:
		var cruza2 := _caminho[_caminho.size() - 1]
		_goleiro_alvo = clampf(cruza2.x, -2.0, 2.0) * 0.5
	if _resultado == "dentro":
		_resultado = "gol"
	_goleiro_lado = signf(_goleiro_alvo - _goleiro_de)
	var alto := _bola.y > 0.8
	_pose(chutador, "cabeceio" if alto else "chute", 0.6)
	_chutador = _com_bola
	_com_bola = -1
	# o pé na bola: som seco, um congelinho de nada, o celular dá um tranco
	Juice.som("chute", 1.0 + clampf((tier - 1) * 0.02, 0.0, 0.2))
	Juice.congelar(0.045)
	Juice.vibrar(30, 0.6)
	Juice.tremer(0.12)
	fase = Fase.CHUTE
	_bateu = false
	_t = 0.0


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


# ------------------------------------------------------------------ pênalti contra

func _zona_do_pulo(p: Vector2) -> int:
	var q := Partida.no_gol(p, _cam, _cx(), _horizonte())
	if q.x < -Partida.TRAVE_X / 3.0:
		return -1
	if q.x > Partida.TRAVE_X / 3.0:
		return 1
	return 0


func _passo_penalti_deles() -> void:
	# ele corre e bate depois de 2,4 s (ou logo depois de você escolher o canto)
	var batedor: Dictionary = _atores[_com_bola] if _com_bola >= 0 else {}
	if not batedor.is_empty() and _t > _pen_hora - 0.6 and _caminho.is_empty():
		var p: Vector3 = batedor["pos"]
		var ate := Vector3(0.35, 0, 23.6)
		p = p.move_toward(ate, 3.0 * get_process_delta_time())
		batedor["pos"] = p
	if _t < _pen_hora or not _caminho.is_empty():
		return
	var pega := Partida.pega_do_goleiro(Estado.nivel("treino_goleiro"))
	_resultado = Partida.penalti_deles(_pen_canto, _pen_pulo, _rng, pega)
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
	_goleiro_lado = signf(_goleiro_alvo)
	if not batedor.is_empty():
		_pose(batedor, "chute", 0.6)
	Juice.som("chute", 0.92)
	Juice.vibrar(20, 0.4)
	_chutador = -1
	_com_bola = -1
	fase = Fase.CHUTE
	_bateu = false
	_t = 0.0


func _fim_do_penalti_deles() -> void:
	var gol := _resultado == "gol"
	if _disputa:
		_dp_be += 1
		_dp_eles += 1 if gol else 0
		_dp_log.append({"lado": "eles", "gol": gol})
		if gol:
			_mensagem("GOL DELES", COR_ELES, "pênaltis %d x %d" % [_dp_nos, _dp_eles])
		elif _resultado == "defendeu":
			_mensagem("PEGOU!", COR_NOS, "pênaltis %d x %d" % [_dp_nos, _dp_eles])
			if _goleiro >= 0:
				_pose(_atores[_goleiro], "comemora", 9.0)
		else:
			_mensagem("PRA FORA!", COR_NOS, "pênaltis %d x %d" % [_dp_nos, _dp_eles])
		_tipo = ""
		fase = Fase.POS_LANCE
		_t = 0.0
		return
	if gol:
		_eles += 1
		_mensagem("GOL DELES", COR_ELES, "%d' de pênalti" % _minuto)
	elif _resultado == "defendeu":
		_mensagem("PEGOU!", COR_NOS, "que defesa!")
		if _goleiro >= 0:
			_pose(_atores[_goleiro], "comemora", 9.0)
	else:
		_mensagem("PRA FORA!", COR_NOS, "ele isolou")
	_lances_log.append({"tipo": "penalti_deles", "res": "gol_deles" if gol else _resultado})
	_tipo = ""
	_depois_pen = true
	fase = Fase.POS_LANCE
	_t = 0.0


# ------------------------------------------------------------------ laço

func _process(delta: float) -> void:
	if not visible:
		return
	var d_jogo := delta
	if fase == Fase.CHUTE and _bola.z > Partida.GOL_Z - 8.0 and _bola.z < Partida.GOL_Z + 0.4:
		d_jogo = delta * 0.45       # câmera lenta quando a bola chega no gol: dá pra ver o que aconteceu
	_t += d_jogo
	_relogio += delta
	_atualizar_camera(delta)
	match fase:
		Fase.VS:
			_mexer_cartaz()
		Fase.SIMULANDO:
			_passo_simulado()
		Fase.ENTRE:
			_passo_entre()
		Fase.INTRO:
			if _t >= 1.8:
				_l_msg.text = ""
				_l_sub.text = ""
				fase = Fase.LANCE
				_t = 0.0
				if _tipo == "falta" or _tipo == "penalti":
					_mudar_camera("chute")
		Fase.LANCE:
			_passo_lance(delta)
		Fase.PASSE:
			_passo_passe()
		Fase.CHUTE:
			_passo_chute()
		Fase.POS_LANCE:
			if _t >= 1.7:
				if _disputa:
					_limpar_lance()
					_proxima_cobranca()
				elif _depois_pen:
					_depois_pen = false
					_limpar_lance()
					_l_msg.text = ""
					_l_sub.text = ""
					_seguir_depois_do_entre()
				else:
					_entre(_i + 1)
		Fase.PEN_ELES:
			_passo_penalti_deles()
		Fase.RESULTADO:
			pass
	_atualizar_atores(d_jogo)
	_atualizar_hud()
	var balancando := _rede_t > 0.0
	_rede_t = maxf(0.0, _rede_t - delta)
	_flash = maxf(0.0, _flash - delta * 5.0)
	queue_redraw()
	# cenário pesado (céu, grama, bairro, gol): só quando a câmera mexe ou a rede balança
	var chave := hash([_cam, area_tela, fase in [Fase.VS, Fase.SIMULANDO, Fase.RESULTADO, Fase.FECHADO]])
	if chave != _chave_cena or balancando:
		_chave_cena = chave
		_cena.queue_redraw()
	_cena_viva.queue_redraw()
	_hud.queue_redraw()
	var chave_t := hash([fase, _apertado, _botoes, area_tela])
	if fase == Fase.VS or chave_t != _chave_telas:
		_chave_telas = chave_t
		_telas.queue_redraw()
	_bola_no.queue_redraw()


func _passo_lance(delta: float) -> void:
	if _com_bola < 0:
		return
	# A jogada espera você pensar, como nos jogos de lance riscado (Score! Hero):
	# ninguém toma a bola por demora. A zaga só se ajeita devagar, marcando quem
	# está mais perto do gol, e o passe que atravessa um zagueiro ainda é cortado.
	if _tipo != "falta" and _tipo != "penalti":
		for a in _atores:
			if a["lado"] != "eles" or a["papel"] != "zaga":
				continue
			var perigo := -1
			var melhor := INF
			for j in _atores.size():
				var b := _atores[j]
				if b["lado"] == "nos" and b["papel"] == "jogador" and j != _com_bola:
					var bp: Vector3 = b["pos"]
					var p: Vector3 = a["pos"]
					var d := Vector2(bp.x - p.x, bp.z - p.z).length()
					if d < melhor:
						melhor = d
						perigo = j
			if perigo >= 0:
				var alvo_p: Vector3 = _atores[perigo]["pos"]
				# fica entre o atacante e o gol, a uns 2 m dele
				var para_gol := (Vector3(0, 0, Partida.GOL_Z) - alvo_p)
				para_gol.y = 0.0
				a["alvo"] = alvo_p + para_gol.normalized() * 2.0
	_mover_atores(delta)


## Cada boleiro anda até o seu "alvo" (nossos correm mais que a zaga).
func _mover_atores(delta: float) -> void:
	for i in _atores.size():
		var a := _atores[i]
		if a["papel"] == "goleiro" or a["papel"] == "barreira" or a["papel"] == "enfeite":
			continue
		if i == _com_bola and fase == Fase.LANCE:
			continue
		var p: Vector3 = a["pos"]
		var alvo: Vector3 = a["alvo"]
		var vel := CORRIDA if a["lado"] == "nos" else CORRIDA_ZAGA
		if a["lado"] == "eles" and fase == Fase.LANCE:
			vel *= 0.35         # enquanto você pensa, a zaga anda devagarinho
		var nova := p.move_toward(Vector3(alvo.x, 0, alvo.z), vel * delta)
		a["andou"] = float(a["andou"]) + p.distance_to(nova)
		a["pos"] = nova


func _passo_passe() -> void:
	var k := clampf(_t / _passe_dur, 0.0, 1.0)
	_bola = _passe_de.lerp(_passe_ate, k)
	if _passe_alto:
		_bola.y = Partida.RAIO_BOLA + sin(k * PI) * 4.2 + k * 1.3
	_mover_atores(get_process_delta_time())
	if k >= 1.0:
		if _passe_cortou >= 0:
			_fim_do_lance("cortou")
			return
		_com_bola = _passe_para
		Juice.som("toque_bola", 1.1)
		var recebe := _atores[_com_bola]
		recebe["alvo"] = recebe["pos"]
		var p: Vector3 = recebe["pos"]
		_bola = Vector3(p.x + 0.3, 1.5 if _passe_alto else Partida.RAIO_BOLA, p.z - 0.3)
		fase = Fase.LANCE
		_t = 0.0
		_limite = 0.0
		_mudar_camera("chute")
		if _passe_alto:
			_l_dica1.text = "Risca da cabeça dele até o gol pra cabecear."
			_l_dica2.text = "Sem pressa: a bola espera você."


func _passo_chute() -> void:
	var dt := 1.0 / 60.0
	var idx := int(_t / dt)
	if idx < _caminho.size():
		_bola = _caminho[idx]
	else:
		var ult := _caminho[_caminho.size() - 1]
		if not _bateu:
			_bateu = true
			_impacto(ult)
		var depois := _t - _caminho.size() * dt
		if _resultado == "gol":
			# entra e morre na rede
			_bola = ult + Vector3(0, -0.4 * minf(1.0, depois * 2.0), minf(1.4, depois * 6.0))
			_bola.y = maxf(Partida.RAIO_BOLA, _bola.y)
		elif _resultado == "defendeu":
			_bola = ult + Vector3(0, 0, -minf(3.0, depois * 8.0))
		else:
			_bola = ult
	if _t >= _caminho.size() * dt + 0.5:
		if _tipo == "penalti_deles":
			_fim_do_penalti_deles()
		else:
			_fim_do_lance(_resultado)


## A bola chegou onde ia: rede estufando, defesa, trave... cada um com seu som e seu peso.
func _impacto(p: Vector3) -> void:
	var deles := _tipo == "penalti_deles"
	match _resultado:
		"gol":
			_rede_t = 0.9
			_rede_p = p
			Juice.som("rede")
			if deles:
				Juice.vibrar(40, 0.4)
				Juice.tremer(0.15)
			else:
				Juice.congelar(0.08)
				Juice.som("torcida")
				Juice.vibrar(130, 0.85)
				Juice.tremer(0.6)
				_flash = 1.0
		"defendeu":
			Juice.som("defesa")
			Juice.vibrar(45, 0.5)
			Juice.tremer(0.3)
			if deles:
				Juice.som("torcida", 1.05, -3.0)
		"trave":
			Juice.som("trave")
			Juice.vibrar(60, 0.6)
			Juice.tremer(0.35)
			if not deles:
				Juice.som("uuh")
		"barreira":
			Juice.som("defesa", 0.8)
			Juice.vibrar(35, 0.4)
			Juice.tremer(0.2)
		_:
			if not deles:
				Juice.som("uuh")
			elif _resultado == "fora":
				Juice.som("torcida", 1.0, -4.0)


# ------------------------------------------------------------------ boleiros na tela

## Põe uma pose por um tempo (depois volta para a pose de sempre).
func _pose(a: Dictionary, pose: String, dur: float) -> void:
	a["pose"] = pose
	a["pose_ate"] = _relogio + dur


func _pose_atual(a: Dictionary, idx: int) -> String:
	if String(a["pose"]) != "" and _relogio < float(a["pose_ate"]):
		return String(a["pose"])
	if idx == _goleiro:
		if fase in [Fase.CHUTE, Fase.POS_LANCE] and absf(_goleiro_alvo - _goleiro_de) > 0.6:
			return "mergulho"
		return "goleiro"
	var p: Vector3 = a["pos"]
	var alvo: Vector3 = a["alvo"]
	var movendo := Vector2(alvo.x - p.x, alvo.z - p.z).length() > 0.05 and fase in [Fase.LANCE, Fase.PASSE]
	if movendo:
		return "run" if int(float(a["andou"]) / 1.1) % 2 == 0 else "run2"
	return "parado"


## Para que lado da tela o boleiro olha: quem corre olha para onde vai; os outros, para a bola
## (os nossos, para o gol deles).
func _olhar(a: Dictionary, idx: int) -> String:
	var p: Vector3 = a["pos"]
	var de := _tela(p)
	var para := _tela(Vector3(0, 0, Partida.GOL_Z))
	var alvo: Vector3 = a["alvo"]
	if Vector2(alvo.x - p.x, alvo.z - p.z).length() > 0.3:
		para = _tela(alvo)
	elif a["lado"] == "eles" or idx == _goleiro:
		para = _tela(Vector3(_bola.x, 0, _bola.z))
	if idx == _goleiro and fase in [Fase.CHUTE, Fase.POS_LANCE] and _goleiro_lado != 0.0:
		para = _tela(p + Vector3(_goleiro_lado, 0, 0))
	return "d" if para.x >= de.x else "e"


func _atualizar_atores(delta: float) -> void:
	if _cam.is_empty():
		return
	if _goleiro >= 0:
		var g := _atores[_goleiro]
		var p: Vector3 = g["pos"]
		var alvo := _goleiro_alvo if fase == Fase.CHUTE else _goleiro_de
		if fase == Fase.LANCE and _com_bola >= 0:
			# o goleiro acompanha a bola de leve
			alvo = _goleiro_de + clampf(_bola.x * 0.12, -1.2, 1.2)
		p.x = move_toward(p.x, alvo, (8.0 if fase == Fase.CHUTE else 3.0) * delta)
		g["pos"] = p
	for i in _atores.size():
		var a := _atores[i]
		var sp: Sprite2D = a["sp"]
		var p: Vector3 = a["pos"]
		var pose := _pose_atual(a, i)
		var olhar := _olhar(a, i)
		var arte := "racha/%s_%s_%s" % [String(a["id"]), pose, olhar]
		if arte != String(a["arte"]):
			a["arte"] = arte
			GameData.aplicar(sp, arte)
		var s := Partida.escala(p, _cam) * ALTURA_BOLEIRO / (float(a["h0"]) * 0.9)
		sp.scale = Vector2.ONE * s
		sp.position = _tela(p)
		sp.rotation = 0.0
		sp.visible = Partida.profundidade(p, _cam) > 1.0
		var esc_a := Partida.escala(p, _cam)
		if pose == "run" or pose == "run2":
			# corrida com balanço: sobe e desce a cada passada e inclina pra frente
			var passo := float(a["andou"]) / 1.1 * PI
			sp.position.y -= absf(sin(passo)) * esc_a * 0.09
			sp.rotation = (0.07 if olhar == "d" else -0.07)
		elif pose == "chute" or pose == "passe" or pose == "cabeceio":
			# o corpo estica no chute e volta
			var kk := clampf(1.0 - (float(a["pose_ate"]) - _relogio) / 0.6, 0.0, 1.0)
			var est := sin(kk * PI)
			sp.scale = Vector2(s * (1.0 + 0.1 * est), s * (1.0 - 0.07 * est))
			sp.rotation = (0.12 if olhar == "d" else -0.12) * est
		elif pose == "comemora":
			# pulinho de comemoração
			sp.position.y -= absf(sin(_relogio * 7.0)) * esc_a * 0.22
		elif pose == "parado" and a["lado"] == "nos" and fase in [Fase.LANCE, Fase.INTRO]:
			# respirando: um balanço leve para ninguém ficar duro
			var resp := sin(_relogio * 3.0 + i)
			sp.scale = Vector2(s * (1.0 - 0.012 * resp), s * (1.0 + 0.02 * resp))
		if pose == "mergulho":
			# o goleiro voa de lado, girando
			var k := clampf(_t / 0.35, 0.0, 1.0) if fase == Fase.CHUTE else 1.0
			var lado := 1.0 if olhar == "d" else -1.0
			sp.rotation = lado * 1.15 * k
			sp.position += Vector2(0, -Partida.escala(p, _cam) * 0.45 * sin(k * PI * 0.5))
	# a bola fica no pé de quem tem, quando não está voando
	if fase in [Fase.LANCE, Fase.INTRO, Fase.PEN_ELES] and _com_bola >= 0 and _limite <= 0.0:
		var pc: Vector3 = _atores[_com_bola]["pos"]
		if fase == Fase.LANCE and _tipo != "falta" and _tipo != "penalti":
			_bola = Vector3(pc.x + 0.35, Partida.RAIO_BOLA, pc.z + 0.25)
	_bola_no.position = _tela(Vector3(_bola.x, 0, _bola.z))
	var esc := Partida.escala(_bola, _cam)
	var r := maxf(7.0, Partida.RAIO_BOLA * esc * 1.6)
	_bola_sp.scale = Vector2.ONE * (r * 2.0 / 48.0)
	_bola_sp.position = _tela(_bola) - _bola_no.position
	_bola_sp.rotation += delta * (14.0 if fase in [Fase.CHUTE, Fase.PASSE] else 0.0)
	if fase == Fase.CHUTE:
		_rastro.append(_bola)
		if _rastro.size() > 12:
			_rastro.remove_at(0)
	elif not _rastro.is_empty():
		_rastro.clear()
	_bola_sp.visible = Partida.profundidade(_bola, _cam) > PERTO


func _tela(p: Vector3) -> Vector2:
	return Partida.projetar(p, _cam, _cx(), _horizonte())


# ------------------------------------------------------------------ resultado

func _mostrar_resultado() -> void:
	fase = Fase.RESULTADO
	_t = 0.0
	if _venceu:
		Juice.som("vitoria")
		Juice.vibrar(160, 0.8)
		Juice.tremer(0.4)
		Faiscas.soltar(self, Vector2(_cx() - 260, _y(0.28)), Faiscas.Tipo.CONFETE, 30, 1.3)
		Faiscas.soltar(self, Vector2(_cx() + 260, _y(0.28)), Faiscas.Tipo.CONFETE, 30, 1.3)
	else:
		Juice.som("derrota")
		Juice.vibrar(60, 0.3)
	_limpar_lance()
	_mostrar_hud(false)
	_limpar_textos_tela()
	var cx := _cx()
	var nos_penaltis := _pen_texto != ""
	var titulo := "GANHAMOS!" if _venceu else "PERDEMOS..."
	var cor := COR_NOS if _venceu else COR_ELES
	_rot(_textos_tela, titulo, Texto.LUCKIEST, 84, cor, Vector2(cx, _y(0.3)), Texto.Ancora.MEIO, 14, 1000.0)
	_rot(_textos_tela, "%s  %d  x  %d  %s" % [MeuTime.sigla(_nosso_nome()), _nos, _eles, rival_nome.to_upper()], Texto.BOWLBY, 40, Texto.CREME, Vector2(cx, _y(0.4)), Texto.Ancora.MEIO, 10, 1000.0)
	if nos_penaltis:
		_rot(_textos_tela, "nos pênaltis: %s" % _pen_texto, Texto.BOWLBY, 40, cor, Vector2(cx, _y(0.455)), Texto.Ancora.MEIO, 10, 900.0)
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
	if _disputa:
		_l_minuto.text = "PÊNALTIS  %d x %d" % [_dp_nos, _dp_eles]
	else:
		_l_minuto.text = "PÊNALTI" if _tipo == "penalti_deles" or _tipo == "penalti" else "%d'" % _minuto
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
	# câmera atrás do nosso gol: a rede fica na frente de todo mundo
	if not _cam.is_empty() and _camera_atras_do_gol() and fase in [Fase.PEN_ELES, Fase.POS_LANCE]:
		_desenhar_gol(_hud)
	# placar de madeira pendurado
	var r := Rect2(cx - 470, topo + 40, 940, 180)
	_hud.draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.4), true)
	_hud.draw_rect(r, Color("#3a2414"), true)
	_hud.draw_rect(r, Texto.TINTA, false, 6.0)
	_hud.draw_rect(Rect2(cx - 150, topo + 60, 300, 112), Color("#120a05"), true)
	# os lances: bolinha cheia para gol, vazia para o que passou
	var lances: Array = _plano.get("lances", [])
	if _disputa:
		# as cobranças: nossas à esquerda, deles à direita (cheia = gol, x = perdeu)
		var feitas := {"nos": [], "eles": []}
		for c: Dictionary in _dp_log:
			(feitas[c["lado"]] as Array).append(bool(c["gol"]))
		for lado in ["nos", "eles"]:
			var lista: Array = feitas[lado]
			var n := maxi(3, lista.size() + (1 if lado == "nos" and _dp_bn <= _dp_be else 0) + (1 if lado == "eles" and _dp_be < _dp_bn else 0))
			for i in n:
				var x0 := cx - 120.0 - i * 44.0 if lado == "nos" else cx + 120.0 + i * 44.0
				var c := Vector2(x0, topo + 250)
				_hud.draw_circle(c, 17.0, Texto.TINTA)
				if i < lista.size():
					if lista[i]:
						_hud.draw_circle(c, 13.0, COR_NOS if lado == "nos" else COR_ELES)
					else:
						_hud.draw_circle(c, 13.0, Color("#3a2414"))
						_hud.draw_line(c + Vector2(-8, -8), c + Vector2(8, 8), Texto.CREME, 4.0)
						_hud.draw_line(c + Vector2(-8, 8), c + Vector2(8, -8), Texto.CREME, 4.0)
				else:
					_hud.draw_circle(c, 13.0, Color(1, 1, 1, 0.25))
	elif not lances.is_empty() and _modo == "jogou":
		var feitos: Array = []
		for l: Dictionary in _lances_log:
			if String(l["tipo"]) != "penalti_deles":
				feitos.append(l)
		for i in lances.size():
			var c := Vector2(cx - (lances.size() - 1) * 26 + i * 52, topo + 250)
			var cor := Color(1, 1, 1, 0.35)
			if i < feitos.size():
				cor = COR_NOS if feitos[i]["res"] == "gol" else COR_ELES
			elif i == _i:
				cor = Texto.CREME
			_hud.draw_circle(c, 16.0, Texto.TINTA)
			_hud.draw_circle(c, 12.0, cor)
	# faixa das dicas embaixo
	if _l_dica1.text != "":
		_hud.draw_rect(Rect2(area_tela.position.x, _y(0.865), area_tela.size.x, _y(0.965) - _y(0.865)), Color(0, 0, 0, 0.45), true)
	# colega escolhido (esperando o lugar pra correr) e as corridas pedidas
	for i in _atores.size():
		var a := _atores[i]
		if a["lado"] != "nos" or a["papel"] != "jogador":
			continue
		var p: Vector3 = a["pos"]
		var alvo: Vector3 = a["alvo"]
		if fase in [Fase.LANCE, Fase.PASSE] and Vector2(alvo.x - p.x, alvo.z - p.z).length() > 0.4:
			_tracejado(_tela(p), _tela(alvo), Color(COR_NOS, 0.75), 6.0)
			_x_no_chao(alvo, COR_NOS)
		if i == _escolhido:
			var e := Partida.escala(p, _cam)
			var c := _tela(p + Vector3(0, ALTURA_BOLEIRO * 0.5, 0))
			var pulsa := 1.0 + 0.08 * sin(_relogio * 9.0)
			_hud.draw_arc(c, ALTURA_BOLEIRO * e * 0.62 * pulsa, 0.0, TAU, 40, COR_NOS, 7.0, true)
			var topo2 := _tela(p + Vector3(0, ALTURA_BOLEIRO + 0.5, 0))
			Tutorial.escrever(_hud, "pra onde?", topo2 + Vector2(0, -10), 40, COR_NOS, Texto.LUCKIEST, 8)
	# risco do dedo
	if _tocando and _risco.size() > 1:
		var alvo_p := -1
		if fase == Fase.LANCE and _tipo != "falta" and _tipo != "penalti":
			alvo_p = _colega_do_risco(_risco)
		if alvo_p >= 0 and alvo_p != _com_bola:
			var de := _tela(_bola)
			var ate := _tela(_atores[alvo_p]["pos"]) + Vector2(0, -30)
			_tracejado(de, ate, Color(COR_NOS, 0.9), 8.0)
			_hud.draw_arc(ate, 46.0, 0.0, TAU, 32, COR_NOS, 6.0, true)
		else:
			var liso := Partida.suavizar(_risco, 28)
			for i in range(1, liso.size()):
				var k := float(i) / liso.size()
				_hud.draw_line(liso[i - 1], liso[i], Color(1, 1, 1, 0.3 + 0.6 * k), 4.0 + 10.0 * k, true)
			# onde a bola vai: um alvo no gol, na ponta do dedo
			if _no_gol_da_tela(_dedo):
				_hud.draw_arc(_dedo, 30.0, 0.0, TAU, 28, COR_NOS, 5.0, true)
				_hud.draw_circle(_dedo, 6.0, COR_NOS)
	# relógio do cruzamento
	if fase == Fase.LANCE and _limite > 0.0 and _com_bola >= 0:
		var c2 := _tela(_atores[_com_bola]["pos"] + Vector3(0, ALTURA_BOLEIRO + 0.9, 0))
		var k2 := clampf(1.0 - _t / _limite, 0.0, 1.0)
		_hud.draw_arc(c2, 34.0, -PI / 2, -PI / 2 + TAU * k2, 32, COR_NOS, 9.0, true)
	# cantos para pular no pênalti deles
	if fase == Fase.PEN_ELES and not _pen_pulou:
		for z in 3:
			var x0 := lerpf(-Partida.TRAVE_X, Partida.TRAVE_X, z / 3.0)
			var x1 := lerpf(-Partida.TRAVE_X, Partida.TRAVE_X, (z + 1) / 3.0)
			var pts := PackedVector2Array([_tela(Vector3(x0 + 0.08, 0.08, Partida.GOL_Z)), _tela(Vector3(x1 - 0.08, 0.08, Partida.GOL_Z)),
				_tela(Vector3(x1 - 0.08, Partida.TRAVESSAO - 0.08, Partida.GOL_Z)), _tela(Vector3(x0 + 0.08, Partida.TRAVESSAO - 0.08, Partida.GOL_Z))])
			var pulsa2 := 0.22 + 0.12 * sin(_t * 8.0 + z)
			_hud.draw_colored_polygon(pts, Color(COR_NOS, pulsa2))
			pts.append(pts[0])
			_hud.draw_polyline(pts, COR_NOS, 4.0, true)
		var falta_t := maxf(0.0, _pen_hora - _t)
		Tutorial.escrever(_hud, "%.1f" % falta_t, Vector2(cx, _y(0.62)), 70, COR_NOS, Texto.ANTON, 10)


func _x_no_chao(p: Vector3, cor: Color) -> void:
	var c := _tela(p)
	var e := maxf(10.0, Partida.escala(p, _cam) * 0.35)
	_hud.draw_line(c + Vector2(-e, -e * 0.4), c + Vector2(e, e * 0.4), cor, 6.0, true)
	_hud.draw_line(c + Vector2(-e, e * 0.4), c + Vector2(e, -e * 0.4), cor, 6.0, true)


func _tracejado(a: Vector2, b: Vector2, cor: Color, larg: float) -> void:
	var n := maxi(2, int(a.distance_to(b) / 26.0))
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
			_desenhar_vs(cx)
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
		var cx3 := StyleBoxFlat.new()
		cx3.set_corner_radius_all(22)
		cx3.bg_color = Color(0, 0, 0, 0.45)
		_telas.draw_style_box(cx3, Rect2(r3.position + Vector2(0, 10), r3.size))
		var rr := Rect2(r3.position + Vector2(0, desce), r3.size)
		cx3.bg_color = cor
		cx3.border_color = Texto.TINTA
		cx3.set_border_width_all(6)
		_telas.draw_style_box(cx3, rr)
		_telas.draw_rect(Rect2(rr.position + Vector2(22, 10), Vector2(rr.size.x - 44, 14)), Color(1, 1, 1, 0.2), true)


## A tela do VS: o muro do bairro inteiro e, colado nele, o cartaz de lambe-lambe com
## faixas de papel (rosa, branco, amarelo e preto), os escudos grandes, o X entre eles,
## os boleiros em pé e a chance e o prêmio na faixa preta de baixo.
func _desenhar_vs(_cx0: float) -> void:
	var a := area_tela
	# muro: concreto escuro com tijolinho, cobrindo a tela toda (até nas laterais do computador)
	var muro := Rect2(a.position.x - 3000, a.position.y - 3000, a.size.x + 6000, a.size.y + 6000)
	_telas.draw_rect(muro, Color("#2c2a2f"), true)
	var linha := 64.0
	var y := a.position.y - 3000.0
	var fila := 0
	while y < a.end.y + 3000.0:
		if y > a.position.y - 200 and y < a.end.y + 200:
			_telas.draw_line(Vector2(muro.position.x, y), Vector2(muro.end.x, y), Color(1, 1, 1, 0.045), 3.0)
			var x := a.position.x - 600.0 + (0.0 if fila % 2 == 0 else 70.0)
			while x < a.end.x + 600.0:
				_telas.draw_line(Vector2(x, y), Vector2(x, y + linha), Color(1, 1, 1, 0.035), 3.0)
				x += 140.0
		y += linha
		fila += 1
	# restos de cartazes velhos rasgados atrás
	var r := _cartaz()
	_telas.draw_colored_polygon(PackedVector2Array([r.position + Vector2(-60, 80), r.position + Vector2(260, 40),
		r.position + Vector2(230, 300), r.position + Vector2(-40, 330)]), Color("#3f8f4f", 0.55))
	_telas.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x - 200, r.end.y - 160), Vector2(r.end.x + 70, r.end.y - 220),
		Vector2(r.end.x + 90, r.end.y + 40), Vector2(r.end.x - 170, r.end.y + 70)]), Color("#d8459a", 0.5))
	# o cartaz, com a mesma transformação dos textos dele
	_telas.draw_set_transform_matrix(_xf_cartaz())
	var x0 := r.position.x
	var w := r.size.x
	var h := r.size.y
	var y0 := r.position.y
	_telas.draw_rect(Rect2(r.position + Vector2(14, 18), r.size), Color(0, 0, 0, 0.45), true)
	var faixas := [[0.0, 0.2, Color("#ff5c93")], [0.2, 0.535, Color("#f7f1e3")], [0.535, 0.815, Color("#ffe234")], [0.815, 1.0, Color("#161214")]]
	for f: Array in faixas:
		_telas.draw_rect(Rect2(x0, y0 + h * float(f[0]), w, h * (float(f[1]) - float(f[0]))), f[2], true)
	for corte: float in [0.2, 0.535, 0.815]:
		_telas.draw_rect(Rect2(x0, y0 + h * corte - 4, w, 8), Texto.TINTA, true)
	# fios do título (como os do tipo de madeira das gráficas)
	_telas.draw_rect(Rect2(x0 + 60, y0 + h * 0.072, w - 120, 5), Texto.TINTA, true)
	# papel: manchinhas e dobras de cola
	var semente := 7
	for i in 70:
		semente = (semente * 1103515245 + 12345) % 2147483648
		var px := x0 + float(semente % 1000) / 1000.0 * w
		semente = (semente * 1103515245 + 12345) % 2147483648
		var py := y0 + float(semente % 1000) / 1000.0 * h
		_telas.draw_circle(Vector2(px, py), 2.0 + float(i % 3), Color(0, 0, 0, 0.05))
	for k in 3:
		var yy := y0 + h * (0.27 + k * 0.23)
		_telas.draw_line(Vector2(x0, yy), Vector2(x0 + w, yy + 30), Color(1, 1, 1, 0.12), 6.0)
	# fita crepe nos cantos
	for canto: Vector2 in [Vector2(x0, y0), Vector2(x0 + w, y0), Vector2(x0, y0 + h), Vector2(x0 + w, y0 + h)]:
		var lado := -1.0 if canto.x < x0 + w * 0.5 else 1.0
		var cima := -1.0 if canto.y < y0 + h * 0.5 else 1.0
		var ang := 0.75 * lado * cima
		var dir := Vector2(cos(ang), sin(ang))
		var nor := Vector2(-dir.y, dir.x)
		var c := canto + Vector2(lado * -10, cima * -10)
		_telas.draw_colored_polygon(PackedVector2Array([c - dir * 60 - nor * 18, c + dir * 60 - nor * 18, c + dir * 60 + nor * 18, c - dir * 60 + nor * 18]), Color("#e8d7a8", 0.88))
	# escudos grandes, sem faixa, com um balancinho
	var meu := MeuTime.limpar(Estado.meu_time)
	var balanco := sin(_relogio * 2.0) * 3.0
	Escudo.desenhar(_telas, Vector2(x0 + w * 0.5 - 245, y0 + h * 0.335 + balanco), h * 0.2, meu)
	if not _time_rival.is_empty():
		Escudo.desenhar(_telas, Vector2(x0 + w * 0.5 + 245, y0 + h * 0.335 - balanco), h * 0.2, _time_rival)
	else:
		_telas.draw_circle(Vector2(x0 + w * 0.5 + 245, y0 + h * 0.335), h * 0.09, COR_ELES)
	# sombra dos boleiros na faixa amarela
	var piso := y0 + h * 0.735
	for i in 3:
		for lado2: float in [-1.0, 1.0]:
			var px2: float = x0 + w * 0.5 + lado2 * (380.0 - i * 120.0)
			_telas.draw_set_transform_matrix(_xf_cartaz() * Transform2D(0.0, Vector2(1.0, 0.28), 0.0, Vector2(px2, piso)))
			_telas.draw_circle(Vector2.ZERO, 46.0, Color(0, 0, 0, 0.18))
	_telas.draw_set_transform_matrix(_xf_cartaz())
	# o selo da chance: círculo amarelo vazado na faixa preta
	var selo := Vector2(x0 + 165, y0 + h * 0.905)
	_telas.draw_arc(selo, 118.0, 0.0, TAU, 48, Color("#ffe234"), 5.0, true)
	_telas.draw_line(Vector2(x0 + 300, y0 + h * 0.835), Vector2(x0 + 300, y0 + h * 0.985), Color("#ffe234", 0.5), 3.0)
	_telas.draw_set_transform_matrix(Transform2D.IDENTITY)


# ------------------------------------------------------------------ desenho: o campo do lance
# Tudo no mundo é desenhado como polígono 3D cortado no plano da frente da câmera:
# assim a câmera pode girar para qualquer lado (atrás do gol, de lado, do canto).

const PERTO := 1.0
const CAMPO_X := 34.0
const CAMPO_Z0 := -18.0
const CAMPO_Z1 := 45.0
const ALTURA_MURO := 3.0


func _desenhar_cena() -> void:
	if _cam.is_empty() or fase in [Fase.VS, Fase.SIMULANDO, Fase.RESULTADO, Fase.FECHADO]:
		return
	var a := area_tela
	var hz := _horizonte()
	var c := _cena
	# céu, com um degradê até o horizonte, e o bairro lá longe
	c.draw_rect(Rect2(a.position, Vector2(a.size.x, maxf(0.0, hz - a.position.y))), Color("#8fcfee"), true)
	c.draw_rect(Rect2(a.position.x, hz - 140, a.size.x, 140), Color("#a9daf0"), true)
	c.draw_rect(Rect2(a.position.x, hz - 50, a.size.x, 50), Color("#c4e6f3"), true)
	c.draw_rect(Rect2(a.position.x, hz, a.size.x, maxf(0.0, a.end.y - hz)), Color("#9fb07e"), true)
	# chão do campo
	_poli(PackedVector3Array([Vector3(-CAMPO_X, 0, CAMPO_Z0), Vector3(CAMPO_X, 0, CAMPO_Z0),
		Vector3(CAMPO_X, 0, CAMPO_Z1), Vector3(-CAMPO_X, 0, CAMPO_Z1)]), COR_GRAMA)
	var z := CAMPO_Z1
	var k := 0
	while z > CAMPO_Z0:
		var z2 := maxf(CAMPO_Z0, z - 4.0)
		if k % 2 == 0:
			_poli(PackedVector3Array([Vector3(-CAMPO_X, 0, z2), Vector3(CAMPO_X, 0, z2),
				Vector3(CAMPO_X, 0, z), Vector3(-CAMPO_X, 0, z)]), COR_GRAMA_ESC)
		z = z2
		k += 1
	# terrão: as partes carecas
	_mancha(Vector3(0, 0, 33.5), 4.5, 2.0, COR_TERRA)
	_mancha(Vector3(0, 0, 24.0), 2.2, 1.4, COR_TERRA)
	_mancha(Vector3(-6, 0, 14.0), 3.5, 2.2, Color(COR_TERRA, 0.7))
	_mancha(Vector3(9, 0, 22.0), 2.5, 1.6, Color(COR_TERRA, 0.6))
	_mancha(Vector3(0, 0, 40.0), 6.0, 2.0, Color(COR_TERRA, 0.5))
	# linhas de cal
	var giz := Color(COR_GIZ, 0.9)
	var gz := Partida.GOL_Z
	_linha_chao(Vector3(-30, 0, gz), Vector3(30, 0, gz), giz)
	_linha_chao(Vector3(-20.16, 0, gz), Vector3(-20.16, 0, 18.5), giz)
	_linha_chao(Vector3(20.16, 0, gz), Vector3(20.16, 0, 18.5), giz)
	_linha_chao(Vector3(-20.16, 0, 18.5), Vector3(20.16, 0, 18.5), giz)
	_linha_chao(Vector3(-9.16, 0, gz), Vector3(-9.16, 0, 29.5), giz)
	_linha_chao(Vector3(9.16, 0, gz), Vector3(9.16, 0, 29.5), giz)
	_linha_chao(Vector3(-9.16, 0, 29.5), Vector3(9.16, 0, 29.5), giz)
	_linha_chao(Vector3(-30, 0, gz), Vector3(-30, 0, -10), giz)
	_linha_chao(Vector3(30, 0, gz), Vector3(30, 0, -10), giz)
	var ant := Vector3.ZERO
	for s in 17:
		var ang := deg_to_rad(-127.0 + s * (254.0 / 16.0))
		var p := Vector3(sin(ang) * 9.15, 0, 24.0 - cos(ang) * 9.15)
		if s > 0 and p.z <= 18.5 and ant.z <= 18.5:
			_linha_chao(ant, p, giz, 1)
		ant = p
	var marca := Vector3(0, 0, 24.0)
	if Partida.profundidade(marca, _cam) > PERTO:
		c.draw_circle(_tela(marca), maxf(3.0, Partida.escala(marca, _cam) * 0.15), giz)
	# casas e muros, do mais longe para o mais perto
	var pecas: Array = []
	_juntar_bairro(pecas)
	pecas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["d"]) > float(y["d"]))
	for pc: Dictionary in pecas:
		_poli(pc["p"], pc["c"])
	if not _camera_atras_do_gol():
		_desenhar_gol(_cena)


func _desenhar_cena_viva() -> void:
	if _cam.is_empty() or fase in [Fase.VS, Fase.SIMULANDO, Fase.RESULTADO, Fase.FECHADO]:
		return
	var c := _cena_viva
	# anéis dos jogadores no chão
	for idx in _atores.size():
		var at := _atores[idx]
		var pos: Vector3 = at["pos"]
		if Partida.profundidade(pos, _cam) <= PERTO + 0.5:
			continue
		var e := Partida.escala(pos, _cam)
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
	if _com_bola >= 0 and fase in [Fase.LANCE, Fase.INTRO]:
		var pc2: Vector3 = _atores[_com_bola]["pos"]
		if Partida.profundidade(pc2, _cam) > PERTO + 0.5:
			var topo := _tela(Vector3(pc2.x, ALTURA_BOLEIRO + 0.45 + 0.08 * sin(_t * 6.0), pc2.z))
			c.draw_colored_polygon(PackedVector2Array([topo + Vector2(-18, -22), topo + Vector2(18, -22), topo]), COR_NOS)
	# clarão do gol por cima do campo
	if _flash > 0.0:
		c.draw_rect(area_tela, Color(1, 1, 0.85, 0.35 * _flash), true)


func _camera_atras_do_gol() -> bool:
	return float(_cam.get("z", 0.0)) > Partida.GOL_Z + 1.0


## Muros em volta do campo (com faixa de propaganda) e casinhas do bairro atrás deles.
## Cada peça: {"p": polígono 3D, "c": cor, "d": distância para ordenar}.
func _juntar_bairro(pecas: Array) -> void:
	var cores := [Color("#d9a066"), Color("#c96f53"), Color("#e8d3a1"), Color("#9fb98a"), Color("#d4847a"), Color("#e2c27a")]
	var muro := Color("#d8d0bf")
	var faixa := Color("#3f7a4a")
	# os quatro lados: começo, fim e para onde fica "fora" do campo
	var lados := [
		[Vector3(-CAMPO_X, 0, CAMPO_Z1), Vector3(CAMPO_X, 0, CAMPO_Z1), Vector3(0, 0, 1)],
		[Vector3(CAMPO_X, 0, CAMPO_Z1), Vector3(CAMPO_X, 0, CAMPO_Z0), Vector3(1, 0, 0)],
		[Vector3(CAMPO_X, 0, CAMPO_Z0), Vector3(-CAMPO_X, 0, CAMPO_Z0), Vector3(0, 0, -1)],
		[Vector3(-CAMPO_X, 0, CAMPO_Z0), Vector3(-CAMPO_X, 0, CAMPO_Z1), Vector3(-1, 0, 0)],
	]
	var n_casa := 0
	for lado: Array in lados:
		var de: Vector3 = lado[0]
		var ate: Vector3 = lado[1]
		var fora: Vector3 = lado[2]
		var comp := de.distance_to(ate)
		var u := (ate - de) / comp
		# muro em pedaços de 4 m (para ordenar direito com as casas)
		var s := 0.0
		while s < comp:
			var s2 := minf(comp, s + 4.0)
			var p0 := de + u * s
			var p1 := de + u * s2
			var cima := Vector3(0, ALTURA_MURO, 0)
			var meio := (p0 + p1) * 0.5 + cima * 0.5
			var d := Partida.profundidade(meio, _cam)
			pecas.append({"p": PackedVector3Array([p0, p1, p1 + cima, p0 + cima]), "c": muro, "d": d})
			pecas.append({"p": PackedVector3Array([p0, p1, p1 + cima * 0.35, p0 + cima * 0.35]), "c": faixa, "d": d - 0.01})
			pecas.append({"p": PackedVector3Array([p0 + cima, p1 + cima, p1 + cima * 1.06 + fora * 0.25, p0 + cima * 1.06 + fora * 0.25]), "c": Color("#b9b0a0"), "d": d - 0.02})
			s = s2
		# casinhas atrás do muro
		s = -6.0
		while s < comp + 6.0:
			var larg := 6.0 + float((n_casa * 37) % 5)
			var alt := 4.5 + float((n_casa * 53) % 6)
			var afasta := 3.0 + float((n_casa * 17) % 3)
			var b0 := de + u * s + fora * afasta
			var b1 := de + u * (s + larg) + fora * afasta
			var cor: Color = cores[n_casa % cores.size()]
			var cima2 := Vector3(0, alt, 0)
			var dd := Partida.profundidade((b0 + b1) * 0.5 + cima2 * 0.5, _cam)
			pecas.append({"p": PackedVector3Array([b0, b1, b1 + cima2, b0 + cima2]), "c": cor, "d": dd})
			pecas.append({"p": PackedVector3Array([b0 + cima2, b1 + cima2, b1 + cima2 + Vector3(0, 1.2, 0) + fora * 2.0, b0 + cima2 + Vector3(0, 1.2, 0) + fora * 2.0]), "c": cor.darkened(0.35), "d": dd + 0.5})
			var j0 := b0 + u * (larg * 0.3) + Vector3(0, alt * 0.45, 0) - fora * 0.01
			var j1 := b0 + u * (larg * 0.55) + Vector3(0, alt * 0.45, 0) - fora * 0.01
			pecas.append({"p": PackedVector3Array([j0, j1, j1 + Vector3(0, alt * 0.3, 0), j0 + Vector3(0, alt * 0.3, 0)]), "c": Color("#4a6b8a"), "d": dd - 0.01})
			s += larg + 0.6
			n_casa += 1


## Desenha um polígono do mundo: corta o que fica atrás da câmera e projeta o resto.
func _poli(pts: PackedVector3Array, cor: Color, ci: CanvasItem = null) -> void:
	var tela := _cortar_e_projetar(pts)
	if tela.size() < 3:
		return
	if Geometry2D.triangulate_polygon(tela).is_empty():
		return
	var alvo: CanvasItem = ci if ci != null else _cena
	alvo.draw_colored_polygon(tela, cor)


func _cortar_e_projetar(pts: PackedVector3Array) -> PackedVector2Array:
	var saida := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var da := Partida.profundidade(a, _cam)
		var db := Partida.profundidade(b, _cam)
		if da >= PERTO:
			saida.append(_tela(a))
		if (da >= PERTO) != (db >= PERTO):
			var k := (da - PERTO) / (da - db)
			saida.append(_tela(a.lerp(b, k)))
	return saida


func _mancha(centro: Vector3, rx: float, rz: float, cor: Color) -> void:
	var pts := PackedVector3Array()
	for i in 20:
		var ang := TAU * i / 20.0
		var w := 1.0 + 0.12 * sin(ang * 3.0 + centro.x)
		pts.append(centro + Vector3(cos(ang) * rx * w, 0, sin(ang) * rz * w))
	_poli(pts, cor)


func _linha_chao(a: Vector3, b: Vector3, cor: Color, n: int = 10, ci: CanvasItem = null) -> void:
	var alvo: CanvasItem = ci if ci != null else _cena
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		var dp := Partida.profundidade(p, _cam)
		var dq := Partida.profundidade(q, _cam)
		if dp < PERTO and dq < PERTO:
			continue
		if dp < PERTO:
			p = p.lerp(q, (PERTO - dp) / (dq - dp))
		elif dq < PERTO:
			q = q.lerp(p, (PERTO - dq) / (dp - dq))
		var larg := maxf(2.0, Partida.escala((p + q) * 0.5, _cam) * 0.12)
		alvo.draw_line(_tela(p), _tela(q), cor, larg, true)


func _desenhar_gol(ci: CanvasItem) -> void:
	var tx := Partida.TRAVE_X
	var tb := Partida.TRAVESSAO
	var gz := Partida.GOL_Z
	var fz := gz + 2.0
	var rede := Color(1, 1, 1, 0.45)
	# rede: fundo, lados e teto. Depois de um gol o fundo estufa onde a bola bateu e volta
	# balançando (as linhas viram pedacinhos para poder curvar).
	var partes := 6 if _rede_t > 0.0 else 1
	for i in 13:
		var x := lerpf(-tx, tx, i / 12.0)
		for k in partes:
			var y0 := tb * 0.8 * k / partes
			var y1 := tb * 0.8 * (k + 1) / partes
			_segmento(ci, _ponto_rede(x, y0, fz), _ponto_rede(x, y1, fz), rede, 2.0)
		_segmento(ci, Vector3(x, tb, gz), _ponto_rede(x, tb * 0.8, fz), rede, 2.0)
	for i in 7:
		var y := lerpf(0.0, tb * 0.8, i / 6.0)
		var pk := 12 if _rede_t > 0.0 else 1
		for k in pk:
			var x0 := lerpf(-tx, tx, float(k) / pk)
			var x1 := lerpf(-tx, tx, float(k + 1) / pk)
			_segmento(ci, _ponto_rede(x0, y, fz), _ponto_rede(x1, y, fz), rede, 2.0)
	for lado in [-1.0, 1.0]:
		for i in 5:
			var zz := lerpf(gz, fz, i / 4.0)
			var hh := lerpf(tb, tb * 0.8, i / 4.0)
			_segmento(ci, Vector3(lado * tx, 0, zz), Vector3(lado * tx, hh, zz), rede, 2.0)
	# traves e travessão
	var larg := maxf(5.0, Partida.escala(Vector3(0, 1, gz), _cam) * 0.14)
	_segmento(ci, Vector3(-tx, 0, gz), Vector3(-tx, tb, gz), Color.WHITE, larg)
	_segmento(ci, Vector3(tx, 0, gz), Vector3(tx, tb, gz), Color.WHITE, larg)
	_segmento(ci, Vector3(-tx - 0.06, tb, gz), Vector3(tx + 0.06, tb, gz), Color.WHITE, larg)


## Ponto do fundo da rede, empurrado para trás perto de onde a bola entrou.
func _ponto_rede(x: float, y: float, fz: float) -> Vector3:
	if _rede_t <= 0.0:
		return Vector3(x, y, fz)
	var t := 1.0 - _rede_t / 0.9
	var onda := sin(t * PI * 3.0) * (1.0 - t) * 1.4
	var d := Vector2(x - _rede_p.x, y - _rede_p.y).length()
	var peso := maxf(0.0, 1.0 - d / 2.6)
	return Vector3(x, y, fz + onda * peso * peso)


func _segmento(ci: CanvasItem, a: Vector3, b: Vector3, cor: Color, larg: float) -> void:
	var da := Partida.profundidade(a, _cam)
	var db := Partida.profundidade(b, _cam)
	if da < PERTO and db < PERTO:
		return
	if da < PERTO:
		a = a.lerp(b, (PERTO - da) / (db - da))
	elif db < PERTO:
		b = b.lerp(a, (PERTO - db) / (da - db))
	ci.draw_line(_tela(a), _tela(b), cor, larg, true)


func _desenhar_bola() -> void:
	if not _bola_no.visible or _cam.is_empty():
		return
	if Partida.profundidade(_bola, _cam) <= PERTO:
		return
	var e := Partida.escala(Vector3(_bola.x, 0, _bola.z), _cam)
	var r := maxf(7.0, Partida.RAIO_BOLA * e * 1.6)
	var some := clampf(1.0 - _bola.y / 6.0, 0.3, 1.0)
	_bola_no.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	_bola_no.draw_circle(Vector2.ZERO, r * 1.2, Color(0, 0, 0, 0.35 * some))
	_bola_no.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# rastro do chute: fica para trás da bola e some
	if _rastro.size() > 2:
		for i in range(1, _rastro.size()):
			if Partida.profundidade(_rastro[i - 1], _cam) <= PERTO:
				continue
			var a := _tela(_rastro[i - 1]) - _bola_no.position
			var b := _tela(_rastro[i]) - _bola_no.position
			var k := float(i) / _rastro.size()
			_bola_no.draw_line(a, b, Color(1, 1, 1, 0.45 * k), maxf(2.0, r * 1.4 * k), true)


# ------------------------------------------------------------------ como funciona (primeira vez)

## Páginas do "como funciona" do primeiro racha.
static func paginas_tutorial() -> Array:
	var toque := Tutorial.no_toque()
	return [
		{"titulo": "CHUTA RISCANDO", "desenho": _tut_chute,
			"linhas": ["Risca da bola até o gol para chutar." if toque else "Clica na bola e arrasta até o gol.",
				"A bola vai para onde o risco termina.",
				"Risco rápido é chute forte."]},
		{"titulo": "CURVA E CAVADINHA", "desenho": _tut_curva,
			"linhas": ["Risco torto faz a bola fazer curva.",
				"Risco em arco, subindo e descendo,", "é cavadinha por cima do goleiro."]},
		{"titulo": "TOCA PRO COLEGA", "desenho": _tut_passe,
			"linhas": ["Arrasta da bola até um colega para tocar." if toque else "Arrasta da bola até um colega: é passe.",
				"Em arco, o passe vai pelo alto.",
				"Olho no zagueiro no meio do caminho."]},
		{"titulo": "MANDA CORRER", "desenho": _tut_corrida,
			"linhas": [("Toca" if toque else "Clica") + " num colega e depois num lugar:",
				"ele corre pra lá. Aí é só tocar nele",
				"e chutar de primeira. Isso é tabela."]},
		{"titulo": "PÊNALTI CONTRA", "desenho": _tut_penalti,
			"linhas": [("Toca" if toque else "Clica") + " no canto antes do chute.",
				"Pulou no canto certo? Pode pegar.",
				"Treinar o goleiro aumenta a chance."]},
	]


static func _tut_fundo(ci: CanvasItem, area: Rect2) -> Rect2:
	ci.draw_rect(area, COR_GRAMA, true)
	for k in 6:
		if k % 2 == 0:
			ci.draw_rect(Rect2(area.position.x, area.position.y + k * area.size.y / 6.0, area.size.x, area.size.y / 6.0), COR_GRAMA_ESC, true)
	# gol lá em cima, em perspectiva simples
	var gol := Rect2(area.get_center().x - 190, area.position.y + 40, 380, 130)
	for i in 9:
		var x := lerpf(gol.position.x, gol.end.x, i / 8.0)
		ci.draw_line(Vector2(x, gol.position.y), Vector2(x, gol.end.y), Color(1, 1, 1, 0.35), 2.0)
	for i in 4:
		var y := lerpf(gol.position.y, gol.end.y, i / 3.0)
		ci.draw_line(Vector2(gol.position.x, y), Vector2(gol.end.x, y), Color(1, 1, 1, 0.35), 2.0)
	ci.draw_line(gol.position, Vector2(gol.position.x, gol.end.y), Color.WHITE, 9.0)
	ci.draw_line(Vector2(gol.end.x, gol.position.y), gol.end, Color.WHITE, 9.0)
	ci.draw_line(gol.position + Vector2(-4, 0), Vector2(gol.end.x + 4, gol.position.y), Color.WHITE, 9.0)
	ci.draw_line(Vector2(area.position.x, gol.end.y), Vector2(area.end.x, gol.end.y), Color(COR_GIZ, 0.8), 4.0)
	return gol


static func _tut_boneco(ci: CanvasItem, p: Vector2, cor: Color, pulo: float = 0.0) -> void:
	ci.draw_set_transform(p, pulo, Vector2(1.0, 0.3))
	ci.draw_circle(Vector2(0, 0), 30.0, Color(0, 0, 0, 0.25))
	ci.draw_set_transform(p, pulo, Vector2.ONE)
	ci.draw_rect(Rect2(-20, -78, 40, 52), Texto.TINTA, true)
	ci.draw_rect(Rect2(-16, -74, 32, 44), cor, true)
	ci.draw_line(Vector2(-9, -28), Vector2(-11, 0), Texto.TINTA, 8.0)
	ci.draw_line(Vector2(9, -28), Vector2(11, 0), Texto.TINTA, 8.0)
	ci.draw_circle(Vector2(0, -96), 21.0, Texto.TINTA)
	ci.draw_circle(Vector2(0, -96), 17.0, Color("#c98d5a"))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _tut_bola(ci: CanvasItem, p: Vector2, r: float = 16.0) -> void:
	ci.draw_circle(p, r + 3.0, Texto.TINTA)
	ci.draw_circle(p, r, Color.WHITE)
	ci.draw_circle(p, r * 0.35, Texto.TINTA)


static func _tut_dedo(ci: CanvasItem, p: Vector2, apertado: bool) -> void:
	var r := 30.0 if apertado else 34.0
	ci.draw_circle(p + Vector2(6, 8), r, Color(0, 0, 0, 0.25))
	ci.draw_circle(p, r, Texto.TINTA)
	ci.draw_circle(p, r - 6.0, Color("#f0c9a0") if apertado else Color("#e3b88c"))
	if apertado:
		ci.draw_arc(p, r + 14.0, 0.0, TAU, 32, Color(COR_NOS, 0.8), 5.0, true)


static func _tut_risco(ci: CanvasItem, pts: PackedVector2Array, ate: float) -> Vector2:
	var n := int(clampf(ate, 0.0, 1.0) * (pts.size() - 1))
	for i in range(1, n + 1):
		ci.draw_line(pts[i - 1], pts[i], Color(1, 1, 1, 0.85), 10.0, true)
	return pts[n]


static func _tut_bezier(a: Vector2, c: Vector2, b: Vector2, n: int = 30) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var k := float(i) / n
		pts.append(a.lerp(c, k).lerp(c.lerp(b, k), k))
	return pts


static func _tut_chute(ci: CanvasItem, area: Rect2, t: float) -> void:
	var gol := _tut_fundo(ci, area)
	var bola := Vector2(area.get_center().x - 60, area.end.y - 90)
	var alvo := gol.position + Vector2(gol.size.x * 0.85, gol.size.y * 0.35)
	var ciclo := fmod(t, 3.0)
	_tut_boneco(ci, Vector2(area.get_center().x + 190, gol.end.y + 10), COR_ELES)
	var linha := _tut_bezier(bola, (bola + alvo) * 0.5, alvo)
	if ciclo < 1.0:
		var dedo := _tut_risco(ci, linha, ciclo)
		_tut_bola(ci, bola)
		_tut_dedo(ci, dedo, true)
	elif ciclo < 1.8:
		var k := (ciclo - 1.0) / 0.8
		_tut_bola(ci, linha[int(k * (linha.size() - 1))], lerpf(16.0, 10.0, k))
	else:
		_tut_bola(ci, alvo, 10.0)
		Tutorial.escrever(ci, "GOL!", area.get_center() + Vector2(0, 40), 90, COR_NOS, Texto.LUCKIEST, 12)


static func _tut_curva(ci: CanvasItem, area: Rect2, t: float) -> void:
	var gol := _tut_fundo(ci, area)
	var curva := fmod(t, 6.0) < 3.0
	var ciclo := fmod(t, 3.0)
	var bola := Vector2(area.get_center().x, area.end.y - 90)
	var alvo := gol.position + Vector2(gol.size.x * (0.15 if curva else 0.5), gol.size.y * (0.4 if curva else 0.2))
	var meio := (bola + alvo) * 0.5 + (Vector2(240, 0) if curva else Vector2(0, -160))
	var linha := _tut_bezier(bola, meio, alvo)
	_tut_boneco(ci, Vector2(area.get_center().x + (30 if curva else 0), gol.end.y + 6), COR_ELES)
	Tutorial.escrever(ci, "CURVA" if curva else "CAVADINHA", area.position + Vector2(150, area.size.y - 30), 46, Texto.CREME, Texto.LUCKIEST, 8)
	if ciclo < 1.0:
		_tut_bola(ci, bola)
		_tut_dedo(ci, _tut_risco(ci, linha, ciclo), true)
	else:
		var k := clampf((ciclo - 1.0) / 0.9, 0.0, 1.0)
		var p := linha[int(k * (linha.size() - 1))]
		if not curva:
			ci.draw_set_transform(p + Vector2(0, 60.0 * sin(k * PI)), 0.0, Vector2(1.0, 0.35))
			ci.draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.3))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_tut_bola(ci, p, lerpf(16.0, 10.0, k))


static func _tut_passe(ci: CanvasItem, area: Rect2, t: float) -> void:
	_tut_fundo(ci, area)
	var ciclo := fmod(t, 3.0)
	var eu := Vector2(area.position.x + 170, area.end.y - 60)
	var colega := Vector2(area.end.x - 170, area.end.y - 210)
	var zagueiro := Vector2(area.get_center().x, area.end.y - 250)
	_tut_boneco(ci, zagueiro, COR_ELES)
	_tut_boneco(ci, eu, COR_NOS)
	_tut_boneco(ci, colega, COR_NOS)
	var bola := eu + Vector2(30, -6)
	var linha := _tut_bezier(bola, (bola + colega) * 0.5 + Vector2(0, -120), colega + Vector2(-20, -10))
	if ciclo < 1.0:
		_tut_bola(ci, bola)
		_tut_dedo(ci, _tut_risco(ci, linha, ciclo), true)
	elif ciclo < 1.8:
		_tut_bola(ci, linha[int((ciclo - 1.0) / 0.8 * (linha.size() - 1))])
	else:
		_tut_bola(ci, colega + Vector2(-20, -10))
		ci.draw_arc(colega + Vector2(0, -50), 70.0, 0.0, TAU, 32, COR_NOS, 6.0, true)


static func _tut_corrida(ci: CanvasItem, area: Rect2, t: float) -> void:
	var gol := _tut_fundo(ci, area)
	var ciclo := fmod(t, 4.0)
	var eu := Vector2(area.position.x + 180, area.end.y - 70)
	var de := Vector2(area.end.x - 190, area.end.y - 110)
	var ate := Vector2(gol.get_center().x + 80, gol.end.y + 140)
	var k := clampf((ciclo - 1.4) / 1.0, 0.0, 1.0)
	var colega := de.lerp(ate, k)
	_tut_boneco(ci, eu, COR_NOS)
	_tut_bola(ci, eu + Vector2(30, -6))
	_tut_boneco(ci, colega, COR_NOS)
	if ciclo < 0.6:
		_tut_dedo(ci, de + Vector2(0, -50), true)
		ci.draw_arc(de + Vector2(0, -50), 70.0, 0.0, TAU, 32, COR_NOS, 6.0, true)
	elif ciclo < 1.4:
		ci.draw_arc(de + Vector2(0, -50), 70.0, 0.0, TAU, 32, COR_NOS, 6.0, true)
		_tut_dedo(ci, ate, true)
	if ciclo >= 0.6 and ciclo < 2.6:
		var n := 14
		for i in n:
			if i % 2 == 0:
				ci.draw_line(de.lerp(ate, float(i) / n), de.lerp(ate, float(i + 1) / n), Color(COR_NOS, 0.8), 6.0)
		ci.draw_line(ate + Vector2(-16, -8), ate + Vector2(16, 8), COR_NOS, 6.0)
		ci.draw_line(ate + Vector2(-16, 8), ate + Vector2(16, -8), COR_NOS, 6.0)
	if ciclo >= 2.6:
		Tutorial.escrever(ci, "AGORA TOCA!", area.get_center() + Vector2(0, 60), 60, COR_NOS, Texto.LUCKIEST, 10)


static func _tut_penalti(ci: CanvasItem, area: Rect2, t: float) -> void:
	ci.draw_rect(area, COR_GRAMA, true)
	var ciclo := fmod(t, 3.2)
	var canto := int(fmod(t / 3.2, 3.0))
	# visto de trás do nosso gol: três cantos para escolher
	var gol := Rect2(area.position.x + 80, area.position.y + 70, area.size.x - 160, 330)
	for z in 3:
		var r := Rect2(gol.position.x + z * gol.size.x / 3.0, gol.position.y, gol.size.x / 3.0, gol.size.y)
		var aceso := ciclo < 1.2 and z == canto
		ci.draw_rect(r.grow(-6), Color(COR_NOS, 0.45 if aceso else 0.18), true)
		ci.draw_rect(r.grow(-6), COR_NOS, false, 4.0)
	ci.draw_line(gol.position, Vector2(gol.position.x, gol.end.y), Color.WHITE, 10.0)
	ci.draw_line(Vector2(gol.end.x, gol.position.y), gol.end, Color.WHITE, 10.0)
	ci.draw_line(gol.position, Vector2(gol.end.x, gol.position.y), Color.WHITE, 10.0)
	var batedor := Vector2(area.get_center().x, area.end.y - 30)
	_tut_boneco(ci, batedor, COR_ELES)
	var centro_canto := Vector2(gol.position.x + (canto + 0.5) * gol.size.x / 3.0, gol.get_center().y)
	if ciclo < 1.2:
		_tut_boneco(ci, Vector2(gol.get_center().x, gol.end.y - 10), COR_NOS)
		_tut_bola(ci, batedor + Vector2(0, -150))
		_tut_dedo(ci, centro_canto, ciclo > 0.5)
	else:
		var k := clampf((ciclo - 1.2) / 0.4, 0.0, 1.0)
		var lado := float(canto - 1)
		var pos := Vector2(gol.get_center().x, gol.end.y - 10).lerp(Vector2(centro_canto.x, gol.end.y - 60), k)
		_tut_boneco(ci, pos, COR_NOS, lado * 1.1 * k)
		_tut_bola(ci, (batedor + Vector2(0, -150)).lerp(centro_canto + Vector2(lado * 30.0, 0), k), lerpf(16.0, 22.0, k))
		if ciclo > 1.8:
			Tutorial.escrever(ci, "PEGOU!", area.get_center() + Vector2(0, 140), 80, COR_NOS, Texto.LUCKIEST, 12)
