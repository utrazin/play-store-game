class_name EmbaixadinhaTela
extends Node2D
## A Peneira de embaixadinha (etapa 7). O moleque que desceu da Kombi faz embaixadinha no
## terrão e o Seu Zé conta em voz alta. A bola cai e um anel fecha em volta dela: toque quando
## o anel encosta na bola. A cada 10 toques vem um truque (letra ou carretilha) que vale mais.
## No fim o Seu Zé diz quem você leva: normal, bom de bola ou craque. O jogo segue atrás.
##
## Etapa 14: cada mundo troca a roupa do desafio, com o mesmo esquema de anel que fecha.
## Várzea: embaixadinha no terrão. Estádio: bola no travessão (ela volta do travessão).
## Noite europeia: falta por cima da barreira. Final da Copa: pênalti com goleiro.
## Nos três de cima o gandula rola a bola de novo depois de cada gol.

enum Fase { FECHADO, PREPARA, SUBINDO, CAINDO, CAIU, RESULTADO }

const LARG := 960.0
const ALT := 1320.0
const COR_CEU := Color("#f2a65a")
const COR_CEU_ALTO := Color("#e8784a")
const COR_MURO := Color("#d9c7a3")
const COR_TERRA := Color("#b5743d")
const COR_TERRA_ESCURA := Color("#8e5428")
const COR_VERDE := Color("#2f8f3a")
const COR_AMARELO := Color("#ffd23f")
const COR_VERMELHO := Color("#d8361f")
const COR_PAPEL := Color("#f3e6c8")
## Onde o pé do moleque encontra a bola, o alto da subida e o chão (no palco).
const CONTATO := Vector2(40, 330)
## onde o pé encontra a bola nos desafios de chute (a bola vem rolando no chão)
const CONTATO_CHUTE := Vector2(70, 386)
## de onde o gandula rola a bola (Noite europeia e Copa)
const GANDULA := Vector2(440, 400)
## o gol dos desafios de chute: postes e travessão, no fundo do palco
const GOL := {2: Rect2(60, -240, 380, 280), 3: Rect2(60, -240, 380, 280), 4: Rect2(-150, -230, 500, 270)}
## o que muda de um mundo para o outro
const ROUPAS := {
	1: {"placa": "PENEIRA DO ZÉ", "um": "EMBAIXADINHA", "varios": "EMBAIXADINHAS",
		"truques": ["LETRA", "CARRETILHA"], "faz": "Faça embaixadinha com o moleque."},
	2: {"placa": "DESAFIO DO TRAVESSÃO", "um": "BOLA NO TRAVESSÃO", "varios": "BOLAS NO TRAVESSÃO",
		"truques": ["DE CALCANHAR", "DE TRIVELA"], "faz": "Chute no travessão: a bola volta e você chuta de novo."},
	3: {"placa": "FALTA NA BARREIRA", "um": "GOL DE FALTA", "varios": "GOLS DE FALTA",
		"truques": ["FOLHA SECA", "NA GAVETA"], "faz": "Bata a falta por cima da barreira."},
	4: {"placa": "PÊNALTI DECISIVO", "um": "PÊNALTI NA REDE", "varios": "PÊNALTIS NA REDE",
		"truques": ["CAVADINHA", "PARADINHA"], "faz": "Bata o pênalti sem deixar o goleiro pegar."},
}
const ALTO_Y := -250.0
const CHAO_Y := 420.0
const RAIO_BOLA := 34.0
const PALAVRAS := ["", "UM", "DOIS", "TRÊS", "QUATRO", "CINCO", "SEIS", "SETE", "OITO", "NOVE", "DEZ",
	"ONZE", "DOZE", "TREZE", "CATORZE", "QUINZE", "DEZESSEIS", "DEZESSETE", "DEZOITO", "DEZENOVE", "VINTE"]
## Botões do resultado (no palco).
const BT_LEVAR := Rect2(-400, 392, 800, 116)
const BT_DE_NOVO := Rect2(-400, 526, 390, 100)
const BT_VIDEO := Rect2(10, 526, 390, 100)

var area_tela := Rect2(0, 0, 1080, 1920)
## 1 Várzea, 2 Estádio, 3 Noite europeia, 4 Copa (a roupa do desafio)
var mundo := 1
var _contato := CONTATO
var _mira := Vector2.ZERO        # onde o chute vai (gol ou travessão)
var _goleiro_x := 0.0            # para onde o goleiro da Copa pulou (-1 esquerda, 1 direita)
var _pos_contador := Vector2.ZERO
var ativo := false
var fase := Fase.FECHADO
## Pontos da tentativa (truque conta mais) e toques de verdade (o que deixa mais difícil).
var toques := 0
var contatos := 0
var melhor := 0
var tentativas := 0
var perfeitos := 0

var _cfg: Dictionary = {}
var _resposta: Callable
var _info: Dictionary = {}
var _t := 0.0
var _escuro := 0.0
var _queda := 1.0
var _subida := 0.7
var _jan: Dictionary = {"ok": 0.2, "perfeito": 0.07}
var _bola := Vector2(CONTATO.x, ALTO_Y)
var _bola_ini := Vector2.ZERO
var _alto := Vector2(CONTATO.x, ALTO_Y)
var _giro := 0.0
var _truque := ""            # truque pedido no próximo toque ("letra" ou "carretilha")
var _truque_espera := ""     # truque que está esperando o gesto depois do toque
var _truque_t := 0.0
var _truque_p := Vector2.ZERO
var _flash := 0.0
var _flash_cor := COR_VERDE
var _apertado := ""
var _premios: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _tw: Tween
var _palco: Node2D
var _moleque: Sprite2D
var _ze_fala: Label
var _contador: Label
var _titulo: Label
var _dica: Label
var _grito: Label
var _aviso_truque: Label
var _resultado: Node2D
var _metas: Node2D


func _ready() -> void:
	visible = false
	_rng.randomize()
	_palco = Node2D.new()
	_palco.draw.connect(_desenhar_palco)
	add_child(_palco)
	_metas = Node2D.new()
	_palco.add_child(_metas)
	_moleque = Sprite2D.new()
	_palco.add_child(_moleque)
	var bola := Node2D.new()
	bola.name = "Bola"
	bola.draw.connect(_desenhar_bola.bind(bola))
	_palco.add_child(bola)
	_titulo = Texto.rotulo("PENEIRA", Texto.LUCKIEST, 76, COR_AMARELO, Vector2(0, -ALT * 0.5 + 92), Texto.Ancora.MEIO, 14, Texto.TINTA, 700.0)
	_titulo.rotation = deg_to_rad(-2.0)
	_palco.add_child(_titulo)
	_contador = Texto.rotulo("0", Texto.LUCKIEST, 140, Texto.CREME, Vector2(310, -200), Texto.Ancora.MEIO, 18, Texto.TINTA, 300.0)
	_palco.add_child(_contador)
	_pos_contador = _contador.position
	_ze_fala = Texto.rotulo("", Texto.LUCKIEST, 44, Texto.TINTA, Vector2(-300, -10), Texto.Ancora.MEIO, 0, Texto.TINTA, 240.0)
	_palco.add_child(_ze_fala)
	_dica = Texto.rotulo("", Texto.KALAM, 38, Texto.CREME, Vector2(0, ALT * 0.5 - 40), Texto.Ancora.MEIO, 8, Texto.TINTA, 860.0)
	_palco.add_child(_dica)
	_grito = Texto.rotulo("", Texto.LUCKIEST, 64, COR_VERDE, Vector2(290, 60), Texto.Ancora.MEIO, 12, Texto.TINTA, 380.0)
	_grito.visible = false
	_palco.add_child(_grito)
	_aviso_truque = Texto.rotulo("", Texto.LUCKIEST, 56, COR_AMARELO, Vector2(0, 540), Texto.Ancora.MEIO, 12, Texto.TINTA, 860.0)
	_aviso_truque.visible = false
	_palco.add_child(_aviso_truque)
	_resultado = Node2D.new()
	_resultado.visible = false
	_resultado.draw.connect(_desenhar_resultado)
	_metas.draw.connect(_desenhar_metas)
	_palco.add_child(_resultado)


