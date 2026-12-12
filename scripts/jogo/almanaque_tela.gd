class_name AlmanaqueTela
extends Node2D
## O Almanaque, a enciclopédia dos craques: uma página por mundo, um cartão por craque.
## Quem ainda não foi descoberto aparece como sombra. Tocar num descoberto abre a ficha:
## posição, camisa, número, marca registrada, a frase da figurinha, cachê, junções,
## Entrosamento e um valor de mercado que sobe com ele.

const LOUSA := Vector2(980, 1500)
const COR_FUNDO := Color(0.03, 0.02, 0.01, 0.88)
const COR_CAPA := Color("#7b1e2b")
const PAPEL := Color("#f3e6c8")
const GIZ := Color("#f6f1e4")
const AMARELO := Color("#ffd23f")
const AZUL := Color("#2c4a6b")
const COR_MOLDURA := Color("#8a5a2b")
## Valor de mercado = cachê por segundo com Entrosamento x este tanto (uns 100 min de cachê).
const VALOR_SEGUNDOS := 6000.0

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false
var mundo := 1
## 0 = grade do mundo; senão o nível do craque aberto na ficha.
var ficha := 0

var _cx := 540.0
var _topo := 0.0
var _botoes: Array[Dictionary] = []
var _cartoes: Array[Dictionary] = []   # [{"r", "tier", "visto"}]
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


func abrir() -> void:
	mundo = clampi(Estado.estagio, 1, 4)
	ficha = 0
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


func _montar() -> void:
	for c in _conteudo.get_children():
		_conteudo.remove_child(c)
		c.queue_free()
	_botoes.clear()
	_cartoes.clear()
	_cx = area_tela.get_center().x
	_topo = area_tela.position.y + maxf(16.0, (area_tela.size.y - LOUSA.y) * 0.5)
	if ficha > 0:
		_montar_ficha()
	else:
		_montar_grade()
	var rv := Rect2(_cx - 200, _topo + LOUSA.y - 150, 400, 110)
	_botoes.append({"r": rv, "acao": "voltar", "cor": COR_MOLDURA})
	_rot("VOLTAR", Texto.BOWLBY, 44, Texto.CREME, rv.get_center() + Vector2(0, 16), 8, 360.0)
	_desenho.queue_redraw()


func _montar_grade() -> void:
	_rot("ALMANAQUE", Texto.LUCKIEST, 76, AMARELO, Vector2(_cx, _topo + 106), 12, 860.0)
	_rot("%d de %d craques descobertos" % [Estado.descobertos.size(), GameData.jogadores.size()], Texto.KALAM, 30, GIZ, Vector2(_cx, _topo + 158), 6, 860.0)
	for i in 4:
		var e := i + 1
		var r := Rect2(_cx - 452 + i * 228, _topo + 186, 214, 76)
		var nome := String(GameData.estagios[i].get("nome", "Mundo %d" % e)) if i < GameData.estagios.size() else "Mundo %d" % e
		_botoes.append({"r": r, "acao": "mundo_%d" % e, "cor": AMARELO if e == mundo else AZUL})
		var l_aba := _rot(nome.to_upper(), Texto.BOWLBY, 24, Texto.TINTA if e == mundo else GIZ, r.get_center() + Vector2(0, 10), 0 if e == mundo else 5, 196.0)
		Texto.quebrar(l_aba, 64.0)
		l_aba.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l_aba.position.y = r.position.y + 6
	var lista: Array[Dictionary] = []
	for j: Dictionary in GameData.jogadores:
		if int(j["estagio"]) == mundo:
			lista.append(j)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tier"]) < int(b["tier"]))
	for i in lista.size():
		var j: Dictionary = lista[i]
		var tier := int(j["tier"])
		var visto := tier in Estado.descobertos
		var r := Rect2(_cx - 450 + (i % 2) * 460, _topo + 286 + floori(i / 2.0) * 252, 440, 236)
		_cartoes.append({"r": r, "tier": tier, "visto": visto})
		if visto:
			_botoes.append({"r": r, "acao": "ficha_%d" % tier, "cor": Color(0, 0, 0, 0)})
		_boneco(j, r.position + Vector2(92, r.size.y - 18), 0.78, visto)
		var nome := GameData.nome_exibido(j) if visto else "???"
		_rot(nome, Texto.BOWLBY, 30, Texto.TINTA, Vector2(r.position.x + 300, r.position.y + 62), 0, 260.0)
		_rot("nível %d" % tier, Texto.KALAM, 26, Texto.TINTA, Vector2(r.position.x + 300, r.position.y + 104), 0, 260.0)
		if visto:
			_rot(String(j.get("posicao", "")), Texto.KALAM, 24, Color(Texto.TINTA, 0.8), Vector2(r.position.x + 300, r.position.y + 144), 0, 260.0)
			_rot(Texto.dinheiro(valor(tier)), Texto.BOWLBY, 30, Color("#1a6b2a"), Vector2(r.position.x + 300, r.position.y + 196), 0, 260.0)
		else:
			_rot("junte pra descobrir", Texto.KALAM, 24, Color(Texto.TINTA, 0.7), Vector2(r.position.x + 300, r.position.y + 160), 0, 260.0)


