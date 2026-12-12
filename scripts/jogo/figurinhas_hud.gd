class_name FigurinhasHud
extends Node2D
## O contador de Figurinhas, a segunda moeda: um maço de figurinhas preso no arame,
## entre a placa do mundo e a tábua do EM CAMPO. Desenhado por código no traço da arte.

const COR_BORDA := Color("#ffd23f")
const COR_FUNDO := Color("#2f9e5b")
const COR_CEU := Color("#7fc8ff")

var _valor := -1
var _txt: Label
var _pulso := 0.0


func _ready() -> void:
	_txt = Texto.rotulo("0", Texto.BOWLBY, 40, Color("#ffd23f"), Vector2(56, 16), Texto.Ancora.INICIO, 8, Texto.TINTA, 112.0)
	add_child(_txt)
	atualizar(Estado.figurinhas)


func atualizar(v: int) -> void:
	if v == _valor:
		return
	var subiu := _valor >= 0 and v > _valor
	_valor = v
	_txt.text = Economia.milhar(float(v))
	if subiu:
		_pulso = 1.0


## Área de toque (para explicar o que é).
func area() -> Rect2:
	return Rect2(position + Vector2(-50, -60), Vector2(220, 120))


func _process(delta: float) -> void:
	if _pulso > 0.0:
		_pulso = maxf(0.0, _pulso - delta * 2.5)
		scale = Vector2.ONE * (1.0 + 0.18 * sin(_pulso * PI))
		queue_redraw()


func _draw() -> void:
	# plaquinha escura atrás, para ler em cima do céu da Várzea e da torcida do Estádio
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.11, 0.06, 0.03, 0.62)
	fundo.set_corner_radius_all(18)
	fundo.border_color = Texto.TINTA
	fundo.set_border_width_all(3)
	draw_style_box(fundo, Rect2(-46, -54, 218, 108))
	# duas figurinhas tortas, uma atrás da outra
	_carta(Vector2(-10, 4), deg_to_rad(-12.0), Color("#e8e0cc"))
	_carta(Vector2(4, 0), deg_to_rad(6.0), Color.WHITE)


func _carta(c: Vector2, ang: float, papel: Color) -> void:
	draw_set_transform(c, ang, Vector2.ONE)
	var r := Rect2(-30, -42, 60, 84)
	draw_rect(r.grow(3), Texto.TINTA)
	draw_rect(r, papel)
	var dentro := Rect2(-24, -36, 48, 56)
	draw_rect(dentro, COR_CEU)
	draw_rect(Rect2(-24, 6, 48, 14), COR_FUNDO)
	# o boleiro da figurinha: cabeça e ombros
	draw_circle(Vector2(0, -12), 9.0, Color("#8a4b2a"))
	draw_rect(Rect2(-14, 0, 28, 20), Color("#c8102e"))
	draw_rect(dentro, Texto.TINTA, false, 2.0)
	# faixa do nome, no amarelo do álbum
	draw_rect(Rect2(-26, 24, 52, 12), COR_BORDA)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