## Abre a Peneira para o moleque `info` (do meio-fio ou do caixote).
## `resposta` recebe o nível que o Seu Zé levou e a melhor sequência de embaixadinhas.
func abrir(info: Dictionary, resposta: Callable) -> void:
	_info = info
	_resposta = resposta
	_cfg = GameData.bal("embaixadinha", {})
	mundo = clampi(int(info.get("mundo", 1)), 1, 4)
	_contato = CONTATO if mundo == 1 else CONTATO_CHUTE
	_titulo.text = "PENEIRA"
	_contador.position = _pos_contador + (Vector2.ZERO if mundo == 1 else Vector2(-620, -50))
	melhor = 0
	tentativas = 0
	_premios = premios_agora(_cfg, mundo)
	ativo = true
	visible = true
	_resultado.visible = false
	_montar_metas()
	_vestir_moleque()
	_palco.position = Vector2(area_tela.get_center().x, area_tela.position.y + area_tela.size.y * 0.5)
	_palco.scale = Vector2.ONE * 0.6
	_palco.modulate.a = 0.0
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "_escuro", 1.0, 0.2)
	_tw.tween_property(_palco, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_palco, "modulate:a", 1.0, 0.15)
	_comecar()


## Os três prêmios possíveis desta Peneira: {"normal", "bom", "craque"} (níveis).
static func premios_agora(cfg: Dictionary, de_mundo: int = 1) -> Dictionary:
	return Estado.premios_peneira(de_mundo, cfg)


## Faixa que sai com `n` acertos: "normal", "bom" ou "craque".
func faixa_de(n: int) -> String:
	var lim: Array = _cfg.get("limiares", [10, 25])
	if n >= int(lim[1]):
		return "craque"
	if n >= int(lim[0]):
		return "bom"
	return "normal"


## Nível que sai com `n` acertos.
func premio_de(n: int) -> int:
	return int(_premios.get(faixa_de(n), 1))


func roupa() -> Dictionary:
	return ROUPAS[mundo]


func _comecar() -> void:
	toques = 0
	contatos = 0
	perfeitos = 0
	tentativas += 1
	for k in 2:
		if _metas.has_meta("passou_%d" % k):
			_metas.remove_meta("passou_%d" % k)
	_truque = ""
	_truque_espera = ""
	_bola = Vector2(CONTATO.x - 40, ALTO_Y - 40) if mundo == 1 else GANDULA
	_alto = _bola
	_goleiro_x = 0.0
	_contador.text = "0"
	for n: CanvasItem in [_metas, _contador, _ze_fala]:
		n.visible = true
	_ze_fala.text = "Bora, moleque!" if mundo == 1 else "Mostra aí!"
	_grito.visible = false
	_aviso_truque.visible = false
	_resultado.visible = false
	_dica.text = "Toca quando o anel encostar na bola" if Tutorial.no_toque() else "Clica (ou espaço) quando o anel encostar na bola"
	fase = Fase.PREPARA
	_t = 0.0


## Dedo encostou na tela.
func tocar(p: Vector2) -> void:
	var l := p - _palco.position
	match fase:
		Fase.CAINDO:
			_toque_na_bola(l)
		Fase.SUBINDO:
			if _truque_espera == "carretilha":
				_completar_truque()
		Fase.RESULTADO:
			_apertado = _botao_em(l)
			_resultado.queue_redraw()


## Dedo saiu da tela (a letra é o toque seguido de arrastar para cima).
func soltar(p: Vector2) -> void:
	var l := p - _palco.position
	if _truque_espera == "letra":
		if _truque_p.y - l.y >= float(_cfg.get("letra_arrasto", 70.0)) and _truque_t <= float(_cfg.get("truque_tempo_s", 0.5)):
			_completar_truque()
		else:
			_perder_truque()
	if fase == Fase.RESULTADO:
		var b := _botao_em(l)
		var era := _apertado
		_apertado = ""
		_resultado.queue_redraw()
		if b != "" and b == era:
			escolher(b)


## Espaço ou Enter no computador.
func tecla() -> void:
	tocar(_palco.position + _bola)
	if _truque_espera == "letra":
		_perder_truque()


## Resultado: "levar", "de_novo" ou "video".
func escolher(qual: String) -> void:
	match qual:
		"levar":
			_fechar()
		"de_novo":
			var preco := int(_cfg.get("nova_tentativa_figurinhas", 10))
			if Estado.gastar_figurinhas(preco):
				Estado.contar("figurinhas_gastas_peneira", preco)
				Juice.som("compra")
				_comecar()
			else:
				Juice.som("sem_grana")
				_gritar("Faltam figurinhas", COR_VERMELHO)
		"video":
			Juice.som("toque")
			_gritar("Vídeo em breve", COR_AMARELO)


## Quanto falta (em segundos) para o anel encostar na bola. Negativo: já passou.
func falta_contato() -> float:
	return _queda - _t if fase == Fase.CAINDO else 99.0


func centro_botao(qual: String) -> Vector2:
	var r: Rect2 = {"levar": BT_LEVAR, "de_novo": BT_DE_NOVO, "video": BT_VIDEO}.get(qual, BT_LEVAR)
	return _palco.position + r.get_center()


func _botao_em(l: Vector2) -> String:
	if BT_LEVAR.has_point(l):
		return "levar"
	if BT_DE_NOVO.has_point(l):
		return "de_novo"
	if BT_VIDEO.has_point(l):
		return "video"
	return ""


# ------------------------------------------------------------------ o jogo

func _toque_na_bola(l: Vector2) -> void:
	# toque logo que a bola começa a cair é dedo escorregando: ignora
	if _t < _queda * 0.3:
		return
	var erro := _t - _queda
	var j := Embaixadinha.julgar(erro, _jan)
	if j == "erro":
		_cair("CEDO!" if erro < 0.0 else "TARDE!")
		return
	_acertar(j == "perfeito", l)


