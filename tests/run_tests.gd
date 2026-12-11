extends SceneTree
## Testes headless. Rodar na raiz do projeto:
##   godot --headless --path . -s res://tests/run_tests.gd
## Sai com código 1 se algum teste falhar (o workflow do Actions usa isso).

var _falhas := 0


func _initialize() -> void:
	_testar_jogadores()
	_testar_config()
	_testar_economia()
	_testar_upgrades()
	_testar_arte()
	_testar_save()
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


func _testar_economia() -> void:
	var d := {"custo_base": 15, "fator_custo": 1.15, "max": 3}
	_checar(Economia.custo(d, 0) == 15.0, "custo do nível 0 é o custo base")
	_checar(Economia.custo(d, 2) == roundf(15.0 * 1.15 * 1.15), "custo cresce pelo fator")
	_checar(Economia.no_maximo(d, 3) and not Economia.no_maximo(d, 2), "máximo do upgrade")
	_checar(Economia.tier_da_fusao(3, 3, 10) == 4, "dois tier 3 viram tier 4")
	_checar(Economia.tier_da_fusao(3, 4, 10) == -1, "tiers diferentes não juntam")
	_checar(Economia.tier_da_fusao(10, 10, 10) == -1, "o topo da Várzea não junta")
	_checar(Economia.producao([1, 1, 2], {1: 1.0, 2: 2.7}, 2.0) == 2.0 * 4.7, "produção soma o cachê e multiplica")
	_checar(Economia.ganho_offline(10.0, 100.0, 8.0, 0.5) == 500.0, "ganho offline usa a taxa")
	_checar(Economia.ganho_offline(1.0, 99999999.0, 8.0, 1.0) == 8.0 * 3600.0, "ganho offline tem teto de horas")
	_checar(Economia.milhar(48720.0) == "48.720", "milhar com ponto")
	_checar(Economia.curto(12400.0) == "12,4 mil", "número curto com sufixo")
	var p := Economia.placar(1240000.0)
	_checar(String(p["digitos"]) == "1,24" and String(p["sufixo"]) == "mi", "placar com sufixo")
	var defs := [{"id": "a", "efeito": {"tipo": "mult_cache", "fator": 2.0}}, {"id": "b", "efeito": {"tipo": "capacidade", "soma": 1}}]
	_checar(Economia.efeito(defs, {"a": 3}, "mult_cache", 1.0) == 8.0, "efeito com fator")
	_checar(Economia.efeito(defs, {"b": 2}, "capacidade", 12.0) == 14.0, "efeito com soma")


func _testar_upgrades() -> void:
	var ups: Array = _ler("res://data/upgrades.json").get("upgrades", [])
	_checar(ups.size() >= 5, "pelo menos 5 upgrades")
	var tipos := ["intervalo_spawn", "mult_cache", "mult_toque", "capacidade", "tier_spawn"]
	for u: Dictionary in ups:
		for campo: String in ["id", "icone", "nome", "descricao", "custo_base", "fator_custo", "max", "efeito"]:
			_checar(u.has(campo), "upgrade %s tem %s" % [u.get("id", "?"), campo])
		_checar(String((u["efeito"] as Dictionary).get("tipo", "")) in tipos, "upgrade %s tem efeito conhecido" % u.get("id", "?"))
		_checar(ResourceLoader.exists("res://art/varzea/upgrades/icone_%s.png" % u.get("icone", "")), "ícone do upgrade %s existe" % u.get("id", "?"))


func _testar_arte() -> void:
	var sprites := _ler("res://art/varzea/sprites.json")
	_checar(sprites.size() > 100, "manifesto de sprites carregado")
	for nome: String in ["fundo_1920", "fundo_2400", "kombi", "placar", "plaquinha", "tabua", "prancheta",
			"placa_estagio", "fita", "moeda_0", "bola", "cachorro", "bibi_0", "bibi_8", "upgrades/prancheta"]:
		_checar(sprites.has(nome) and ResourceLoader.exists("res://art/varzea/%s.png" % nome), "arte %s existe" % nome)
	var jogs: Array = _ler("res://data/players.json").get("jogadores", [])
	for j: Dictionary in jogs:
		if int(j["estagio"]) != 1:
			continue
		for pose: String in ["parado", "stand", "run", "run2", "juggle", "celebrate"]:
			for lado: String in ["d", "e"]:
				var nome := "jogadores/%s_%s_%s" % [j["id"], pose, lado]
				_checar(sprites.has(nome), "sprite %s existe" % nome)
		_checar(sprites.has("jogadores/%s_lifted_d" % j["id"]), "sprite de %s pego existe" % j["id"])


func _testar_save() -> void:
	var Est: GDScript = load("res://scripts/autoload/estado.gd")
	var a: Node = Est.new()
	a.moedas = 1234.5
	a.upgrades = {"toque": 3}
	var desc: Array[int] = [1, 2, 3]
	a.descobertos = desc
	a.campo = [{"tier": 2, "x": 300.0, "y": 900.0}]
	a.fusoes = 7
	var texto := JSON.stringify(a.serializar())
	var b: Node = Est.new()
	b.desserializar(Est.migrar(JSON.parse_string(texto)))
	_checar(is_equal_approx(float(b.moedas), 1234.5), "save guarda o cachê")
	_checar(int(b.upgrades.get("toque", 0)) == 3, "save guarda os upgrades")
	_checar(b.descobertos.size() == 3, "save guarda as descobertas")
	_checar(b.campo.size() == 1 and int(b.campo[0]["tier"]) == 2, "save guarda quem está em campo")
	_checar(int(b.fusoes) == 7, "save guarda as fusões")
	var velho: Dictionary = Est.migrar({"moedas": 10})
	_checar(int(velho.get("versao", 0)) == 1, "save antigo ganha versão")
	a.free()
	b.free()
