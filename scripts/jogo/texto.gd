class_name Texto
extends RefCounted
## Rótulos com as fontes dos mockups, posicionados pela linha de base (como o <text> do SVG).

const ANTON := preload("res://art/fontes/Anton-Regular.ttf")
const BOWLBY := preload("res://art/fontes/BowlbyOne-Regular.ttf")
const KALAM := preload("res://art/fontes/Kalam-Bold.ttf")
const LUCKIEST := preload("res://art/fontes/LuckiestGuy-Regular.ttf")
const MARKER := preload("res://art/fontes/PermanentMarker-Regular.ttf")

const TINTA := Color("#1d0f07")
const CREME := Color("#fff3dc")
const GIZ := Color("#f6f1e4")

enum Ancora { INICIO, MEIO, FIM }


## Cria um Label. `base` é o ponto da linha de base; `ancora` diz se o texto começa, centra ou termina nele.
static func rotulo(texto: String, fonte: Font, tamanho: int, cor: Color, base: Vector2,
		ancora: Ancora = Ancora.MEIO, contorno: int = 0, cor_contorno: Color = TINTA, largura: float = 800.0) -> Label:
	var l := RotuloSeguro.new()
	if fonte == LUCKIEST:
		# as minúsculas da Luckiest desenham mais largas do que medem e vazavam: só maiúsculas
		texto = texto.to_upper()
	l.tam_base = tamanho
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = texto
	l.add_theme_font_override("font", fonte)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	if contorno > 0:
		l.add_theme_color_override("font_outline_color", cor_contorno)
		l.add_theme_constant_override("outline_size", contorno)
	l.size = Vector2(largura, tamanho * 1.6)
	match ancora:
		Ancora.INICIO:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.position.x = base.x
		Ancora.MEIO:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.position.x = base.x - largura * 0.5
		Ancora.FIM:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.position.x = base.x - largura
	l.position.y = base.y - fonte.get_ascent(tamanho)
	l.pivot_offset = Vector2(base.x - l.position.x, fonte.get_ascent(tamanho))
	if fonte == LUCKIEST:
		# o acento das maiúsculas da Luckiest passa da altura da fonte e o rótulo cortava (VARZEA)
		var folga := ceilf(tamanho * 0.32)
		var sb := StyleBoxEmpty.new()
		sb.content_margin_top = folga
		l.add_theme_stylebox_override("normal", sb)
		l.position.y -= folga
		l.size.y += folga
		l.pivot_offset.y += folga
	return l


## Texto que quebra linha: cabe em `largura` x `altura` (a fonte diminui se precisar).
static func quebrar(l: Label, altura: float, largura: float = -1.0) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if largura > 0.0:
		l.size.x = largura
	if l is RotuloSeguro:
		(l as RotuloSeguro).caixa_alt = altura
	l.size.y = altura


## Número de cachê curto, com vírgula quando é pequeno e quebrado (2,7).
static func dinheiro(v: float) -> String:
	if v < 100.0 and absf(v - roundf(v)) > 0.05:
		return ("%.1f" % v).replace(".", ",")
	return Economia.curto(v)
