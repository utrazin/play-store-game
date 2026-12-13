extends Node
## Estado do jogador: cachê, melhorias, descobertas, quem está em campo, Peneira,
## bolinhas de poder e troféus do racha.
## Salva em user://save.json a cada N segundos, ao pausar e ao sair.

signal moedas_mudaram(valor: float)
signal upgrades_mudaram
signal descoberta(tier: int)
signal poderes_mudaram
signal time_mudou
signal estagio_mudou
signal figurinhas_mudaram(valor: int)
signal skins_mudaram
signal opcoes_mudaram
signal entrosou(tier: int, mult: float)

const VERSAO_SAVE := 4
const ARQ_SAVE := "user://save.json"

var moedas: float = 0.0
## A segunda moeda: Figurinhas. Vêm de descobrir craque, conquistas e presentes; compram estilo e conforto.
var figurinhas: int = 0
var upgrades: Dictionary = {}          # id -> nível
var descobertos: Array[int] = [1]
## Todo craque já descoberto em qualquer temporada (o Almanaque não esquece).
var almanaque: Array[int] = [1]
## Temporada atual. A cada Temporada nova o cachê ganha um bônus que fica para sempre.
var temporada: int = 1
## A última descoberta deu figurinhas (era craque novo no Almanaque)?
var descoberta_rendeu := false
## Quem está em campo no estágio que está na tela, para salvar: [{"tier", "x", "y"}] e
## caixotes [{"tier", "x", "y", "caixote": true}]
var campo: Array = []
## Estágio na tela (1 Várzea, 2 Estádio...) e o maior já liberado.
var estagio: int = 1
var estagio_max: int = 1
## O campo de cada estágio que não está na tela ("1" -> [...]). Eles continuam rendendo.
var campos: Dictionary = {}
## Quem subiu para um mundo que estava com o campo cheio: "2" -> [tier, ...]. Entra quando abrir vaga.
var espera: Dictionary = {}
## Quem desceu da Kombi e espera no meio-fio da Várzea: [{"tier", "peneira", "sorte"}, ...].
var fila: Array = []
## Entrosamento: quantas vezes cada nível já foi juntado ("7" -> 12).
var juncoes: Dictionary = {}
## Contratações feitas de cada nível ("5" -> 2): cada uma encarece a próxima.
var contratados: Dictionary = {}
## Presente da semana, missões do dia, baú e conquistas (ver Retorno).
var retorno: Dictionary = Retorno.novo()
## Skins ganhas (o pacote do 7º dia do presente). O Vestiário da etapa 10 usa.
var skins: Array[String] = []
## Skin em uso por categoria do Vestiário ({"bola": "bola_laranja"}). Falta = a padrão.
var skins_usando: Dictionary = {}
## Notificações só se o jogador ligar (Opções, etapa 11). Desligadas por padrão.
var notificacoes: bool = false
## Opções da tela de Ajustes (sons, música, vibração, efeitos, jeito de escrever número, idioma).
var opcoes: Dictionary = opcoes_padrao()
## Todo cachê que já entrou (para as estatísticas).
var cache_total: float = 0.0
var spawn_progresso: float = 0.0
var toques_kombi: int = 0
var fusoes: int = 0
## Caixotes abertos desde o último caixote da Peneira.
var peneira: int = 0
## Barra da Peneira de cada mundo de cima ("2", "3", "4"): junções feitas lá desde a última.
var peneira_cima: Dictionary = {}
## Caixotes seguidos sem sorte (a garantia olha isso).
var sem_sorte: int = 0
var trofeus: int = 0
var rachas: int = 0
## Lances do racha novo: id da fase -> melhor número de estrelas (0 a 3).
var lances: Dictionary = {}
## Dia do desafio do racha que está em `lances["dia"]` (vira o dia, zera).
var dia_desafio: int = 0
## Racha novo (RachaJogo): convites guardados, Campeonato do Bairro, Torcida inflamada, placar geral.
var racha: Dictionary = RachaJogo.novo()
## Bolinhas de poder ativas: tipo -> segundos restantes.
var poderes: Dictionary = {}
## Saco embaralhado das bolinhas: sai uma de cada antes de repetir.
var saco_poder: Array[String] = []
var ultimo_poder: String = ""
var salvo_em: int = 0
## O time de várzea do jogador (MeuTime). `time_criado` fica false até ele passar pela tela do time.
var meu_time: Dictionary = MeuTime.padrao()
var time_criado := false
## Tutoriais que a pessoa já viu ("peneira", "racha"...).
var tutoriais: Dictionary = {}
## Segundos fora do jogo no último carregamento (para o aviso de ganhos offline).
var segundos_fora: float = 0.0
## O save era de uma versão antiga e o jogo recomeçou (para avisar uma vez).
var recomecou: bool = false

## A cena principal entrega aqui uma função que devolve o campo atual, para salvar.
var coletar_campo: Callable

## Relatório da jogatina (Ajustes > Relatório): tempo jogado, contadores e a linha do
## tempo dos últimos eventos. Fica só no aparelho; o jogador copia e cola onde quiser.
const MAX_EVENTOS := 400
var tempo_jogado: float = 0.0
var sessoes: int = 0
var contagem: Dictionary = {}
## [segundos jogados, nome, dados]
var eventos: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	tempo_jogado += delta


## Conta um evento e põe na linha do tempo do relatório.
func registrar_evento(nome: String, dados: Dictionary = {}) -> void:
	contar(nome)
	eventos.append([snappedf(tempo_jogado, 0.1), nome, dados])
	if eventos.size() > MAX_EVENTOS:
		eventos = eventos.slice(eventos.size() - MAX_EVENTOS)


## Só conta (para coisas que acontecem toda hora, como pegar moeda).
func contar(nome: String, n: int = 1) -> void:
	contagem[nome] = int(contagem.get(nome, 0)) + n


# ------------------------------------------------------------------ economia

func ganhar_figurinhas(n: int, motivo: String) -> void:
	if n <= 0:
		return
	figurinhas += n
	contar("figurinhas_" + motivo, n)
	figurinhas_mudaram.emit(figurinhas)


## Gasta figurinhas se tiver. Devolve false se não deu.
func gastar_figurinhas(n: int) -> bool:
	if n <= 0 or figurinhas < n:
		return false
	figurinhas -= n
	figurinhas_mudaram.emit(figurinhas)
	return true


