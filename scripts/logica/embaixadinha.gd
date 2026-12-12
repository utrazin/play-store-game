class_name Embaixadinha
extends RefCounted
## Regras da Peneira de embaixadinha (etapa 7). Sem nó nem desenho, para testar.
##
## A bola cai e um anel em volta dela fecha. Tocar quando o anel encosta na bola é
## "perfeito", perto disso é "ok", fora disso a bola cai. A janela começa larga e aperta
## a cada 5 toques, e a bola cai mais rápido. A cada 10 toques vem um truque com gesto
## próprio (letra: arrastar para cima; carretilha: dois toques rápidos), que vale mais.
## `calma` é o nível da melhoria "Bola murchinha": janela 8% maior e queda 7% mais lenta por nível.


## Quanto tempo a bola leva para cair do alto até o pé, depois de `toques` toques.
static func queda_s(toques: int, cfg: Dictionary, calma: int = 0) -> float:
	var degrau := floori(toques / 5.0)
	var s := float(cfg.get("queda_s", 1.05)) * pow(float(cfg.get("queda_fator", 0.93)), degrau)
	return maxf(float(cfg.get("queda_min", 0.5)), s) * (1.0 + 0.07 * calma)


## Janela de acerto, em segundos para cada lado do contato: {"ok", "perfeito"}.
static func janela(toques: int, cfg: Dictionary, calma: int = 0) -> Dictionary:
	var degrau := floori(toques / 5.0)
	var f := pow(float(cfg.get("janela_fator", 0.86)), degrau)
	var extra := 1.0 + 0.08 * calma
	var ok := maxf(float(cfg.get("janela_ok_min", 0.07)), float(cfg.get("janela_ok_s", 0.2)) * f) * extra
	var perf := maxf(float(cfg.get("janela_perfeito_min", 0.03)), float(cfg.get("janela_perfeito_s", 0.07)) * f) * extra
	return {"ok": ok, "perfeito": minf(perf, ok)}


## Julga um toque `erro` segundos longe do contato (negativo: cedo; positivo: tarde).
## Devolve "perfeito", "ok" ou "erro".
static func julgar(erro: float, jan: Dictionary) -> String:
	var e := absf(erro)
	if e <= float(jan["perfeito"]):
		return "perfeito"
	if e <= float(jan["ok"]):
		return "ok"
	return "erro"


## Raio do anel (de `raio_ini` até o raio da bola) conforme a bola cai: `frac` vai de 0 no
## alto até 1 no contato. Depois do contato o anel fica do tamanho da bola.
static func raio_anel(frac: float, raio_bola: float, raio_ini: float) -> float:
	return lerpf(raio_ini, raio_bola, clampf(frac, 0.0, 1.0))


## O próximo toque (o de número `toques + 1`) é de truque?
static func vem_truque(toques_feitos: int, cfg: Dictionary) -> bool:
	var cada := int(cfg.get("truque_cada", 10))
	return cada > 0 and (toques_feitos + 1) % cada == 0


## Qual truque: letra e carretilha se revezam (10 letra, 20 carretilha, 30 letra...).
static func qual_truque(toques_feitos: int, cfg: Dictionary) -> String:
	var cada := maxi(1, int(cfg.get("truque_cada", 10)))
	return "letra" if floori((toques_feitos + 1) / float(cada)) % 2 == 1 else "carretilha"


## Nível de quem passou na Peneira com `toques` embaixadinhas.
## `normal` é o nível que a Kombi traz hoje; `melhor` é o melhor da Várzea.
## Até o 1º limiar leva um moleque normal; até o 2º, um bom de bola; dali pra cima, o craque
## (2 níveis abaixo do melhor). Nunca traz o melhor nem acima dele, e nunca menos que o normal.
static func premio(toques: int, normal: int, melhor: int, cfg: Dictionary) -> Dictionary:
	var lim: Array = cfg.get("limiares", [10, 25])
	var teto := maxi(normal, melhor - 1)
	var craque := clampi(maxi(melhor - 2, normal + 1), normal, teto)
	var bom := clampi(maxi(melhor - 3, normal + 1), normal, craque)
	if toques >= int(lim[1]):
		return {"tier": craque, "faixa": "craque"}
	if toques >= int(lim[0]):
		return {"tier": bom, "faixa": "bom"}
	return {"tier": normal, "faixa": "normal"}
