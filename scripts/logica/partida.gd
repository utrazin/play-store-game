class_name Partida
extends RefCounted
## Regras do racha jogado (e do simulado). Sem nó nem desenho, para dar para testar.
##
## O mundo do lance é em metros: x para o lado (0 é o meio do gol), y a altura e
## z a distância andando para o gol (o gol fica em z = GOL_Z). A câmera fica atrás
## de quem ataca, um pouco alta, e o desenho projeta o mundo na tela com perspectiva.
##
## Regra do Enzo: o racha tem 3 ou 4 lances de ataque. O adversário marca entre um
## lance e outro, mas nunca mais gols do que lances: quem converte tudo no mínimo empata.
## Empate vai para os pênaltis (3 cobranças cada, alternadas, depois morte súbita).

const TIPOS: Array[String] = ["falta", "tabela", "escanteio", "contra"]
const GOL_Z := 35.0
const TRAVE_X := 3.66
const TRAVESSAO := 2.44
const GRAVIDADE := 9.8
const RAIO_BOLA := 0.11

# ------------------------------------------------------------------ câmera

## Câmera padrão: `x` é para onde ela olha (no mundo), `foco` é o zoom.
static func camera(x: float = 0.0, foco: float = 2400.0) -> Dictionary:
	return {"x": x, "z": -14.0, "h": 6.0, "foco": foco}


## Mundo -> tela. `centro` é o x da tela onde fica o meio da câmera; `horizonte` é o y da linha do horizonte.
static func projetar(p: Vector3, cam: Dictionary, centro: float, horizonte: float) -> Vector2:
	var d := maxf(0.6, p.z - float(cam["z"]))
	var f := float(cam["foco"])
	return Vector2(centro + f * (p.x - float(cam["x"])) / d, horizonte + f * (float(cam["h"]) - p.y) / d)


## Quantos pixels vale um metro a essa distância.
static func escala(z: float, cam: Dictionary) -> float:
	return float(cam["foco"]) / maxf(0.6, z - float(cam["z"]))


## Tela -> chão (y = 0). Para saber onde o dedo está apontando no gramado.
static func no_chao(s: Vector2, cam: Dictionary, centro: float, horizonte: float) -> Vector3:
	var dy := maxf(1.0, s.y - horizonte)
	var d := float(cam["foco"]) * float(cam["h"]) / dy
	return Vector3((s.x - centro) * d / float(cam["foco"]) + float(cam["x"]), 0.0, d + float(cam["z"]))


# ------------------------------------------------------------------ plano do racha