static func opcoes_padrao() -> Dictionary:
	return {"sons": 3, "musica": 3, "vibrar": true, "efeitos": 2, "numeros": "curto", "idioma": "pt"}


## Opções salvas completadas e conferidas (save velho ou mexido).
static func limpar_opcoes(v: Variant) -> Dictionary:
	var r := opcoes_padrao()
	if not v is Dictionary:
		return r
	var d := v as Dictionary
	# sons e música: nível de 0 (desligado) a 3 (alto); save antigo guardava ligado/desligado
	for k in ["sons", "musica"]:
		if d.has(k):
			var v_k: Variant = d[k]
			if v_k is bool:
				r[k] = 3 if bool(v_k) else 0
			else:
				r[k] = clampi(int(v_k), 0, 3)
	if d.has("vibrar"):
		r["vibrar"] = bool(d["vibrar"])
	r["efeitos"] = clampi(int(d.get("efeitos", 2)), 0, 2)
	r["numeros"] = "cientifico" if String(d.get("numeros", "")) == "cientifico" else "curto"
	var idi := String(d.get("idioma", "pt"))
	r["idioma"] = idi if idi in ["pt", "en", "es"] else "pt"
	return r


## Muda uma opção e avisa quem depende dela (Juice, números, efeitos).
func mudar_opcao(chave: String, valor: Variant) -> void:
	opcoes[chave] = valor
	opcoes = limpar_opcoes(opcoes)
	opcoes_mudaram.emit()


## Compra uma skin do Vestiário com figurinhas e já passa a usar. Devolve o resultado de Skins.comprar.
func comprar_skin(id: String) -> Dictionary:
	var r := Skins.comprar(GameData.skins, skins, figurinhas, id)
	if not bool(r["ok"]):
		return r
	gastar_figurinhas(int(r["custo"]))
	skins.append(id)
	contar("skins_compradas")
	usar_skin(id)
	registrar_evento("skin", {"id": id, "custo": int(r["custo"])})
	return r


## Passa a usar uma skin que a pessoa tem. Devolve false se não tem.
func usar_skin(id: String) -> bool:
	var s := Skins.pegar(GameData.skins, id)
	if not Skins.tem(skins, s):
		return false
	skins_usando[String(s["cat"])] = id
	skins_mudaram.emit()
	return true


## A skin em uso numa categoria (sempre devolve uma, a padrão se nada foi escolhido).
func skin(cat: String) -> Dictionary:
	return Skins.usando(GameData.skins, skins, skins_usando, cat)


func ganhar(valor: float) -> void:
	if valor <= 0.0:
		return
	moedas += valor
	cache_total += valor
	moedas_mudaram.emit(moedas)


func gastar(valor: float) -> bool:
	if valor > moedas:
		return false
	moedas -= valor
	moedas_mudaram.emit(moedas)
	return true


func nivel(id: String) -> int:
	return int(upgrades.get(id, 0))


func custo_upgrade(id: String) -> float:
	return Economia.custo(GameData.upgrade(id), nivel(id))


func maior_descoberto() -> int:
	var m := 1
	for t in descobertos:
		m = maxi(m, t)
	return m


# ------------------------------------------------------------------ estágios

## Primeiro tier do estágio na tela (1 na Várzea, 11 no Estádio).
func base_estagio(e: int = -1) -> int:
	return GameData.estagio_faixa(estagio if e < 0 else e)[0]


func topo_estagio(e: int = -1) -> int:
	return GameData.estagio_faixa(estagio if e < 0 else e)[1]


## O maior boleiro já descoberto dentro do estágio (o primeiro do estágio, se nenhum).
func maior_no_estagio(e: int = -1) -> int:
	var f := GameData.estagio_faixa(estagio if e < 0 else e)
	var m := f[0]
	for t in descobertos:
		if t >= f[0] and t <= f[1]:
			m = maxi(m, t)
	return m


## Juntar dois do topo do estágio sobe o time para o próximo, se ele já está pronto.
func pode_subir() -> bool:
	return GameData.estagio_pronto(estagio + 1)


## Até que tier dá para juntar no estágio na tela (o topo +1 quando dá para subir).
func teto_fusao() -> int:
	return topo_estagio() + (1 if pode_subir() else 0)


## Guarda o campo da tela no estágio dele e põe o campo de `e` em `campo`.
func trocar_estagio(e: int) -> void:
	if coletar_campo.is_valid():
		campo = coletar_campo.call()
	campos[str(estagio)] = campo.duplicate(true)
	estagio = e
	estagio_max = maxi(estagio_max, e)
	campo = (campos.get(str(e), []) as Array).duplicate(true)
	campos.erase(str(e))
	estagio_mudou.emit()


## Manda um boleiro que subiu para o campo do mundo `e`, sem trocar de tela.
## Se o campo de lá está cheio, ele espera no vestiário e entra quando abrir vaga.
## Devolve true se já entrou em campo.
func mandar_para(e: int, tier: int) -> bool:
	var k := str(e)
	var lista: Array = campos.get(k, [])
	if lista.size() < capacidade():
		lista.append({"tier": tier, "x": randf_range(260.0, 820.0), "y": randf_range(900.0, 1250.0)})
		campos[k] = lista
		return true
	var esp: Array = espera.get(k, [])
	esp.append(tier)
	espera[k] = esp
	return false


## Tira da espera do mundo na tela quem cabe em campo. Devolve os tiers que entraram.
func puxar_espera(vagas: int) -> Array:
	var k := str(estagio)
	var esp: Array = espera.get(k, [])
	var entram: Array = []
	while vagas > 0 and not esp.is_empty():
		entram.append(int(esp.pop_front()))
		vagas -= 1
	if esp.is_empty():
		espera.erase(k)
	else:
		espera[k] = esp
	return entram


## Cachê por segundo de tudo: o estágio da tela e os outros.
func producao_total() -> float:
	var tiers: Array = []
	for c: Variant in campo:
		var cd: Dictionary = c
		if not bool(cd.get("caixote", false)):
			tiers.append(int(cd.get("tier", 1)))
	return Economia.producao(tiers, GameData.cache_por_tier, mult_cache()) + producao_fora()


