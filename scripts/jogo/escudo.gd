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
	# brilho de cima pra baixo: metade de cima um pouco mais clara, como esmalte
	var luz := PackedVector2Array([centro + Vector2(-alt, -alt), centro + Vector2(alt, -alt),
		centro + Vector2(alt, -alt * 0.12), centro + Vector2(-alt, alt * 0.06)])
	for pedaco in Geometry2D.intersect_polygons(forma, luz):
		ci.draw_colored_polygon(pedaco, Color(1, 1, 1, 0.13))
	# aro duplo: faixa grossa na cor do aro entre dois fios de tinta (escudo de clube, não de app)
	var aro := _cor_do_aro(c1, c2)
	var meio := Geometry2D.offset_polygon(forma, -traco * 1.25)
	if not meio.is_empty():
		_linha_fechada(ci, meio[0], aro, traco * 1.5)
	var dentro := Geometry2D.offset_polygon(forma, -traco * 2.1)
	if not dentro.is_empty():
		_linha_fechada(ci, dentro[0], Color(Texto.TINTA, 0.85), maxf(1.5, traco * 0.45))
	_linha_fechada(ci, forma, Texto.TINTA, traco)
	# estrelas de título em cima (Campeonato do Bairro ganho, clube grande)
	var estrelas := clampi(int(t.get("estrelas", 0)), 0, 5)
	if estrelas > 0:
		var topo := centro.y - alt * 0.5 - alt * 0.07
		var passo := alt * 0.13
		for i in estrelas:
			var x := centro.x + (i - (estrelas - 1) * 0.5) * passo
			var y := topo + absf(i - (estrelas - 1) * 0.5) * alt * 0.025
			var e := _estrela(Vector2(x, y), alt * 0.058, alt * 0.025, 5, -PI / 2)
			_linha_fechada(ci, e, Texto.TINTA, maxf(1.5, traco * 0.7))
			ci.draw_colored_polygon(e, Color("#ffd23f"))
	# símbolo no meio
	var cs := centro + Vector2(0, -alt * 0.04)
	var tam := alt * 0.46
	var cor_simb := _cor_do_simbolo(c1, c2)
	match String(l["simbolo"]):
		"letra", "monograma":
			var sigla := MeuTime.sigla(String(l["nome"]))
			var duas := String(l["simbolo"]) == "monograma"
			var sg := sigla.substr(0, 3) if duas else sigla.substr(0, 1)
			var tl := int(alt * ((0.36 if sg.length() <= 2 else 0.27) if duas else 0.46))
			_texto(ci, sg, Texto.LUCKIEST, tl, cs + Vector2(0, alt * (0.11 if duas else 0.15)), cor_simb, traco)
		_:
			var partes := _simbolo(String(l["simbolo"]), cs, tam)
			for p in partes:
				ci.draw_colored_polygon(_mover(p, Vector2(traco * 0.5, traco * 0.7)), Color(0, 0, 0, 0.3))
			# contorno de todas as partes antes do recheio: onde elas se encostam o traço some
			for p in partes:
				_linha_fechada(ci, p, Texto.TINTA, traco * 1.4)
			for p in partes:
				ci.draw_colored_polygon(p, cor_simb)
			if String(l["simbolo"]) == "bola":
				var gomo := _estrela(cs, tam * 0.2, tam * 0.2, 5, -PI / 2)
				ci.draw_colored_polygon(gomo, Texto.TINTA)
	# a faixa com a sigla embaixo saiu: o Enzo achou brega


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
			# como o do São Paulo: topo reto, cantos redondos e lados levemente abaulados até a ponta
			_arco(p, c + Vector2(-w * 0.86, -h * 0.78), w * 0.2, PI * 0.92, PI * 1.5)
			_arco(p, c + Vector2(w * 0.86, -h * 0.78), w * 0.2, PI * 1.5, TAU * 1.04)
			for i in range(1, 14):
				var s := i / 14.0
				var x := lerpf(w * 1.04, 0.0, s) + sin(s * PI) * w * 0.16
				p.append(c + Vector2(x, lerpf(-h * 0.74, h * 0.96, s)))
			for i in range(1, 14):
				var s := 1.0 - i / 14.0
				var x := lerpf(w * 1.04, 0.0, s) + sin(s * PI) * w * 0.16
				p.append(c + Vector2(-x, lerpf(-h * 0.74, h * 0.96, s)))
		"bico":
			# topo reto com cantos arredondados, lados retos e um bico comprido embaixo
			_arco(p, c + Vector2(-w * 0.8, -h * 0.76), w * 0.2, PI, PI * 1.5)
			_arco(p, c + Vector2(w * 0.8, -h * 0.76), w * 0.2, PI * 1.5, TAU)
			p.append(c + Vector2(w, h * 0.12))
			for i in range(1, 10):
				var s := i / 10.0
				p.append(c + Vector2(w * (1.0 - s) * (1.0 - s * 0.15), h * 0.12 + h * 0.86 * s))
			p.append(c + Vector2(0, h * 0.98))
			for i in range(1, 10):
				var s := 1.0 - i / 10.0
				p.append(c + Vector2(-w * (1.0 - s) * (1.0 - s * 0.15), h * 0.12 + h * 0.86 * s))
			p.append(c + Vector2(-w, h * 0.12))
		"praiano":
			# como o do Santos: as duas pontas do topo pra cima, topo afundado no meio,
			# lados retos e a base em curva até um bico
			p.append(c + Vector2(-w * 0.98, -h * 0.98))
			for i in range(1, 12):
				var s := i / 12.0
				p.append(c + Vector2(lerpf(-w * 0.86, w * 0.86, s), -h * 0.8 + sin(s * PI) * h * 0.06))
			p.append(c + Vector2(w * 0.98, -h * 0.98))
			p.append(c + Vector2(w * 0.9, -h * 0.68))
			p.append(c + Vector2(w * 0.9, h * 0.1))
			for i in range(1, 14):
				var s := i / 14.0
				p.append(c + Vector2(w * 0.9 * cos(s * PI * 0.5), h * 0.1 + h * 0.86 * sin(s * PI * 0.5)))
			for i in range(1, 14):
				var s := 1.0 - i / 14.0
				p.append(c + Vector2(-w * 0.9 * cos(s * PI * 0.5), h * 0.1 + h * 0.86 * sin(s * PI * 0.5)))
			p.append(c + Vector2(-w * 0.9, h * 0.1))
			p.append(c + Vector2(-w * 0.9, -h * 0.68))
		"nobre":
			# duas ondas em cima que se encontram no meio, lados retos e ponta embaixo
			for i in 13:
				var a := PI + PI * i / 12.0
				p.append(c + Vector2(-w * 0.5 + cos(a) * w * 0.5, -h * 0.72 + sin(a) * h * 0.22))
			for i in range(1, 13):
				var a := PI + PI * i / 12.0
				p.append(c + Vector2(w * 0.5 + cos(a) * w * 0.5, -h * 0.72 + sin(a) * h * 0.22))
			p.append(c + Vector2(w, h * 0.05))
			for i in range(1, 12):
				var s := i / 12.0
				p.append(c + Vector2(w * (1.0 - s), h * 0.05 + h * 0.92 * sin(s * PI * 0.5)))
			for i in range(1, 12):
				var s := 1.0 - i / 12.0
				p.append(c + Vector2(-w * (1.0 - s), h * 0.05 + h * 0.92 * sin(s * PI * 0.5)))
			p.append(c + Vector2(-w, h * 0.05))
		"castelo":
			# três ameias no topo, base redonda
			var topo := -h * 0.98
			var baixo := -h * 0.74
			var xs := [-w, -w * 0.6, -w * 0.2, w * 0.2, w * 0.6, w]
			p.append(c + Vector2(-w, topo))
			for i in range(1, xs.size()):
				var x0: float = xs[i - 1]
				var x1: float = xs[i]
				var alto := i % 2 == 1
				p.append(c + Vector2(x0, topo if alto else baixo))
				p.append(c + Vector2(x1, topo if alto else baixo))
			p.append(c + Vector2(w, topo))
			p.append(c + Vector2(w, h * 0.15))
			for i in range(1, 16):
				var a := PI * i / 16.0
				p.append(c + Vector2(cos(a) * w, h * 0.15 + sin(a) * h * 0.82))
			p.append(c + Vector2(-w, h * 0.15))
		"oval":
			for i in 40:
				var a := TAU * i / 40.0
				p.append(c + Vector2(cos(a) * w * 0.98, sin(a) * h * 0.96))
		_:  # clássico, o do Flamengo e do Galo: topo reto, cantos vivos, lado reto até a metade e curva até a ponta
			p.append(c + Vector2(-w, -h * 0.94))
			p.append(c + Vector2(w, -h * 0.94))
			p.append(c + Vector2(w, h * 0.02))
			for i in range(1, 14):
				var s := i / 14.0
				p.append(c + Vector2(w * cos(s * PI * 0.5), h * 0.02 + h * 0.94 * pow(sin(s * PI * 0.5), 1.25)))
			for i in range(1, 14):
				var s := 1.0 - i / 14.0
				p.append(c + Vector2(-w * cos(s * PI * 0.5), h * 0.02 + h * 0.94 * pow(sin(s * PI * 0.5), 1.25)))
			p.append(c + Vector2(-w, h * 0.02))
	return p