## Monta o racha: quais lances, em que minuto, e quantos gols o adversário faz antes
## de cada lance (o último item é depois do último lance). `chance` é a chance de ganhar
## que a placa mostrava: quanto menor, mais o adversário marca.
static func plano(chance: float, rng: RandomNumberGenerator, n_lances: int = 0) -> Dictionary:
	var n := n_lances if n_lances > 0 else (3 if rng.randf() < 0.5 else 4)
	n = clampi(n, 1, TIPOS.size())
	var tipos: Array[String] = TIPOS.duplicate()
	for i in range(tipos.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := tipos[i]
		tipos[i] = tipos[j]
		tipos[j] = tmp
	var lances: Array[String] = []
	for i in n:
		lances.append(tipos[i])
	var minutos: Array[int] = []
	for i in n:
		var ini := 6 + int(82.0 * i / n)
		var fim := 6 + int(82.0 * (i + 1) / n) - 4
		minutos.append(rng.randi_range(ini, maxi(ini, fim)))
	# gols do adversário em cada intervalo, nunca mais que o número de lances
	var p_gol := clampf((1.0 - chance) * 0.62, 0.08, 0.7)
	var deles: Array[int] = []
	var total := 0
	for i in n + 1:
		var g := 0
		if total < n and rng.randf() < p_gol:
			g = 1
		total += g
		deles.append(g)
	return {"lances": lances, "minutos": minutos, "gols_deles": deles}


static func gols_deles_total(p: Dictionary) -> int:
	var s := 0
	for g: int in p.get("gols_deles", []):
		s += g
	return s


# ------------------------------------------------------------------ chute

## Transforma o risco do dedo num chute. `pontos` é o caminho do dedo na tela,
## `duracao` quanto tempo ele levou e `distancia` quantos metros faltam até o gol.
## Devolve {} se não foi um chute (risco curto ou para baixo). Senão
## {"v": Vector3, "curva": float (aceleração de lado, m/s²), "altura": float}.
## - risco reto para cima vai no meio do gol (`base_ang` aponta para lá);
## - a direção do risco aponta o chute (risco para a esquerda, bola na esquerda);
## - o tamanho do risco dá a altura em que a bola chega no gol (risco longo, bola alta);
## - a velocidade do risco dá a força (bola rápida chega antes do goleiro);
## - risco curvo faz a bola sair para o lado da barriga e voltar (efeito).
static func chute_do_risco(pontos: PackedVector2Array, duracao: float, distancia: float, forca_extra: float = 0.0,
		base_ang: float = 0.0) -> Dictionary:
	if pontos.size() < 2:
		return {}
	var a := pontos[0]
	var b := pontos[pontos.size() - 1]
	var corda := b - a
	if corda.y > -50.0 or corda.length() < 80.0:
		return {}
	var direita := Vector2(-corda.y, corda.x).normalized()
	var barriga := 0.0
	for p in pontos:
		var dv := (p - a).dot(direita)
		if absf(dv) > absf(barriga):
			barriga = dv
	var s := clampf(barriga / corda.length(), -0.45, 0.45)
	if absf(s) < 0.04:
		s = 0.0
	var ang := clampf(base_ang + atan2(corda.x, -corda.y) * 0.8 + s * 0.9, -1.2, 1.2)
	var vel_px := corda.length() / maxf(0.06, duracao)
	var v := clampf(vel_px / 110.0, 14.0, 30.0) + forca_extra
	var altura := clampf(lerpf(0.2, 3.2, (corda.length() - 130.0) / 520.0), 0.1, 4.0)
	var vz := maxf(4.0, v * cos(ang))
	var t := maxf(0.25, distancia / vz)
	var vy := (altura - RAIO_BOLA + 0.5 * GRAVIDADE * t * t) / t
	return {"v": Vector3(sin(ang) * v, vy, cos(ang) * v), "curva": -s * 22.0, "altura": altura}


## Caminho da bola até cruzar a linha do gol (ou parar). Passo fixo, para ser igual
## no teste e no jogo. O último ponto é onde ela cruza z = GOL_Z, se cruzou.
static func trajetoria(origem: Vector3, v: Vector3, curva: float, dt: float = 1.0 / 60.0, max_t: float = 3.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	var p := origem
	var vel := v
	var t := 0.0
	out.append(p)
	while t < max_t:
		var antes := p
		vel.x += curva * dt
		vel.y -= GRAVIDADE * dt
		p += vel * dt
		if p.y < RAIO_BOLA:
			p.y = RAIO_BOLA
			vel.y = absf(vel.y) * 0.45
			vel.x *= 0.85
			vel.z *= 0.85
		t += dt
		if p.z >= GOL_Z and antes.z < GOL_Z:
			var k := (GOL_Z - antes.z) / maxf(0.0001, p.z - antes.z)
			out.append(antes.lerp(p, k))
			return out
		out.append(p)
		if vel.length() < 0.5:
			break
	return out


## Onde o chute terminou: "dentro" (entre as traves, embaixo do travessão),
## "trave", "por_cima", "fora" ou "curto" (não chegou no gol).
static func onde_parou(caminho: PackedVector3Array) -> String:
	if caminho.is_empty():
		return "curto"
	var p := caminho[caminho.size() - 1]
	if p.z < GOL_Z - 0.01:
		return "curto"
	var ax := absf(p.x)
	if ax < TRAVE_X - RAIO_BOLA and p.y < TRAVESSAO - RAIO_BOLA:
		return "dentro"
	if (ax >= TRAVE_X - RAIO_BOLA and ax <= TRAVE_X + RAIO_BOLA and p.y < TRAVESSAO + RAIO_BOLA) \
			or (absf(p.y - TRAVESSAO) <= RAIO_BOLA and ax < TRAVE_X + RAIO_BOLA):
		return "trave"
	if ax < TRAVE_X:
		return "por_cima"
	return "fora"


## Tempo até a bola cruzar a linha (dt fixo da trajetória).
static func tempo_ate_gol(caminho: PackedVector3Array, dt: float = 1.0 / 60.0) -> float:
	return maxf(0.0, (caminho.size() - 1) * dt)


## O goleiro pega? Ele sai de `goleiro_x`, reage depois de `reacao` s, anda a
## `velocidade` m/s (no máximo `mergulho` m) para onde a bola vai cruzar e alcança
## `alcance` m de lado (menos no alto e no ângulo). Bola rápida no canto entra.
static func goleiro_pega(cruza: Vector3, tempo: float, goleiro_x: float, velocidade: float = 4.8,
		reacao: float = 0.28, alcance: float = 1.25, mergulho: float = 2.4) -> bool:
	var anda := minf(mergulho, maxf(0.0, tempo - reacao) * velocidade)
	var falta := absf(cruza.x - goleiro_x)
	var alcance_real := alcance
	if cruza.y > 1.9:
		alcance_real -= 0.3           # no alto ele chega com a ponta dos dedos
	if absf(cruza.x) > TRAVE_X - 0.7 and cruza.y > 1.6:
		alcance_real -= 0.35          # no ângulo
	return falta <= anda + alcance_real


## A bola passa pela barreira? `barreira` = {"z", "x_min", "x_max", "altura"}.
static func barreira_bloqueia(caminho: PackedVector3Array, barreira: Dictionary) -> bool:
	if barreira.is_empty():
		return false
	var z := float(barreira["z"])
	for i in range(1, caminho.size()):
		var a := caminho[i - 1]
		var b := caminho[i]
		if a.z < z and b.z >= z:
			var k := (z - a.z) / maxf(0.0001, b.z - a.z)
			var p := a.lerp(b, k)
			return p.x >= float(barreira["x_min"]) and p.x <= float(barreira["x_max"]) and p.y <= float(barreira["altura"])
	return false


## Distância de um ponto (no chão) até o segmento do passe, para ver se a zaga corta.
static func distancia_ao_passe(p: Vector3, de: Vector3, ate: Vector3) -> float:
	var a := Vector2(de.x, de.z)
	var b := Vector2(ate.x, ate.z)
	var q := Vector2(p.x, p.z)
	var ab := b - a
	var k := clampf((q - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
	return q.distance_to(a + ab * k)


# ------------------------------------------------------------------ pênaltis

## 1 ganhamos, -1 perdemos, 0 segue. `nos` e `eles` são as cobranças (true = gol).
## Cobramos primeiro; `serie` cobranças cada, depois morte súbita.
static func penaltis(nos: Array, eles: Array, serie: int = 3) -> int:
	var gn := nos.count(true)
	var ge := eles.count(true)
	var kn := nos.size()
	var ke := eles.size()
	if kn <= serie and ke <= serie:
		if gn > ge + (serie - ke):
			return 1
		if ge > gn + (serie - kn):
			return -1
		return 0
	if kn == ke:
		if gn > ge:
			return 1
		if ge > gn:
			return -1
	return 0


## Para onde o adversário bate o pênalti: -1 esquerda, 0 meio, 1 direita (de quem defende olhando a tela).
static func canto_do_adversario(rng: RandomNumberGenerator) -> int:
	var r := rng.randf()
	if r < 0.42:
		return -1
	if r < 0.84:
		return 1
	return 0


## O pênalti deles: o goleiro (você) pulou para `pulo`. Devolve "gol", "defendeu" ou "fora".
static func penalti_deles(canto: int, pulo: int, rng: RandomNumberGenerator) -> String:
	if rng.randf() < 0.1:
		return "fora"
	if canto == pulo:
		return "defendeu" if rng.randf() < (0.82 if canto != 0 else 0.95) else "gol"
	return "gol"


# ------------------------------------------------------------------ simulado

## O racha simulado: placar e os lances que passam no telão, coerentes com `chance`.
## Devolve {"venceu", "nos", "eles", "penaltis": "" ou "3 x 2", "eventos": [{min, lado, tipo, quem}]}.
## lado: "nos" ou "eles". tipo: gol, gol_contra, amarelo, vermelho, trave, defesa.
static func simular(chance: float, nossos: Array[String], rng: RandomNumberGenerator) -> Dictionary:
	var venceu := rng.randf() < chance
	var empate := rng.randf() < 0.18
	var nos := 0
	var eles := 0
	var pen := ""
	if empate:
		nos = rng.randi_range(0, 3)
		eles = nos
		var a := rng.randi_range(2, 3)
		var b := rng.randi_range(maxi(0, a - 2), a - 1)
		pen = ("%d x %d" % [a, b]) if venceu else ("%d x %d" % [b, a])
	elif venceu:
		nos = rng.randi_range(1, 4)
		eles = rng.randi_range(0, nos - 1)
	else:
		eles = rng.randi_range(1, 4)
		nos = rng.randi_range(0, eles - 1)
	var ev: Array = []
	for i in nos:
		var contra := rng.randf() < 0.12
		ev.append({"min": rng.randi_range(2, 89), "lado": "nos", "tipo": "gol_contra" if contra else "gol",
			"quem": "" if contra or nossos.is_empty() else nossos[rng.randi() % nossos.size()]})
	for i in eles:
		ev.append({"min": rng.randi_range(2, 89), "lado": "eles", "tipo": "gol", "quem": ""})
	var extras := rng.randi_range(1, 3)
	for i in extras:
		var tipo := ["amarelo", "trave", "defesa", "amarelo", "vermelho"][rng.randi() % 5] as String
		var lado := "nos" if rng.randf() < 0.5 else "eles"
		var quem := ""
		if lado == "nos" and not nossos.is_empty() and tipo != "defesa":
			quem = nossos[rng.randi() % nossos.size()]
		ev.append({"min": rng.randi_range(2, 89), "lado": lado, "tipo": tipo, "quem": quem})
	ev.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["min"]) < int(y["min"]))
	return {"venceu": venceu, "nos": nos, "eles": eles, "penaltis": pen, "eventos": ev}