## Valor de mercado do craque agora (sobe com o Entrosamento e as melhorias de cachê).
static func valor(tier: int) -> float:
	return Estado.cache_do_tier(tier) * VALOR_SEGUNDOS


func _montar_ficha() -> void:
	var j := GameData.jogador_por_tier(ficha)
	_rot(GameData.nome_exibido(j), Texto.LUCKIEST, 70, AMARELO, Vector2(_cx, _topo + 104), 12, 860.0)
	_rot("%s  ·  %s" % [String(j.get("posicao", "")), String(j.get("nacionalidade", ""))], Texto.KALAM, 30, GIZ, Vector2(_cx, _topo + 156), 6, 860.0)
	var palco := Rect2(_cx - 450, _topo + 190, 330, 440)
	_cartoes.append({"r": palco, "tier": ficha, "visto": true})
	_boneco(j, palco.position + Vector2(165, 410), 1.4, true, "celebrate")
	var linhas := [
		["Camisa", "%s, número %d" % [String(j.get("camisa", "")), int(j.get("numero", 0))]],
		["Marca registrada", String(j.get("marca", ""))],
		["Nível", str(ficha)],
		["Cachê", "%s por segundo" % Texto.dinheiro(Estado.cache_do_tier(ficha))],
		["Junções", "%d (Entrosamento x%s)" % [Estado.juncoes_de(ficha), Economia.curto(Estado.mult_entrosa(ficha))]],
		["Valor de mercado", Texto.dinheiro(valor(ficha))],
	]
	var y := _topo + 230
	for l: Array in linhas:
		_rot_ini(String(l[0]), Texto.BOWLBY, 26, AMARELO, Vector2(_cx - 90, y), 5, 530.0)
		var v := _rot_ini(String(l[1]), Texto.KALAM, 26, GIZ, Vector2(_cx - 90, y + 36), 4, 530.0)
		Texto.quebrar(v, 40.0, 530.0)
		y += 82
	var cx := Rect2(_cx - 450, _topo + 760, 900, 290)
	_cartoes.append({"r": cx, "tier": 0, "visto": true})
	_rot("Na figurinha", Texto.BOWLBY, 32, Texto.TINTA, Vector2(_cx, cx.position.y + 54), 0, 860.0)
	var frase := _rot(String(j.get("frase_figurinha", "")), Texto.KALAM, 30, Texto.TINTA, Vector2(_cx, cx.position.y + 104), 0, 840.0)
	Texto.quebrar(frase, 170.0, 840.0)
	var prox := Estado.proximo_marco(ficha)
	var txt := "Faltam %d junções pro próximo Entrosamento (cachê x2)." % (prox - Estado.juncoes_de(ficha)) if prox > 0 else "Entrosamento completo!"
	_rot(txt, Texto.KALAM, 30, GIZ, Vector2(_cx, _topo + 1120), 6, 860.0)


