class_name AjustesTela
extends Node2D
## A prancheta dos Ajustes, com três abas:
## - "opcoes": sons, música, vibração, efeitos, jeito de escrever número e idioma;
## - "numeros": as estatísticas da carreira (tempo, junções, rachas, embaixadinha...);
## - "sobre": meu time, reportar problema, modo teste, privacidade e créditos.
## Quem guarda as opções é o Estado; o main aplica (Juice, Economia) quando elas mudam.

## Botões da aba "sobre" que o main resolve: "meu_time", "relatorio", "teste".
signal pediu(acao: String)

const LOUSA := Vector2(980, 1500)
const COR_FUNDO := Color(0.03, 0.02, 0.01, 0.88)
const COR_LOUSA := Color("#1f3b2c")
const COR_MOLDURA := Color("#8a5a2b")
const GIZ := Color("#f6f1e4")
const AMARELO := Color("#ffd23f")
const VERDE := Color("#3fb24f")
const CINZA := Color("#5b6b5e")
const AZUL := Color("#2c4a6b")
const ABAS := [["opcoes", "OPÇÕES"], ["numeros", "NÚMEROS"], ["sobre", "SOBRE"]]
const NOMES_EFEITO := ["Desligados", "Poucos", "Todos"]
const NOMES_VOLUME := ["Mudo", "Baixo", "Médio", "Alto"]

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var aba := "opcoes"
## Versão e aparelho, para o "Sobre" (o main preenche).
var versao := ""

var _cx := 540.0
var _topo := 0.0
var _t := 0.0
var _botoes: Array[Dictionary] = []   # [{"r", "acao", "cor", "ligado"}]
var _linhas: Array[Rect2] = []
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


func abrir(qual: String = "") -> void:
	if qual != "":
		aba = qual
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
		_conteudo.remove_child(c)
		c.queue_free()
	_botoes.clear()
	_linhas.clear()
	_cx = area_tela.get_center().x
	_topo = area_tela.position.y + maxf(16.0, (area_tela.size.y - LOUSA.y) * 0.5)
	_rot("AJUSTES", Texto.LUCKIEST, 76, AMARELO, Vector2(_cx, _topo + 116), 12, 860.0)
	for i in ABAS.size():
		var id := String(ABAS[i][0])
		var r := Rect2(_cx - 450 + i * 306, _topo + 170, 288, 80)
		_botoes.append({"r": r, "acao": "aba_" + id, "cor": AMARELO if id == aba else AZUL, "ligado": false})
		_rot(String(ABAS[i][1]), Texto.BOWLBY, 36, Texto.TINTA if id == aba else GIZ, r.get_center() + Vector2(0, 14), 0 if id == aba else 6, 270.0)
	match aba:
		"opcoes":
			_montar_opcoes()
		"numeros":
			_montar_numeros()
		"sobre":
			_montar_sobre()
	var rv := Rect2(_cx - 200, _topo + LOUSA.y - 150, 400, 110)
	_botoes.append({"r": rv, "acao": "voltar", "cor": COR_MOLDURA, "ligado": false})
	_rot("VOLTAR", Texto.BOWLBY, 44, Texto.CREME, rv.get_center() + Vector2(0, 16), 8, 360.0)
	_desenho.queue_redraw()


# ------------------------------------------------------------------ opções

func _montar_opcoes() -> void:
	var o := Estado.opcoes
	var linhas := [
		["sons", "Sons", String(NOMES_VOLUME[int(o["sons"])]), int(o["sons"]) > 0],
		["musica", "Música", String(NOMES_VOLUME[int(o["musica"])]), int(o["musica"]) > 0],
		["vibrar", "Vibração", "Ligada" if bool(o["vibrar"]) else "Desligada", bool(o["vibrar"])],
		["efeitos", "Efeitos (faíscas)", String(NOMES_EFEITO[int(o["efeitos"])]), int(o["efeitos"]) > 0],
		["numeros", "Números grandes", "1,23 mi" if String(o["numeros"]) == "curto" else "1,23e6", true],
		["idioma", "Idioma", "Português", true],
	]
	for i in linhas.size():
		var l: Array = linhas[i]
		var y := _topo + 290 + i * 132
		var fundo := Rect2(_cx - 450, y, 900, 112)
		_linhas.append(fundo)
		_rot_ini(String(l[1]), Texto.BOWLBY, 36, GIZ, Vector2(_cx - 420, y + 70), 6, 420.0)
		var rb := Rect2(_cx + 40, y + 12, 390, 88)
		var acao := "opcao_" + String(l[0])
		if String(l[0]) == "idioma":
			# por enquanto o jogo só fala português; inglês e espanhol entram com a tradução completa
			_rot(String(l[2]), Texto.BOWLBY, 34, GIZ, rb.get_center() + Vector2(0, -4), 6, 380.0)
			_rot("inglês e espanhol no lançamento", Texto.KALAM, 22, Color(GIZ, 0.8), rb.get_center() + Vector2(0, 30), 4, 380.0)
			continue
		_botoes.append({"r": rb, "acao": acao, "cor": VERDE if bool(l[3]) else CINZA, "ligado": false})
		_rot(String(l[2]), Texto.BOWLBY, 34, Texto.CREME, rb.get_center() + Vector2(0, 13), 6, 370.0)
	_rot("Toque no botão pra trocar.", Texto.KALAM, 30, GIZ, Vector2(_cx, _topo + 1110), 6, 860.0)


