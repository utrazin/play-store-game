class_name PlacaPeneira
extends Node2D
## Tábua da Peneira pendurada no varal velho. A barra enche a cada caixote aberto;
## cheia, o próximo caixote da Kombi é o da Peneira.
## A posição é o canto de cima da tábua (onde a corda nasce), no espaço da tela.

const BARRA := Rect2(18, 92, 186, 28)
## Pontas do arame entre os dois postes, relativas à tábua.
var arame_ini := Vector2(-10, -6):
	set(v):
		arame_ini = v
		queue_redraw()
var arame_fim := Vector2(232, -6):
	set(v):
		arame_fim = v
		queue_redraw()

var _valor := 0
var _meta := 40
var _mostrado := 0.0
var _t := 0.0
var _conta: Label
var _barra: Node2D


func _ready() -> void:
	add_child(GameData.sprite("placa_peneira"))
	_barra = Node2D.new()
	_barra.draw.connect(_desenhar_barra)
	add_child(_barra)
	_conta = Texto.rotulo("", Texto.KALAM, 22, Texto.CREME, Vector2(BARRA.get_center().x, BARRA.end.y - 6),
		Texto.Ancora.MEIO, 6, Texto.TINTA, BARRA.size.x)
	add_child(_conta)


func atualizar(valor: int, meta: int) -> void:
	var subiu := valor > _valor
	_valor = valor
	if _barra != null:
		_barra.queue_redraw()
	_meta = maxi(1, meta)
	_conta.text = "cheia!" if _valor >= _meta else "%d/%d" % [_valor, _meta]
	if subiu:
		var tw := create_tween()
		tw.tween_property(self, "rotation", deg_to_rad(3.0), 0.08)
		tw.tween_property(self, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	var alvo := float(_valor) / float(_meta)
	var antes := _mostrado
	_mostrado = move_toward(_mostrado, alvo, delta * 1.5)
	# só redesenha quando a barra mexe ou pisca (o arame do varal não muda): menos trabalho no navegador
	if _mostrado != antes or _valor >= _meta:
		_barra.queue_redraw()


func _draw() -> void:
	# arame do varal, de poste a poste, passando pelas cordas da tábua
	var meio := (arame_ini + arame_fim) * 0.5 + Vector2(0, 20)
	var pts := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		pts.append(arame_ini.lerp(meio, t).lerp(meio.lerp(arame_fim, t), t))
	draw_polyline(pts, Texto.TINTA, 3.0, true)


func _desenhar_barra() -> void:
	_barra.draw_rect(BARRA, Color("#1d0f07"), true)
	var cheia := _valor >= _meta
	var cor := Color("#ffd23f") if cheia else Color("#3aa0ff")
	if cheia:
		cor = cor.lerp(Color.WHITE, 0.3 + 0.3 * sin(_t * 8.0))
	var dentro := BARRA.grow(-4)
	dentro.size.x *= clampf(_mostrado, 0.0, 1.0)
	if dentro.size.x > 0.5:
		_barra.draw_rect(dentro, cor, true)
		_barra.draw_rect(Rect2(dentro.position, Vector2(dentro.size.x, 6)), Color(1, 1, 1, 0.35), true)
	_barra.draw_rect(BARRA, Texto.TINTA, false, 3.0)
