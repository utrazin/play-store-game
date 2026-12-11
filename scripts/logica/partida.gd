class_name Partida
extends RefCounted
## Regras do racha jogado (e do simulado). Sem nó nem desenho, para dar para testar.
##
## O mundo do lance é em metros: x para o lado (0 é o meio do gol), y a altura e
## z a distância andando para o gol (o gol fica em z = GOL_Z). A câmera muda conforme
## o lance (de lado e alta, atrás de quem chuta...) e projeta o mundo na tela com perspectiva.
##
## Regra do Enzo: o racha mostra os melhores momentos, 3 ou 4 lances. Quando tem
## pênalti (no máximo um), são 3 de ataque e o pênalti, a favor ou contra. O adversário
## marca entre um lance e outro, mas nunca mais gols do que lances: quem converte tudo
## no mínimo empata. Empate fica empate (não ganha o troféu).

const TIPOS: Array[String] = ["falta", "tabela", "escanteio", "contra"]
const GOL_Z := 35.0
const TRAVE_X := 3.66
const TRAVESSAO := 2.44
const GRAVIDADE := 9.8
const RAIO_BOLA := 0.11

# ------------------------------------------------------------------ câmera

## Câmera: fica em (x, h, z) e olha para frente girada `yaw` (radianos, positivo vira
## para a direita). `foco` é o zoom e `hz` é onde fica a linha do horizonte na tela
## (fração da altura): horizonte alto = câmera olhando mais para baixo.
static func camera(x: float = 0.0, foco: float = 2400.0) -> Dictionary:
	return {"x": x, "z": -14.0, "h": 6.0, "foco": foco, "yaw": 0.0, "hz": 0.2}


## Câmera parada em `pos` olhando para `olha` (no chão).
static func camera_em(pos: Vector3, olha: Vector3, foco: float, hz: float = 0.2) -> Dictionary:
	var d := olha - pos
	return {"x": pos.x, "z": pos.z, "h": pos.y, "foco": foco, "yaw": atan2(d.x, d.z), "hz": hz}


## As câmeras do racha mudam conforme o lance, como na TV:
## - "tv": alta e na diagonal, do lado esquerdo (ou "tv2", do direito);
## - "alta": bem alta atrás do ataque (contra-ataque);
## - "canto": do lado de onde sai o escanteio;
## - "chute": atrás de quem vai bater, baixa, com o gol grande na tela;
## - "goleiro": atrás do nosso gol, no pênalti deles.
## `pontos` é o que tem que aparecer (bola, boleiros, gol). Depois chame `enquadrar`.
static func camera_do_lance(estilo: String, bola: Vector3, pontos: PackedVector3Array) -> Dictionary:
	var cx := 0.0
	for p in pontos:
		cx += p.x
	cx /= maxf(1.0, pontos.size())
	var meio := Vector3(cx, 0.0, (bola.z + GOL_Z) * 0.5)
	match estilo:
		"tv":
			return camera_em(Vector3(cx - 16.0, 14.0, bola.z - 6.0), meio, 1500.0)
		"tv2":
			return camera_em(Vector3(cx + 16.0, 14.0, bola.z - 6.0), meio, 1500.0)
		"alta":
			return camera_em(Vector3(cx, 18.0, bola.z - 10.0), meio, 1500.0)
		"canto":
			var lado := -1.0 if bola.x < 0.0 else 1.0
			return camera_em(Vector3(bola.x + lado * 6.0, 8.0, bola.z - 4.0), Vector3(0.0, 0.0, GOL_Z - 2.0), 1500.0)
		"chute":
			var dir := Vector2(-bola.x, GOL_Z - bola.z)
			var dist := maxf(1.0, dir.length())
			var u := dir / dist
			var atras := minf(11.0, 5.0 + dist * 0.25)
			# um passo para o lado, para o batedor não tapar a bola nem o gol
			var lado_c := Vector2(u.y, -u.x) * 1.8
			return camera_em(Vector3(bola.x - u.x * atras + lado_c.x, 3.4 + dist * 0.07, bola.z - u.y * atras + lado_c.y), Vector3(0.0, 0.0, GOL_Z), 2400.0)
		"goleiro":
			# atrás do nosso gol, um pouco mais alta, para ver o batedor por cima do goleiro
			return camera_em(Vector3(0.0, 4.2, GOL_Z + 11.0), Vector3(0.0, 0.0, bola.z), 1800.0)
	return camera()


