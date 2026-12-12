class_name TestesTela
extends Node2D
## Caderno de testes do Enzo: atalhos para chegar rápido em cada parte do jogo
## (racha, peneira, subir de estágio, cachorro...). Abre pelos Ajustes.
## Quem executa cada atalho é o main; aqui só tem a lista e o toque.

const LARG := 900.0
const BOTAO := Vector2(410, 118)
const VAO := Vector2(24, 22)
const COR_PAPEL := Color("#f4ecd2")
const COR_LINHA := Color("#9cc3e6")
const COR_MARGEM := Color("#e0645c")
const COR_FITA := Color("#ffd23f")

## Cada atalho: id (o main trata), texto do botão e a linha de explicação.
const ACOES: Array[Dictionary] = [
	{"id": "grana", "txt": "+ CACHÊ", "sub": "1 hora de cachê na hora"},
	{"id": "craque", "txt": "PRÓXIMO CRAQUE", "sub": "entra o próximo nível"},
	{"id": "par_topo", "txt": "PAR DO TOPO", "sub": "dois do maior nível"},
	{"id": "subir", "txt": "SUBIR DE ESTÁGIO", "sub": "vai pro próximo campo"},
	{"id": "racha", "txt": "RACHA AGORA", "sub": "chama um time pro racha"},
	{"id": "racha_vence", "txt": "VENCER RACHA", "sub": "o racha aberto acaba ganho"},
	{"id": "racha_perde", "txt": "PERDER RACHA", "sub": "o racha aberto acaba perdido"},
	{"id": "peneira", "txt": "PENEIRA AGORA", "sub": "moleque da peneira no meio-fio"},
	{"id": "cachorro", "txt": "CACHORRO AGORA", "sub": "um vira-lata entra no campo"},
	{"id": "poder", "txt": "BOLINHA DE PODER", "sub": "cai uma bolinha agora"},
	{"id": "melhorias", "txt": "MELHORIAS +5", "sub": "sobe 5 níveis de cada"},
	{"id": "zerar", "txt": "ZERAR O JOGO", "sub": "começa do zero (pergunta antes)"},
]

var area_tela := Rect2(0, 0, 1080, 1920)
var ativo := false

var _resposta: Callable
var _apertado := -2
var _desenho: Node2D
var _textos: Node2D
var _caixa := Rect2()


func _ready() -> void:
	visible = false
	_desenho = Node2D.new()
	_desenho.draw.connect(_desenhar)
	add_child(_desenho)
	_textos = Node2D.new()
	add_child(_textos)


## `resposta` recebe o id do atalho escolhido ("" quando fechou sem escolher).
func abrir(resposta: Callable) -> void:
	_resposta = resposta
	ativo = true
	visible = true
	var linhas := ceili(ACOES.size() / 2.0)
	var alt := 250.0 + linhas * (BOTAO.y + VAO.y) + 170.0
	var cx := area_tela.get_center().x
	_caixa = Rect2(cx - LARG * 0.5, area_tela.get_center().y - alt * 0.5, LARG, alt)
	for c in _textos.get_children():
		c.queue_free()
	_rot("MODO TESTE", Texto.LUCKIEST, 72, Texto.TINTA, Vector2(cx, _caixa.position.y + 118), 0, 640.0)
	_rot("atalhos pra testar sem esperar", Texto.KALAM, 34, Color("#3a2a20"), Vector2(cx, _caixa.position.y + 176), 0, 760.0)
	for i in ACOES.size():
		var r := _botao(i)
		var a: Dictionary = ACOES[i]
		_rot(String(a["txt"]), Texto.BOWLBY, 34, Texto.CREME, Vector2(r.get_center().x, r.position.y + 58), 6, r.size.x - 24)
		_rot(String(a["sub"]), Texto.KALAM, 24, Color(Texto.CREME, 0.92), Vector2(r.get_center().x, r.position.y + 98), 0, r.size.x - 24)
	var f := _fechar_rect()
	_rot("FECHAR", Texto.BOWLBY, 40, Texto.CREME, Vector2(f.get_center().x, f.get_center().y + 15), 6, f.size.x - 20)
	Juice.som("abrir")
	_desenho.queue_redraw()