## Fim de um lance do racha: guarda as estrelas e paga. Estrela nova dá figurinha;
## todo gol dá cachê (em segundos de produção), então vale jogar de novo.
func registrar_lance(id: String, estrelas: int) -> Dictionary:
	var antes := int(lances.get(id, 0))
	var novas := maxi(0, estrelas - antes)
	if estrelas > antes:
		lances[id] = estrelas
	var fig := novas * int(GameData.bal("lance_figurinhas_estrela", 2))
	var grana := 0.0
	if estrelas > 0:
		var seg := float(GameData.bal("lance_segundos_estrela", 40.0)) * estrelas
		grana = maxf(25.0 * estrelas, producao_total() * seg)
		ganhar(grana)
	if fig > 0:
		ganhar_figurinhas(fig, "racha")
	rachas += 1
	contar("lances")
	if estrelas > 0:
		contar("lances_gol")
	registrar_evento("lance", {"id": id, "estrelas": estrelas, "novas": novas})
	return {"novas": novas, "moedas": grana, "figurinhas": fig}


## O desafio de hoje: se o dia virou, as estrelas do desafio velho saem.
func conferir_desafio() -> void:
	var h := hoje()
	if dia_desafio != h:
		dia_desafio = h
		lances.erase("dia")


func estrelas_lances() -> int:
	var n := 0
	for k: Variant in lances:
		n += int(lances[k])
	return n


## Cachê por segundo dos estágios que não estão na tela (quem fica lá continua jogando).
func producao_fora() -> float:
	var tiers: Array = []
	for k: Variant in campos:
		if int(str(k)) == estagio:
			continue
		for c: Variant in campos[k]:
			var cd: Dictionary = c
			if not bool(cd.get("caixote", false)):
				tiers.append(int(cd.get("tier", 1)))
	return Economia.producao(tiers, GameData.cache_por_tier, mult_cache())


## O que falta para liberar a melhoria, em palavras. Vazio se já está liberada.
func requisito_pendente(id: String) -> String:
	var d := GameData.upgrade(id)
	var falta: Array[String] = []
	# degraus que pedem um nível descoberto (Kombi 6 s com o 1º nível 8, Fama 3 com o 12...)
	if d.has("req_nivel") and not Economia.no_maximo(d, nivel(id)):
		var reqs: Array = d["req_nivel"]
		var prox := nivel(id) + 1
		if prox < reqs.size() and int(reqs[prox]) > 1 and maior_descoberto() < int(reqs[prox]):
			falta.append(texto_chegar(int(reqs[prox])))
	for r: Variant in d.get("requisitos", []):
		var rd: Dictionary = r
		if rd.has("upgrade"):
			var outro := String(rd["upgrade"])
			if nivel(outro) < int(rd["nivel"]):
				falta.append("%s nível %d" % [String(GameData.upgrade(outro).get("nome", outro)), int(rd["nivel"])])
		elif rd.has("descoberto"):
			var t := int(rd["descoberto"])
			if maior_descoberto() < t:
				falta.append(texto_chegar(t))
	return " e ".join(falta)


## "chegar no Estádio" quando o nível é o primeiro de um mundo; senão "descobrir <craque>".
func texto_chegar(t: int) -> String:
	for e: Dictionary in GameData.estagios:
		var f := GameData.estagio_faixa(int(e["id"]))
		if f[0] == t and t > 1:
			return "chegar %s %s" % [GameData.preposicao(int(e["id"])), String(e["nome"])]
	return "descobrir %s" % GameData.nome_exibido(GameData.jogador_por_tier(t))


func liberado(id: String) -> bool:
	return requisito_pendente(id) == ""


func pode_comprar(id: String) -> bool:
	var d := GameData.upgrade(id)
	return not d.is_empty() and liberado(id) and not Economia.no_maximo(d, nivel(id)) and moedas >= custo_upgrade(id)


## Quantos níveis dá para comprar de uma vez (até `limite`), parando no degrau que pede mundo novo.
func quantos_comprar(id: String, limite: int, so_o_que_paga := true) -> int:
	var d := GameData.upgrade(id)
	if d.is_empty() or not liberado(id):
		return 0
	var n := Economia.quantos_cabem(d, nivel(id), moedas if so_o_que_paga else INF, limite)
	if d.has("req_nivel"):
		var reqs: Array = d["req_nivel"]
		var ok := 0
		while ok < n:
			var lv := nivel(id) + ok + 1
			if lv < reqs.size() and int(reqs[lv]) > 1 and maior_descoberto() < int(reqs[lv]):
				break
			ok += 1
		n = ok
	return n


## Compra `qtd` níveis seguidos (1 por padrão). Devolve quantos comprou.
func comprar(id: String, qtd: int = 1) -> bool:
	return comprar_varios(id, qtd) > 0


func comprar_varios(id: String, qtd: int) -> int:
	var n := quantos_comprar(id, qtd)
	if n <= 0:
		return 0
	var d := GameData.upgrade(id)
	if not gastar(Economia.custo_lote(d, nivel(id), n)):
		return 0
	upgrades[id] = nivel(id) + n
	upgrades_mudaram.emit()
	salvar()
	return n


func quantos_da_pra_comprar() -> int:
	var n := 0
	for d: Dictionary in GameData.upgrades:
		if pode_comprar(String(d["id"])):
			n += 1
	return n


# ------------------------------------------------------------------ efeitos

func efeito(tipo: String, base: float) -> float:
	return Economia.efeito(GameData.upgrades, upgrades, tipo, base)


func poder_ativo(tipo: String) -> bool:
	return float(poderes.get(tipo, 0.0)) > 0.0


## Intervalo da Kombi, com a melhoria e a bolinha de turbo.
func intervalo_spawn() -> float:
	var v := efeito("intervalo_spawn", float(GameData.bal("spawn_intervalo_s", 10.0)))
	if poder_ativo("turbo"):
		v /= float(GameData.poder("turbo").get("mult_spawn", 2.0))
	return v


## De que nível o moleque desce da Kombi (Fama do bairro: 1, 2, 3 ou 4).
func nivel_chegada() -> int:
	return maxi(1, int(efeito("nivel_chegada", 1.0)))


## Parte do cachê que rende com o jogo fechado (Caseiro do campo leva de 50% a 100%).
func taxa_offline() -> float:
	return minf(1.0, float(GameData.bal("offline_taxa", 0.5)) + float(GameData.bal("caseiro_taxa", 0.1)) * nivel("caseiro"))


