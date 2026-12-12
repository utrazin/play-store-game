class_name MeioFio
extends Node2D
## O meio-fio da Várzea, do lado da Kombi. Quem desce da Kombi espera aqui até ter vaga
## no campo. Tocar num moleque manda ele correr pro campo.
## A posição do nó é o pé da guia (o campo ordena por y, então o meio-fio fica na frente).
## A lista de quem espera é Estado.fila; este nó só desenha e anima.

const X0 := 150.0          # primeiro lugar da fileira da frente
const PASSO := 70.0        # distância entre um lugar e outro
const POR_FILA := 6
const ESCALA := 0.5
const FACE_TOPO := -30.0   # a face da guia cobre do topo até um pouco abaixo do pé
const FACE_BASE := 8.0
const COR_CALCADA := Color("#b9a58a")
const COR_CALCADA_ESCURA := Color("#9c8a71")
const COR_GUIA := Color("#e9e3d6")
const COR_GUIA_SOMBRA := Color("#b8ae9c")

var _sprites: Array[Node2D] = []
var _frente: Node2D
var _contador: Label
var _t := 0.0
var _lugares := 4


func _ready() -> void:
	_frente = Node2D.new()
	_frente.draw.connect(_desenhar_frente)
	add_child(_frente)
	_contador = Texto.rotulo("", Texto.MARKER, 24, Texto.TINTA, Vector2(62, -2), Texto.Ancora.MEIO, 0, Texto.TINTA, 80.0)
	_frente.add_child(_contador)


## Lugar do moleque `i` na fila, relativo ao nó.
static func lugar(i: int) -> Vector2:
	var fileira := int(i / POR_FILA)
	var col := i % POR_FILA
	return Vector2(X0 + col * PASSO + fileira * PASSO * 0.5, 4.0 - fileira * 48.0)


## Retângulo que o meio-fio ocupa no campo (boleiro não para aqui).
func area() -> Rect2:
	return Rect2(position + Vector2(20, -190), Vector2(510, 200))


## Refaz os moleques a partir de Estado.fila (ao abrir o jogo ou trocar de mundo).
func sincronizar() -> void:
	for s in _sprites:
		s.queue_free()
	_sprites.clear()
	_lugares = Estado.lugares_meio_fio()
	for i in Estado.fila.size():
		_sprites.append(_novo_moleque(Estado.fila[i], lugar(i)))
	_reordenar()
	queue_redraw()
	_frente.queue_redraw()


## Chegou o último da fila: desce da Kombi (em `de`, no campo) e anda até o lugar dele.
func chegou(de: Vector2) -> void:
	var i := Estado.fila.size() - 1
	if i < 0:
		return
	var m := _novo_moleque(Estado.fila[i], de - position)
	_sprites.append(m)
	_reordenar()
	var alvo := lugar(i)
	m.set_meta("andando", true)
	var tw := m.create_tween()
	tw.tween_property(m, "position", alvo + Vector2(0, -26), 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "position", alvo, 0.14).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		m.set_meta("andando", false)
		_vestir_pose(m, "parado_d"))
	_frente.queue_redraw()


## O moleque `i` saiu da fila. Devolve onde ele estava (no campo). Os outros andam um lugar.
func saiu(i: int) -> Vector2:
	if i < 0 or i >= _sprites.size():
		return position + lugar(0)
	var m := _sprites[i]
	var onde := position + m.position
	_sprites.remove_at(i)
	m.queue_free()
	for k in range(i, _sprites.size()):
		var s := _sprites[k]
		var tw := s.create_tween()
		tw.tween_property(s, "position", lugar(k), 0.25).set_trans(Tween.TRANS_SINE)
	_reordenar()
	_frente.queue_redraw()
	return onde


## Qual moleque está debaixo do dedo (`p` no campo), ou -1.
## Onde está desenhado o moleque `i` agora (relativo ao meio-fio).
func centro_moleque(i: int) -> Vector2:
	if i >= 0 and i < _sprites.size():
		return _sprites[i].position
	return lugar(i)


func moleque_em(p: Vector2) -> int:
	var melhor := -1
	var dist := INF
	for i in _sprites.size():
		var c := position + _sprites[i].position
		var r := Rect2(c + Vector2(-42, -140), Vector2(84, 150))
		if r.has_point(p) and p.distance_to(c) < dist:
			dist = p.distance_to(c)
			melhor = i
	return melhor


## Balança o moleque que não pôde entrar (campo cheio).
func negar(i: int) -> void:
	if i < 0 or i >= _sprites.size():
		return
	var m := _sprites[i]
	var x := lugar(i).x
	var tw := m.create_tween()
	for k in 3:
		tw.tween_property(m, "position:x", x + 8.0, 0.05)
		tw.tween_property(m, "position:x", x - 8.0, 0.05)
	tw.tween_property(m, "position:x", x, 0.05)


func _novo_moleque(info: Dictionary, pos: Vector2) -> Node2D:
	var m := Node2D.new()
	m.position = pos
	m.scale = Vector2.ONE * ESCALA
	var j := GameData.jogador_por_tier(int(info.get("tier", 1)))
	m.set_meta("id", String(j.get("id", "leo_pele")))
	m.set_meta("info", info)
	m.set_meta("fase", randf() * TAU)
	var corpo := Sprite2D.new()
	corpo.centered = false
	corpo.name = "corpo"
	m.add_child(corpo)
	add_child(m)
	_vestir_pose(m, "run_e")
	m.draw.connect(func() -> void: _desenhar_marca(m))
	return m