func _botao(i: int) -> Rect2:
	var col := i % 2
	var lin := i / 2
	var x := _caixa.position.x + (LARG - (BOTAO.x * 2 + VAO.x)) * 0.5 + col * (BOTAO.x + VAO.x)
	var y := _caixa.position.y + 230.0 + lin * (BOTAO.y + VAO.y)
	return Rect2(x, y, BOTAO.x, BOTAO.y)


func _fechar_rect() -> Rect2:
	return Rect2(_caixa.get_center().x - 180, _caixa.end.y - 140, 360, 100)


func _rot(texto: String, fonte: Font, tam: int, cor: Color, base: Vector2, contorno: int, larg: float) -> Label:
	var l := Texto.rotulo(texto, fonte, tam, cor, base, Texto.Ancora.MEIO, contorno, Texto.TINTA, larg)
	_textos.add_child(l)
	return l


func tocar(p: Vector2) -> void:
	_apertado = _item_em(p)
	if _apertado == -2:
		_fechar("")
		return
	Juice.som("toque")
	_desenho.queue_redraw()


func soltar(p: Vector2) -> void:
	var era := _apertado
	_apertado = -2
	_desenho.queue_redraw()
	if era == -2 or _item_em(p) != era:
		return
	if era == -1:
		_fechar("")
	else:
		_fechar(String(ACOES[era]["id"]))


func _item_em(p: Vector2) -> int:
	if _fechar_rect().grow(10).has_point(p):
		return -1
	for i in ACOES.size():
		if _botao(i).grow(6).has_point(p):
			return i
	if _caixa.has_point(p):
		return -3
	return -2


func _fechar(id: String) -> void:
	if not ativo:
		return
	ativo = false
	visible = false
	Juice.som("fechar")
	var cb := _resposta
	_resposta = Callable()
	if cb.is_valid():
		cb.call(id)


## Folha de caderno pautada com fita amarela e preta de "obra" no topo.
func _desenhar() -> void:
	_desenho.draw_rect(area_tela, Color(0.05, 0.03, 0.02, 0.8), true)
	var r := _caixa
	_desenho.draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.45), true)
	_desenho.draw_rect(r, COR_PAPEL, true)
	var y := r.position.y + 210.0
	while y < r.end.y - 10:
		_desenho.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(COR_LINHA, 0.6), 2.0)
		y += 44.0
	_desenho.draw_line(Vector2(r.position.x + 60, r.position.y), Vector2(r.position.x + 60, r.end.y), Color(COR_MARGEM, 0.7), 3.0)
	_desenho.draw_rect(r, Texto.TINTA, false, 5.0)
	# fita de obra no topo
	var fita := Rect2(r.position.x - 20, r.position.y - 22, r.size.x + 40, 40)
	_desenho.draw_rect(fita, COR_FITA, true)
	var x := fita.position.x
	while x < fita.end.x:
		var pts := PackedVector2Array([Vector2(x, fita.end.y), Vector2(x + 26, fita.position.y),
			Vector2(minf(x + 50, fita.end.x), fita.position.y), Vector2(minf(x + 24, fita.end.x), fita.end.y)])
		_desenho.draw_colored_polygon(pts, Texto.TINTA)
		x += 60.0
	_desenho.draw_rect(fita, Texto.TINTA, false, 4.0)
	var cores := [Color("#c8432b"), Color("#2f6fd0"), Color("#2f8f3a"), Color("#8a4fc0")]
	for i in ACOES.size():
		var b := _botao(i)
		var desce := 6.0 if _apertado == i else 0.0
		_desenho.draw_rect(Rect2(b.position + Vector2(0, 8), b.size), Color(0, 0, 0, 0.35), true)
		var bb := Rect2(b.position + Vector2(0, desce), b.size)
		var cor: Color = cores[(i / 2) % cores.size()]
		if String(ACOES[i]["id"]) == "zerar":
			cor = Color("#5a3a2a")
		_desenho.draw_rect(bb, cor, true)
		_desenho.draw_rect(bb, Texto.TINTA, false, 4.0)
	var f := _fechar_rect()
	var df := 6.0 if _apertado == -1 else 0.0
	_desenho.draw_rect(Rect2(f.position + Vector2(0, 8), f.size), Color(0, 0, 0, 0.35), true)
	_desenho.draw_rect(Rect2(f.position + Vector2(0, df), f.size), Color("#8a5a2b"), true)
	_desenho.draw_rect(Rect2(f.position + Vector2(0, df), f.size), Texto.TINTA, false, 5.0)