func capacidade() -> int:
	return int(efeito("capacidade", float(GameData.bal("capacidade_campo_inicial", 10))))


## Quantos moleques cabem esperando no meio-fio (4 no começo, até 12 com melhoria).
func lugares_meio_fio() -> int:
	return clampi(int(efeito("meio_fio", float(GameData.bal("meio_fio_inicial", 4)))), 1, int(GameData.bal("meio_fio_max", 12)))


func meio_fio_cheio() -> bool:
	return fila.size() >= lugares_meio_fio()


## Enquanto o jogo estava fechado a Kombi continuou descendo moleque até lotar o meio-fio.
## Devolve quantos chegaram.
func chegadas_offline(segundos: float) -> int:
	var horas := horas_offline()
	var n := int(minf(segundos, horas * 3600.0) / maxf(0.3, intervalo_spawn()))
	n = mini(n, lugares_meio_fio() - fila.size())
	for i in maxi(0, n):
		fila.append(sortear_caixote())
	return maxi(0, n)


## Multiplicador do cachê: melhoria, troféus do racha e bolinha de cachê em dobro.
func mult_cache() -> float:
	var m := efeito("mult_cache", 1.0) * bonus_trofeus() * mult_festa() * mult_temporada()
	if torcida_falta() > 0:
		m *= float(GameData.racha("torcida_mult", 2.0))
	if poder_ativo("dobro"):
		m *= float(GameData.poder("dobro").get("mult_cache", 2.0))
	return m


## Segundos que faltam da Torcida inflamada (ganhou racha: cachê em dobro).
func torcida_falta() -> int:
	return RachaJogo.torcida_falta(racha, agora())


func bonus_trofeus() -> float:
	return 1.0 + float(GameData.racha("bonus_trofeu", 0.04)) * trofeus


func mult_toque() -> float:
	return efeito("mult_toque", 1.0)


func sorte() -> float:
	return efeito("sorte", float(GameData.bal("sorte_base", 0.03)))


func sorte_dupla() -> float:
	return efeito("sorte_dupla", 0.0)


func meta_peneira() -> int:
	return maxi(5, int(efeito("meta_peneira", float(GameData.bal("peneira_meta", 40)))))


func duracao_poder() -> float:
	return efeito("duracao_poder", float(GameData.bal("poder_dura_s", 15.0)))


func intervalo_poder() -> float:
	return efeito("intervalo_poder", float(GameData.bal("poder_intervalo_s", 60.0)))


## Segundos até o gandula pegar uma moeda do chão; -1 se não tem gandula.
func atraso_gandula() -> float:
	var n := nivel("gandula")
	if n <= 0:
		return -1.0
	var tabela: Array = GameData.bal("gandula_atraso_s", [6.0, 4.0, 2.0])
	return float(tabela[mini(n, tabela.size()) - 1])


## Segundos entre as juntadas do roupeiro; -1 se ainda não tem roupeiro.
func intervalo_roupeiro() -> float:
	var n := nivel("ima")
	if n <= 0:
		return -1.0
	return float(GameData.bal("ima_intervalo_s", 30.0)) * pow(float(GameData.bal("ima_fator", 0.8)), n - 1)


func horas_offline() -> float:
	return efeito("offline_horas", float(GameData.bal("offline_horas_base", 2)))


func cache_do_tier(tier: int) -> float:
	return float(GameData.cache_por_tier.get(tier, 0.0)) * mult_entrosa(tier) * mult_cache()


## Cachê base de cada nível já com o Entrosamento (o resto do multiplicador vem de mult_cache).
func tabela_cache() -> Dictionary:
	var t := {}
	for k: Variant in GameData.cache_por_tier:
		t[k] = float(GameData.cache_por_tier[k]) * mult_entrosa(int(k))
	return t


# ------------------------------------------------------------------ Entrosamento e Festa da subida

## Quantas vezes o nível `tier` já foi juntado.
func juncoes_de(tier: int) -> int:
	return int(juncoes.get(str(tier), 0))


## Cachê do nível x2 a cada marco de junções (10, 25, 50, 100, 200).
func mult_entrosa(tier: int) -> float:
	return Economia.mult_entrosa(juncoes_de(tier), GameData.bal("entrosa_marcos", [10, 25, 50, 100, 200]), float(GameData.bal("entrosa_fator", 2.0)))


## Próximo marco de Entrosamento do nível (-1 se já passou de todos).
func proximo_marco(tier: int) -> int:
	var n := juncoes_de(tier)
	for k: Variant in GameData.bal("entrosa_marcos", [10, 25, 50, 100, 200]):
		if n < int(k):
			return int(k)
	return -1


## Dois do nível `tier` viraram um: conta para o Entrosamento. Devolve true se bateu um marco.
func registrar_juncao(tier: int) -> bool:
	var antes := mult_entrosa(tier)
	juncoes[str(tier)] = juncoes_de(tier) + 1
	var depois := mult_entrosa(tier)
	if depois > antes:
		entrosou.emit(tier, depois)
		return true
	return false


## Quantos mundos de cima já foram alcançados (o primeiro nível de lá já foi descoberto).
func mundos_alcancados() -> int:
	var n := 0
	for e: Dictionary in GameData.estagios:
		var f := GameData.estagio_faixa(int(e["id"]))
		if f[0] > 1 and f[0] in descobertos:
			n += 1
	return n


## Festa da subida: cachê de tudo x4, para sempre, a cada mundo novo alcançado.
func mult_festa() -> float:
	return pow(float(GameData.bal("festa_mundo", 4.0)), mundos_alcancados())


# ------------------------------------------------------------------ motivos para voltar

## Horário de agora (a captura e os testes podem adiantar o relógio com `relogio_extra`).
var relogio_extra: int = 0


func agora() -> int:
	return int(Time.get_unix_time_from_system()) + relogio_extra


func hoje() -> int:
	return Retorno.dia_de(agora(), int(Time.get_time_zone_from_system().get("bias", 0)))


func presente_pronto() -> bool:
	return Retorno.presente_pronto(retorno, hoje())


