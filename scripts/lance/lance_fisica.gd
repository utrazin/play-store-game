class_name LanceFisica
extends RefCounted
## Matemática do lance do racha: câmera alta atrás do atacante olhando para o gol,
## e o traço do dedo virando o caminho da bola. Sem nó e sem desenho, dá pra testar.
##
## Mundo em metros: x de lado (direita +), y altura, z distância até a linha do gol
## (o gol fica em z = 0, quem ataca vem de z alto). A tela é 1080x1920 de base.

const F := 1907.0          # "lente": pixels por metro a 1 m da câmera
const CH := 11.92          # altura da câmera
const CZ := 26.0           # onde a câmera fica (z)
const Y_LINHA := 600.0     # altura na tela da linha do gol, na tela de base

const GOL_MEIA := 4.5      # meia largura do gol (gol de várzea é largo)
const GOL_ALT := 3.0
const TRAVE := 0.16        # grossura da trave
const FUNDO_REDE := 1.6    # quanto a rede vai para trás

const ALCANCE_ZAG := 0.95  # quanto o zagueiro alcança
const ALTURA_ZAG := 1.8    # bola acima disso passa por cima dele
const ALTURA_MAX := 11.0

## Centro da tela e quanto a tela cresceu para baixo (celular mais comprido).
static var cx := 540.0
static var oy := 0.0


static func horizonte() -> float:
	return Y_LINHA + oy - F * CH / CZ


## Ponto do mundo para a tela.
static func tela(p: Vector3) -> Vector2:
	var d := maxf(0.5, CZ - p.z)
	return Vector2(cx + F * p.x / d, horizonte() + F * (CH - p.y) / d)


## Pixels por metro naquele z.
static func escala(z: float) -> float:
	return F / maxf(0.5, CZ - z)


## Profundidade (distância da câmera) em que o chão aparece nessa altura de tela.
static func prof_chao(sy: float) -> float:
	var dy := sy - horizonte()
	if dy <= 1.0:
		return INF
	return F * CH / dy


## Ponto da tela para o chão.
static func chao(s: Vector2) -> Vector3:
	var d := minf(prof_chao(s.y), 400.0)
	return Vector3((s.x - cx) * d / F, 0.0, CZ - d)


## Ponto da tela para a boca do gol (plano z = 0).
static func no_gol(s: Vector2) -> Vector3:
	return Vector3((s.x - cx) * CZ / F, CH - (s.y - horizonte()) * CZ / F, 0.0)


static func y_linha_gol() -> float:
	return tela(Vector3.ZERO).y


# ------------------------------------------------------------------ o traço

static func comprimento(traco: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, traco.size()):
		total += traco[i].distance_to(traco[i - 1])
	return total


## O que o traço quer dizer: "chute" (vai até o gol), "passe" (termina num parceiro),
## "conduzir" (termina no campo livre) ou "" (curto demais).
## `parceiros` são as posições na tela dos pés de cada parceiro (Vector2.INF = não vale).
static func classificar(traco: PackedVector2Array, parceiros: Array) -> Dictionary:
	if traco.size() < 2 or comprimento(traco) < 50.0:
		return {"tipo": ""}
	var fim := traco[traco.size() - 1]
	var melhor := -1
	var dist_melhor := 135.0
	for i in parceiros.size():
		var p: Vector2 = parceiros[i]
		if p == Vector2.INF:
			continue
		# o pé do parceiro, e um pouco acima (o corpo) também conta
		var d := minf(fim.distance_to(p), fim.distance_to(p + Vector2(0, -60)))
		if d < dist_melhor:
			dist_melhor = d
			melhor = i
	if melhor >= 0:
		return {"tipo": "passe", "alvo": melhor}
	if fim.y < y_linha_gol() + 70.0 and fim.y < traco[0].y - 120.0:
		return {"tipo": "chute"}
	return {"tipo": "conduzir"}