static func _arco(p: PackedVector2Array, c: Vector2, r: float, a0: float, a1: float, n: int = 6) -> void:
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		p.append(c + Vector2(cos(a), sin(a)) * r)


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
		"finas":
			var larg := alt * 0.05
			var x := -alt * 0.6 + larg
			while x < alt * 0.6:
				faixas.append(_ret(c + Vector2(x, -h), Vector2(larg, h * 2)))
				x += larg * 2.6
		"centro":
			faixas.append(_ret(c + Vector2(-alt * 0.14, -h), Vector2(alt * 0.28, h * 2)))
		"quartos":
			faixas.append(_ret(c + Vector2(0, -h), Vector2(alt * 0.7, h)))
			faixas.append(_ret(c + Vector2(-alt * 0.7, 0), Vector2(alt * 0.7, h)))
		"ombros":
			faixas.append(_ret(c + Vector2(-alt * 0.7, -h), Vector2(alt * 1.4, h * 0.62)))
		"v":
			var e := alt * 0.09
			faixas.append(PackedVector2Array([c + Vector2(-alt * 0.6, -h), c + Vector2(-alt * 0.6 + e * 2.2, -h),
				c + Vector2(0, -h * 0.05), c + Vector2(alt * 0.6 - e * 2.2, -h), c + Vector2(alt * 0.6, -h),
				c + Vector2(0, -h * 0.05 + e * 2.6)]))
	for f in faixas:
		for pedaco in Geometry2D.intersect_polygons(forma, f):
			ci.draw_colored_polygon(pedaco, c2)