## Abre o envelope do dia. `producao_s` é o cachê por segundo de agora (para os prêmios em cachê).
## Devolve {"tipo", "dia", "cache", "figurinhas", "skin"} ou vazio se já abriu hoje.
func abrir_presente(producao_s: float) -> Dictionary:
	var dados := GameData.retorno
	var p := Retorno.pegar_presente(dados, retorno, hoje())
	if p.is_empty():
		return {}
	var out := {"tipo": String(p.get("tipo", "")), "dia": int(p.get("dia", 1)), "cache": 0.0, "figurinhas": 0, "skin": ""}
	match out["tipo"]:
		"cache":
			out["cache"] = Retorno.premio_cache(float(p.get("minutos", 20)), producao_s, float(dados.get("cache_min_premio", 100)))
			ganhar(out["cache"])
		"figurinhas":
			out["figurinhas"] = int(p.get("qtd", 10))
			ganhar_figurinhas(out["figurinhas"], "presente")
		"pacote":
			out["figurinhas"] = int(p.get("qtd", 25))
			ganhar_figurinhas(out["figurinhas"], "presente")
			var sk := String(p.get("skin", ""))
			if sk != "" and not (sk in skins):
				skins.append(sk)
				out["skin"] = sk
	registrar_evento("presente", {"dia": out["dia"], "tipo": out["tipo"]})
	return out


## Missões que já fazem sentido: racha só depois do primeiro racha, contratar só com a loja aberta.
func missoes_liberadas() -> Array:
	var ids: Array = []
	for m: Variant in GameData.retorno.get("missoes", []):
		var md: Dictionary = m
		var precisa := String(md.get("precisa", ""))
		if precisa == "racha" and rachas == 0:
			continue
		if precisa == "peneira" and int(contagem.get("peneira", 0)) == 0:
			continue
		if precisa == "loja" and tiers_contrataveis(1).is_empty() and tiers_contrataveis(2).is_empty():
			continue
		ids.append(String(md["id"]))
	return ids


## As missões de hoje (sorteia na primeira olhada do dia).
func missoes() -> Array:
	Retorno.preparar_missoes(GameData.retorno, retorno, hoje(), contagem, missoes_liberadas())
	return retorno["missoes"]["lista"]


func pegar_missao(i: int) -> int:
	missoes()
	var n := Retorno.pegar_missao(GameData.retorno, retorno, i, contagem)
	ganhar_figurinhas(n, "missao")
	return n


func pegar_bonus_missoes() -> int:
	var n := Retorno.pegar_bonus(GameData.retorno, retorno)
	ganhar_figurinhas(n, "missao")
	return n


## Quantas coisas dá para resgatar nas missões agora (as prontas e o bônus).
func missoes_prontas() -> int:
	var n := 0
	for m: Dictionary in missoes():
		if Retorno.missao_pronta(m, contagem):
			n += 1
	if Retorno.bonus_pronto(retorno):
		n += 1
	return n


func bau_pronto() -> bool:
	return Retorno.bau_pronto(retorno, agora())


func bau_falta() -> int:
	return Retorno.bau_falta(retorno, agora())


## Abre o baú do vestiário: cachê de meia hora e às vezes figurinha. Vazio se ainda não dava.
func abrir_bau(producao_s: float) -> Dictionary:
	var dados := GameData.retorno
	if not Retorno.abrir_bau(retorno, agora(), float(dados.get("bau_horas", 4))):
		return {}
	var cache := Retorno.premio_cache(float(dados.get("bau_minutos_cache", 30)), producao_s, float(dados.get("cache_min_premio", 100)))
	ganhar(cache)
	var fig := 0
	if randf() < float(dados.get("bau_chance_figurinha", 0.3)):
		fig = int(dados.get("bau_figurinhas", 3))
		ganhar_figurinhas(fig, "bau")
	registrar_evento("bau", {"cache": cache, "figurinhas": fig})
	return {"cache": cache, "figurinhas": fig}


func conquistas_prontas() -> int:
	return Retorno.conquistas_prontas(GameData.retorno, retorno, contagem)


func resgatar_conquista(id: String) -> int:
	for c: Variant in GameData.retorno.get("conquistas", []):
		if String((c as Dictionary).get("id", "")) == id:
			var n := Retorno.resgatar_conquista(retorno, c, contagem)
			ganhar_figurinhas(n, "conquista")
			if n > 0:
				registrar_evento("conquista", {"id": id})
			return n
	return 0


## O que tem para pegar agora, para as bolinhas vermelhas das laterais.
func novidades() -> Dictionary:
	return {"presente": presente_pronto(), "missoes": missoes_prontas() > 0,
		"bau": bau_pronto(), "conquistas": conquistas_prontas() > 0}


# ------------------------------------------------------------------ contratação

## Níveis que dá para contratar no mundo `e`: do primeiro até 3 abaixo do melhor de lá.
## A loja da Várzea só abre depois da primeira subida.
func tiers_contrataveis(e: int = -1) -> Array:
	var m := estagio if e < 0 else e
	var f := GameData.estagio_faixa(m)
	if m == 1 and not (GameData.estagio_faixa(2)[0] in descobertos):
		return []
	var topo := maior_no_estagio(m) - int(GameData.bal("loja_distancia", 3))
	var r: Array = []
	for t in range(f[0], topo + 1):
		r.append(t)
	return r


func preco_contrato(t: int) -> float:
	var m := GameData.estagio_do_tier(t)
	var enc: Array = GameData.bal("loja_compra_mundo", [1.6, 1.4, 1.35, 1.3])
	return Economia.preco_contrato(t, int(contratados.get(str(t), 0)), float(GameData.bal("loja_preco_base", 40.0)),
		float(GameData.bal("loja_preco_fator", 2.5)), float(enc[clampi(m - 1, 0, enc.size() - 1)]))


## Paga e conta a contratação. Quem põe o boleiro em campo é o main.
func contratar(t: int) -> bool:
	if not (t in tiers_contrataveis(GameData.estagio_do_tier(t))):
		return false
	if not gastar(preco_contrato(t)):
		return false
	contratados[str(t)] = int(contratados.get(str(t), 0)) + 1
	return true


func registrar_descoberta(tier: int) -> bool:
	if tier in descobertos:
		return false
	descobertos.append(tier)
	descobertos.sort()
	var novo_no_almanaque := not (tier in almanaque)
	if novo_no_almanaque:
		almanaque.append(tier)
		almanaque.sort()
	# craque novo no álbum vale figurinha (o primeiro do jogo já vem de presente, sem prêmio);
	# na Temporada nova, quem já estava no Almanaque não paga de novo
	descoberta_rendeu = tier > 1 and novo_no_almanaque
	if descoberta_rendeu:
		ganhar_figurinhas(int(GameData.bal("figurinhas_por_craque", 5)), "craque")
	descoberta.emit(tier)
	return true