## Velocidade média do traço, em pixels por segundo.
static func rapidez(traco: PackedVector2Array, segundos: float) -> float:
	return comprimento(traco) / maxf(0.05, segundos)


## O chute segue o desenho na tela: a profundidade anda junto com o traço até a linha do gol,
## e a altura sai daí (nunca abaixo do chão). Depois do traço, a bola continua reto.
static func caminho_chute(traco: PackedVector2Array, inicio: Vector3) -> PackedVector3Array:
	var n := traco.size()
	var acc := PackedFloat32Array()
	acc.resize(n)
	var total := 0.0
	acc[0] = 0.0
	for i in range(1, n):
		total += traco[i].distance_to(traco[i - 1])
		acc[i] = total
	var d0 := CZ - inicio.z
	var pts := PackedVector3Array()
	var d_antes := d0
	for i in n:
		var u := acc[i] / maxf(1.0, total)
		var d := minf(lerpf(d0, CZ, u), prof_chao(traco[i].y))
		d = maxf(d, d_antes)
		d_antes = d
		var s := traco[i]
		var x := (s.x - cx) * d / F
		var y := clampf(CH - (s.y - horizonte()) * d / F, 0.0, ALTURA_MAX)
		pts.append(Vector3(x, y, CZ - d))
	pts[0] = inicio
	pts = _tirar_repetidos(pts)
	return _prolongar(pts, -FUNDO_REDE - 6.0)


## Passe: o traço vira caminho no chão até o parceiro. Passe alto faz um arco por cima.
static func caminho_passe(traco: PackedVector2Array, inicio: Vector3, alvo: Vector3, alto: bool) -> PackedVector3Array:
	var pts := PackedVector3Array()
	pts.append(inicio)
	for i in range(1, traco.size() - 1):
		var c := chao(traco[i])
		c.z = clampf(c.z, 0.3, CZ - 1.0)
		pts.append(c)
	pts.append(alvo)
	pts = _tirar_repetidos(pts)
	pts = reamostrar(pts, 0.25)
	if alto:
		var tam := comprimento3(pts)
		var h := clampf(tam * 0.24, 2.2, 4.6)
		var feito := 0.0
		for i in pts.size():
			if i > 0:
				feito += Vector2(pts[i].x, pts[i].z).distance_to(Vector2(pts[i - 1].x, pts[i - 1].z))
			var u := feito / maxf(0.01, tam)
			pts[i].y = h * 4.0 * u * (1.0 - u)
	return pts


## Conduzir: o atacante leva a bola pelo chão, até `maximo` metros.
static func caminho_conduzir(traco: PackedVector2Array, inicio: Vector3, maximo: float = 7.5) -> PackedVector3Array:
	var pts := PackedVector3Array()
	pts.append(inicio)
	for i in range(1, traco.size()):
		var c := chao(traco[i])
		c.z = clampf(c.z, 0.8, CZ - 1.0)
		c.x = clampf(c.x, -12.0, 12.0)
		pts.append(c)
	pts = reamostrar(_tirar_repetidos(pts), 0.25)
	var out := PackedVector3Array()
	var feito := 0.0
	out.append(pts[0])
	for i in range(1, pts.size()):
		var passo := pts[i].distance_to(pts[i - 1])
		if feito + passo > maximo:
			out.append(pts[i - 1].lerp(pts[i], (maximo - feito) / passo))
			break
		feito += passo
		out.append(pts[i])
	return out


# ------------------------------------------------------------------ medidas do caminho