## Ajusta o zoom e o horizonte para que todos os `pontos` caibam em `caixa` (na tela),
## com a câmera centrada no meio de `area` (a tela toda, para guardar o horizonte como fração).
static func enquadrar(cam: Dictionary, pontos: PackedVector3Array, caixa: Rect2, area: Rect2, foco_max: float = 2600.0) -> Dictionary:
	var amax := 0.001
	var bmin := INF
	var bmax := -INF
	for p in pontos:
		var r := _rel(p, cam)
		var d := maxf(0.6, r.y)
		amax = maxf(amax, absf(r.x / d))
		var b := (float(cam["h"]) - p.y) / d
		bmin = minf(bmin, b)
		bmax = maxf(bmax, b)
	if bmin == INF:
		return cam
	var f := minf(foco_max, (caixa.size.x * 0.5) / amax)
	f = minf(f, caixa.size.y / maxf(0.001, bmax - bmin))
	var hz := caixa.get_center().y - f * (bmin + bmax) * 0.5
	var c := cam.duplicate()
	c["foco"] = f
	c["hz"] = (hz - area.position.y) / maxf(1.0, area.size.y)
	return c


## Meio caminho entre duas câmeras (para a câmera andar suave de uma para outra).
static func camera_misturar(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	if a.is_empty():
		return b
	var c := b.duplicate()
	for chave in ["x", "z", "h", "foco", "hz"]:
		c[chave] = lerpf(float(a.get(chave, 0.0)), float(b.get(chave, 0.0)), k)
	c["yaw"] = lerp_angle(float(a.get("yaw", 0.0)), float(b.get("yaw", 0.0)), k)
	return c


## Posição do ponto em relação à câmera: (para o lado, para frente).
static func _rel(p: Vector3, cam: Dictionary) -> Vector2:
	var yaw := float(cam.get("yaw", 0.0))
	var rx := p.x - float(cam["x"])
	var rz := p.z - float(cam["z"])
	var s := sin(yaw)
	var c := cos(yaw)
	return Vector2(rx * c - rz * s, rx * s + rz * c)


## Mundo -> tela. `centro` é o x da tela onde fica o meio da câmera; `horizonte` é o y da linha do horizonte.
static func projetar(p: Vector3, cam: Dictionary, centro: float, horizonte: float) -> Vector2:
	var r := _rel(p, cam)
	var d := maxf(0.6, r.y)
	var f := float(cam["foco"])
	return Vector2(centro + f * r.x / d, horizonte + f * (float(cam["h"]) - p.y) / d)


## Distância do ponto à câmera, para a frente (para ordenar o desenho e saber se aparece).
static func profundidade(p: Vector3, cam: Dictionary) -> float:
	return _rel(p, cam).y


## Quantos pixels vale um metro nesse ponto.
static func escala(p: Vector3, cam: Dictionary) -> float:
	return float(cam["foco"]) / maxf(0.6, profundidade(p, cam))


## Tela -> chão (y = 0). Para saber onde o dedo está apontando no gramado.
static func no_chao(s: Vector2, cam: Dictionary, centro: float, horizonte: float) -> Vector3:
	var f := float(cam["foco"])
	var dy := maxf(1.0, s.y - horizonte)
	var d := f * float(cam["h"]) / dy
	var lat := (s.x - centro) * d / f
	var yaw := float(cam.get("yaw", 0.0))
	return Vector3(float(cam["x"]) + lat * cos(yaw) + d * sin(yaw), 0.0, float(cam["z"]) - lat * sin(yaw) + d * cos(yaw))


## Tela -> ponto na linha do gol (z = GOL_Z): para onde o risco do dedo aponta no gol.
static func no_gol(s: Vector2, cam: Dictionary, centro: float, horizonte: float) -> Vector3:
	var f := float(cam["foco"])
	var yaw := float(cam.get("yaw", 0.0))
	var sn := sin(yaw)
	var cs := cos(yaw)
	var rz := GOL_Z - float(cam["z"])
	var u := s.x - centro
	var den := u * sn - f * cs
	var rx := -rz * (f * sn + u * cs) / (den if absf(den) > 0.001 else -0.001)
	var d := maxf(0.6, rx * sn + rz * cs)
	return Vector3(float(cam["x"]) + rx, float(cam["h"]) - (s.y - horizonte) * d / f, GOL_Z)


# ------------------------------------------------------------------ plano do racha

## Monta o racha: os melhores momentos. São 3 ou 4 lances de ataque; quando tem
## pênalti (no máximo um por racha), são 3 de ataque e mais o pênalti, a favor
## ("penalti" entra na lista de lances) ou contra ("penalti_deles" diz antes de qual
## lance ele acontece; o último índice é depois do último lance).
## "gols_deles" diz quantos gols o adversário faz antes de cada lance. `chance` é a
## chance de ganhar que a placa mostrava: quanto menor, mais o adversário marca.
## Regra do Enzo: o adversário nunca faz mais gols que o número de lances nossos.
## `penalti`: -1 sorteia, 0 sem pênalti, 1 a favor, 2 contra.
static func plano(chance: float, rng: RandomNumberGenerator, n_lances: int = 0, penalti: int = -1) -> Dictionary:
	var pen := penalti
	if pen < 0:
		pen = 0 if rng.randf() < 0.5 else (1 if rng.randf() < 0.5 else 2)
	var n := n_lances if n_lances > 0 else (3 if pen > 0 or rng.randf() < 0.5 else 4)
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
	if pen == 1:
		lances.insert(rng.randi_range(1, lances.size()), "penalti")
	var total_lances := lances.size()
	var minutos: Array[int] = []
	for i in total_lances:
		var ini := 6 + int(82.0 * i / total_lances)
		var fim := 6 + int(82.0 * (i + 1) / total_lances) - 4
		minutos.append(rng.randi_range(ini, maxi(ini, fim)))
	# gols do adversário em cada intervalo, nunca mais que o número de lances
	var p_gol := clampf((1.0 - chance) * 0.62, 0.08, 0.7)
	var deles: Array[int] = []
	var total := 0
	for i in total_lances + 1:
		var g := 0
		if total < total_lances and rng.randf() < p_gol:
			g = 1
		total += g
		deles.append(g)
	var pen_deles := -1
	if pen == 2:
		# o pênalti contra é uma das chances deles: se já ia sair gol num intervalo, é ali
		var com_gol: Array[int] = []
		for i in deles.size():
			if deles[i] > 0:
				com_gol.append(i)
		if com_gol.is_empty():
			pen_deles = rng.randi_range(0, total_lances)
			deles[pen_deles] = 1
		else:
			pen_deles = com_gol[rng.randi() % com_gol.size()]
	return {"lances": lances, "minutos": minutos, "gols_deles": deles, "penalti_deles": pen_deles}


static func gols_deles_total(p: Dictionary) -> int:
	var s := 0
	for g: int in p.get("gols_deles", []):
		s += g
	return s


# ------------------------------------------------------------------ chute

## Suaviza o risco do dedo: média móvel (tira a tremida) e `n` pontos espaçados por igual.
static func suavizar(pontos: PackedVector2Array, n: int = 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pontos.size() < 2:
		return pontos
	var m := PackedVector2Array()
	for i in pontos.size():
		var a := maxi(0, i - 2)
		var b := mini(pontos.size(), i + 3)
		var soma := Vector2.ZERO
		for j in range(a, b):
			soma += pontos[j]
		m.append(soma / float(b - a))
	m[0] = pontos[0]
	m[m.size() - 1] = pontos[pontos.size() - 1]
	var acum := PackedFloat32Array([0.0])
	for i in range(1, m.size()):
		acum.append(acum[i - 1] + m[i - 1].distance_to(m[i]))
	var total := acum[acum.size() - 1]
	var j := 0
	for k in n:
		var t := total * k / float(n - 1)
		while j < m.size() - 2 and acum[j + 1] < t:
			j += 1
		var seg := maxf(0.000001, acum[j + 1] - acum[j])
		out.append(m[j].lerp(m[j + 1], clampf((t - acum[j]) / seg, 0.0, 1.0)))
	return out


## O chute que segue o risco do dedo. O risco começa na bola e a bola vai para onde
## ele termina no gol (terminou antes do gol: bola rasteira na direção do risco).
## - risco que sobe por cima do gol e desce de volta: cavadinha (a bola faz o arco);
## - risco curvo para o lado: a bola faz a mesma curva;
## - risco rápido: bola forte (chega antes do goleiro).
## `erro` (metros) desvia o alvo, para o chute não ser perfeito.
## Devolve {} se não foi chute (risco curto ou para trás). Senão {"caminho", "alvo",
## "cavadinha" (metros a mais de altura), "curva" (-0.45 a 0.45), "rasteiro", "vel"}.
static func chute_do_desenho(pontos: PackedVector2Array, duracao: float, origem: Vector3, cam: Dictionary,
		centro: float, horizonte: float, forca_extra: float = 0.0, erro: Vector2 = Vector2.ZERO) -> Dictionary:
	if pontos.size() < 2:
		return {}
	var b := projetar(origem, cam, centro, horizonte)
	# a bola vai para onde o dedo terminou (o risco não é arrastado até a bola: quem
	# começa o risco no corpo do boleiro não perde a mira)
	var sp := suavizar(pontos)
	var e := sp[sp.size() - 1]
	var corda := e - b
	var cl := corda.length()
	var corda_risco := e - sp[0]
	var cr := maxf(1.0, corda_risco.length())
	var g := projetar(Vector3(0.0, 1.2, GOL_Z), cam, centro, horizonte)
	if cl < 80.0 or corda.dot(g - b) <= 0.0:
		return {}
	var alvo := no_gol(e, cam, centro, horizonte)
	var rasteiro := false
	if alvo.y < 0.2:
		rasteiro = true
		var k := 1.0
		while k < 8.0:
			alvo = no_gol(b + corda * k, cam, centro, horizonte)
			if alvo.y >= 0.25:
				break
			k += 0.05
		alvo.y = minf(alvo.y, 0.6)
	# mirou dentro do gol com folga: o erro do boleiro não tira a bola do gol
	# (o Enzo: "se ele jogar certinho, ele tem que conseguir acertar")
	var mirou_dentro := absf(alvo.x) < TRAVE_X - 0.2 and alvo.y < TRAVESSAO - 0.15
	alvo.x += erro.x
	alvo.y = maxf(RAIO_BOLA, alvo.y + erro.y)
	if mirou_dentro:
		alvo.x = clampf(alvo.x, -(TRAVE_X - 0.3), TRAVE_X - 0.3)
		alvo.y = clampf(alvo.y, RAIO_BOLA, TRAVESSAO - 0.25)
	# a barriga do risco: para o lado vira curva, para cima vira cavadinha
	var perp := Vector2(-corda_risco.y, corda_risco.x) / cr
	var lado := 0.0
	var topo := 0.0
	for p in sp:
		var v := (p - sp[0]).dot(perp)
		if absf(v) > absf(lado):
			lado = v
		topo = maxf(topo, e.y - p.y)
	var sl := clampf(lado / cr, -0.45, 0.45)
	if absf(sl) < 0.05:
		sl = 0.0
	var esc := escala(Vector3(0.0, 0.0, GOL_Z), cam)
	var cavadinha := minf(7.0, topo / esc * 2.0) if topo > 30.0 else 0.0
	var plano := Vector2(alvo.x - origem.x, alvo.z - origem.z)
	var dist := maxf(1.0, plano.length())
	var direita := Vector2(plano.y, -plano.x) / dist
	var lat := sl * dist * 0.3
	var meio := (origem + alvo) * 0.5
	var ctrl := Vector3(meio.x + direita.x * lat * 2.0, meio.y + cavadinha * 2.0 + dist * 0.012, meio.z + direita.y * lat * 2.0)
	var vel := clampf(cl / maxf(0.06, duracao) / 110.0, 12.0, 28.0) + forca_extra
	if cavadinha > 0.0:
		vel *= maxf(0.55, 1.0 - cavadinha * 0.07)
	if rasteiro:
		vel *= 0.85
	var n := maxi(6, int(dist / vel * 60.0))
	var caminho := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		caminho.append(origem * (1.0 - t) * (1.0 - t) + ctrl * 2.0 * (1.0 - t) * t + alvo * t * t)
	return {"caminho": caminho, "alvo": alvo, "cavadinha": cavadinha, "curva": sl, "rasteiro": rasteiro, "vel": vel}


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
## Regra pensada para um leigo entender jogando: o goleiro cobre o meio (uns 2 m para
## cada lado de onde está); no canto, longe dele, é gol.
static func goleiro_pega(cruza: Vector3, tempo: float, goleiro_x: float, velocidade: float = 4.8,
		reacao: float = 0.28, alcance: float = 0.85, mergulho: float = 1.3) -> bool:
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

## Para onde o adversário bate o pênalti: -1 esquerda, 0 meio, 1 direita (de quem defende olhando a tela).
static func canto_do_adversario(rng: RandomNumberGenerator) -> int:
	var r := rng.randf()
	if r < 0.42:
		return -1
	if r < 0.84:
		return 1
	return 0


## O pênalti deles: o goleiro (você) pulou para `pulo`. Devolve "gol", "defendeu" ou "fora".
## Pular no canto certo não garante: a chance de pegar é `pega` (sobe com a melhoria do
## goleiro). No geral dá uns 20% de defesa, como o Enzo pediu.
static func penalti_deles(canto: int, pulo: int, rng: RandomNumberGenerator, pega: float = 0.5) -> String:
	if rng.randf() < 0.06:
		return "fora"
	if canto == pulo:
		return "defendeu" if rng.randf() < clampf(pega + (0.1 if canto == 0 else 0.0), 0.0, 0.95) else "gol"
	return "defendeu" if rng.randf() < 0.03 else "gol"


## Chance de pegar quando pula no canto certo, com `nivel` da melhoria do goleiro.
static func pega_do_goleiro(nivel: int) -> float:
	return clampf(0.5 + 0.06 * nivel, 0.5, 0.85)


# ------------------------------------------------------------------ simulado

## O racha simulado: placar e os lances que passam no telão, coerentes com `chance`.
## Devolve {"venceu", "nos", "eles", "penaltis": "", "eventos": [{min, lado, tipo, quem}]}.
## Empate vai para os pênaltis (pedido do Enzo): 3 cobranças para cada lado e, se
## continuar empatado, alternadas até um errar. "penaltis" traz o placar da disputa
## ("4 x 3") e quem ganhou a disputa é quem leva o troféu.
## lado: "nos" ou "eles". tipo: gol, gol_contra, amarelo, vermelho, trave, defesa.
static func simular(chance: float, nossos: Array[String], rng: RandomNumberGenerator) -> Dictionary:
	var venceu := rng.randf() < chance
	var empate := rng.randf() < 0.22
	var nos := 0
	var eles := 0
	var pen := ""
	if empate:
		nos = rng.randi_range(0, 3)
		eles = nos
		var d := disputa_simulada(venceu, rng)
		pen = "%d x %d" % [int(d["nos"]), int(d["eles"])]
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


# ------------------------------------------------------------------ disputa de pênaltis

## A disputa acabou? `nos`/`eles` são os gols na disputa e `bat_nos`/`bat_eles` quantas
## cobranças cada lado já bateu. São `n` cobranças para cada lado (acaba antes se um
## não alcança mais o outro); depois, alternadas: acaba quando, com o mesmo número de
## cobranças, um fez e o outro não.
static func disputa_acabou(nos: int, eles: int, bat_nos: int, bat_eles: int, n: int = 3) -> bool:
	if bat_nos <= n and bat_eles <= n:
		if nos + (n - bat_nos) < eles or eles + (n - bat_eles) < nos:
			return true
		if bat_nos == n and bat_eles == n:
			return nos != eles
		return false
	return bat_nos == bat_eles and nos != eles


## Uma disputa inteira, sorteada, que termina com `venceu` (nós ganhamos ou não).
## Devolve {"nos", "eles", "cobrancas": [{"lado", "gol"}]}.
static func disputa_simulada(venceu: bool, rng: RandomNumberGenerator) -> Dictionary:
	for _tentativa in 60:
		var nos := 0
		var eles := 0
		var bn := 0
		var be := 0
		var cob: Array = []
		while not disputa_acabou(nos, eles, bn, be) and bn < 20:
			var gol_n := rng.randf() < 0.75
			bn += 1
			nos += 1 if gol_n else 0
			cob.append({"lado": "nos", "gol": gol_n})
			if disputa_acabou(nos, eles, bn, be):
				break
			var gol_e := rng.randf() < 0.75
			be += 1
			eles += 1 if gol_e else 0
			cob.append({"lado": "eles", "gol": gol_e})
		if (nos > eles) == venceu and nos != eles:
			return {"nos": nos, "eles": eles, "cobrancas": cob}
	return {"nos": 3 if venceu else 2, "eles": 2 if venceu else 3, "cobrancas": []}
