class_name Faiscas
extends Node2D
## Explosãozinha de partículas desenhadas à mão (sem textura): estrelinhas, papel picado,
## moedinhas, gotas de suor/cal. Nasce, voa, cai e some sozinha. Cada uma conta no limite do Juice.

enum Tipo { ESTRELAS, CONFETE, MOEDAS, CAL, FAISCA }

const CORES_CONFETE: Array[Color] = [Color("#ffd23f"), Color("#e8402a"), Color("#2f8f3a"), Color("#2a7bd8"),
	Color("#ffffff"), Color("#ff7ab6")]

var tipo := Tipo.ESTRELAS
var quantos := 18
var forca := 1.0
var cor := Color("#ffe14d")
var gravidade := 900.0
var dura := 0.8
## Ângulo (rad) e abertura do leque. Abertura TAU = todas as direções.
var direcao := -PI * 0.5
var abertura := TAU

var _p: Array[Dictionary] = []
var _t := 0.0


static func soltar(pai: Node, pos: Vector2, tipo_: Tipo, n: int = 18, forca_: float = 1.0, cor_: Color = Color("#ffe14d")) -> Faiscas:
	if pai == null or not Juice.cabe_efeito() or Juice.particulas <= 0:
		return null
	if Juice.particulas == 1:
		n = maxi(3, n / 2)
	var f := Faiscas.new()
	f.tipo = tipo_
	f.quantos = n
	f.forca = forca_
	f.cor = cor_
	f.position = pos
	pai.add_child(f)
	return f


func _ready() -> void:
	Juice.efeitos_vivos += 1
	z_index = 5
	if tipo == Tipo.CONFETE:
		gravidade = 520.0
		dura = 1.6
	elif tipo == Tipo.CAL:
		gravidade = 300.0
		dura = 0.55
	elif tipo == Tipo.FAISCA:
		gravidade = 0.0
		dura = 0.35
	for i in quantos:
		var a := direcao + randf_range(-abertura * 0.5, abertura * 0.5)
		var v := randf_range(260.0, 620.0) * forca
		if tipo == Tipo.FAISCA:
			v = randf_range(700.0, 1100.0) * forca
		elif tipo == Tipo.CAL:
			v = randf_range(120.0, 320.0) * forca
		var c := cor
		if tipo == Tipo.CONFETE:
			c = CORES_CONFETE[randi() % CORES_CONFETE.size()]
		elif tipo == Tipo.ESTRELAS and randf() < 0.35:
			c = Color.WHITE
		_p.append({"pos": Vector2.ZERO, "vel": Vector2(cos(a), sin(a)) * v, "rot": randf() * TAU,
			"giro": randf_range(-12.0, 12.0), "tam": randf_range(0.7, 1.3), "cor": c,
			"vida": dura * randf_range(0.7, 1.0), "fase": randf() * TAU})


func _exit_tree() -> void:
	Juice.efeitos_vivos = maxi(0, Juice.efeitos_vivos - 1)


func _process(delta: float) -> void:
	_t += delta
	if _t >= dura:
		queue_free()
		return
	for p in _p:
		var v: Vector2 = p["vel"]
		v.y += gravidade * delta
		if tipo == Tipo.CONFETE:
			# papel freia no ar e balança
			v *= 1.0 - minf(1.0, 2.6 * delta)
			v.x += sin(_t * 9.0 + float(p["fase"])) * 40.0 * delta * 10.0
		elif tipo != Tipo.FAISCA:
			v *= 1.0 - minf(1.0, 1.2 * delta)
		p["vel"] = v
		p["pos"] = Vector2(p["pos"]) + v * delta
		p["rot"] = float(p["rot"]) + float(p["giro"]) * delta
	queue_redraw()


func _draw() -> void:
	for p in _p:
		var vida := float(p["vida"])
		if _t >= vida:
			continue
		var k := _t / vida
		var a := 1.0 - k * k
		var pos: Vector2 = p["pos"]
		var tam := float(p["tam"])
		var c: Color = p["cor"]
		match tipo:
			Tipo.ESTRELAS:
				_estrela(pos, 21.0 * tam * (1.0 - k * 0.6), float(p["rot"]), Color(c, a))
			Tipo.CONFETE:
				draw_set_transform(pos, float(p["rot"]), Vector2(1.0, absf(sin(float(p["rot"]) * 1.7)) * 0.8 + 0.2))
				draw_rect(Rect2(-12 * tam, -7 * tam, 24 * tam, 14 * tam), Color(c, minf(1.0, a * 1.4)), true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			Tipo.MOEDAS:
				var lx := absf(cos(float(p["rot"]))) * 0.8 + 0.2
				draw_set_transform(pos, 0.0, Vector2(lx, 1.0))
				draw_circle(Vector2.ZERO, 13.0 * tam, Color("#7a4a08", a))
				draw_circle(Vector2.ZERO, 10.5 * tam, Color("#ffcf3a", a))
				draw_circle(Vector2(-3, -3) * tam, 4.0 * tam, Color(1, 1, 0.85, a * 0.8))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			Tipo.CAL:
				draw_circle(pos, 11.0 * tam * (1.0 + k), Color(c, a * 0.8))
			Tipo.FAISCA:
				var v: Vector2 = p["vel"]
				var dirv := v.normalized()
				draw_line(pos - dirv * 34.0 * tam * (1.0 - k), pos, Color(c, a), 6.0 * tam * (1.0 - k) + 1.0, true)


## Estrelinha de 4 pontas (brilho de desenho animado).
func _estrela(c: Vector2, r: float, rot: float, cor_: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var ang := rot + i * PI / 4.0
		var rr := r if i % 2 == 0 else r * 0.32
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, cor_)
	# contorno de tinta, como o resto do desenho do jogo
	pts.append(pts[0])
	draw_polyline(pts, Color(0.16, 0.07, 0.02, cor_.a * 0.85), 3.0, true)