func _acertar(perfeito: bool, l: Vector2) -> void:
	contatos += 1
	toques += 1
	if perfeito:
		perfeitos += 1
	var tom := pow(2.0, float(mini(contatos, 24) % 12) / 12.0)
	if mundo == 1:
		Juice.som("toque_bola", tom, 4.0)
	if perfeito:
		Juice.som("tique", 1.4)
	Juice.vibrar(18 if perfeito else 12, 0.35)
	_flash = 1.0
	_flash_cor = COR_VERDE if perfeito else COR_AMARELO
	Faiscas.soltar(_palco, _contato, Faiscas.Tipo.ESTRELAS, 8 if perfeito else 4, 0.6)
	if mundo > 1:
		Juice.som("chute", 1.0 + 0.04 * mini(contatos, 10))
	_chutar_moleque()
	if _truque != "":
		_truque_espera = _truque
		_truque_t = 0.0
		_truque_p = l
		_truque = ""
	else:
		_gritar("PERFEITO!" if perfeito else "BOA!", COR_VERDE if perfeito else COR_AMARELO)
	_contar_alto()
	_proxima_subida()


func _completar_truque() -> void:
	var qual := _truque_espera
	_truque_espera = ""
	var vale := int(_cfg.get("truque_vale", 3))
	toques += vale - 1
	Estado.contar("embaixadinha_truque")
	Juice.som("estouro", 1.1)
	Juice.vibrar(60, 0.6)
	Juice.tremer(0.15)
	Faiscas.soltar(_palco, _bola, Faiscas.Tipo.CONFETE, 18, 0.9)
	var nomes: Array = roupa()["truques"]
	_gritar("%s! +%d" % [nomes[0] if qual == "letra" else nomes[1], vale], COR_AMARELO)
	_aviso_truque.visible = false
	_contar_alto()


func _perder_truque() -> void:
	_truque_espera = ""
	_aviso_truque.visible = false
	_gritar("Sem truque, vale 1", Texto.CREME)


