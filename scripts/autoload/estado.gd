extends Node
## Estado do jogador: cachê, upgrades, descobertas e quem está em campo.
## Salva em user://save.json a cada N segundos, ao pausar e ao sair.

signal moedas_mudaram(valor: float)
signal upgrades_mudaram
signal descoberta(tier: int)

const VERSAO_SAVE := 1
const ARQ_SAVE := "user://save.json"

var moedas: float = 0.0
var upgrades: Dictionary = {}          # id -> nível
var descobertos: Array[int] = [1]
var campo: Array = []                  # [{"tier": int, "x": float, "y": float}] (preenchido pela cena)
var spawn_progresso: float = 0.0
var toques_kombi: int = 0
var fusoes: int = 0
var salvo_em: int = 0
## Segundos fora do jogo no último carregamento (para o aviso de ganhos offline).
var segundos_fora: float = 0.0

## A cena principal entrega aqui uma função que devolve o campo atual, para salvar.
var coletar_campo: Callable


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# ------------------------------------------------------------------ economia

func ganhar(valor: float) -> void:
	if valor <= 0.0:
		return
	moedas += valor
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


func pode_comprar(id: String) -> bool:
	var d := GameData.upgrade(id)
	return not Economia.no_maximo(d, nivel(id)) and moedas >= custo_upgrade(id)


func comprar(id: String) -> bool:
	var d := GameData.upgrade(id)
	if d.is_empty() or Economia.no_maximo(d, nivel(id)):
		return false
	if not gastar(custo_upgrade(id)):
		return false
	upgrades[id] = nivel(id) + 1
	upgrades_mudaram.emit()
	salvar()
	return true


func quantos_da_pra_comprar() -> int:
	var n := 0
	for d: Dictionary in GameData.upgrades:
		if pode_comprar(String(d["id"])):
			n += 1
	return n


func efeito(tipo: String, base: float) -> float:
	return Economia.efeito(GameData.upgrades, upgrades, tipo, base)


func intervalo_spawn() -> float:
	return efeito("intervalo_spawn", float(GameData.bal("spawn_intervalo_s", 4.0)))


func capacidade() -> int:
	return int(efeito("capacidade", float(GameData.bal("capacidade_campo_inicial", 12))))


func mult_cache() -> float:
	return efeito("mult_cache", 1.0)


func mult_toque() -> float:
	return efeito("mult_toque", 1.0)


func tier_spawn() -> int:
	return mini(int(efeito("tier_spawn", 1.0)), GameData.tier_max_liberado())


func cache_do_tier(tier: int) -> float:
	return float(GameData.cache_por_tier.get(tier, 0.0)) * mult_cache()


func registrar_descoberta(tier: int) -> bool:
	if tier in descobertos:
		return false
	descobertos.append(tier)
	descobertos.sort()
	descoberta.emit(tier)
	return true


# ------------------------------------------------------------------ save

func serializar() -> Dictionary:
	if coletar_campo.is_valid():
		campo = coletar_campo.call()
	return {
		"versao": VERSAO_SAVE,
		"salvo_em": int(Time.get_unix_time_from_system()),
		"moedas": moedas,
		"upgrades": upgrades.duplicate(),
		"descobertos": descobertos.duplicate(),
		"campo": campo.duplicate(true),
		"spawn_progresso": spawn_progresso,
		"toques_kombi": toques_kombi,
		"fusoes": fusoes,
	}


## Aplica um save (já migrado). Não emite sinais: a cena lê o estado depois.
func desserializar(d: Dictionary) -> void:
	moedas = float(d.get("moedas", 0.0))
	upgrades = {}
	var ups: Dictionary = d.get("upgrades", {})
	for k: Variant in ups:
		upgrades[String(k)] = int(ups[k])
	descobertos = []
	for t: Variant in d.get("descobertos", [1]):
		descobertos.append(int(t))
	if descobertos.is_empty():
		descobertos = [1]
	campo = []
	for c: Variant in d.get("campo", []):
		var cd: Dictionary = c
		campo.append({"tier": int(cd.get("tier", 1)), "x": float(cd.get("x", 540)), "y": float(cd.get("y", 1000))})
	spawn_progresso = float(d.get("spawn_progresso", 0.0))
	toques_kombi = int(d.get("toques_kombi", 0))
	fusoes = int(d.get("fusoes", 0))
	salvo_em = int(d.get("salvo_em", 0))


## Migração de saves antigos para a versão atual. Hoje só existe a versão 1.
static func migrar(d: Dictionary) -> Dictionary:
	var v := int(d.get("versao", 0))
	if v < 1:
		# versão 0 (nunca publicada): sem campo "versao". Mantém o que der.
		d["versao"] = 1
	return d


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
	if not FileAccess.file_exists(ARQ_SAVE):
		novo_jogo()
		return false
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQ_SAVE))
	if not (dados is Dictionary):
		push_warning("Save ilegível, começando do zero")
		novo_jogo()
		return false
	desserializar(migrar(dados))
	if salvo_em > 0:
		segundos_fora = maxf(0.0, Time.get_unix_time_from_system() - salvo_em)
	return true


func novo_jogo() -> void:
	moedas = 0.0
	upgrades = {}
	descobertos = [1]
	campo = [{"tier": 1, "x": 380.0, "y": 1040.0}]
	spawn_progresso = float(GameData.bal("spawn_progresso_inicial", 0.6))
	toques_kombi = 0
	fusoes = 0
	salvo_em = 0


func apagar_save() -> void:
	if FileAccess.file_exists(ARQ_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ_SAVE))
	novo_jogo()