## O craque em pé no cartão (ou a sombra dele). Quem ainda não tem arte própria aparece
## como sombra pintada na cor da camisa dele.
func _boneco(j: Dictionary, pe: Vector2, escala: float, visto: bool, pose: String = "parado") -> void:
	var nome := "jogadores/%s_%s_d" % [String(j["id"]), pose]
	var tem_arte := GameData.sprites.has(nome)
	if not tem_arte:
		nome = "jogadores/romario_%s_d" % pose
		if not GameData.sprites.has(nome):
			return
	var sp := GameData.sprite(nome)
	sp.position = pe
	sp.scale = Vector2.ONE * escala
	if not visto:
		sp.modulate = Color(0.12, 0.08, 0.06, 0.85)
	elif not tem_arte:
		var pal: Dictionary = j.get("paleta", {})
		sp.modulate = Color(String(pal.get("camisa", "#888888"))).darkened(0.1)
	_conteudo.add_child(sp)


func _rot(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.MEIO, contorno, Texto.TINTA, larg)
	_conteudo.add_child(l)
	return l


func _rot_ini(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.INICIO, contorno, Texto.TINTA, larg)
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


## "mundo_<n>", "ficha_<nível>", "voltar" (na ficha, volta pra grade). Também usada pela captura.
func acionar(acao: String) -> void:
	Juice.som("toque")
	if acao == "voltar":
		if ficha > 0:
			ficha = 0
			_montar()
		else:
			fechar()
		return
	if acao.begins_with("mundo_"):
		mundo = int(acao.trim_prefix("mundo_"))
		_montar()
	elif acao.begins_with("ficha_"):
		ficha = int(acao.trim_prefix("ficha_"))
		_montar()


func _acao_em(p: Vector2) -> String:
	# o VOLTAR e as abas vêm antes dos cartões (que são grandes)
	for i in range(_botoes.size() - 1, -1, -1):
		var b: Dictionary = _botoes[i]
		if (b["r"] as Rect2).grow(6).has_point(p):
			return String(b["acao"])
	return ""


# ------------------------------------------------------------------ desenho

func _desenhar() -> void:
	var d := _desenho
	d.draw_rect(area_tela, COR_FUNDO, true)
	var capa := Rect2(_cx - LOUSA.x * 0.5, _topo, LOUSA.x, LOUSA.y)
	d.draw_rect(Rect2(capa.position + Vector2(10, 16), capa.size), Color(0, 0, 0, 0.5), true)
	d.draw_rect(capa.grow(22), COR_CAPA.darkened(0.3), true)
	d.draw_rect(capa.grow(22), Texto.TINTA, false, 6.0)
	d.draw_rect(capa, COR_CAPA, true)
	# lombada do álbum
	d.draw_rect(Rect2(capa.position.x - 22, capa.position.y - 22, 30, capa.size.y + 44), Color(0, 0, 0, 0.25), true)
	d.draw_rect(capa, Texto.TINTA, false, 4.0)
	for c: Dictionary in _cartoes:
		var r: Rect2 = c["r"]
		d.draw_rect(Rect2(r.position + Vector2(6, 10), r.size), Color(0, 0, 0, 0.4), true)
		var cor := PAPEL if bool(c["visto"]) else PAPEL.darkened(0.35)
		if ficha > 0 and int(c["tier"]) == ficha:
			cor = Color("#2f6b3a")
		d.draw_rect(r, cor, true)
		var apertado := _apertado == "ficha_%d" % int(c["tier"])
		d.draw_rect(r, AMARELO if apertado else Texto.TINTA, false, 7.0 if apertado else 5.0)
	for b: Dictionary in _botoes:
		if (b["cor"] as Color).a <= 0.0:
			continue
		var r: Rect2 = b["r"]
		var desce := 6.0 if _apertado == String(b["acao"]) else 0.0
		d.draw_rect(Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, 0.45), true)
		var rr := Rect2(r.position + Vector2(0, desce), r.size)
		d.draw_rect(rr, b["cor"], true)
		d.draw_rect(rr, Texto.TINTA, false, 6.0)