func _proxima_subida() -> void:
	_queda = Embaixadinha.queda_s(contatos, _cfg, Estado.nivel("peneira_calma"))
	_jan = Embaixadinha.janela(contatos, _cfg, Estado.nivel("peneira_calma"))
	_subida = _queda * float(_cfg.get("subida_fracao", 0.7))
	_bola_ini = _bola
	# a bola não sobe sempre igual: um pouco mais alta, um pouco pro lado
	_alto = Vector2(CONTATO.x + _rng.randf_range(-70.0, 70.0), ALTO_Y + _rng.randf_range(-30.0, 50.0))
	if mundo > 1:
		_alto = _mirar()
	if Embaixadinha.vem_truque(contatos, _cfg):
		_truque = Embaixadinha.qual_truque(contatos, _cfg)
		var nomes: Array = roupa()["truques"]
		_aviso_truque.text = ("%s! Toca e arrasta pra cima" % nomes[0]) if _truque == "letra" else ("%s! Dois toques rápidos" % nomes[1])
		_aviso_truque.visible = true
		_aviso_truque.scale = Vector2.ONE * 0.5
		_aviso_truque.create_tween().tween_property(_aviso_truque, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fase = Fase.SUBINDO
	_t = 0.0


func _cair(grito: String) -> void:
	_truque = ""
	_truque_espera = ""
	_aviso_truque.visible = false
	Juice.som("erro")
	Juice.vibrar(70, 0.5)
	_flash = 1.0
	_flash_cor = COR_VERMELHO
	_gritar(grito, COR_VERMELHO)
	_bola_ini = _bola
	fase = Fase.CAIU
	_t = 0.0
	melhor = maxi(melhor, toques)
	Estado.contar("embaixadinha", toques)
	Estado.contagem["embaixadinha_recorde"] = maxi(int(Estado.contagem.get("embaixadinha_recorde", 0)), toques)
	_ze_fala.text = _frase_fim(toques)


func _mostrar_resultado() -> void:
	fase = Fase.RESULTADO
	_t = 0.0
	_dica.text = ""
	# o cartão do resultado cobre o palco: o que ficava em volta sai de cena
	for n: CanvasItem in [_metas, _contador, _ze_fala, _grito, _aviso_truque]:
		n.visible = false
	_resultado.visible = true
	for c in _resultado.get_children():
		_resultado.remove_child(c)
		c.queue_free()
	var tier := premio_de(melhor)
	var j := GameData.jogador_por_tier(tier)
	var faixa := faixa_de(melhor)
	var titulo: String = ("%d %s" % [toques, roupa()["varios"]]) if toques != 1 else ("1 %s" % roupa()["um"])
	_resultado.add_child(Texto.rotulo(titulo, Texto.LUCKIEST, 62, COR_AMARELO, Vector2(0, -360), Texto.Ancora.MEIO, 12, Texto.TINTA, 820.0))
	var linha := "Seu recorde: %d" % int(Estado.contagem.get("embaixadinha_recorde", 0))
	if tentativas > 1:
		linha = "Melhor de hoje: %d   |   %s" % [melhor, linha]
	_resultado.add_child(Texto.rotulo(linha, Texto.KALAM, 34, Texto.TINTA, Vector2(0, -292), Texto.Ancora.MEIO, 0, Texto.TINTA, 800.0))
	_resultado.add_child(Texto.rotulo("O Seu Zé leva:", Texto.KALAM, 38, Texto.TINTA, Vector2(0, -212), Texto.Ancora.MEIO, 0, Texto.TINTA, 800.0))
	var sp := GameData.sprite("jogadores/%s_parado_d" % String(j.get("id", "leo_pele")))
	sp.position = Vector2(-210, 150)
	sp.scale = Vector2.ONE * 0.95
	_resultado.add_child(sp)
	_resultado.add_child(Texto.rotulo(GameData.nome_exibido(j), Texto.LUCKIEST, 50, Texto.TINTA, Vector2(130, -60), Texto.Ancora.MEIO, 0, Texto.TINTA, 440.0))
	_resultado.add_child(Texto.rotulo("nível %d" % tier, Texto.BOWLBY, 36, Color(Texto.TINTA, 0.7), Vector2(130, 0), Texto.Ancora.MEIO, 0, Texto.TINTA, 440.0))
	var nome_faixa := {"normal": "moleque normal", "bom": "BOM DE BOLA", "craque": "CRAQUE!"}
	var cor_faixa := {"normal": Color("#6b5a4a"), "bom": COR_VERDE, "craque": COR_VERMELHO}
	_resultado.add_child(Texto.rotulo(String(nome_faixa.get(faixa, "")), Texto.LUCKIEST, 46, cor_faixa.get(faixa, Texto.TINTA), Vector2(130, 70), Texto.Ancora.MEIO, 0, Texto.TINTA, 440.0))
	var prox := ""
	var lim: Array = _cfg.get("limiares", [10, 25])
	if melhor < int(lim[0]):
		prox = "Com %d leva um bom de bola" % int(lim[0])
	elif melhor < int(lim[1]):
		prox = "Com %d leva um craque" % int(lim[1])
	_resultado.add_child(Texto.rotulo(prox, Texto.KALAM, 32, Color(Texto.TINTA, 0.8), Vector2(130, 150), Texto.Ancora.MEIO, 0, Texto.TINTA, 440.0))
	_resultado.add_child(Texto.rotulo("LEVAR", Texto.LUCKIEST, 60, Texto.CREME, BT_LEVAR.get_center() + Vector2(0, 22), Texto.Ancora.MEIO, 10, Texto.TINTA, 700.0))
	var preco := int(_cfg.get("nova_tentativa_figurinhas", 10))
	_resultado.add_child(Texto.rotulo("DE NOVO (%d fig.)" % preco, Texto.LUCKIEST, 36, Texto.CREME, BT_DE_NOVO.get_center() + Vector2(0, 14), Texto.Ancora.MEIO, 8, Texto.TINTA, 360.0))
	_resultado.add_child(Texto.rotulo("VÍDEO (em breve)", Texto.LUCKIEST, 36, Texto.CREME, BT_VIDEO.get_center() + Vector2(0, 14), Texto.Ancora.MEIO, 8, Texto.TINTA, 360.0))
	_resultado.scale = Vector2.ONE * 0.6
	_resultado.create_tween().tween_property(_resultado, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if faixa == "craque":
		Juice.som("vitoria")
		Faiscas.soltar(_palco, Vector2(0, -300), Faiscas.Tipo.CONFETE, 30, 1.1)
	elif faixa == "bom":
		Juice.som("acerto", 1.2)


func _fechar() -> void:
	ativo = false
	fase = Fase.FECHADO
	var cb := _resposta
	_resposta = Callable()
	var tier := premio_de(melhor)
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "_escuro", 0.0, 0.2)
	_tw.tween_property(_palco, "scale", Vector2.ONE * 0.85, 0.2)
	_tw.tween_property(_palco, "modulate:a", 0.0, 0.2)
	_tw.chain().tween_callback(func() -> void: visible = false)
	if cb.is_valid():
		cb.call(tier, melhor)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_giro += delta * 9.0
	_flash = maxf(0.0, _flash - delta * 3.0)
	if _truque_espera != "":
		_truque_t += delta
		if _truque_t > float(_cfg.get("truque_tempo_s", 0.5)):
			_perder_truque()
	match fase:
		Fase.PREPARA:
			if _t >= float(_cfg.get("prepara_s", 1.0)):
				_ze_fala.text = "Vai!"
				_queda = Embaixadinha.queda_s(0, _cfg, Estado.nivel("peneira_calma")) * 1.15
				_jan = Embaixadinha.janela(0, _cfg, Estado.nivel("peneira_calma"))
				_bola_ini = _bola
				fase = Fase.CAINDO
				_t = 0.0
		Fase.SUBINDO:
			var f := clampf(_t / _subida, 0.0, 1.0)
			var g := 1.0 - (1.0 - f) * (1.0 - f)
			if mundo == 1:
				_bola = _bola_ini.lerp(_alto, g)
			else:
				# o chute faz uma curva: por cima da barreira na falta, mais reto no travessão
				var meio := (_bola_ini + _alto) * 0.5 + Vector2(0, -150.0 if mundo == 2 else -240.0 if mundo == 3 else -90.0)
				_bola = _bola_ini.lerp(meio, g).lerp(meio.lerp(_alto, g), g)
			if f >= 1.0:
				if mundo > 1:
					_chegou_no_alvo()
				_bola_ini = _bola
				fase = Fase.CAINDO
				_t = 0.0
		Fase.CAINDO:
			var f := clampf(_t / _queda, 0.0, 1.0)
			_bola = _bola_ini.lerp(_contato, f * f)
			if _t > _queda + float(_jan["ok"]):
				_cair("CAIU!")
		Fase.CAIU:
			var f := clampf(_t / 0.6, 0.0, 1.0)
			var chao := Vector2(_contato.x + 150.0, CHAO_Y - RAIO_BOLA)
			_bola = _bola_ini.lerp(chao, f * f)
			if f >= 1.0:
				_bola.y = chao.y - absf(sin((_t - 0.6) * 8.0)) * 60.0 * maxf(0.0, 1.0 - (_t - 0.6) * 1.5)
			if _t >= 1.5:
				_mostrar_resultado()
	_palco.queue_redraw()
	var b := _palco.get_node_or_null("Bola")
	if b:
		(b as Node2D).queue_redraw()


# ------------------------------------------------------------------ fala e efeitos

func _contar_alto() -> void:
	_contador.text = str(toques)
	_contador.scale = Vector2.ONE * 1.25
	_contador.create_tween().tween_property(_contador, "scale", Vector2.ONE, 0.18)
	_ze_fala.text = (PALAVRAS[toques] + "!") if toques < PALAVRAS.size() else "%d!" % toques
	var lim: Array = _cfg.get("limiares", [10, 25])
	for k in 2:
		if toques >= int(lim[k]) and toques - int(lim[k]) < int(_cfg.get("truque_vale", 3)) and not _metas.has_meta("passou_%d" % k):
			_metas.set_meta("passou_%d" % k, true)
			Juice.som("torcida", 1.0, -4.0)
			_gritar("BOM DE BOLA!" if k == 0 else "CRAQUE!", COR_VERDE)
	_metas.queue_redraw()


## Para onde vai o próximo chute (Estádio, Noite europeia e Copa).
func _mirar() -> Vector2:
	var g: Rect2 = GOL[mundo]
	match mundo:
		2:
			return Vector2(_rng.randf_range(g.position.x + 60.0, g.end.x - 60.0), g.position.y)
		3:
			return Vector2(_rng.randf_range(g.end.x - 110.0, g.end.x - 45.0), g.position.y + _rng.randf_range(40.0, 90.0))
	var esq := _rng.randf() < 0.5
	_goleiro_x = 1.0 if esq else -1.0  # o goleiro pula para o outro lado
	var x := g.position.x + 75.0 if esq else g.end.x - 75.0
	return Vector2(x, g.position.y + _rng.randf_range(50.0, 140.0))


## A bola chegou: bate no travessão e volta, ou entra e o gandula rola outra.
func _chegou_no_alvo() -> void:
	if mundo == 2:
		Juice.som("trave", 1.0 + 0.03 * mini(contatos, 12))
		Faiscas.soltar(_palco, _bola, Faiscas.Tipo.ESTRELAS, 5, 0.5)
		return
	Juice.som("rede")
	if contatos % 5 == 0:
		Juice.som("torcida", 1.0, -8.0)
	Faiscas.soltar(_palco, _bola, Faiscas.Tipo.CONFETE, 8, 0.6)
	_bola = GANDULA


func _frase_fim(n: int) -> String:
	var lim: Array = _cfg.get("limiares", [10, 25])
	if n >= int(lim[1]):
		return "Que isso, moleque!"
	if n >= int(lim[0]):
		return "Tem futuro!"
	if n >= 5:
		return "Dá pro gasto."
	return "Calma, de novo."


func _gritar(txt: String, cor: Color) -> void:
	_grito.text = txt
	_grito.add_theme_color_override("font_color", cor)
	_grito.visible = true
	_grito.scale = Vector2.ONE * 0.4
	_grito.rotation = deg_to_rad(_rng.randf_range(-6.0, 6.0))
	var tw := _grito.create_tween()
	tw.tween_property(_grito, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _chutar_moleque() -> void:
	var tw := _moleque.create_tween()
	tw.tween_property(_moleque, "scale", Vector2(1.18, 1.02), 0.06)
	tw.tween_property(_moleque, "scale", Vector2(1.1, 1.1), 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _vestir_moleque() -> void:
	var j := GameData.jogador_por_tier(int(_info.get("tier", 1)))
	var id := String(j.get("id", "leo_pele"))
	var nome := "jogadores/%s_juggle_d" % id
	if mundo > 1:
		nome = "jogadores/%s_run_d" % id
	if not GameData.sprites.has(nome):
		nome = "jogadores/%s_parado_d" % id
	GameData.aplicar(_moleque, nome)
	_moleque.centered = false
	_moleque.position = Vector2(-10, CHAO_Y)
	_moleque.scale = Vector2.ONE * 1.1


func _montar_metas() -> void:
	for c in _metas.get_children():
		_metas.remove_child(c)
		c.queue_free()
	var lim: Array = _cfg.get("limiares", [10, 25])
	var itens := [["normal", 0, "moleque"], ["bom", int(lim[0]), "bom de bola"], ["craque", int(lim[1]), "craque"]]
	for i in itens.size():
		var it: Array = itens[i]
		var x := -300.0 + i * 300.0
		var j := GameData.jogador_por_tier(int(_premios.get(String(it[0]), 1)))
		var sp := GameData.sprite("jogadores/%s_parado_d" % String(j.get("id", "leo_pele")))
		sp.position = Vector2(x - 70, -390)
		sp.scale = Vector2.ONE * 0.42
		_metas.add_child(sp)
		var topo: String = "%d+" % int(it[1]) if int(it[1]) > 0 else "até %d" % (int(lim[0]) - 1)
		_metas.add_child(Texto.rotulo(topo, Texto.LUCKIEST, 34, Texto.TINTA, Vector2(x + 50, -462), Texto.Ancora.MEIO, 0, Texto.TINTA, 150.0))
		_metas.add_child(Texto.rotulo(String(it[2]), Texto.KALAM, 26, Texto.TINTA, Vector2(x + 50, -428), Texto.Ancora.MEIO, 0, Texto.TINTA, 150.0))
		_metas.add_child(Texto.rotulo(GameData.nome_exibido(j), Texto.BOWLBY, 20, Color(Texto.TINTA, 0.75), Vector2(x + 50, -396), Texto.Ancora.MEIO, 0, Texto.TINTA, 290.0))


# ------------------------------------------------------------------ desenho

func _draw() -> void:
	draw_rect(area_tela, Color(0.08, 0.03, 0.0, 0.62 * _escuro), true)


func _desenhar_palco() -> void:
	var p := _palco
	var r := Rect2(-LARG * 0.5, -ALT * 0.5, LARG, ALT)
	var caixa := StyleBoxFlat.new()
	caixa.set_corner_radius_all(34)
	caixa.bg_color = Color(0, 0, 0, 0.4)
	p.draw_style_box(caixa, Rect2(r.position + Vector2(12, 16), r.size))
	caixa.bg_color = COR_CEU
	caixa.border_color = Texto.TINTA
	caixa.set_border_width_all(6)
	p.draw_style_box(caixa, r)
	if mundo > 1:
		_desenhar_cena_chute(p, r)
	else:
		_desenhar_terrao(p, r)
	# sombra da bola no chão (fica menor quando a bola está alta)
	if mundo == 1 or _bola.y > 200.0:
		var alt := clampf((CHAO_Y - _bola.y) / (CHAO_Y - ALTO_Y), 0.0, 1.0)
		p.draw_set_transform(Vector2(_bola.x, CHAO_Y + 6), 0.0, Vector2(1.0, 0.3))
		p.draw_circle(Vector2.ZERO, RAIO_BOLA * (1.3 - 0.6 * alt), Color(0, 0, 0, 0.3))
		p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_desenhar_ze(p, Vector2(-330, CHAO_Y))
	_desenhar_balao_e_placas(p, r)


## A Várzea: céu de fim de tarde, muro pichado e terrão.
func _desenhar_terrao(p: Node2D, r: Rect2) -> void:
	# céu de fim de tarde em faixas chapadas (sem degradê)
	for i in 4:
		var y := r.position.y + 8 + i * 70.0
		p.draw_rect(Rect2(r.position.x + 8, y, LARG - 16, 70), COR_CEU_ALTO.lerp(COR_CEU, i / 4.0), true)
	# sol baixo atrás do muro
	p.draw_circle(Vector2(260, 40), 120.0, Color("#ffd98a"))
	# muro pichado
	var muro := Rect2(r.position.x + 8, 60, LARG - 16, 220)
	p.draw_rect(muro, COR_MURO, true)
	for i in 6:
		for k in 3:
			var off := 0.0 if k % 2 == 0 else 70.0
			p.draw_rect(Rect2(muro.position.x + off + i * 160.0, muro.position.y + k * 74.0, 156, 70), Color("#c8b48d"), false, 3.0)
	p.draw_line(Vector2(muro.position.x, muro.position.y), Vector2(muro.end.x, muro.position.y), Texto.TINTA, 5.0)
	Tutorial.escrever(p, "PENEIRA DO ZÉ", Vector2(-170, 200), 46, Color("#2a6fb5"), Texto.MARKER, 0)
	# terrão
	p.draw_rect(Rect2(r.position.x + 8, 280, LARG - 16, r.end.y - 288), COR_TERRA, true)
	for i in 14:
		var x := r.position.x + 40 + fmod(i * 173.0, LARG - 80)
		var y := 300.0 + fmod(i * 97.0, r.end.y - 340.0)
		p.draw_line(Vector2(x, y), Vector2(x + 30, y + 3), COR_TERRA_ESCURA, 4.0)


## Cores de cada mundo de cima: céu (alto, baixo), arquibancada, grama (clara, escura).
const CORES_CENA := {
	2: [Color("#4f97e0"), Color("#9fd0f5"), Color("#5a5f6e"), Color("#3f9c3a"), Color("#358a31")],
	3: [Color("#070b22"), Color("#18224a"), Color("#20263a"), Color("#2f7d37"), Color("#286d2f")],
	4: [Color("#3b2a7a"), Color("#e0785a"), Color("#4a3a5c"), Color("#3f9c3a"), Color("#358a31")],
}
const COR_TORCIDA := [Color("#f2d16b"), Color("#e8563a"), Color("#f6f1e4"), Color("#4a8fe0"), Color("#2f8f3a"), Color("#c03a7a")]


## Estádio, Noite europeia e Copa: arquibancada, placa de LED, grama listrada e o gol.
func _desenhar_cena_chute(p: Node2D, r: Rect2) -> void:
	var c: Array = CORES_CENA[mundo]
	var x0 := r.position.x + 8
	var w := LARG - 16
	# céu em faixas chapadas
	for i in 5:
		var y := r.position.y + 8 + i * 64.0
		p.draw_rect(Rect2(x0, y, w, 66), (c[0] as Color).lerp(c[1], i / 4.0), true)
	if mundo == 3:
		# estrelas e as torres de luz da noite
		for i in 18:
			p.draw_circle(Vector2(x0 + fmod(i * 211.0, w), r.position.y + 20 + fmod(i * 67.0, 240.0)), 2.5, Color(1, 1, 0.9, 0.8))
		for lado in [-1.0, 1.0]:
			var t := Vector2(lado * 400.0, -380.0)
			p.draw_circle(t, 90.0, Color(1, 0.95, 0.7, 0.12))
			p.draw_circle(t, 50.0, Color(1, 0.95, 0.75, 0.25))
			p.draw_rect(Rect2(t + Vector2(-44, -18), Vector2(88, 36)), Color("#e8eef8"), true)
			p.draw_rect(Rect2(t + Vector2(-44, -18), Vector2(88, 36)), Texto.TINTA, false, 4.0)
	elif mundo == 4:
		# bandeirinhas de festa de final
		for k in 2:
			var y := r.position.y + 150.0 + k * 70.0
			for i in 12:
				var x := x0 + 20 + i * 78.0 + k * 39.0
				var cor: Color = [Color("#ffd23f"), Color("#2f8f3a"), Color("#3f7fd8"), Color("#f6f1e4")][(i + k) % 4]
				p.draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 50, y + 4), Vector2(x + 22, y + 46)]), cor)
			p.draw_line(Vector2(x0, y), Vector2(x0 + w, y + 6), Texto.TINTA, 3.0)
	# arquibancada com a torcida em pontinhos
	var arq := Rect2(x0, -330, w, 270)
	p.draw_rect(arq, c[2], true)
	for k in 6:
		var y := arq.position.y + 26 + k * 42.0
		p.draw_line(Vector2(x0, y + 16), Vector2(x0 + w, y + 16), Color(0, 0, 0, 0.25), 3.0)
		for i in 26:
			var x := x0 + 14 + i * 36.0 + (18.0 if k % 2 == 1 else 0.0)
			var cor: Color = COR_TORCIDA[(i * 7 + k * 3) % COR_TORCIDA.size()]
			if mundo == 3:
				cor = cor.darkened(0.45)
			p.draw_circle(Vector2(x, y), 11.0, cor)
	p.draw_line(Vector2(x0, arq.position.y), Vector2(x0 + w, arq.position.y), Texto.TINTA, 5.0)
	# placa de LED com o nome do desafio
	var led := Rect2(x0, -62, w, 62)
	p.draw_rect(led, Color("#10131c"), true)
	p.draw_rect(led, Texto.TINTA, false, 5.0)
	Tutorial.escrever(p, String(roupa()["placa"]), Vector2(0, -16), 40, Color("#ffd23f") if mundo != 3 else Color("#9fe8ff"), Texto.ANTON, 0)
	# grama listrada
	var grama := Rect2(x0, 0, w, r.end.y - 8)
	for i in 8:
		var faixa := Rect2(x0, i * 82.0, w, 82)
		if faixa.position.y < grama.end.y:
			faixa.size.y = minf(82.0, grama.end.y - faixa.position.y)
			p.draw_rect(faixa, c[3] if i % 2 == 0 else c[4], true)
	p.draw_line(Vector2(x0, 40), Vector2(x0 + w, 40), Color(1, 1, 1, 0.8), 5.0)
	if mundo == 4:
		p.draw_circle(_contato + Vector2(0, RAIO_BOLA - 4), 9.0, Color(1, 1, 1, 0.9))  # marca do pênalti
	_desenhar_gol(p)
	if mundo == 3:
		_desenhar_barreira(p)
	elif mundo == 4:
		_desenhar_goleiro(p)