# ------------------------------------------------------------------ caixote e Peneira

## Sorteia o próximo caixote da Kombi.
## Devolve {"tier": int, "peneira": bool, "sorte": 0 (comum), 1 ou 2 (níveis acima)}.
func sortear_caixote() -> Dictionary:
	# a Kombi só desce na Várzea, então o sorteio é sempre de lá, esteja você onde estiver
	var maior := maior_no_estagio(1)
	var base := clampi(nivel_chegada(), base_estagio(1), maior)
	if peneira_cheia():
		peneira = 0
		var faixa: Array = GameData.bal("peneira_faixa", [5, 3])
		var t := Economia.tier_peneira(maior, randf(), int(faixa[0]), int(faixa[1]), GameData.bal("peneira_pesos", [0.5, 0.3, 0.2]), base)
		return {"tier": t, "peneira": true, "sorte": 0}
	var r := Economia.tier_caixote(maior, randf(), sorte(), sorte_dupla(), sem_sorte, int(GameData.bal("garantia_caixotes", 12)), base)
	sem_sorte = int(r[1])
	return {"tier": int(r[0]), "peneira": false, "sorte": int(r[0]) - base}


## Um caixote foi aberto: enche a barra da Peneira (o da Peneira não conta).
func abriu_caixote(era_peneira: bool) -> void:
	if not era_peneira:
		peneira = mini(peneira + 1, meta_peneira())


func peneira_cheia() -> bool:
	return peneira >= meta_peneira()


# ------------------------------------------------------------------ Peneira dos mundos de cima
# Lá em cima não chega moleque, então a barra enche com as junções feitas no mundo.
# Ela só começa a encher quando o mundo já tem alguém 2 níveis acima de quem chega,
# para o prêmio nunca ser o nível de chegada nem passar do seu melhor.

func meta_peneira_cima() -> int:
	return maxi(5, int(GameData.bal("peneira_cima_meta", 25)) - (meta_peneira_base() - meta_peneira()))


## Quanto o Olheiro de confiança tira da meta da Várzea (vale igual lá em cima).
func meta_peneira_base() -> int:
	return int(GameData.bal("peneira_meta", 40))


func peneira_cima_ativa(e: int = -1) -> bool:
	var m := estagio if e < 0 else e
	return m > 1 and maior_no_estagio(m) >= base_estagio(m) + 2


## Uma junção no mundo de cima atual. Devolve true quando a barra encheu.
func juntou_em_cima() -> bool:
	if not peneira_cima_ativa():
		return false
	var k := str(estagio)
	peneira_cima[k] = mini(int(peneira_cima.get(k, 0)) + 1, meta_peneira_cima())
	return int(peneira_cima[k]) >= meta_peneira_cima()


func zerar_peneira_cima() -> void:
	peneira_cima[str(estagio)] = 0


## A barra que aparece na placa: a da Várzea ou a do mundo em que você está.
func barra_peneira() -> Vector2i:
	if estagio <= 1:
		return Vector2i(peneira, meta_peneira())
	return Vector2i(int(peneira_cima.get(str(estagio), 0)), meta_peneira_cima())


## Os três prêmios da Peneira de um mundo: {"normal", "bom", "craque"} (níveis).
## Na Várzea, até 2 abaixo do melhor de lá. Em cima, 1, 2 e 3 acima de quem chega,
## sem passar de 1 abaixo do seu melhor no mundo.
func premios_peneira(mundo: int, cfg: Dictionary) -> Dictionary:
	if mundo <= 1:
		var maior := maior_no_estagio(1)
		var normal := clampi(nivel_chegada(), base_estagio(1), maior)
		var lim: Array = cfg.get("limiares", [10, 25])
		return {
			"normal": int(Embaixadinha.premio(0, normal, maior, cfg)["tier"]),
			"bom": int(Embaixadinha.premio(int(lim[0]), normal, maior, cfg)["tier"]),
			"craque": int(Embaixadinha.premio(int(lim[1]), normal, maior, cfg)["tier"]),
		}
	var base := base_estagio(mundo)
	var teto := maxi(base + 1, maior_no_estagio(mundo) - 1)
	var p := int(GameData.bal("peneira_cima_premio", 1))
	return {"normal": mini(base + p, teto), "bom": mini(base + p + 1, teto), "craque": mini(base + p + 2, teto)}


# ------------------------------------------------------------------ bolinhas de poder

## Próxima bolinha do saco. O saco tem uma de cada; quando acaba, embaralha de novo
## sem deixar a primeira do saco novo ser igual à última do anterior.
func proximo_poder() -> String:
	if saco_poder.is_empty():
		var tipos := GameData.tipos_de_poder()
		tipos.shuffle()
		if tipos.size() > 1 and tipos[tipos.size() - 1] == ultimo_poder:
			var t := tipos[0]
			tipos[0] = tipos[tipos.size() - 1]
			tipos[tipos.size() - 1] = t
		saco_poder = tipos
	ultimo_poder = saco_poder.pop_back()
	return ultimo_poder


func ativar_poder(tipo: String) -> void:
	poderes[tipo] = maxf(float(poderes.get(tipo, 0.0)), duracao_poder())
	poderes_mudaram.emit()


## Desconta o tempo das bolinhas ativas. Devolve true se alguma acabou agora.
func passar_poderes(delta: float) -> bool:
	var acabou := false
	for k: Variant in poderes.keys():
		var v := float(poderes[k]) - delta
		if v <= 0.0:
			poderes.erase(k)
			acabou = true
		else:
			poderes[k] = v
	if acabou:
		poderes_mudaram.emit()
	return acabou


# ------------------------------------------------------------------ save