# ------------------------------------------------------------------ números (estatísticas)

## As linhas da aba Números: [rótulo, valor]. Também usada pela captura.
static func estatisticas() -> Array:
	var c := Estado.contagem
	var r: Dictionary = Estado.racha
	var horas := int(Estado.tempo_jogado / 3600.0)
	var minutos := int(fmod(Estado.tempo_jogado, 3600.0) / 60.0)
	var contratados := 0
	for k: Variant in Estado.contratados:
		contratados += int(Estado.contratados[k])
	return [
		["Tempo jogado", "%d h %02d min" % [horas, minutos]],
		["Moleques que entraram em campo", Economia.milhar(float(c.get("entrou_em_campo", 0)))],
		["Junções no total", Economia.milhar(float(Estado.fusoes))],
		["Craques descobertos", "%d de %d" % [Estado.descobertos.size(), GameData.jogadores.size()]],
		["Contratados", Economia.milhar(float(contratados))],
		["Cachê ganho na carreira", Texto.dinheiro(Estado.cache_total)],
		["Mundos alcançados", "%d de %d" % [Estado.estagio_max, maxi(1, GameData.estagios.size())]],
		["Rachas (V, E, D)", "%d, %d, %d" % [int(r.get("v", 0)), int(r.get("e", 0)), int(r.get("d", 0))]],
		["Gols no racha (pró x contra)", "%d x %d" % [int(r.get("gols_pro", 0)), int(r.get("gols_contra", 0))]],
		["Campeonatos do Bairro", str(int(c.get("campeao_bairro", 0)))],
		["Melhor embaixadinha", "%d toques" % int(c.get("embaixadinha_recorde", 0))],
		["Peneiras feitas", str(int(c.get("embaixadinha", 0)))],
		["Skins compradas", str(int(c.get("skins_compradas", 0)))],
	]


## "1: 54 · 2: 30 ..." em linhas de até `por_linha` itens, só dos níveis que têm.
static func por_nivel(d: Dictionary, por_linha: int = 6) -> Array[String]:
	var tiers: Array[int] = []
	var qtd := {}
	for k: Variant in d:
		if int(d[k]) > 0:
			tiers.append(int(k))
			qtd[int(k)] = int(d[k])
	tiers.sort()
	var out: Array[String] = []
	var atual: Array[String] = []
	for t in tiers:
		atual.append("nv %d: %s" % [t, Economia.curto(float(qtd[t]))])
		if atual.size() == por_linha:
			out.append("   ".join(atual))
			atual = []
	if not atual.is_empty():
		out.append("   ".join(atual))
	return out


func _montar_numeros() -> void:
	var lista := estatisticas()
	var y := _topo + 296
	for i in lista.size():
		var l: Array = lista[i]
		if i % 2 == 0:
			_linhas.append(Rect2(_cx - 450, y + i * 56 - 40, 900, 56))
		_rot_ini(String(l[0]), Texto.KALAM, 32, GIZ, Vector2(_cx - 430, y + i * 56), 4, 560.0)
		_rot_fim(String(l[1]), Texto.BOWLBY, 30, AMARELO, Vector2(_cx + 430, y + i * 56), 6, 320.0)
	var y2 := y + lista.size() * 56 + 20
	var juncoes := por_nivel(Estado.juncoes)
	_rot_ini("Junções por nível", Texto.BOWLBY, 30, AMARELO, Vector2(_cx - 430, y2), 6, 860.0)
	var n := 0
	for txt in juncoes.slice(0, 3):
		n += 1
		_rot_ini(txt, Texto.KALAM, 26, GIZ, Vector2(_cx - 430, y2 + n * 40), 4, 860.0)
	if juncoes.is_empty():
		n += 1
		_rot_ini("Ainda nenhuma. Junte dois iguais no campo!", Texto.KALAM, 26, GIZ, Vector2(_cx - 430, y2 + n * 40), 4, 860.0)


# ------------------------------------------------------------------ sobre

