class_name Cachorro
extends Node2D
## O cachorro que atravessa o campo de vez em quando. Só enfeite (e late se tocar).
## Cada um tem uma pelagem (vira-latas e raças brasileiras) e um caminho: entra por
## um lado, numa altura qualquer, atravessa na diagonal e às vezes para pra cheirar
## a grama ou dá meia-volta. Sempre um por vez.

signal saiu

const PELAGENS: Array[String] = ["caramelo", "malhado", "paulistinha", "fila", "pretinho", "rajado", "ovelheiro"]
## Velocidade de cada porte (px/s): o paulistinha é ligeiro, o fila anda devagar.
const VELOCIDADE := {"paulistinha": 210.0, "fila": 130.0, "caramelo": 170.0, "pretinho": 175.0,
	"malhado": 165.0, "rajado": 150.0, "ovelheiro": 180.0}
const FORA := 170.0

var pelagem := "caramelo"
var vel := 170.0
## Pontos do caminho (no campo). O primeiro e o último ficam fora da tela.
var caminho: Array[Vector2] = []
## Em qual ponto do caminho ele para um pouco (-1 = não para).
var parada := -1
var _alvo := 1
var _sp: Sprite2D
var _t := 0.0
var _parado := 0.0
var _cheirando := 0.0


## Sorteia pelagem e caminho dentro de `lim` (a área onde os boleiros andam).
## `antes` é a pelagem do último, para não repetir.
static func sortear(lim: Rect2, rng: RandomNumberGenerator, antes: String = "") -> Cachorro:
	var c := Cachorro.new()
	var op: Array[String] = []
	for p in PELAGENS:
		if p != antes:
			op.append(p)
	c.pelagem = op[rng.randi() % op.size()]
	c.vel = float(VELOCIDADE.get(c.pelagem, 170.0)) * rng.randf_range(0.9, 1.1)
	c.caminho = Cachorro.rota(lim, rng)
	if c.caminho.size() == 3 and rng.randf() < 0.6:
		c.parada = 1
	c.position = c.caminho[0]
	return c


## Um caminho: "atravessa" (um lado ao outro, na diagonal), "volta" (entra, vai até
## o meio e sai pelo mesmo lado) ou "zigue" (atravessa fazendo uma curva).
static func rota(lim: Rect2, rng: RandomNumberGenerator) -> Array[Vector2]:
	var esq := rng.randf() < 0.5
	var x_ini := -FORA if esq else 1080.0 + FORA
	var x_fim := 1080.0 + FORA if esq else -FORA
	var y0 := lim.position.y + 20.0
	var y1 := lim.end.y - 10.0
	var tipo := rng.randi() % 3
	var r: Array[Vector2] = [Vector2(x_ini, rng.randf_range(y0, y1))]
	if tipo == 1:
		r.append(Vector2(rng.randf_range(lim.position.x + 150.0, lim.end.x - 150.0), rng.randf_range(y0, y1)))
		r.append(Vector2(x_ini, rng.randf_range(y0, y1)))
	elif tipo == 2:
		r.append(Vector2(rng.randf_range(lim.position.x + 200.0, lim.end.x - 200.0), rng.randf_range(y0, y1)))
		r.append(Vector2(x_fim, rng.randf_range(y0, y1)))
	else:
		r.append(Vector2(x_fim, rng.randf_range(y0, y1)))
	return r


func _ready() -> void:
	_sp = GameData.sprite("cachorros/" + pelagem)
	add_child(_sp)
	_virar()


func area_toque() -> Rect2:
	return Rect2(position + Vector2(-70, -90), Vector2(140, 110))


func latir() -> void:
	_parado = 0.7
	var tw := _sp.create_tween()
	tw.tween_property(_sp, "position:y", -26.0, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sp, "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN)


func _virar() -> void:
	if _alvo < caminho.size():
		_sp.flip_h = caminho[_alvo].x < position.x


func _process(delta: float) -> void:
	_t += delta
	if _parado > 0.0:
		_parado -= delta
		GameData.aplicar(_sp, "cachorros/" + pelagem)
		return
	if _cheirando > 0.0:
		_cheirando -= delta
		GameData.aplicar(_sp, "cachorros/" + pelagem)
		_sp.rotation = sin(_t * 9.0) * 0.05 + 0.08 * (-1.0 if _sp.flip_h else 1.0)
		if _cheirando <= 0.0:
			_sp.rotation = 0.0
		return
	if _alvo >= caminho.size():
		saiu.emit()
		queue_free()
		return
	var para := caminho[_alvo]
	var falta := para - position
	var passo := vel * delta
	if falta.length() <= passo:
		position = para
		if _alvo == parada:
			_cheirando = randf_range(1.2, 2.2)
		_alvo += 1
		_virar()
	else:
		position += falta.normalized() * passo
	GameData.aplicar(_sp, "cachorros/" + pelagem + ("" if int(_t * 7.0) % 2 == 0 else "_passo"))
	_sp.position.y = -absf(sin(_t * 11.0)) * 5.0