func serializar() -> Dictionary:
	if coletar_campo.is_valid():
		campo = coletar_campo.call()
	return {
		"versao": VERSAO_SAVE,
		"salvo_em": int(Time.get_unix_time_from_system()),
		"moedas": moedas,
		"figurinhas": figurinhas,
		"upgrades": upgrades.duplicate(),
		"descobertos": descobertos.duplicate(),
		"almanaque": almanaque.duplicate(),
		"temporada": temporada,
		"campo": campo.duplicate(true),
		"estagio": estagio,
		"estagio_max": estagio_max,
		"campos": campos.duplicate(true),
		"espera": espera.duplicate(true),
		"fila": fila.duplicate(true),
		"juncoes": juncoes.duplicate(),
		"contratados": contratados.duplicate(),
		"retorno": retorno.duplicate(true),
		"skins": skins.duplicate(),
		"skins_usando": skins_usando.duplicate(),
		"racha": racha.duplicate(true),
		"notificacoes": notificacoes,
		"opcoes": opcoes.duplicate(),
		"cache_total": cache_total,
		"spawn_progresso": spawn_progresso,
		"toques_kombi": toques_kombi,
		"fusoes": fusoes,
		"peneira": peneira,
		"peneira_cima": peneira_cima.duplicate(),
		"sem_sorte": sem_sorte,
		"trofeus": trofeus,
		"rachas": rachas,
		"lances": lances.duplicate(),
		"dia_desafio": dia_desafio,
		"poderes": poderes.duplicate(),
		"saco_poder": saco_poder.duplicate(),
		"ultimo_poder": ultimo_poder,
		"meu_time": meu_time.duplicate(),
		"time_criado": time_criado,
		"tutoriais": tutoriais,
		"relatorio": {"tempo": tempo_jogado, "sessoes": sessoes, "contagem": contagem.duplicate(), "eventos": eventos.duplicate(true)},
	}


## Aplica um save (já migrado). Não emite sinais: a cena lê o estado depois.
func desserializar(d: Dictionary) -> void:
	moedas = float(d.get("moedas", 0.0))
	figurinhas = maxi(0, int(d.get("figurinhas", 0)))
	upgrades = {}
	var ups: Dictionary = d.get("upgrades", {})
	for k: Variant in ups:
		upgrades[String(k)] = int(ups[k])
	descobertos = []
	for t: Variant in d.get("descobertos", [1]):
		descobertos.append(int(t))
	if descobertos.is_empty():
		descobertos = [1]
	almanaque = []
	for t: Variant in d.get("almanaque", []):
		if not (int(t) in almanaque):
			almanaque.append(int(t))
	for t in descobertos:
		if not (t in almanaque):
			almanaque.append(t)
	almanaque.sort()
	temporada = maxi(1, int(d.get("temporada", 1)))
	estagio_max = maxi(1, int(d.get("estagio_max", 1)))
	estagio = clampi(int(d.get("estagio", 1)), 1, estagio_max)
	campo = _ler_campo(d.get("campo", []))
	campos = {}
	var cs: Variant = d.get("campos", {})
	if cs is Dictionary:
		for k: Variant in cs:
			if int(str(k)) != estagio:
				campos[str(int(str(k)))] = _ler_campo(cs[k])
	espera = {}
	var es: Variant = d.get("espera", {})
	if es is Dictionary:
		for k: Variant in es:
			var l: Array = []
			for t: Variant in es[k]:
				l.append(int(t))
			espera[str(int(str(k)))] = l
	fila = []
	var fl: Variant = d.get("fila", [])
	if fl is Array:
		for it: Variant in fl:
			if it is Dictionary:
				fila.append({"tier": maxi(1, int(it.get("tier", 1))), "peneira": bool(it.get("peneira", false)), "sorte": int(it.get("sorte", 0))})
	juncoes = _ler_contagem(d.get("juncoes", {}))
	contratados = _ler_contagem(d.get("contratados", {}))
	retorno = Retorno.limpar(d.get("retorno", {}))
	racha = RachaJogo.limpar(d.get("racha", {}))
	skins = []
	for sk: Variant in d.get("skins", []):
		if not (String(sk) in skins):
			skins.append(String(sk))
	skins_usando = Skins.limpar_uso(GameData.skins, skins, d.get("skins_usando", {}))
	notificacoes = bool(d.get("notificacoes", false))
	opcoes = limpar_opcoes(d.get("opcoes", {}))
	cache_total = float(d.get("cache_total", 0.0))
	spawn_progresso = float(d.get("spawn_progresso", 0.0))
	toques_kombi = int(d.get("toques_kombi", 0))
	fusoes = int(d.get("fusoes", 0))
	peneira = int(d.get("peneira", 0))
	peneira_cima = {}
	var pc: Variant = d.get("peneira_cima", {})
	if pc is Dictionary:
		for k: Variant in pc:
			peneira_cima[str(k)] = maxi(0, int(pc[k]))
	sem_sorte = int(d.get("sem_sorte", 0))
	trofeus = int(d.get("trofeus", 0))
	rachas = int(d.get("rachas", 0))
	lances = {}
	dia_desafio = int(d.get("dia_desafio", 0))
	var la: Variant = d.get("lances", {})
	if la is Dictionary:
		for k: Variant in la:
			lances[String(k)] = clampi(int(la[k]), 0, 3)
	poderes = {}
	var pw: Dictionary = d.get("poderes", {})
	for k: Variant in pw:
		poderes[String(k)] = float(pw[k])
	saco_poder = []
	for s: Variant in d.get("saco_poder", []):
		saco_poder.append(String(s))
	ultimo_poder = String(d.get("ultimo_poder", ""))
	salvo_em = int(d.get("salvo_em", 0))
	var mt: Variant = d.get("meu_time", {})
	meu_time = MeuTime.limpar(mt if mt is Dictionary else {})
	time_criado = bool(d.get("time_criado", false))
	var tu: Variant = d.get("tutoriais", {})
	tutoriais = (tu as Dictionary).duplicate() if tu is Dictionary else {}
	var rel: Dictionary = d.get("relatorio", {})
	tempo_jogado = float(rel.get("tempo", 0.0))
	sessoes = int(rel.get("sessoes", 0))
	contagem = {}
	var cont: Dictionary = rel.get("contagem", {})
	for k: Variant in cont:
		contagem[String(k)] = int(cont[k])
	eventos = []
	for e: Variant in rel.get("eventos", []):
		if e is Array and (e as Array).size() >= 2:
			var ea: Array = e
			eventos.append([float(ea[0]), String(ea[1]), ea[2] if ea.size() > 2 and ea[2] is Dictionary else {}])