func _montar_sobre() -> void:
	var itens := [["meu_time", "MEU TIME", AZUL], ["relatorio", "REPORTAR PROBLEMA", VERDE], ["teste", "MODO TESTE", Color("#d8861f")]]
	for i in itens.size():
		var r := Rect2(_cx - 360, _topo + 300 + i * 140, 720, 112)
		_botoes.append({"r": r, "acao": String(itens[i][0]), "cor": itens[i][2], "ligado": false})
		_rot(String(itens[i][1]), Texto.BOWLBY, 42, Texto.CREME, r.get_center() + Vector2(0, 15), 8, 680.0)
	var dica := _rot("Reportar problema copia um relatório do jogo (versão, aparelho e o que aconteceu) pra você colar na mensagem.",
		Texto.KALAM, 26, GIZ, Vector2(_cx, _topo + 740), 4, 860.0)
	Texto.quebrar(dica, 80.0, 860.0)
	var y := _topo + 830
	var blocos := [
		["Privacidade", "Seu progresso fica salvo só neste aparelho. Esta versão não pede conta nem coleta dados pessoais."],
		["Créditos", "Da Pelada ao Rei, feito no Brasil com carinho pela várzea. Nomes, rostos e escudos são homenagens inventadas, sem ligação com clubes ou jogadores de verdade."],
	]
	for b: Array in blocos:
		_rot_ini(String(b[0]), Texto.BOWLBY, 32, AMARELO, Vector2(_cx - 430, y), 6, 860.0)
		var l := _rot_ini(String(b[1]), Texto.KALAM, 26, GIZ, Vector2(_cx - 430, y + 40), 4, 860.0)
		Texto.quebrar(l, 92.0, 860.0)
		y += 150
	_rot(versao, Texto.KALAM, 24, Color(GIZ, 0.7), Vector2(_cx, _topo + 1150 + 140), 4, 860.0)


# ------------------------------------------------------------------ rótulos

func _rot(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.MEIO, contorno, Texto.TINTA, larg)
	_conteudo.add_child(l)
	return l


func _rot_ini(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.INICIO, contorno, Texto.TINTA, larg)
	_conteudo.add_child(l)
	return l


func _rot_fim(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.FIM, contorno, Texto.TINTA, larg)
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


## Executa uma ação ("aba_<id>", "opcao_<chave>", "meu_time", "relatorio", "teste", "voltar").
## Também usada pela captura.
func acionar(acao: String) -> void:
	if acao == "voltar":
		fechar()
		return
	Juice.som("toque")
	if acao.begins_with("aba_"):
		aba = acao.trim_prefix("aba_")
		_montar()
		return
	if acao.begins_with("opcao_"):
		var chave := acao.trim_prefix("opcao_")
		var o := Estado.opcoes
		match chave:
			"sons", "musica":
				# alto, médio, baixo, desligado e de volta pro alto
				Estado.mudar_opcao(chave, (int(o[chave]) + 3) % 4)
			"vibrar":
				Estado.mudar_opcao(chave, not bool(o[chave]))
			"efeitos":
				Estado.mudar_opcao(chave, (int(o["efeitos"]) + 2) % 3)
			"numeros":
				Estado.mudar_opcao(chave, "cientifico" if String(o["numeros"]) == "curto" else "curto")
		Juice.vibrar(14, 0.3)
		_montar()
		return
	fechar()
	pediu.emit(acao)


func _acao_em(p: Vector2) -> String:
	for b: Dictionary in _botoes:
		if (b["r"] as Rect2).grow(8).has_point(p):
			return String(b["acao"])
	return ""


# ------------------------------------------------------------------ desenho

func _desenhar() -> void:
	var d := _desenho
	d.draw_rect(area_tela, COR_FUNDO, true)
	var lousa := Rect2(_cx - LOUSA.x * 0.5, _topo, LOUSA.x, LOUSA.y)
	d.draw_rect(Rect2(lousa.position + Vector2(10, 16), lousa.size), Color(0, 0, 0, 0.5), true)
	d.draw_rect(lousa.grow(22), COR_MOLDURA, true)
	d.draw_rect(lousa.grow(22), Texto.TINTA, false, 6.0)
	d.draw_rect(lousa, COR_LOUSA, true)
	d.draw_rect(lousa, Texto.TINTA, false, 4.0)
	for r in _linhas:
		d.draw_rect(r, Color(1, 1, 1, 0.05), true)
	for b: Dictionary in _botoes:
		var r: Rect2 = b["r"]
		var desce := 6.0 if _apertado == String(b["acao"]) else 0.0
		d.draw_rect(Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, 0.45), true)
		var rr := Rect2(r.position + Vector2(0, desce), r.size)
		d.draw_rect(rr, b["cor"], true)
		d.draw_rect(rr, Texto.TINTA, false, 6.0)