func _desenhar_gol(p: Node2D) -> void:
	var g: Rect2 = GOL[mundo]
	var chao := g.end.y
	# rede
	var fundo := Rect2(g.position + Vector2(18, 16), g.size - Vector2(36, 16))
	p.draw_rect(fundo, Color(1, 1, 1, 0.12), true)
	var passo := 22.0
	var x := fundo.position.x
	while x <= fundo.end.x:
		p.draw_line(Vector2(x, fundo.position.y), Vector2(x, chao), Color(1, 1, 1, 0.35), 2.0)
		x += passo
	var y := fundo.position.y
	while y <= chao:
		p.draw_line(Vector2(fundo.position.x, y), Vector2(fundo.end.x, y), Color(1, 1, 1, 0.35), 2.0)
		y += passo
	p.draw_line(g.position, g.position + Vector2(18, 16), Color(1, 1, 1, 0.6), 3.0)
	p.draw_line(Vector2(g.end.x, g.position.y), Vector2(g.end.x - 18, g.position.y + 16), Color(1, 1, 1, 0.6), 3.0)
	# postes e travessão: contorno de tinta e branco
	var pts := PackedVector2Array([Vector2(g.position.x, chao), g.position, Vector2(g.end.x, g.position.y), Vector2(g.end.x, chao)])
	p.draw_polyline(pts, Texto.TINTA, 18.0)
	p.draw_polyline(pts, Color("#f6f6f2"), 10.0)


