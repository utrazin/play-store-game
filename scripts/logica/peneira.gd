class_name Peneira
extends RefCounted
## Regras do teste da Peneira (o skill check). Sem nó nem desenho, para dar para testar.
##
## O Seu Zé monta uma escada de boleiros: embaixo um fraco, em cima o melhor que você
## já tem (nunca melhor que ele). Cada vez que você para o ponteiro no verde, sobe um
## degrau; a faixa verde encolhe e o ponteiro acelera. Errou, leva o degrau em que está.


## A escada, do mais fraco ao teto. Os degraus do meio são sorteados entre os níveis
## abaixo do teto, então a escada muda a cada Peneira (não é sempre a mesma sequência).
## `base` é o primeiro tier do estágio: a escada nunca desce para o estágio de baixo.
static func escada(maior: int, rng: RandomNumberGenerator, degraus: int = 5, alcance: int = 7, base: int = 1) -> Array[int]:
	var topo := maxi(base, maior)
	var piso := maxi(base, topo - maxi(1, alcance))
	var sorteio: Array[int] = []
	for t in range(piso, topo):
		sorteio.append(t)
	for i in range(sorteio.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := sorteio[i]
		sorteio[i] = sorteio[j]
		sorteio[j] = tmp
	var e: Array[int] = []
	for i in mini(maxi(0, degraus - 1), sorteio.size()):
		e.append(sorteio[i])
	e.sort()
	e.append(topo)
	return e


## Tamanho da faixa verde, em graus, depois de `acertos` acertos. `calma` é o nível
## da melhoria "Cronômetro calmo": cada nível deixa o verde 8% maior.
static func zona_graus(acertos: int, cfg: Dictionary, calma: int = 0) -> float:
	var g := float(cfg.get("zona_graus", 64.0)) * pow(float(cfg.get("zona_fator", 0.74)), acertos)
	return maxf(float(cfg.get("zona_min", 14.0)), g) * (1.0 + 0.08 * calma)


## Quanto tempo o ponteiro leva para dar uma volta, depois de `acertos` acertos.
## Cada nível do "Cronômetro calmo" deixa a volta 7% mais lenta.
static func volta_s(acertos: int, cfg: Dictionary, calma: int = 0) -> float:
	var s := float(cfg.get("volta_s", 1.7)) * pow(float(cfg.get("volta_fator", 0.84)), acertos)
	return maxf(float(cfg.get("volta_min", 0.55)), s) * (1.0 + 0.07 * calma)


## Onde a faixa começa (graus a partir do topo, no sentido do ponteiro). Sempre longe
## do começo da volta, para dar tempo de reagir, e cabendo inteira antes de fechar a volta.
static func zona_inicio(tamanho: float, r: float) -> float:
	var de := 110.0
	var ate := maxf(de, 345.0 - tamanho)
	return lerpf(de, ate, clampf(r, 0.0, 1.0))


## O ponteiro (em graus, 0 no topo) está dentro da faixa? Uma folga pequena perdoa
## o atraso do toque na tela.
static func acertou(ponteiro: float, inicio: float, tamanho: float, folga: float = 3.0) -> bool:
	return ponteiro >= inicio - folga and ponteiro <= inicio + tamanho + folga


## O prêmio de quem parou depois de `acertos` acertos.
static func premio(e: Array[int], acertos: int) -> int:
	if e.is_empty():
		return 1
	return e[clampi(acertos, 0, e.size() - 1)]