func _ler_contagem(v: Variant) -> Dictionary:
	var r := {}
	if v is Dictionary:
		for k: Variant in v:
			r[str(int(str(k)))] = maxi(0, int(v[k]))
	return r


func _ler_campo(lista: Variant) -> Array:
	var out: Array = []
	if not (lista is Array):
		return out
	for c: Variant in lista:
		if not (c is Dictionary):
			continue
		var cd: Dictionary = c
		var item := {"tier": int(cd.get("tier", 1)), "x": float(cd.get("x", 540)), "y": float(cd.get("y", 1000))}
		if bool(cd.get("caixote", false)):
			item["caixote"] = true
			item["peneira"] = bool(cd.get("peneira", false))
			item["sorte"] = int(cd.get("sorte", 0))
		out.append(item)
	return out


## Migração de saves antigos. A versão 1 era a economia antiga (rodada 4), que
## estourava em minutos; ela não é aproveitada: devolve {} e o jogo recomeça.
## A versão 2 só tinha a Várzea: o campo dela vira o campo do estágio 1.
static func migrar(d: Dictionary) -> Dictionary:
	var v := int(d.get("versao", 0))
	# versão 4 (plano novo): 4 mundos com outras faixas de nível; o jogo de antes recomeça
	if v < 4:
		return {}
	if v < 3:
		var n := d.duplicate(true)
		n["versao"] = 3
		n["estagio"] = 1
		n["estagio_max"] = 1
		n["campos"] = {}
		return n
	return d


func viu_tutorial(nome: String) -> bool:
	return bool(tutoriais.get(nome, false))


func marcar_tutorial(nome: String) -> void:
	tutoriais[nome] = true
	registrar_evento("tutorial", {"qual": nome})


## Troca o time (nome, escudo, cores, camisa) e veste de novo os boleiros.
func definir_time(t: Dictionary) -> void:
	meu_time = MeuTime.limpar(t)
	time_criado = true
	registrar_evento("time", {"nome": meu_time["nome"], "padrao": meu_time["padrao"], "cores": "%s/%s" % [meu_time["cor1"], meu_time["cor2"]]})
	GameData.revestir()
	time_mudou.emit()


func salvar() -> void:
	var f := FileAccess.open(ARQ_SAVE, FileAccess.WRITE)
	if f == null:
		push_warning("Não consegui salvar: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(serializar()))
	f.close()


## Carrega o save. Devolve false se não havia save (jogo novo).
func carregar() -> bool:
	segundos_fora = 0.0
	recomecou = false
	if not FileAccess.file_exists(ARQ_SAVE):
		novo_jogo()
		return false
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQ_SAVE))
	if not (dados is Dictionary):
		push_warning("Save ilegível, começando do zero")
		novo_jogo()
		return false
	var migrado := migrar(dados)
	if migrado.is_empty():
		novo_jogo()
		recomecou = true
		return false
	desserializar(migrado)
	if salvo_em > 0:
		segundos_fora = maxf(0.0, Time.get_unix_time_from_system() - salvo_em)
	return true


func novo_jogo() -> void:
	moedas = 0.0
	lances = {}
	dia_desafio = 0
	figurinhas = 0
	upgrades = {}
	descobertos = [1]
	almanaque = [1]
	temporada = 1
	campo = [{"tier": 1, "x": 380.0, "y": 1040.0}]
	estagio = 1
	estagio_max = 1
	campos = {}
	espera = {}
	fila = []
	juncoes = {}
	contratados = {}
	retorno = Retorno.novo()
	racha = RachaJogo.novo()
	skins = []
	skins_usando = {}
	notificacoes = false
	opcoes = opcoes_padrao()
	cache_total = 0.0
	spawn_progresso = float(GameData.bal("spawn_progresso_inicial", 0.7))
	toques_kombi = 0
	fusoes = 0
	peneira = 0
	peneira_cima = {}
	sem_sorte = 0
	trofeus = 0
	rachas = 0
	poderes = {}
	saco_poder = []
	ultimo_poder = ""
	salvo_em = 0
	meu_time = MeuTime.padrao()
	time_criado = false
	tutoriais = {}
	tempo_jogado = 0.0
	sessoes = 0
	contagem = {}
	eventos = []


# ------------------------------------------------------------------ Temporada nova

## Bônus de cachê que cada Temporada nova soma para sempre (0,5 = +50%).
func bonus_temporada_por_vez() -> float:
	return float(GameData.bal("temporada_bonus", 0.5))


func mult_temporada() -> float:
	return 1.0 + bonus_temporada_por_vez() * float(temporada - 1)


## Craque visto em alguma temporada (o Almanaque mostra todos).
func conhece(tier: int) -> bool:
	return tier in almanaque or tier in descobertos


## A Temporada nova libera quando o último craque (o Rei) chega ao campo.
func pode_temporada_nova() -> bool:
	return GameData.jogadores.size() in descobertos


## Recomeça do terrão com o bônus permanente. Fica: figurinhas, skins, Almanaque,
## conquistas e recordes (contagem), troféus e rachas, o clube, opções, presente e
## missões (retorno), tutoriais e o relatório. Recomeça: cachê, melhorias, os quatro
## campos, Entrosamento, contratações, Peneira e bolinhas de poder.
func nova_temporada() -> void:
	for t in descobertos:
		if not (t in almanaque):
			almanaque.append(t)
	almanaque.sort()
	temporada += 1
	moedas = 0.0
	upgrades = {}
	descobertos = [1]
	campo = [{"tier": 1, "x": 380.0, "y": 1040.0}]
	estagio = 1
	estagio_max = 1
	campos = {}
	espera = {}
	fila = []
	juncoes = {}
	contratados = {}
	spawn_progresso = float(GameData.bal("spawn_progresso_inicial", 0.7))
	toques_kombi = 0
	peneira = 0
	peneira_cima = {}
	sem_sorte = 0
	poderes = {}
	saco_poder = []
	ultimo_poder = ""
	# o histórico e os troféus do racha ficam; convites e campeonato em andamento eram do mundo de antes
	racha["torcida_ate"] = 0
	racha["convites"] = []
	racha["campeonato"] = {}
	racha["t_convite"] = -1.0
	contar("temporadas")
	registrar_evento("temporada_nova", {"temporada": temporada})


func apagar_save() -> void:
	if FileAccess.file_exists(ARQ_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ_SAVE))
	novo_jogo()