## A barreira da falta: quatro de braço cruzado, que pulam quando a bola passa.
func _desenhar_barreira(p: Node2D) -> void:
	var pulo := 0.0
	if fase == Fase.SUBINDO:
		pulo = sin(clampf(_t / maxf(_subida, 0.01), 0.0, 1.0) * PI) * 46.0
	for i in 4:
		var pe := Vector2(170.0 + i * 52.0, 44.0 - pulo)
		p.draw_rect(Rect2(pe + Vector2(-20, -96), Vector2(40, 96)), Texto.TINTA, true)
		p.draw_rect(Rect2(pe + Vector2(-16, -92), Vector2(32, 56)), Color("#c8102e"), true)
		p.draw_rect(Rect2(pe + Vector2(-16, -36), Vector2(32, 32)), Color("#f6f1e4"), true)
		p.draw_rect(Rect2(pe + Vector2(-17, -70), Vector2(34, 10)), Color("#a5713f"), true)  # braços na frente
		p.draw_circle(pe + Vector2(0, -110), 17.0, Texto.TINTA)
		p.draw_circle(pe + Vector2(0, -110), 13.0, Color("#c98d5f") if i % 2 == 0 else Color("#7a4a2a"))


## O goleiro da final: espera no meio e pula para o lado errado quando você acerta.
func _desenhar_goleiro(p: Node2D) -> void:
	var g: Rect2 = GOL[4]
	var mergulho := 0.0
	if fase == Fase.SUBINDO:
		mergulho = sin(clampf(_t / maxf(_subida, 0.01), 0.0, 1.0) * PI * 0.5)
	var balanco := sin(_t * 5.0) * 6.0 if fase != Fase.SUBINDO else 0.0
	var pe := Vector2(g.get_center().x + balanco + _goleiro_x * 150.0 * mergulho, g.end.y - 30.0 * mergulho)
	p.draw_set_transform(pe, _goleiro_x * mergulho * 1.2, Vector2.ONE)
	p.draw_rect(Rect2(-30, -70, 26, 70), Texto.TINTA, true)
	p.draw_rect(Rect2(4, -70, 26, 70), Texto.TINTA, true)
	p.draw_rect(Rect2(-38, -160, 76, 96), Texto.TINTA, true)
	p.draw_rect(Rect2(-33, -155, 66, 86), Color("#b5e61d"), true)
	p.draw_rect(Rect2(-33, -70, 66, 26), Color("#1d1d1d"), true)
	for lado in [-1.0, 1.0]:
		p.draw_line(Vector2(lado * 34, -150), Vector2(lado * 74, -196), Texto.TINTA, 22.0)
		p.draw_line(Vector2(lado * 34, -150), Vector2(lado * 74, -196), Color("#b5e61d"), 14.0)
		p.draw_circle(Vector2(lado * 76, -200), 17.0, Texto.TINTA)
		p.draw_circle(Vector2(lado * 76, -200), 12.0, Color("#f6f1e4"))
	p.draw_circle(Vector2(0, -186), 28.0, Texto.TINTA)
	p.draw_circle(Vector2(0, -186), 23.0, Color("#c98d5f"))
	p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _desenhar_balao_e_placas(p: Node2D, r: Rect2) -> void:
	# balão de fala do Seu Zé
	if _ze_fala.text != "":
		var bal := Rect2(-430, -70, 260, 100)
		p.draw_rect(Rect2(bal.position + Vector2(4, 6), bal.size), Color(0, 0, 0, 0.25), true)
		p.draw_rect(bal, Color.WHITE, true)
		p.draw_rect(bal, Texto.TINTA, false, 4.0)
		p.draw_colored_polygon(PackedVector2Array([Vector2(-340, 28), Vector2(-300, 28), Vector2(-325, 70)]), Color.WHITE)
		p.draw_polyline(PackedVector2Array([Vector2(-340, 30), Vector2(-325, 70), Vector2(-300, 30)]), Texto.TINTA, 4.0)
	# faixa do título
	p.draw_set_transform(Vector2(0, r.position.y + 60), deg_to_rad(-2.0), Vector2.ONE)
	p.draw_rect(Rect2(-260, -50, 520, 92), Color(0, 0, 0, 0.3), true)
	p.draw_rect(Rect2(-266, -58, 520, 92), Color("#b3001e"), true)
	p.draw_rect(Rect2(-266, -58, 520, 92), Texto.TINTA, false, 5.0)
	p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# plaquinha das metas
	var pl := Rect2(-450, -490, 900, 120)
	p.draw_rect(Rect2(pl.position + Vector2(5, 7), pl.size), Color(0, 0, 0, 0.25), true)
	p.draw_rect(pl, COR_PAPEL, true)
	p.draw_rect(pl, Texto.TINTA, false, 4.0)
	# o flash da tela no toque
	if _flash > 0.0:
		p.draw_rect(r.grow(-8), Color(_flash_cor, 0.18 * _flash), true)


