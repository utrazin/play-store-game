extends Node
## Carrega os dados do jogo a partir de data/*.json.
## Os dados ficam fora do código para serem ajustados sem mexer em script.

const ARQ_JOGADORES := "res://data/players.json"
const ARQ_CONFIG := "res://data/config.json"
const ARQ_BALANCO := "res://data/balance.json"

var jogadores: Array[Dictionary] = []
var config: Dictionary = {}
var balanco: Dictionary = {}


func _ready() -> void:
	carregar()


func carregar() -> void:
	config = _ler_json(ARQ_CONFIG)
	balanco = _ler_json(ARQ_BALANCO)
	jogadores.clear()
	var dados: Dictionary = _ler_json(ARQ_JOGADORES)
	for j: Variant in dados.get("jogadores", []):
		jogadores.append(j as Dictionary)
	jogadores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tier"]) < int(b["tier"]))


func nome_exibido(jogador: Dictionary) -> String:
	if bool(config.get("USAR_NOMES_REAIS", false)):
		return String(jogador["nome_real"])
	return String(jogador["nome_parodia"])


func jogador_por_tier(tier: int) -> Dictionary:
	for j: Dictionary in jogadores:
		if int(j["tier"]) == tier:
			return j
	return {}


func _ler_json(caminho: String) -> Dictionary:
	var texto := FileAccess.get_file_as_string(caminho)
	if texto.is_empty():
		push_error("Não consegui ler %s" % caminho)
		return {}
	var resultado: Variant = JSON.parse_string(texto)
	if resultado is Dictionary:
		return resultado
	push_error("JSON inválido em %s" % caminho)
	return {}
