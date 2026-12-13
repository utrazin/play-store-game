class_name RotuloSeguro
extends Label
## Label que nunca passa da própria caixa: se o texto não cabe na largura (ou, com quebra de
## linha, na altura `caixa_alt`), a fonte diminui até caber, mantendo a linha de base.
## Todo texto do jogo nasce daqui (Texto.rotulo), então um texto novo ou mais comprido
## não vaza da plaquinha. O modo de captura confere tudo e acusa o que não coube nem no mínimo.

## Tamanho de fonte pedido (o maior possível).
var tam_base := 32
## Altura máxima do texto quando quebra linha (0 = uma linha só, sem limite de altura).
var caixa_alt := 0.0
## Menor fração do tamanho pedido que ainda aceita (abaixo disso fica ilegível).
var min_frac := 0.6
## Ficou grande demais mesmo no menor tamanho (a captura acusa).
var estourou := false

var _visto := ""
var _visto_larg := -1.0
var _visto_alt := -1.0
var _tam := 0


func _init() -> void:
	# Sem isso o Label cresce até a largura do texto assim que nasce, e aí "cabe" sempre:
	# a fonte não diminui e o texto vaza da plaquinha. Cortado, o tamanho fica o pedido.
	clip_text = true


func _draw() -> void:
	if text == _visto and size.x == _visto_larg and caixa_alt == _visto_alt:
		return
	encaixar()


## Escolhe o tamanho de fonte para o texto caber. Pode chamar à vontade (só refaz se mudou algo).
func encaixar() -> void:
	_visto = text
	_visto_larg = size.x
	_visto_alt = caixa_alt
	var fonte := get_theme_font("font")
	if fonte == null:
		return
	var atual := get_theme_font_size("font_size")
	if _tam == 0:
		_tam = atual if atual > 0 else tam_base
	elif atual != _tam:
		# alguém mudou o tamanho de fora: esse vira o tamanho pedido
		tam_base = atual
		_tam = atual
	var minimo := maxi(10, int(floor(tam_base * min_frac)))
	var novo := tam_base
	while novo > minimo and not cabe(fonte, novo):
		novo -= 1
	estourou = not cabe(fonte, novo)
	if novo != _tam:
		# mantém a linha de base no lugar (o texto encolhe "para dentro", sem pular)
		if caixa_alt <= 0.0:
			position.y += fonte.get_ascent(_tam) - fonte.get_ascent(novo)
		_tam = novo
		add_theme_font_size_override("font_size", novo)
		# trocado durante o desenho, o Label não se redesenha sozinho: pede de novo
		queue_redraw.call_deferred()


func cabe(fonte: Font, tam: int) -> bool:
	var contorno := get_theme_constant("outline_size")
	if autowrap_mode == TextServer.AUTOWRAP_OFF or caixa_alt <= 0.0:
		var largura := 0.0
		for linha in text.split("\n"):
			largura = maxf(largura, fonte.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
		# folga: a letra desenhada passa um pouco do avanço medido (a última era cortada)
		return largura + contorno + tam * 0.08 <= size.x + 0.5
	return altura_texto(fonte, tam) <= caixa_alt + 0.5


## Altura que o texto ocupa quebrando linha na largura do rótulo.
func altura_texto(fonte: Font, tam: int) -> float:
	var contorno := get_theme_constant("outline_size")
	var linhas := 0
	for paragrafo in text.split("\n"):
		var buf := TextParagraph.new()
		buf.add_string(paragrafo, fonte, tam)
		buf.width = size.x - contorno
		buf.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		linhas += maxi(1, buf.get_line_count())
	var esp := get_theme_constant("line_spacing")
	return linhas * fonte.get_height(tam) + (linhas - 1) * esp


## Tamanho de fonte em uso agora.
func tamanho_atual() -> int:
	return _tam if _tam > 0 else tam_base