func _desenhar_metas() -> void:
	var lim: Array = _cfg.get("limiares", [10, 25])
	for i in 3:
		var meta := 0 if i == 0 else int(lim[i - 1])
		var x := -300.0 + i * 300.0
		var caixa := Rect2(x - 145, -486, 290, 112)
		var ativa := toques >= meta and (i == 2 or toques < int(lim[i]))
		if ativa and fase != Fase.FECHADO:
			_metas.draw_rect(caixa.grow(-4), Color(COR_AMARELO, 0.45), true)
			_metas.draw_rect(caixa.grow(-4), Color("#e0a800"), false, 5.0)
		elif toques >= meta:
			_metas.draw_polyline(PackedVector2Array([Vector2(x + 110, -470), Vector2(x + 120, -458), Vector2(x + 138, -482)]), COR_VERDE, 5.0, true)


func _desenhar_bola(n: Node2D) -> void:
	if fase == Fase.FECHADO:
		return
	var c := _bola
	# anel que fecha: branco longe, amarelo perto, verde no ponto
	if fase == Fase.CAINDO:
		var f := clampf(_t / _queda, 0.0, 1.0)
		var raio := Embaixadinha.raio_anel(f, RAIO_BOLA + 4.0, RAIO_BOLA * float(_cfg.get("anel_inicial", 4.2)))
		var erro := absf(_t - _queda)
		var cor := Color.WHITE
		if erro <= float(_jan["perfeito"]):
			cor = Color("#5be36a")
		elif erro <= float(_jan["ok"]):
			cor = COR_AMARELO
		if _truque != "":
			cor = cor.lerp(Color("#ff9a1f"), 0.5)
		n.draw_arc(c, raio, 0.0, TAU, 48, Texto.TINTA, 12.0, true)
		n.draw_arc(c, raio, 0.0, TAU, 48, cor, 7.0, true)
		# alvo fixo: o tamanho certo do anel
		n.draw_arc(c, RAIO_BOLA + 4.0, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 3.0, true)
	# nos desafios de chute a bola fica menor quando vai lá no gol
	var rb := RAIO_BOLA
	if mundo > 1:
		var longe := clampf((_contato.y - c.y) / (_contato.y - (GOL[mundo] as Rect2).position.y), 0.0, 1.0)
		rb = RAIO_BOLA * (1.0 - 0.5 * longe)
	n.draw_circle(c + Vector2(3, 5), rb, Color(0, 0, 0, 0.25))
	n.draw_circle(c, rb + 4.0, Texto.TINTA)
	n.draw_circle(c, rb, GameData.cor_skin("bola", Color("#f6f1e4")))
	# gomos girando
	for k in 5:
		var a := _giro + k * TAU / 5.0
		var g := c + Vector2(cos(a), sin(a)) * rb * 0.55
		n.draw_circle(g, rb * 0.22, Color("#2b2b2b"))
	n.draw_circle(c, rb * 0.2, Color("#2b2b2b"))
	n.draw_arc(c + Vector2(-8, -10) * rb / RAIO_BOLA, rb * 0.6, deg_to_rad(200), deg_to_rad(260), 8, Color(1, 1, 1, 0.7), 4.0, true)


