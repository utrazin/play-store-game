class_name Escudo
extends RefCounted
## Desenha o escudo e a camisa de um time (MeuTime) em qualquer CanvasItem, por código.
## `alt` é a altura total; o centro fica no meio do escudo.

const CONTORNO := 0.045  # espessura do traço, em fração da altura


## Escudo completo: forma recheada com o padrão da camisa, borda clara, símbolo e faixa com a sigla.
static func desenhar(ci: CanvasItem, centro: Vector2, alt: float, t: Dictionary) -> void:
	var l := MeuTime.limpar(t)
	var c1 := Color(String(l["cor1"]))
	var c2 := Color(String(l["cor2"]))
	var forma := _forma(String(l["forma"]), centro, alt)
	var traco := maxf(2.0, alt * CONTORNO)
	# sombra
	ci.draw_colored_polygon(_mover(forma, Vector2(alt * 0.02, alt * 0.035)), Color(0, 0, 0, 0.35))
	_padrao(ci, forma, String(l["padrao"]), c1, c2, centro, alt)
	# borda clara por dentro e contorno de tinta
	var dentro := Geometry2D.offset_polygon(forma, -traco * 1.3)
	if not dentro.is_empty():
		_linha_fechada(ci, dentro[0], Color(Texto.CREME, 0.9), traco * 0.7)
	_linha_fechada(ci, forma, Texto.TINTA, traco)
	# símbolo no meio
	var cs := centro + Vector2(0, -alt * 0.04)
	var tam := alt * 0.36
	var cor_simb := _cor_do_simbolo(c1, c2)
	match String(l["simbolo"]):
		"letra":
			var sg := MeuTime.sigla(String(l["nome"])).substr(0, 1)
			_texto(ci, sg, Texto.LUCKIEST, int(alt * 0.42), cs + Vector2(0, alt * 0.15), cor_simb, traco)
		_:
			var p := _simbolo(String(l["simbolo"]), cs, tam)
			ci.draw_colored_polygon(_mover(p, Vector2(traco * 0.5, traco * 0.7)), Color(0, 0, 0, 0.3))
			ci.draw_colored_polygon(p, cor_simb)
			_linha_fechada(ci, p, Texto.TINTA, traco * 0.7)
			if String(l["simbolo"]) == "bola":
				var gomo := _estrela(cs, tam * 0.2, tam * 0.2, 5, -PI / 2)
				ci.draw_colored_polygon(gomo, Texto.TINTA)
	# faixa com a sigla
	_faixa(ci, centro + Vector2(0, alt * 0.5), alt, MeuTime.sigla(String(l["nome"])), traco)


## Camisa de frente, com padrão, gola, escudinho e o número.
static func desenhar_camisa(ci: CanvasItem, centro: Vector2, alt: float, t: Dictionary, numero: int) -> void:
	var l := MeuTime.limpar(t)
	var c1 := Color(String(l["cor1"]))
	var c2 := Color(String(l["cor2"]))
	var k := MeuTime.kit(l)
	var u := alt / 100.0
	var pts := PackedVector2Array()
	for p in [Vector2(-18, -48), Vector2(-46, -40), Vector2(-62, -12), Vector2(-46, -2), Vector2(-38, -14),
			Vector2(-36, 48), Vector2(36, 48), Vector2(38, -14), Vector2(46, -2), Vector2(62, -12),
			Vector2(46, -40), Vector2(18, -48), Vector2(0, -36)]:
		pts.append(centro + p * u)
	var traco := maxf(2.0, alt * 0.04)
	ci.draw_colored_polygon(_mover(pts, Vector2(u * 2, u * 3.5)), Color(0, 0, 0, 0.35))
	_padrao(ci, pts, String(l["padrao"]), c1, c2, centro, alt)
	# punhos e gola na cor 2
	for lado in [-1.0, 1.0]:
		var punho := PackedVector2Array([centro + Vector2(-62 * lado, -12) * u, centro + Vector2(-46 * lado, -2) * u,
			centro + Vector2(-43 * lado, -7) * u, centro + Vector2(-58 * lado, -17) * u])
		ci.draw_colored_polygon(punho, c2)
	ci.draw_polyline(PackedVector2Array([centro + Vector2(-18, -48) * u, centro + Vector2(0, -36) * u,
		centro + Vector2(18, -48) * u]), c2, traco * 1.2, true)
	_linha_fechada(ci, pts, Texto.TINTA, traco)
	# sombra do lado
	ci.draw_colored_polygon(PackedVector2Array([centro + Vector2(18, -44) * u, centro + Vector2(36, -40) * u,
		centro + Vector2(36, 46) * u, centro + Vector2(18, 46) * u]), Color(0, 0, 0, 0.12))
	_texto(ci, str(numero), Texto.ANTON, int(alt * 0.42), centro + Vector2(0, alt * 0.3), k["num"], traco * 1.1)