func _vestir_pose(m: Node2D, pose: String) -> void:
	var sp := m.get_node("corpo") as Sprite2D
	GameData.aplicar(sp, "jogadores/%s_%s" % [String(m.get_meta("id")), pose])


## Ordem de desenho: fileira de trás primeiro, depois a da frente, e a face da guia por cima de todos.
func _reordenar() -> void:
	var ordem := _sprites.duplicate()
	ordem.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.y < b.position.y)
	for s in ordem:
		move_child(s, get_child_count() - 1)
	move_child(_frente, get_child_count() - 1)
	_contador.text = "%d/%d" % [Estado.fila.size(), _lugares]
	_contador.add_theme_color_override("font_color", Color("#b3001e") if Estado.fila.size() >= _lugares else Texto.TINTA)


func _process(delta: float) -> void:
	_t += delta
	for i in _sprites.size():
		var m := _sprites[i]
		if bool(m.get_meta("andando", false)):
			var fase := int(_t * 9.0) % 2
			_vestir_pose(m, "run_e" if fase == 0 else "run2_e")
			continue
		# balança o corpo como quem bate o chinelo no asfalto
		var f := float(m.get_meta("fase"))
		m.rotation = sin(_t * 2.2 + f) * 0.035
		var info: Dictionary = m.get_meta("info")
		if bool(info.get("peneira", false)) or int(info.get("sorte", 0)) > 0:
			m.queue_redraw()


## Peneira: aro azul de giz; sorte: estrelinha dourada piscando.
func _desenhar_marca(m: Node2D) -> void:
	var info: Dictionary = m.get_meta("info")
	if bool(info.get("peneira", false)):
		var a := 0.55 + 0.35 * sin(_t * 5.0)
		m.draw_arc(Vector2(0, -130), 70.0, 0.0, TAU, 32, Color(0.62, 0.85, 1.0, a), 8.0)
		m.draw_string(Texto.LUCKIEST, Vector2(-62, -300), "PENEIRA", HORIZONTAL_ALIGNMENT_CENTER, 124, 40, Color("#9fd8ff"))
	elif int(info.get("sorte", 0)) > 0:
		var a := 0.6 + 0.4 * sin(_t * 6.0)
		_estrela(m, Vector2(52, -230), 22.0, Color(1.0, 0.82, 0.25, a))


func _estrela(n: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var ang := -PI * 0.5 + k * PI / 5.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * (r if k % 2 == 0 else r * 0.45))
	n.draw_colored_polygon(pts, cor)


## A calçada atrás e os lugares marcados de giz.
func _draw() -> void:
	draw_rect(Rect2(20, FACE_TOPO - 112, 505, 112), COR_CALCADA)
	for k in 6:
		draw_line(Vector2(20 + k * 101, FACE_TOPO - 112), Vector2(20 + k * 101, FACE_TOPO), COR_CALCADA_ESCURA, 2.0)
	draw_line(Vector2(20, FACE_TOPO - 56), Vector2(525, FACE_TOPO - 56), COR_CALCADA_ESCURA, 2.0)
	# contorno de tinta, no traço do resto da arte
	draw_rect(Rect2(20, FACE_TOPO - 112, 505, 112), Texto.TINTA, false, 4.0)
	for i in _lugares:
		var p := lugar(i)
		draw_arc(Vector2(p.x, minf(p.y, FACE_TOPO - 6.0)), 24.0, 0.0, TAU, 20, Color(1, 1, 1, 0.35), 3.0)


## A face da guia, por cima das pernas de quem está sentado na fileira da frente.
func _desenhar_frente() -> void:
	_frente.draw_rect(Rect2(20, FACE_TOPO, 505, FACE_BASE - FACE_TOPO), COR_GUIA)
	_frente.draw_rect(Rect2(20, FACE_BASE - 8, 505, 8), COR_GUIA_SOMBRA)
	_frente.draw_line(Vector2(22, FACE_TOPO + 3), Vector2(523, FACE_TOPO + 3), Color.WHITE, 3.0)
	_frente.draw_rect(Rect2(20, FACE_TOPO, 505, FACE_BASE - FACE_TOPO), Texto.TINTA, false, 4.0)
	# sombra da guia no barro
	_frente.draw_rect(Rect2(24, FACE_BASE + 2, 501, 8), Color(0.165, 0.063, 0.02, 0.3))
	for k in 5:
		var x := 20.0 + k * 126.0
		_frente.draw_line(Vector2(x, FACE_TOPO + 2), Vector2(x, FACE_BASE - 8), COR_GUIA_SOMBRA, 2.0)
	# o nível de cada um, escrito a giz na guia
	for i in mini(_sprites.size(), POR_FILA):
		var info: Dictionary = _sprites[i].get_meta("info")
		var x := lugar(i).x
		_frente.draw_string(Texto.MARKER, Vector2(x - 30, FACE_BASE - 12), str(int(info.get("tier", 1))),
			HORIZONTAL_ALIGNMENT_CENTER, 60, 26, Color("#5a4a3a"))