## As partes do símbolo (polígonos), desenhadas juntas.
static func _simbolo(tipo: String, c: Vector2, tam: float) -> Array[PackedVector2Array]:
	var r := tam * 0.5
	var out: Array[PackedVector2Array] = []
	match tipo:
		"bola":
			out.append(_circulo(c, r * 0.9, 32))
		"raio":
			out.append(_pts(c, r, [Vector2(0.15, -1.0), Vector2(-0.55, 0.1), Vector2(-0.05, 0.1), Vector2(-0.2, 1.0),
				Vector2(0.55, -0.15), Vector2(0.05, -0.15), Vector2(0.35, -1.0)]))
		"coroa":
			out.append(_pts(c, r, [Vector2(-0.9, 0.6), Vector2(-1.0, -0.6), Vector2(-0.5, -0.05), Vector2(0, -0.85),
				Vector2(0.5, -0.05), Vector2(1.0, -0.6), Vector2(0.9, 0.6)]))
			out.append(_pts(c, r, [Vector2(-0.95, 0.62), Vector2(0.95, 0.62), Vector2(0.95, 0.86), Vector2(-0.95, 0.86)]))
			for x: float in [-1.0, 0.0, 1.0]:
				out.append(_circulo(c + Vector2(x, -0.72 if x == 0.0 else -0.62) * r + Vector2(0, -r * 0.12), r * 0.13, 12))
		"cruz":
			# cruz de Malta, a do Vasco: quatro braços que abrem pra fora, cada um com o corte em V na ponta
			for k in 4:
				var a := k * PI * 0.5
				var braco := PackedVector2Array()
				for v in [Vector2(0.0, 0.0), Vector2(1.0, -0.62), Vector2(0.72, 0.0), Vector2(1.0, 0.62)]:
					var vv: Vector2 = v
					braco.append(c + vv.rotated(a) * r * 1.05)
				out.append(braco)
		"ancora":
			# dois remos cruzados atrás da âncora, como no escudo do Corinthians
			for lado: float in [-1.0, 1.0]:
				var dir := Vector2(lado * 0.7, 1.0).normalized()
				var nor := Vector2(-dir.y, dir.x)
				var cabo := PackedVector2Array([c - dir * r * 1.05 - nor * r * 0.05, c + dir * r * 0.55 - nor * r * 0.05,
					c + dir * r * 0.55 + nor * r * 0.05, c - dir * r * 1.05 + nor * r * 0.05])
				out.append(cabo)
				var pa := c + dir * r * 0.78
				out.append(PackedVector2Array([pa - dir * r * 0.26 - nor * r * 0.17, pa + dir * r * 0.26 - nor * r * 0.13,
					pa + dir * r * 0.3, pa + dir * r * 0.26 + nor * r * 0.13, pa - dir * r * 0.26 + nor * r * 0.17]))
			out.append(_pts(c, r, [Vector2(-0.12, -0.62), Vector2(0.12, -0.62), Vector2(0.12, 0.78), Vector2(-0.12, 0.78)]))
			out.append(_pts(c, r, [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, -0.32), Vector2(-0.5, -0.32)]))
			out.append(_circulo(c + Vector2(0, -0.8) * r, r * 0.2, 16))
			var arco := PackedVector2Array()
			for i in 17:
				var a := deg_to_rad(10.0 + 160.0 * i / 16.0)
				arco.append(c + Vector2(0, 0.08) * r + Vector2(cos(a), sin(a)) * r * 0.85)
			for i in 17:
				var a := deg_to_rad(170.0 - 160.0 * i / 16.0)
				arco.append(c + Vector2(0, 0.08) * r + Vector2(cos(a), sin(a)) * r * 0.62)
			out.append(arco)
			out.append(_pts(c, r, [Vector2(-0.98, 0.12), Vector2(-0.66, 0.24), Vector2(-0.92, 0.42)]))
			out.append(_pts(c, r, [Vector2(0.98, 0.12), Vector2(0.66, 0.24), Vector2(0.92, 0.42)]))
		"estrelas":
			for k in 3:
				var a := deg_to_rad(-90.0 + (k - 1) * 48.0)
				var cc := c + Vector2(cos(a), sin(a) + 0.9) * r * 0.75
				out.append(_estrela(cc, r * 0.42, r * 0.18, 5, -PI / 2))
		"coracao":
			var q := PackedVector2Array()
			for i in 40:
				var t := TAU * i / 40.0
				var x := 16.0 * pow(sin(t), 3)
				var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
				q.append(c + Vector2(x, -y - 2.0) * r / 16.5)
			out.append(q)
		"sol":
			out.append(_estrela(c, r * 1.0, r * 0.62, 12, -PI / 2))
		"cruzeiro":
			# o Cruzeiro do Sul: quatro estrelas em cruz e a pequenininha do lado
			for e: Array in [[Vector2(0, -0.78), 0.34], [Vector2(0.62, -0.1), 0.3], [Vector2(0, 0.8), 0.38],
					[Vector2(-0.55, 0.05), 0.26], [Vector2(0.3, 0.3), 0.16]]:
				var pos: Vector2 = e[0]
				var rr: float = e[1]
				out.append(_estrela(c + pos * r, r * rr, r * rr * 0.42, 5, -PI / 2))
		_:
			out.append(_estrela(c, r, r * 0.45, 5, -PI / 2))
	return out


static func _pts(c: Vector2, r: float, vs: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v in vs:
		var vv: Vector2 = v
		p.append(c + vv * r)
	return p


static func _circulo(c: Vector2, r: float, n: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(c + Vector2(cos(a), sin(a)) * r)
	return p


## Põe os pontos em volta do centro na ordem do ângulo (para a cruz virar um polígono só).
static func _ordenar(p: PackedVector2Array, c: Vector2) -> PackedVector2Array:
	var arr: Array = Array(p)
	arr.sort_custom(func(a: Vector2, b: Vector2) -> bool: return (a - c).angle() < (b - c).angle())
	return PackedVector2Array(arr)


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

## Cor do aro: a cor 2 quando ela contrasta com a 1; senão creme ou tinta.
static func _cor_do_aro(c1: Color, c2: Color) -> Color:
	if absf(c1.get_luminance() - c2.get_luminance()) > 0.25:
		return c2
	return Texto.CREME if c1.get_luminance() < 0.5 else Color("#2b2320")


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