# ------------------------------------------------------------------ formas

static func _forma(tipo: String, c: Vector2, alt: float) -> PackedVector2Array:
	var h := alt * 0.5
	var w := alt * 0.42
	var p := PackedVector2Array()
	match tipo:
		"redondo":
			for i in 40:
				var a := TAU * i / 40.0
				p.append(c + Vector2(cos(a) * h * 0.92, sin(a) * h * 0.92))
		"frances":
			p.append(c + Vector2(-w, -h * 0.92))
			p.append(c + Vector2(-w * 0.3, -h * 0.82))
			p.append(c + Vector2(0, -h * 0.94))
			p.append(c + Vector2(w * 0.3, -h * 0.82))
			p.append(c + Vector2(w, -h * 0.92))
			p.append(c + Vector2(w, h * 0.1))
			for i in range(1, 16):
				var a := PI * i / 16.0
				p.append(c + Vector2(cos(a) * w, h * 0.1 + sin(a) * h * 0.86))
			p.append(c + Vector2(-w, h * 0.1))
		"losango":
			p.append(c + Vector2(0, -h))
			p.append(c + Vector2(w * 1.08, 0))
			p.append(c + Vector2(0, h))
			p.append(c + Vector2(-w * 1.08, 0))
		"triangulo":
			p.append(c + Vector2(-w * 1.05, -h * 0.9))
			p.append(c + Vector2(w * 1.05, -h * 0.9))
			p.append(c + Vector2(w * 0.12, h * 0.92))
			p.append(c + Vector2(-w * 0.12, h * 0.92))
		_:  # clássico: topo reto com ombros, lados descendo em curva até a ponta
			p.append(c + Vector2(-w, -h * 0.86))
			p.append(c + Vector2(-w * 0.55, -h * 0.96))
			p.append(c + Vector2(w * 0.55, -h * 0.96))
			p.append(c + Vector2(w, -h * 0.86))
			p.append(c + Vector2(w, -h * 0.1))
			for i in range(1, 12):
				var s := i / 12.0
				var x := w * (1.0 - s)
				var y := -h * 0.1 + (h * 1.1) * sin(s * PI * 0.5)
				p.append(c + Vector2(x, y))
			for i in range(0, 12):
				var s := 1.0 - i / 12.0
				var x := -w * (1.0 - s)
				var y := -h * 0.1 + (h * 1.1) * sin(s * PI * 0.5)
				p.append(c + Vector2(x, y))
			p.append(c + Vector2(-w, -h * 0.1))
	return p


## Recheia `forma` com o padrão da camisa (as listras são recortadas pela forma).
static func _padrao(ci: CanvasItem, forma: PackedVector2Array, padrao: String, c1: Color, c2: Color, c: Vector2, alt: float) -> void:
	ci.draw_colored_polygon(forma, c1)
	var faixas: Array[PackedVector2Array] = []
	var h := alt * 0.6
	match padrao:
		"listras":
			var larg := alt * 0.13
			var x := -alt * 0.6 + larg
			while x < alt * 0.6:
				faixas.append(_ret(c + Vector2(x, -h), Vector2(larg, h * 2)))
				x += larg * 2
		"aros":
			var larg := alt * 0.13
			var y := -h + larg
			while y < h:
				faixas.append(_ret(c + Vector2(-alt * 0.7, y), Vector2(alt * 1.4, larg)))
				y += larg * 2
		"faixa":
			var d := alt * 0.13
			faixas.append(PackedVector2Array([c + Vector2(-alt * 0.6 - d, -h), c + Vector2(-alt * 0.6 + d, -h),
				c + Vector2(alt * 0.6 + d, h), c + Vector2(alt * 0.6 - d, h)]))
		"metade":
			faixas.append(_ret(c + Vector2(0, -h), Vector2(alt * 0.7, h * 2)))
	for f in faixas:
		for pedaco in Geometry2D.intersect_polygons(forma, f):
			ci.draw_colored_polygon(pedaco, c2)


