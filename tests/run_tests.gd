extends SceneTree
## Testes headless. Rodar na raiz do projeto:
##   godot --headless --path . -s res://tests/run_tests.gd
## Sai com código 1 se algum teste falhar (o workflow do Actions usa isso).

var _falhas := 0


func _initialize() -> void:
	_testar_jogadores()
	_testar_config()
	if _falhas == 0:
		print("OK: todos os testes passaram")
	else:
		printerr("FALHOU: %d teste(s)" % _falhas)
	quit(1 if _falhas > 0 else 0)


func _checar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		_falhas += 1
		printerr("  x " + mensagem)


func _ler(caminho: String) -> Dictionary:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	_checar(dados is Dictionary, "JSON válido em " + caminho)
	return dados if dados is Dictionary else {}


func _testar_jogadores() -> void:
	var jogs: Array = _ler("res://data/players.json").get("jogadores", [])
	_checar(jogs.size() == 30, "são 30 jogadores (achei %d)" % jogs.size())
	var tiers := {}
	var ovr_anterior := 0
	jogs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tier"]) < int(b["tier"]))
	for j: Dictionary in jogs:
		var t := int(j["tier"])
		tiers[t] = true
		for campo: String in ["id", "estagio", "nome_real", "nome_parodia", "posicao", "nacionalidade", "ovr", "stats", "fontes", "frase_figurinha", "cache_base", "paleta"]:
			_checar(j.has(campo), "%s tem o campo %s" % [j.get("id", "?"), campo])
		_checar(int(j["estagio"]) == int((t - 1) / 10) + 1, "%s está no estágio certo" % j["id"])
		_checar(int(j["ovr"]) > ovr_anterior, "OVR de %s sobe em relação ao anterior" % j["id"])
		ovr_anterior = int(j["ovr"])
	_checar(tiers.size() == 30, "tiers de 1 a 30 sem repetir")
	if jogs.size() == 30:
		_checar(String(jogs[0]["id"]) == "leo_pele", "Léo Pelé é o tier 1")
		_checar(String(jogs[29]["id"]) == "pele", "Pelé é o tier 30")


func _testar_config() -> void:
	var cfg := _ler("res://data/config.json")
	_checar(cfg.has("USAR_NOMES_REAIS"), "config tem USAR_NOMES_REAIS")