## O Seu Zé, motorista da Kombi: boné, bigode e camisa de botão, de braços cruzados.
func _desenhar_ze(p: Node2D, pe: Vector2) -> void:
	var balanco := sin(_t * 2.0) * 3.0
	# pernas
	p.draw_rect(Rect2(pe + Vector2(-34, -120), Vector2(28, 120)), Color("#3a4a6b"), true)
	p.draw_rect(Rect2(pe + Vector2(6, -120), Vector2(28, 120)), Color("#3a4a6b"), true)
	p.draw_rect(Rect2(pe + Vector2(-40, -14), Vector2(36, 16)), Texto.TINTA, true)
	p.draw_rect(Rect2(pe + Vector2(4, -14), Vector2(36, 16)), Texto.TINTA, true)
	# barriga e camisa
	var tronco := pe + Vector2(0, -190 + balanco)
	p.draw_circle(tronco + Vector2(0, 30), 74.0, Texto.TINTA)
	p.draw_circle(tronco + Vector2(0, 30), 68.0, Color("#e9e2cf"))
	for i in 4:
		p.draw_circle(tronco + Vector2(0, -10 + i * 28), 4.0, Texto.TINTA)
	# braços cruzados
	p.draw_rect(Rect2(tronco + Vector2(-70, 10), Vector2(140, 34)), Texto.TINTA, true)
	p.draw_rect(Rect2(tronco + Vector2(-66, 14), Vector2(132, 26)), Color("#c98d5f"), true)
	# cabeça, bigode e boné
	var cab := tronco + Vector2(0, -88)
	p.draw_circle(cab, 46.0, Texto.TINTA)
	p.draw_circle(cab, 40.0, Color("#c98d5f"))
	p.draw_rect(Rect2(cab + Vector2(-26, 8), Vector2(52, 14)), Color("#4a3426"), true)
	p.draw_circle(cab + Vector2(-14, -6), 4.0, Texto.TINTA)
	p.draw_circle(cab + Vector2(14, -6), 4.0, Texto.TINTA)
	p.draw_rect(Rect2(cab + Vector2(-44, -46), Vector2(88, 26)), Color("#2a6fb5"), true)
	p.draw_rect(Rect2(cab + Vector2(-4, -30), Vector2(64, 12)), Color("#2a6fb5"), true)
	p.draw_rect(Rect2(cab + Vector2(-44, -46), Vector2(88, 26)), Texto.TINTA, false, 3.0)


func _desenhar_resultado() -> void:
	var p := _resultado
	var r := Rect2(-440, -420, 880, 1060)
	p.draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.35), true)
	p.draw_rect(r, COR_PAPEL, true)
	p.draw_rect(r, Texto.TINTA, false, 6.0)
	for i in range(1, 18):
		var y := r.position.y + 40.0 + i * 58.0
		if y < r.end.y - 20:
			p.draw_line(Vector2(r.position.x + 14, y), Vector2(r.end.x - 14, y), Color("#9fb7d6", 0.3), 2.0)
	_botao(p, BT_LEVAR, COR_VERDE, _apertado == "levar")
	var tem := Estado.figurinhas >= int(_cfg.get("nova_tentativa_figurinhas", 10))
	_botao(p, BT_DE_NOVO, Color("#e08a1f") if tem else Color("#9a8f84"), _apertado == "de_novo")
	_botao(p, BT_VIDEO, Color("#9a8f84"), _apertado == "video")


func _botao(p: Node2D, r: Rect2, cor: Color, apertado: bool) -> void:
	var d := Vector2(0, 6.0 if apertado else 0.0)
	var caixa := StyleBoxFlat.new()
	caixa.set_corner_radius_all(24)
	caixa.bg_color = Color(0, 0, 0, 0.35)
	p.draw_style_box(caixa, Rect2(r.position + Vector2(0, 10), r.size))
	caixa.bg_color = cor
	caixa.border_color = Texto.TINTA
	caixa.set_border_width_all(6)
	p.draw_style_box(caixa, Rect2(r.position + d, r.size))


## Páginas do "como funciona" da primeira Peneira.
static func paginas_tutorial(de_mundo: int = 1) -> Array:
	var toque := Tutorial.no_toque()
	var r: Dictionary = ROUPAS[clampi(de_mundo, 1, 4)]
	return [
		{"titulo": "PENEIRA DO SEU ZÉ" if de_mundo <= 1 else String(r["placa"]), "desenho": _tut_anel,
			"linhas": [String(r["faz"]),
				"Toca quando o anel encostar na bola." if toque else "Clica (ou espaço) quando o anel",
				"" if toque else "encostar na bola."]},
		{"titulo": "QUANTO MAIS, MELHOR", "desenho": _tut_metas,
			"linhas": ["10 %s: leva um bom de bola." % ("embaixadinhas" if de_mundo <= 1 else "acertos"), "25: leva um craque.",
				"A cada 10 vem um truque que vale 3."]},
	]


static func _tut_anel(ci: CanvasItem, area: Rect2, t: float) -> void:
	ci.draw_rect(area, COR_PAPEL, true)
	var ciclo := 1.6
	var f := fmod(t, ciclo) / ciclo
	var c := area.get_center() + Vector2(-90, lerpf(-120.0, 60.0, f * f))
	var raio := lerpf(RAIO_BOLA * 4.0, RAIO_BOLA + 4.0, f)
	var no_ponto := f > 0.9
	ci.draw_arc(c, raio, 0.0, TAU, 48, Texto.TINTA, 12.0, true)
	ci.draw_arc(c, raio, 0.0, TAU, 48, Color("#5be36a") if no_ponto else Color.WHITE, 7.0, true)
	ci.draw_circle(c, RAIO_BOLA + 4.0, Texto.TINTA)
	ci.draw_circle(c, RAIO_BOLA, Color("#f6f1e4"))
	ci.draw_circle(c, RAIO_BOLA * 0.3, Color("#2b2b2b"))
	var dedo := area.get_center() + Vector2(230, 60)
	var aperta := 1.0 if no_ponto else 0.0
	ci.draw_circle(dedo + Vector2(0, 8), 64.0, Color(0, 0, 0, 0.25))
	ci.draw_circle(dedo + Vector2(0, 8.0 * aperta), 64.0, Texto.TINTA)
	ci.draw_circle(dedo + Vector2(0, 8.0 * aperta), 56.0, COR_VERMELHO if no_ponto else Color("#9a8f84"))
	Tutorial.escrever(ci, "AGORA!" if no_ponto else "...", dedo + Vector2(0, 22.0 + 8.0 * aperta), 44, Texto.CREME, Texto.LUCKIEST, 8)
	if no_ponto:
		Tutorial.escrever(ci, "PERFEITO!", c + Vector2(0, -RAIO_BOLA * 4.0 - 10), 52, COR_VERDE, Texto.LUCKIEST, 10)


static func _tut_metas(ci: CanvasItem, area: Rect2, t: float) -> void:
	ci.draw_rect(area, COR_PAPEL, true)
	var n := int(fmod(t * 8.0, 32.0))
	Tutorial.escrever(ci, str(n), area.get_center() + Vector2(0, -40), 110, Texto.CREME, Texto.LUCKIEST, 14)
	var marcos := [[0, "moleque"], [10, "bom de bola"], [25, "craque"]]
	for i in 3:
		var m: Array = marcos[i]
		var cx := Rect2(area.position.x + 60 + i * ((area.size.x - 120) / 3.0), area.end.y - 140, (area.size.x - 120) / 3.0 - 20, 100)
		var ok := n >= int(m[0])
		ci.draw_rect(cx, Color(COR_AMARELO, 0.45) if ok else Color(1, 1, 1, 0.4), true)
		ci.draw_rect(cx, Texto.TINTA, false, 4.0)
		Tutorial.escrever(ci, String(m[1]), cx.get_center() + Vector2(0, 12), 30, Texto.TINTA, Texto.BOWLBY)