static func _simbolo(tipo: String, c: Vector2, tam: float) -> PackedVector2Array:
	var r := tam * 0.5
	match tipo:
		"bola":
			var p := PackedVector2Array()
			for i in 32:
				var a := TAU * i / 32.0
				p.append(c + Vector2(cos(a), sin(a)) * r * 0.9)
			return p
		"raio":
			var p := PackedVector2Array()
			for v in [Vector2(0.15, -1.0), Vector2(-0.55, 0.1), Vector2(-0.05, 0.1), Vector2(-0.2, 1.0),
					Vector2(0.55, -0.15), Vector2(0.05, -0.15), Vector2(0.35, -1.0)]:
				p.append(c + v * r)
			return p
		"coroa":
			var p := PackedVector2Array()
			for v in [Vector2(-0.9, 0.6), Vector2(-1.0, -0.6), Vector2(-0.5, -0.05), Vector2(0, -0.85),
					Vector2(0.5, -0.05), Vector2(1.0, -0.6), Vector2(0.9, 0.6)]:
				p.append(c + v * r)
			return p
		_:
			return _estrela(c, r, r * 0.45, 5, -PI / 2)


static func _estrela(c: Vector2, r1: float, r2: float, pontas: int, giro: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in pontas * 2:
		var a := giro + PI * i / pontas
		var r := r1 if i % 2 == 0 else r2
		p.append(c + Vector2(cos(a), sin(a)) * r)
	return p


## Faixa de pano com as pontas dobradas, por cima da parte de baixo do escudo.
static func _faixa(ci: CanvasItem, c: Vector2, alt: float, texto: String, traco: float) -> void:
	var w := alt * 0.5
	var hh := alt * 0.09
	for lado in [-1.0, 1.0]:
		var ponta := PackedVector2Array([c + Vector2(w * 0.8 * lado, -hh * 0.6), c + Vector2(w * 1.12 * lado, -hh * 0.6),
			c + Vector2(w * 1.0 * lado, hh * 0.4), c + Vector2(w * 1.12 * lado, hh * 1.4), c + Vector2(w * 0.8 * lado, hh * 1.4)])
		ci.draw_colored_polygon(ponta, Color("#c9b89a"))
		_linha_fechada(ci, ponta, Texto.TINTA, traco * 0.7)
	var meio := _ret(c + Vector2(-w * 0.9, -hh), Vector2(w * 1.8, hh * 2))
	ci.draw_colored_polygon(meio, Texto.CREME)
	_linha_fechada(ci, meio, Texto.TINTA, traco * 0.8)
	_texto(ci, texto, Texto.BOWLBY, int(hh * 1.5), c + Vector2(0, hh * 0.55), Texto.TINTA, 0.0)


# ------------------------------------------------------------------ apoio

static func _cor_do_simbolo(c1: Color, c2: Color) -> Color:
	# o símbolo fica claro; se a cor 1 já for clara, usa a cor 2 (ou tinta)
	if c1.get_luminance() < 0.62:
		return Texto.CREME
	return c2 if c2.get_luminance() < 0.62 else Texto.TINTA


static func _texto(ci: CanvasItem, s: String, fonte: Font, tam: int, base_meio: Vector2, cor: Color, contorno: float) -> void:
	var larg := fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pos := base_meio - Vector2(larg * 0.5, 0)
	if contorno > 0.0:
		ci.draw_string_outline(fonte, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, int(contorno * 1.6), Texto.TINTA)
	ci.draw_string(fonte, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


static func _ret(p: Vector2, s: Vector2) -> PackedVector2Array:
	return PackedVector2Array([p, p + Vector2(s.x, 0), p + s, p + Vector2(0, s.y)])


static func _mover(p: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var r := PackedVector2Array()
	for v in p:
		r.append(v + d)
	return r


static func _linha_fechada(ci: CanvasItem, p: PackedVector2Array, cor: Color, larg: float) -> void:
	var q := p.duplicate()
	q.append(p[0])
	ci.draw_polyline(q, cor, larg, true)