static func comprimento3(pts: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	return total


## Ponto a `s` metros do começo do caminho.
static func ponto_em(pts: PackedVector3Array, s: float) -> Vector3:
	if pts.is_empty():
		return Vector3.ZERO
	var feito := 0.0
	for i in range(1, pts.size()):
		var passo := pts[i].distance_to(pts[i - 1])
		if feito + passo >= s:
			return pts[i - 1].lerp(pts[i], (s - feito) / maxf(0.0001, passo))
		feito += passo
	return pts[pts.size() - 1]


## Onde o caminho cruza a linha do gol: {"cruza": bool, "x", "y", "s" (metros até lá)}.
static func cruzamento(pts: PackedVector3Array) -> Dictionary:
	var feito := 0.0
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var passo := a.distance_to(b)
		if a.z > 0.0 and b.z <= 0.0:
			var k := a.z / maxf(0.0001, a.z - b.z)
			var p := a.lerp(b, k)
			return {"cruza": true, "x": p.x, "y": p.y, "s": feito + passo * k}
		feito += passo
	return {"cruza": false, "x": 0.0, "y": 0.0, "s": feito}


## O que acontece com a bola na linha do gol, sem contar o goleiro: "gol", "trave" ou "fora".
static func na_linha(x: float, y: float) -> String:
	var ax := absf(x)
	if ax <= GOL_MEIA - TRAVE and y <= GOL_ALT - TRAVE:
		return "gol"
	if ax <= GOL_MEIA + TRAVE and y <= GOL_ALT + TRAVE:
		return "trave"
	return "fora"


## Quanto o caminho curva (maior distância de lado até a reta do começo ao fim, no chão).
static func curva(pts: PackedVector3Array, ate_s: float = INF) -> float:
	if pts.size() < 3:
		return 0.0
	var a := Vector2(pts[0].x, pts[0].z)
	var fim3 := ponto_em(pts, minf(ate_s, comprimento3(pts)))
	var b := Vector2(fim3.x, fim3.z)
	var dir := (b - a).normalized()
	if dir == Vector2.ZERO:
		return 0.0
	var maior := 0.0
	var feito := 0.0
	for i in range(1, pts.size()):
		feito += pts[i].distance_to(pts[i - 1])
		if feito > ate_s:
			break
		var p := Vector2(pts[i].x, pts[i].z) - a
		maior = maxf(maior, absf(p.x * dir.y - p.y * dir.x))
	return maior


static func altura_max(pts: PackedVector3Array, ate_s: float = INF) -> float:
	var maior := 0.0
	var feito := 0.0
	for i in pts.size():
		if i > 0:
			feito += pts[i].distance_to(pts[i - 1])
		if feito > ate_s:
			break
		maior = maxf(maior, pts[i].y)
	return maior


## Pontos espaçados de `passo` metros, para a bola andar lisa.
static func reamostrar(pts: PackedVector3Array, passo: float) -> PackedVector3Array:
	var total := comprimento3(pts)
	if total <= passo:
		return pts
	var out := PackedVector3Array()
	var n := int(ceil(total / passo))
	for i in n + 1:
		out.append(ponto_em(pts, total * float(i) / float(n)))
	return out


static func _tirar_repetidos(pts: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in pts:
		if out.is_empty() or p.distance_to(out[out.size() - 1]) > 0.02:
			out.append(p)
	if out.size() == 1:
		out.append(out[0] + Vector3(0, 0, -0.1))
	return out


## Continua o caminho na direção do fim até z chegar em `z_fim` (passa da linha do gol).
static func _prolongar(pts: PackedVector3Array, z_fim: float) -> PackedVector3Array:
	var ult := pts[pts.size() - 1]
	var ref := pts[maxi(0, pts.size() - 4)]
	var dir := ult - ref
	if dir.length() < 0.01:
		dir = Vector3(0, 0, -1)
	dir = dir.normalized()
	if dir.z > -0.25:
		# o traço acabou indo de lado ou para trás: a bola segue para o gol mesmo assim
		dir = (dir + Vector3(0, 0, -0.8)).normalized()
	if ult.z <= z_fim:
		return pts
	var passos := ceili((ult.z - z_fim) / (-dir.z) / 0.3)
	for i in range(1, passos + 1):
		var p := ult + dir * (0.3 * i)
		p.y = maxf(0.0, p.y)
		pts.append(p)
	return reamostrar(pts, 0.25)
