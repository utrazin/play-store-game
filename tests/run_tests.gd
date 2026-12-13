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
	_testar_caixote()
	_testar_poderes()
	_testar_relatorio()
	_testar_rumo()
	_testar_peneira()
	_testar_embaixadinha()
	_testar_racha_jogo()
	_testar_skins()
	_testar_loja()
	_testar_mixagem()
	_testar_time()
	_testar_cachorro()
	_testar_estagios()
	_testar_retorno()
	_testar_mundos_de_cima()
	_testar_lance()
	_testar_peneira_lance()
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
	var faixas: Array = _ler("res://data/stages.json").get("estagios", [])
	for j: Dictionary in jogs:
		var t := int(j["tier"])
		tiers[t] = true
		for campo: String in ["id", "estagio", "nome_real", "nome_parodia", "posicao", "nacionalidade", "ovr", "stats", "fontes", "frase_figurinha", "cache_base", "paleta"]:
			_checar(j.has(campo), "%s tem o campo %s" % [j.get("id", "?"), campo])
		var certo := 0
		for e: Dictionary in faixas:
			if t >= int(e["tiers"][0]) and t <= int(e["tiers"][1]):
				certo = int(e["id"])
		_checar(int(j["estagio"]) == certo, "%s está no estágio certo" % j["id"])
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
	# o placar só reaproveita as plaquinhas quando ponto e vírgula ficam no mesmo lugar
	_checar(Economia.forma_placar("11,2|mi") != Economia.forma_placar("1,24|mi"), "placar remonta quando a vírgula muda de lugar")
	_checar(Economia.forma_placar("1,24|mi") == Economia.forma_placar("9,87|mi"), "placar só troca os números quando a forma é a mesma")
	_checar(String(Economia.placar(11230000.0)["digitos"]) == "11,2" and String(Economia.placar(11230000.0)["sufixo"]) == "mi", "11,23 milhões aparece como 11,2 mi")
	_checar(Economia.curto(1234567.0) == "1,23 mi" and Economia.curto(12345.0) == "12,3 mil", "número curto com vírgula e sufixo certo")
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
	_checar(Economia.chance_racha(9, 7, 0.5, 0.1, 0.1, 0.95) == 0.7, "chance do racha sobe com a força")
	_checar(Economia.chance_racha(30, 7, 0.5, 0.1, 0.1, 0.95) == 0.95, "chance do racha tem teto")
	_checar(Economia.chance_racha(0, 20, 0.5, 0.1, 0.1, 0.95) == 0.1, "chance do racha tem piso")
	_checar(Economia.porcento(0.62) == "62%", "porcentagem para mostrar")
	# plano novo: degraus com tabela de preço, sem teto, lote e Máx
	var k := {"custos": [0, 450, 7500, 180000], "efeito": {"tipo": "intervalo_spawn", "tabela": [10, 9, 8, 7]}}
	_checar(Economia.custo(k, 0) == 450.0 and Economia.custo(k, 2) == 180000.0, "degrau da Kombi usa a tabela de preço")
	_checar(Economia.maximo(k) == 3 and Economia.no_maximo(k, 3), "Kombi para no último degrau")
	_checar(Economia.efeito([{"id": "k", "efeito": k["efeito"]}], {"k": 2}, "intervalo_spawn", 10.0) == 8.0, "efeito de tabela troca o valor")
	var sem := {"custo_base": 40, "fator_custo": 2.2}
	_checar(Economia.maximo(sem) >= 10000 and not Economia.no_maximo(sem, 500), "Vaquinha não tem teto")
	_checar(is_equal_approx(Economia.custo_lote(sem, 0, 3), 40.0 + 88.0 + roundf(40.0 * 2.2 * 2.2)), "lote soma os preços")
	_checar(Economia.quantos_cabem(sem, 0, 128.0, 99) == 2, "Máx compra só o que o dinheiro paga")
	_checar(Economia.quantos_cabem(sem, 0, 1e30, 10) == 10, "lote respeita o limite")
	_checar(Economia.mult_entrosa(9, [10, 25, 50], 2.0) == 1.0 and Economia.mult_entrosa(25, [10, 25, 50], 2.0) == 4.0, "Entrosamento dobra a cada marco")
	_checar(Economia.preco_contrato(3, 1, 40.0, 2.5, 1.6) > Economia.preco_contrato(3, 0, 40.0, 2.5, 1.6), "cada contratado encarece o próximo")


func _testar_upgrades() -> void:
	var ups: Array = _ler("res://data/upgrades.json").get("upgrades", [])
	_checar(ups.size() >= 5, "pelo menos 5 upgrades")
	var tipos := ["intervalo_spawn", "sorte", "meta_peneira", "sorte_dupla", "mult_cache", "mult_toque",
		"duracao_poder", "intervalo_poder", "capacidade", "gandula", "ima", "offline_horas", "minijogo",
		"meio_fio", "nivel_chegada", "porteiro"]
	var ramos: Array = _ler("res://data/upgrades.json").get("ramos", [])
	var ids_ramo: Array = ramos.map(func(r: Dictionary) -> String: return String(r.get("id", "")))
	_checar(ramos.size() == 4, "quatro ramos na árvore")
	var por_lugar := {}
	var ids: Array = ups.map(func(u: Dictionary) -> String: return String(u.get("id", "")))
	for u: Dictionary in ups:
		var lugar := "%s/%d" % [u.get("ramo", ""), int(u.get("linha", -1))]
		_checar(String(u.get("ramo", "")) in ids_ramo, "upgrade %s está num ramo conhecido" % u.get("id", "?"))
		_checar(int(u.get("linha", -1)) >= 0 and int(u.get("linha", -1)) <= 3, "upgrade %s está numa linha de 0 a 3" % u.get("id", "?"))
		_checar(not por_lugar.has(lugar), "um upgrade por lugar da árvore (%s)" % lugar)
		por_lugar[lugar] = String(u.get("id", ""))
		for r: Dictionary in u.get("requisitos", []):
			if r.has("upgrade"):
				_checar(String(r["upgrade"]) in ids, "requisito de %s existe" % u.get("id", "?"))
	# a seta de giz entre duas bolinhas diz a verdade: cada uma pede a de cima
	for u: Dictionary in ups:
		var linha := int(u.get("linha", 0))
		if linha == 0:
			continue
		var acima := String(por_lugar.get("%s/%d" % [u.get("ramo", ""), linha - 1], ""))
		var pede := false
		for r: Dictionary in u.get("requisitos", []):
			if String(r.get("upgrade", "")) == acima:
				pede = true
		_checar(pede, "upgrade %s pede o de cima (%s)" % [u.get("id", "?"), acima])
	for u: Dictionary in ups:
		for campo: String in ["id", "icone", "nome", "descricao", "efeito"]:
			_checar(u.has(campo), "upgrade %s tem %s" % [u.get("id", "?"), campo])
		# preço: ou a tabela de degraus da economia, ou base e fator
		_checar(u.has("custos") or (u.has("custo_base") and u.has("fator_custo")), "upgrade %s tem preço" % u.get("id", "?"))
		if u.has("custos") and u.has("req_nivel"):
			_checar((u["custos"] as Array).size() == (u["req_nivel"] as Array).size(), "upgrade %s tem um requisito por degrau" % u.get("id", "?"))
		_checar(String((u["efeito"] as Dictionary).get("tipo", "")) in tipos, "upgrade %s tem efeito conhecido" % u.get("id", "?"))
		_checar(ResourceLoader.exists("res://art/varzea/upgrades/icone_%s.png" % u.get("icone", "")), "ícone do upgrade %s existe" % u.get("id", "?"))


func _testar_arte() -> void:
	var sprites := _ler("res://art/varzea/sprites.json")
	_checar(sprites.size() > 100, "manifesto de sprites carregado")
	for nome: String in ["fundo_1920", "fundo_2400", "kombi", "placar", "plaquinha", "tabua", "prancheta",
			"placa_estagio", "fita", "moeda_0", "bola", "cachorros/caramelo", "cachorros/fila_passo", "cachorros/ovelheiro", "bibi_0", "bibi_8", "upgrades/prancheta_arvore",
			"upgrades/cadeado", "caixote_comum", "caixote_sorte", "caixote_dupla", "caixote_peneira", "lasca",
			"poder_dobro", "poder_turbo", "poder_ima", "poder_junta", "placa_peneira", "placa_racha", "trofeu"]:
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
	a.peneira = 12
	a.sem_sorte = 4
	a.trofeus = 3
	a.poderes = {"dobro": 5.0}
	a.campo.append({"tier": 3, "x": 500.0, "y": 1000.0, "caixote": true, "peneira": false, "sorte": 1})
	a.figurinhas = 17
	a.fila = [{"tier": 2, "peneira": false, "sorte": 1}, {"tier": 4, "peneira": true, "sorte": 0}]
	a.juncoes = {"3": 26}
	a.contratados = {"2": 1}
	var texto := JSON.stringify(a.serializar())
	var b: Node = Est.new()
	b.desserializar(Est.migrar(JSON.parse_string(texto)))
	_checar(is_equal_approx(float(b.moedas), 1234.5), "save guarda o cachê")
	_checar(int(b.upgrades.get("toque", 0)) == 3, "save guarda os upgrades")
	_checar(b.descobertos.size() == 3, "save guarda as descobertas")
	_checar(b.campo.size() == 2 and int(b.campo[0]["tier"]) == 2, "save guarda quem está em campo")
	_checar(bool(b.campo[1].get("caixote", false)) and int(b.campo[1]["sorte"]) == 1, "save guarda os caixotes fechados")
	_checar(int(b.fusoes) == 7, "save guarda as fusões")
	_checar(int(b.peneira) == 12 and int(b.sem_sorte) == 4, "save guarda a Peneira e a garantia")
	_checar(int(b.trofeus) == 3, "save guarda os troféus")
	_checar(int(b.figurinhas) == 17, "save guarda as figurinhas")
	_checar(int(b.juncoes.get("3", 0)) == 26 and int(b.contratados.get("2", 0)) == 1, "save guarda as junções e os contratados")
	_checar(is_equal_approx(b.mult_entrosa(3), 4.0) and b.proximo_marco(3) == 50, "26 junções do nível 3: dois marcos, o próximo é 50")
	_checar(is_equal_approx(b.mult_festa(), 1.0), "na Várzea ainda não tem festa de mundo novo")
	_checar(b.tiers_contrataveis(1).is_empty(), "loja da Várzea fechada antes do nível 8")
	_checar(b.fila.size() == 2 and int(b.fila[0]["tier"]) == 2 and bool(b.fila[1]["peneira"]), "save guarda quem espera no meio-fio")
	# meio-fio: 4 lugares no começo; com o jogo fechado a Kombi desce moleque até lotar
	var m: Node = Est.new()
	var vistos: Array[int] = [1, 2, 3]
	m.descobertos = vistos
	_checar(m.lugares_meio_fio() == 4 and m.capacidade() == 10, "meio-fio com 4 lugares e campo com 10 vagas no começo")
	_checar(m.chegadas_offline(5.0) == 0, "em 5 segundos fora ninguém chega")
	_checar(m.chegadas_offline(3600.0) == 4 and m.fila.size() == 4 and m.meio_fio_cheio(), "em uma hora fora o meio-fio lota")
	_checar(m.chegadas_offline(3600.0) == 0, "meio-fio lotado não recebe mais ninguém")
	var ok_faixa := true
	for it: Dictionary in m.fila:
		if int(it["tier"]) < 1 or int(it["tier"]) > 2:
			ok_faixa = false
	_checar(ok_faixa, "quem chega com o jogo fechado é da Várzea e nunca do nível que você ainda não tem")
	var f0 := int(m.figurinhas)
	m.registrar_descoberta(5)
	_checar(int(m.figurinhas) == f0 + 5, "craque novo no álbum dá 5 figurinhas")
	m.registrar_descoberta(5)
	_checar(int(m.figurinhas) == f0 + 5, "craque repetido não dá figurinha de novo")
	_checar(not m.gastar_figurinhas(999) and m.gastar_figurinhas(5) and int(m.figurinhas) == f0, "gastar figurinha só com saldo")
	m.free()
	_checar(is_equal_approx(float(b.poderes.get("dobro", 0.0)), 5.0), "save guarda os poderes ativos")
	# o jogo foi refeito (versão 4): qualquer save antigo recomeça do zero
	_checar(Est.migrar({"moedas": 10}).is_empty(), "save sem versão é descartado")
	_checar(Est.migrar({"versao": 1, "moedas": 10}).is_empty(), "save da versão 1 é descartado")
	_checar(Est.migrar({"versao": 3, "moedas": 10, "estagio": 2}).is_empty(), "save da versão 3 (jogo antigo) é descartado")
	_checar(int(Est.migrar(a.serializar()).get("versao", 0)) == 4, "save novo está na versão 4")
	# estágios: o campo de cada um é guardado
	a.estagio = 2
	a.estagio_max = 2
	a.campos = {"1": [{"tier": 6, "x": 400.0, "y": 1000.0}]}
	a.espera = {"2": [9, 10]}
	var c: Node = Est.new()
	c.desserializar(Est.migrar(JSON.parse_string(JSON.stringify(a.serializar()))))
	_checar(int(c.estagio) == 2 and int(c.estagio_max) == 2, "save guarda o estágio")
	_checar((c.campos.get("1", []) as Array).size() == 1 and int(c.campos["1"][0]["tier"]) == 6, "save guarda o campo da Várzea enquanto está no Estádio")
	_checar(str(c.espera.get("2", [])) == "[9, 10]", "save guarda quem espera no vestiário")
	# quem sobe de novo vai direto para o mundo de cima, e espera no vestiário se o campo estiver cheio
	var d: Node = Est.new()
	d.estagio = 1
	_checar(d.mandar_para(2, 8), "subida vai para o campo do Estádio")
	_checar((d.campos.get("2", []) as Array).size() == 1 and int(d.campos["2"][0]["tier"]) == 8, "o craque que subiu está no campo do Estádio")
	var cheio: Array = []
	for k in d.capacidade():
		cheio.append({"tier": 8, "x": 0.0, "y": 0.0})
	d.campos["2"] = cheio
	_checar(not d.mandar_para(2, 9), "com o campo cheio, quem sobe espera")
	_checar(str(d.espera.get("2", [])) == "[9]", "quem espera fica guardado no vestiário do Estádio")
	d.estagio = 2
	_checar(str(d.puxar_espera(0)) == "[]", "sem vaga ninguém sai do vestiário")
	_checar(str(d.puxar_espera(3)) == "[9]" and (d.espera.get("2", []) as Array).is_empty(), "com vaga quem espera entra em campo")
	a.free()
	b.free()
	c.free()
	d.free()


func _testar_caixote() -> void:
	# com o maior descoberto 2, o caixote sempre traz o nível 1
	for i in 20:
		_checar(int(Economia.tier_caixote(2, randf(), 0.5, 0.2, 0, 12)[0]) == 1, "caixote no começo traz nível 1")
	# sem sorte nenhuma, a garantia solta um nível acima no caixote de número 12
	var sem := 0
	var saltos := 0
	for i in 24:
		var r := Economia.tier_caixote(8, 0.99, 0.0, 0.0, sem, 12)
		sem = int(r[1])
		if int(r[0]) == 2:
			saltos += 1
	_checar(saltos == 2, "garantia: um caixote melhor a cada 12 sem sorte")
	_checar(int(Economia.tier_caixote(8, 0.001, 0.05, 0.01, 0, 12)[0]) == 3, "sorte dupla traz dois níveis acima")
	_checar(int(Economia.tier_caixote(3, 0.001, 0.05, 0.01, 0, 12)[0]) == 2, "caixote nunca passa do maior menos um")
	# Peneira: entre o maior-5 e o maior-3, e nunca abaixo de 1
	for i in 50:
		var t := Economia.tier_peneira(9, randf(), 5, 3, [0.5, 0.3, 0.2])
		_checar(t >= 4 and t <= 6, "Peneira traz um conhecido da faixa")
	_checar(Economia.tier_peneira(3, 0.99, 5, 3, [0.5, 0.3, 0.2]) == 1, "Peneira no começo não passa do nível 1")


func _testar_poderes() -> void:
	var Est: GDScript = load("res://scripts/autoload/estado.gd")
	var e: Node = Est.new()
	var gd: Node = root.get_node_or_null("GameData")
	_checar(gd != null, "GameData carregado nos testes")
	if gd == null:
		e.free()
		return
	if gd.tipos_de_poder().is_empty():
		gd.carregar()
	var tipos: Array[String] = gd.tipos_de_poder()
	_checar(tipos.size() == 4, "quatro bolinhas de poder")
	var ultimo := ""
	var repetiu := false
	var contagem := {}
	for i in tipos.size() * 50:
		var t: String = e.proximo_poder()
		if t == ultimo:
			repetiu = true
		ultimo = t
		contagem[t] = int(contagem.get(t, 0)) + 1
	_checar(not repetiu, "bolinha nunca vem igual duas vezes seguidas")
	var iguais := true
	for t: String in tipos:
		if int(contagem.get(t, 0)) != 50:
			iguais = false
	_checar(iguais, "o saco solta uma de cada antes de repetir")
	e.free()


func _testar_relatorio() -> void:
	var Est: GDScript = load("res://scripts/autoload/estado.gd")
	var a: Node = Est.new()
	for i in 450:
		a.registrar_evento("fusao", {"tier": 2})
	_checar(a.eventos.size() == a.MAX_EVENTOS, "linha do tempo do relatório não passa do limite")
	_checar(int(a.contagem.get("fusao", 0)) == 450, "contagem do relatório conta tudo, mesmo o que saiu da linha do tempo")
	a.contar("moeda", 3)
	a.tempo_jogado = 125.0
	a.sessoes = 2
	var b: Node = Est.new()
	b.desserializar(Est.migrar(JSON.parse_string(JSON.stringify(a.serializar()))))
	_checar(is_equal_approx(float(b.tempo_jogado), 125.0) and int(b.sessoes) == 2, "save guarda tempo jogado e sessões")
	_checar(int(b.contagem.get("moeda", 0)) == 3 and b.eventos.size() == a.MAX_EVENTOS, "save guarda o relatório")
	a.free()
	b.free()
	var est: Node = root.get_node_or_null("Estado")
	_checar(est != null, "Estado carregado nos testes")
	if est == null:
		return
	est.registrar_evento("caixote", {"tier": 2, "sorte": 1, "peneira": false})
	est.registrar_evento("racha", {"rival": "Unidos do Brejo", "venceu": true, "chance": 0.6, "niveis": [3, 4], "premio": 500.0})
	est.registrar_evento("dispensa_sim", {"tier": 1})
	var R: GDScript = load("res://scripts/logica/relatorio.gd")
	var txt: String = R.gerar({"por_segundo": 3.0, "em_campo": [1, 2, 2], "vagas": 6})
	_checar(txt.begins_with("RELATÓRIO DA PELADA"), "relatório tem cabeçalho")
	_checar(txt.contains("[sorte +1]") and txt.contains("GANHOU") and txt.contains("dispensou"), "relatório escreve os eventos")
	_checar(txt.contains("Em campo: 3 de 6"), "relatório mostra o campo")


func _testar_rumo() -> void:
	var Bol: GDScript = load("res://scripts/jogo/boleiro.gd")
	var b: Node2D = Bol.new()
	var ev: Array[Rect2] = [Rect2(100, 100, 200, 200)]
	b.evitar = ev
	_checar(b.caminho_cruza(Vector2(50, 200), Vector2(400, 200)), "caminho que atravessa a placa é recusado")
	_checar(not b.caminho_cruza(Vector2(50, 50), Vector2(400, 50)), "caminho por cima da placa passa")
	_checar(not b.caminho_cruza(Vector2(200, 200), Vector2(400, 200)), "quem está dentro da placa pode sair")
	b.limites = Rect2(0, 0, 600, 600)
	b.position = Vector2(50, 200)
	seed(2026)
	var bom := 0
	for i in 40:
		var p: Vector2 = b.ponto_livre()
		if not b.esta_em_area_evitada(p) and not b.caminho_cruza(b.position, p):
			bom += 1
	_checar(bom >= 36, "ponto livre quase sempre tem caminho limpo (%d de 40)" % bom)
	b.free()


func _testar_peneira() -> void:
	var P: GDScript = load("res://scripts/logica/peneira.gd")
	var cfg_p := {}
	_checar(P.zona_graus(2, cfg_p, 5) > P.zona_graus(2, cfg_p) * 1.35, "cronômetro calmo aumenta o verde")
	_checar(P.volta_s(2, cfg_p, 5) > P.volta_s(2, cfg_p) * 1.3, "cronômetro calmo deixa a volta mais lenta")
	_checar(P.zona_graus(0, cfg_p, 5) < 345.0 - 110.0, "o verde maior ainda cabe na volta")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var vistas := {}
	var ok_teto := true
	var ok_ordem := true
	for i in 60:
		var e: Array[int] = P.escada(6, rng, 5, 7)
		vistas[str(e)] = true
		if e[e.size() - 1] != 6 or e.size() != 5:
			ok_teto = false
		for k in range(1, e.size()):
			if e[k] <= e[k - 1] or e[k] > 6 or e[k - 1] < 1:
				ok_ordem = false
	_checar(ok_teto, "escada da Peneira termina no melhor boleiro que você tem")
	_checar(ok_ordem, "escada da Peneira sobe sem repetir e sem passar do teto")
	_checar(vistas.size() >= 4, "escada da Peneira muda de uma vez para outra (%d diferentes)" % vistas.size())
	var curta: Array[int] = P.escada(3, rng, 5, 7)
	_checar(str(curta) == "[1, 2, 3]", "escada curta quando você ainda tem pouca gente")
	var so_um: Array[int] = P.escada(1, rng, 5, 7)
	_checar(str(so_um) == "[1]", "escada de um degrau no começo do jogo")
	var cfg := {"zona_graus": 64.0, "zona_fator": 0.74, "zona_min": 14.0, "volta_s": 1.7, "volta_fator": 0.84, "volta_min": 0.55}
	_checar(P.zona_graus(1, cfg) < P.zona_graus(0, cfg) and P.zona_graus(20, cfg) >= 14.0, "faixa verde encolhe até um mínimo")
	_checar(P.volta_s(1, cfg) < P.volta_s(0, cfg) and P.volta_s(20, cfg) >= 0.55, "ponteiro acelera até um limite")
	var ini: float = P.zona_inicio(40.0, 1.0)
	_checar(P.zona_inicio(40.0, 0.0) >= 100.0 and ini + 40.0 <= 360.0, "faixa verde longe do começo e dentro da volta")
	_checar(P.acertou(130.0, 120.0, 30.0) and not P.acertou(100.0, 120.0, 30.0) and P.acertou(118.0, 120.0, 30.0), "acerto com folga pequena")
	var e2: Array[int] = [2, 4, 6]
	_checar(P.premio(e2, 0) == 2 and P.premio(e2, 2) == 6 and P.premio(e2, 9) == 6, "prêmio é o degrau em que parou")


func _testar_embaixadinha() -> void:
	var E: GDScript = load("res://scripts/logica/embaixadinha.gd")
	var cfg: Dictionary = _ler("res://data/balance.json").get("embaixadinha", {})
	_checar(not cfg.is_empty(), "balance.json tem a configuração da embaixadinha")
	# a primeira bola é generosa e a dificuldade sobe aos poucos
	var j0: Dictionary = E.janela(0, cfg)
	var j25: Dictionary = E.janela(25, cfg)
	_checar(float(j0["ok"]) >= 0.18 and float(j0["perfeito"]) < float(j0["ok"]), "janela da 1ª bola é larga e o perfeito fica dentro dela")
	_checar(float(j25["ok"]) < float(j0["ok"]) * 0.6 and float(j25["ok"]) >= float(cfg.get("janela_ok_min", 0.07)), "janela aperta mas não some")
	_checar(E.queda_s(25, cfg) < E.queda_s(0, cfg) and E.queda_s(200, cfg) >= float(cfg.get("queda_min", 0.5)), "bola acelera até o piso")
	_checar(E.queda_s(4, cfg) == E.queda_s(0, cfg) and E.queda_s(5, cfg) < E.queda_s(4, cfg), "aperta a cada 5 toques")
	_checar(float(E.janela(10, cfg, 5)["ok"]) > float(E.janela(10, cfg)["ok"]) * 1.35 and E.queda_s(10, cfg, 5) > E.queda_s(10, cfg) * 1.3, "Bola murchinha dá folga e deixa a bola mais lenta")
	# julgar o toque
	_checar(E.julgar(0.0, j0) == "perfeito" and E.julgar(-0.15, j0) == "ok" and E.julgar(0.15, j0) == "ok", "toque perto do contato vale")
	_checar(E.julgar(-0.3, j0) == "erro" and E.julgar(0.3, j0) == "erro", "toque longe deixa a bola cair")
	_checar(is_equal_approx(E.raio_anel(0.0, 30.0, 120.0), 120.0) and is_equal_approx(E.raio_anel(1.0, 30.0, 120.0), 30.0) and is_equal_approx(E.raio_anel(2.0, 30.0, 120.0), 30.0), "anel fecha até o tamanho da bola")
	# truques a cada 10 toques, revezando letra e carretilha
	_checar(not E.vem_truque(0, cfg) and E.vem_truque(9, cfg) and not E.vem_truque(10, cfg) and E.vem_truque(19, cfg), "truque vem no 10º, 20º... toque")
	_checar(E.qual_truque(9, cfg) == "letra" and E.qual_truque(19, cfg) == "carretilha" and E.qual_truque(29, cfg) == "letra", "letra e carretilha se revezam")
	# prêmio: normal, bom de bola (10) e craque (25), nunca o melhor nem abaixo do normal
	_checar(int(E.premio(9, 1, 7, cfg)["tier"]) == 1 and String(E.premio(9, 1, 7, cfg)["faixa"]) == "normal", "até 9 leva o normal")
	_checar(int(E.premio(10, 1, 7, cfg)["tier"]) == 4 and String(E.premio(24, 1, 7, cfg)["faixa"]) == "bom", "10 a 24 leva um bom de bola")
	_checar(int(E.premio(25, 1, 7, cfg)["tier"]) == 5 and String(E.premio(99, 1, 7, cfg)["faixa"]) == "craque", "25+ leva o craque, 2 abaixo do melhor")
	var ok_limites := true
	for normal in range(1, 5):
		for maior in range(normal, 8):
			for n: int in [0, 10, 25]:
				var t := int(E.premio(n, normal, maior, cfg)["tier"])
				if t < normal or (maior > normal and t >= maior):
					ok_limites = false
	_checar(ok_limites, "Peneira nunca traz o seu melhor nem menos que o moleque normal")
	_checar(int(E.premio(30, 1, 1, cfg)["tier"]) == 1 and int(E.premio(30, 1, 2, cfg)["tier"]) == 1, "no começo do jogo a Peneira traz o nível 1")
	_checar(int(E.premio(30, 2, 7, cfg)["tier"]) == 5 and int(E.premio(12, 4, 7, cfg)["tier"]) == 5, "craque e bom de bola nunca ficam abaixo do normal + 1 quando dá")


func _testar_mixagem() -> void:
	var J: GDScript = load("res://scripts/autoload/juice.gd")
	var j: Node = J.new()
	var tocou := 0
	for k in 10:
		if j.pode_tocar("moeda", 1000 + k * 50):
			tocou += 1
	_checar(tocou == 3, "som: o mesmo som no máximo 3 vezes por segundo (tocou %d de 10)" % tocou)
	_checar(j.pode_tocar("moeda", 2100), "som: depois de 1 s o som volta a tocar")
	_checar(j.pode_tocar("rede", 1000), "som: o limite é por som, não geral")
	_checar(J.db_musica(0, 1.0, 0.0) <= -79.0, "som: música no Mudo some")
	_checar(J.db_musica(3, 1.0, -10.0) < J.db_musica(3, 1.0, 0.0), "som: som importante abaixa a música")
	_checar(J.db_musica(1, 1.0, 0.0) < J.db_musica(3, 1.0, 0.0), "som: nível baixo é mais baixo que alto")
	j.free()
	var E: GDScript = load("res://scripts/autoload/estado.gd")
	var velho: Dictionary = E.limpar_opcoes({"sons": false, "musica": true})
	_checar(int(velho["sons"]) == 0 and int(velho["musica"]) == 3, "opções: save antigo (ligado/desligado) vira nível de volume")


func _testar_loja() -> void:
	var dados := _ler("res://data/loja.json")
	var pacotes: Array = dados.get("pacotes", [])
	var videos: Array = dados.get("videos", [])
	_checar(pacotes.size() == 5, "loja: 5 pacotes cabem na Banca (1 destaque + 2x2)")
	var destaques := 0
	for p: Dictionary in pacotes:
		destaques += 1 if bool(p.get("destaque", false)) else 0
	_checar(destaques == 1, "loja: só o pacote de iniciante em destaque")
	_checar(videos.size() == 4, "loja: 4 vídeos com prêmio (torcida, offline, contratação, peneira)")


func _testar_skins() -> void:
	var S: GDScript = load("res://scripts/logica/skins.gd")
	var dados := _ler("res://data/skins.json")
	var cats: Array = S.categorias(dados)
	_checar(cats.size() == 6, "skins: 6 categorias no Vestiário")
	var ids := {}
	for c: Dictionary in cats:
		var cat := String(c["id"])
		var lista: Array = S.da_categoria(dados, cat)
		_checar(lista.size() >= 4 and lista.size() <= 6, "skins: %s tem de 4 a 6 skins (cabem no armário)" % cat)
		var padrao: Dictionary = S.padrao(dados, cat)
		_checar(int(padrao.get("preco", -1)) == 0, "skins: %s tem uma padrão de graça" % cat)
		for sk: Dictionary in lista:
			_checar(not ids.has(String(sk["id"])), "skins: id repetido %s" % String(sk["id"]))
			ids[String(sk["id"])] = true
			_checar(sk.has("cor"), "skins: %s tem cor pra prévia" % String(sk["id"]))
	var dono: Array = []
	var r: Dictionary = S.comprar(dados, dono, 10, "bola_laranja")
	_checar(not bool(r["ok"]) and String(r["motivo"]) == "falta", "skins: sem figurinha não compra")
	r = S.comprar(dados, dono, 100, "bola_laranja")
	_checar(bool(r["ok"]) and int(r["custo"]) == 45, "skins: com figurinha compra pelo preço")
	dono.append("bola_laranja")
	_checar(String(S.comprar(dados, dono, 100, "bola_laranja")["motivo"]) == "ja_tem", "skins: não compra duas vezes")
	_checar(String(S.comprar(dados, dono, 100, "bola_classica")["motivo"]) == "ja_tem", "skins: a padrão já é sua")
	var uso: Dictionary = S.limpar_uso(dados, dono, {"bola": "bola_laranja", "kombi": "kombi_roxa", "xyz": "a"})
	_checar(uso.size() == 1 and String(uso["bola"]) == "bola_laranja", "skins: uso limpo guarda só o que é seu")
	_checar(String(S.usando(dados, dono, uso, "kombi")["id"]) == "kombi_azul", "skins: sem escolha usa a padrão")
	_checar(String(S.usando(dados, dono, uso, "bola")["id"]) == "bola_laranja", "skins: usa a escolhida")
	var ret := _ler("res://data/retorno.json")
	for pr: Dictionary in ret.get("presente", []):
		if pr.has("skin"):
			_checar(not (S.pegar(dados, String(pr["skin"])) as Dictionary).is_empty(), "skins: o presente dá uma skin que existe (%s)" % String(pr["skin"]))


func _testar_racha_jogo() -> void:
	var R: GDScript = load("res://scripts/logica/racha_jogo.gd")
	var cfg: Dictionary = _ler("res://data/balance.json").get("racha", {})
	_checar(not cfg.is_empty(), "balance.json tem o bloco racha")
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	# convites: primeiro em primeiro_s, depois a cada convite_s, param em max_convites
	var r: Dictionary = R.novo()
	_checar(not bool(R.tique(r, 10.0, false, cfg)), "convite: racha trancado não conta tempo")
	var chegou := 0
	for i in 2000:
		if R.tique(r, 1.0, true, cfg):
			chegou += 1
			R.adicionar_convite(r, "Time %d" % chegou, false, cfg)
	_checar((r["convites"] as Array).size() == int(cfg["max_convites"]), "convite: guarda no máximo %d" % int(cfg["max_convites"]))
	var r2: Dictionary = R.novo()
	var t := 0
	while not R.tique(r2, 1.0, true, cfg) and t < 5000:
		t += 1
	_checar(t + 1 == int(cfg["primeiro_s"]), "convite: o primeiro chega em %d s (veio em %d)" % [int(cfg["primeiro_s"]), t + 1])
	# revanche toma o lugar de um convite comum quando está cheio
	R.adicionar_convite(r, "Revanchista", true, cfg)
	var tem_rev := false
	for cv: Dictionary in r["convites"]:
		if String(cv["rival"]) == "Revanchista" and bool(cv["revanche"]):
			tem_rev = true
	_checar(tem_rev and (r["convites"] as Array).size() == int(cfg["max_convites"]), "convite: revanche entra mesmo com a lista cheia")
	var usado: Dictionary = R.usar_convite(r, 0)
	_checar(not usado.is_empty() and (r["convites"] as Array).size() == int(cfg["max_convites"]) - 1, "convite: usar tira da lista")
	# sorteio não repete o último nem quem já está guardado
	var nomes := ["A", "B", "C", "D"]
	var r3: Dictionary = R.novo()
	R.adicionar_convite(r3, "A", false, cfg)
	var ok_sorteio := true
	for i in 200:
		var n := String(R.sortear_rival(r3, nomes, rng, "B"))
		if n == "A" or n == "B":
			ok_sorteio = false
	_checar(ok_sorteio, "convite: sorteio não repete o último nem quem já chamou")
	# força: time mais forte tem janela maior e goleiro deles cobre menos
	var j := {}
	var f_forte: float = R.fator(8.0, 5.0, cfg)
	var f_fraco: float = R.fator(5.0, 8.0, cfg)
	_checar(f_forte > 1.0 and f_fraco < 1.0, "racha: nível maior que o rival facilita")
	_checar(float(R.janela("passe", f_forte, 0, j, cfg)) > float(R.janela("passe", f_fraco, 0, j, cfg)), "racha: janela do passe cresce com a força")
	_checar(float(R.janela("defesa", 1.0, 3, j, cfg)) > float(R.janela("defesa", 1.0, 0, j, cfg)), "racha: treino do goleiro dá mais tempo")
	_checar(float(R.cobre(1.0, 4, j, cfg)) < float(R.cobre(1.0, 0, j, cfg)), "racha: treino de chute diminui o alcance do goleiro")
	_checar(float(R.cobre(0.1, 0, j, cfg)) <= 0.75 and float(R.cobre(5.0, 9, j, cfg)) >= 0.15, "racha: alcance do goleiro fica entre 15% e 75%")
	# chute: fora, defendeu ou gol
	_checar(String(R.julgar_chute(1.2, 0.0, 0.4)) == "fora", "chute: mira fora da trave vai pra fora")
	_checar(String(R.julgar_chute(0.2, 0.0, 0.4)) == "defendeu", "chute: perto do goleiro ele pega")
	_checar(String(R.julgar_chute(0.9, -0.3, 0.4)) == "gol", "chute: longe do goleiro é gol")
	# roteiro: quantidade, minutos crescentes, ataques e defesas
	var ok_rot := true
	var viu := {}
	for i in 300:
		var rot: Array = R.roteiro(rng, 0.8 + (i % 5) * 0.1, j, cfg)
		if rot.size() < int(cfg["lances_min"]) or rot.size() > int(cfg["lances_max"]):
			ok_rot = false
		for k in rot.size():
			viu[String(rot[k]["jogada"])] = true
			if k > 0 and int(rot[k]["minuto"]) < int(rot[k - 1]["minuto"]):
				ok_rot = false
	_checar(ok_rot, "racha: roteiro com %d a %d lances em minutos crescentes" % [int(cfg["lances_min"]), int(cfg["lances_max"])])
	_checar(viu.has("passe") and viu.has("drible") and viu.has("chute") and viu.has("defesa"), "racha: aparecem passe, drible, chute e defesa")
	# pênaltis: 3 pra cada, depois morte súbita
	_checar(String(R.penaltis_decidiu(2, 0, 3, 2)) == "nos", "pênaltis: 2 x 0 com uma cobrança deles faltando já decide")
	_checar(String(R.penaltis_decidiu(1, 1, 3, 3)) == "", "pênaltis: empate nas 3 continua")
	_checar(String(R.penaltis_decidiu(2, 1, 4, 4)) == "nos", "pênaltis: morte súbita decide")
	# prêmio: vitória paga mais, revanche dobra, primeira do dia dá figurinha, derrota dá consolo
	var r4: Dictionary = R.novo()
	var pv: Dictionary = R.premio(r4, true, false, 10.0, 100, cfg)
	var prv: Dictionary = R.premio(r4, true, true, 10.0, 100, cfg)
	var pd: Dictionary = R.premio(r4, false, false, 10.0, 100, cfg)
	_checar(float(prv["cache"]) > float(pv["cache"]) * 1.9 and float(pd["cache"]) < float(pv["cache"]), "racha: revanche paga o dobro e a derrota paga pouco")
	_checar(int(pv["figurinhas"]) > 0 and int(pd["figurinhas"]) == 0, "racha: primeira vitória do dia dá figurinhas")
	R.registrar(r4, "X", 2, 1, true, 100, 1000, pv, cfg)
	var pv2: Dictionary = R.premio(r4, true, false, 10.0, 100, cfg)
	_checar(int(pv2["figurinhas"]) == 0, "racha: só a primeira vitória do dia dá figurinhas")
	_checar(int(R.torcida_falta(r4, 1000)) == int(cfg["torcida_min"]) * 60, "racha: vitória liga a torcida por %d min" % int(cfg["torcida_min"]))
	R.registrar(r4, "Y", 0, 1, false, 100, 1000, pd, cfg)
	_checar((r4["convites"] as Array).size() == 1 and bool(r4["convites"][0]["revanche"]), "racha: derrota guarda revanche")
	R.registrar(r4, "Z", 0, 1, false, 100, 1000, pd, cfg, false)
	_checar((r4["convites"] as Array).size() == 1, "racha: derrota no campeonato não guarda revanche")
	# campeonato: 8 times, 3 fases, cai na derrota, campeão nas 3 vitórias
	var rivais := ["A", "B", "C", "D", "E", "F", "G", "H"]
	var c: Dictionary = R.campeonato_novo(5, rivais)
	_checar((c["chave"] as Array).size() == 8 and (c["adversarios"] as Array).size() == 3, "campeonato: 8 times e 3 adversários")
	var c_igual: Dictionary = R.campeonato_novo(5, rivais)
	_checar(c_igual["adversarios"] == c["adversarios"], "campeonato: a tabela da semana é sempre a mesma")
	_checar(not bool(R.campeonato_jogou(c, true)) and not bool(R.campeonato_jogou(c, true)) and bool(R.campeonato_jogou(c, true)), "campeonato: 3 vitórias dão o título")
	_checar(String(R.adversario(c)) == "" and not bool(R.campeonato_aberto(c)), "campeonato: campeão não joga de novo na semana")
	var c2: Dictionary = R.campeonato_novo(6, rivais)
	R.campeonato_jogou(c2, false)
	_checar(bool(c2["fora"]) and not bool(R.campeonato_aberto(c2)), "campeonato: derrota tira da semana")
	var r5: Dictionary = R.novo()
	var ca: Dictionary = R.campeonato(r5, 7, rivais)
	ca["rodada"] = 2
	_checar(int((R.campeonato(r5, 7, rivais) as Dictionary)["rodada"]) == 2 and int((R.campeonato(r5, 8, rivais) as Dictionary)["rodada"]) == 0, "campeonato: tabela nova quando muda a semana")
	_checar(int(R.semana_de(0)) != int(R.semana_de(7)), "campeonato: semanas diferentes")
	var lim: Dictionary = R.limpar({"v": 3, "lixo": 1, "convites": "x"})
	_checar(int(lim["v"]) == 3 and not lim.has("lixo") and lim["convites"] is Array, "save do racha: limpa dados estranhos")


func _reta(a: Vector2, b: Vector2, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n + 1:
		out.append(a.lerp(b, float(k) / n))
	return out


func _testar_time() -> void:
	var MT: GDScript = load("res://scripts/logica/meu_time.gd")
	_checar(MT.sigla("Unidos da Laje") == "ULA", "sigla de Unidos da Laje: %s" % MT.sigla("Unidos da Laje"))
	_checar(MT.sigla("Grêmio Recreativo Beira-Rio") == "GRB", "sigla de 3 palavras: %s" % MT.sigla("Grêmio Recreativo Beira-Rio"))
	_checar(MT.sigla("Zé") == "ZEC", "sigla curta completa até 3: %s" % MT.sigla("Zé"))
	_checar(MT.sigla("Unidos da Várzea") == "UVA", "sigla sem acento: %s" % MT.sigla("Unidos da Várzea"))
	_checar(MT.sigla("  ") == "VAR", "sigla de nome vazio")
	_checar(MT.limpar_nome("  Real   da   Vila  ") == "Real da Vila", "nome sem espaço sobrando")
	_checar(MT.limpar_nome("x".repeat(40)).length() == MT.MAX_NOME, "nome cortado no máximo")
	var l: Dictionary = MT.limpar({"nome": "", "forma": "foguete", "cor1": "#FFFFFF", "cor2": "#ffffff", "padrao": "listras"})
	_checar(String(l["nome"]) != "" and String(l["forma"]) == "classico", "time limpo ganha nome e forma válidos")
	_checar(String(l["cor1"]) == "#ffffff" and String(l["cor2"]) != "#ffffff", "cores iguais viram diferentes")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for _i in 60:
		var t: Dictionary = MT.sortear(rng)
		_checar(String(t["cor1"]) != String(t["cor2"]), "time sorteado com cores diferentes")
		_checar(String(t["nome"]).length() <= MT.MAX_NOME, "nome sorteado cabe: %s" % t["nome"])
		_checar(MT.limpar(t) == t, "time sorteado já é válido")
	var ultimo: String = MT.PADROES[MT.PADROES.size() - 1]
	_checar(MT.girar(MT.PADROES, ultimo, 1) == MT.PADROES[0], "girar dá a volta")
	_checar(MT.girar(MT.PADROES, MT.PADROES[0], -1) == ultimo, "girar para trás dá a volta")
	var nosso := {"cor1": "#c8102e", "cor2": "#ffffff"}
	for n in ["Rua de Cima FC", "Beco do Sapo", "Vila Esperança", "Morro Azul", "Ladeira EC"]:
		var r: Dictionary = MT.time_rival(n, nosso)
		_checar(String(r["cor1"]) != "#c8102e" and String(r["cor2"]) != "#c8102e", "rival %s não usa a sua cor" % n)
		_checar(MT.time_rival(n, nosso) == r, "rival %s sempre com o mesmo uniforme" % n)
	var k: Dictionary = MT.kit({"cor1": "#ffffff", "cor2": "#0a2a66", "padrao": "faixa"})
	_checar(k["num"] == Color("#ffffff"), "número branco quando a cor 2 é escura")
	k = MT.kit({"cor1": "#1f6b3a", "cor2": "#ffd23f"})
	_checar(k["num"] == Color("#ffd23f"), "número na cor 2 quando ela aparece")
	# toda pose de boleiro tem máscara em todo padrão de camisa, do mesmo tamanho
	for j: Dictionary in _ler("res://data/players.json").get("jogadores", []):
		if int(j["estagio"]) != 1:
			continue
		for pose: String in ["parado_d", "run_e", "chute_d", "passe_e", "cabeceio_d", "comemora_e", "goleiro_d", "mergulho_e"]:
			var nome := "%s_%s" % [String(j["id"]), pose]
			var base := load("res://art/varzea/racha/%s.png" % nome) as Texture2D
			for pad: String in MT.PADROES:
				var m := load("res://art/varzea/racha_kit/%s/%s.png" % [pad, nome]) as Texture2D
				_checar(m != null and base != null and m.get_size() == base.get_size(), "máscara %s/%s do tamanho do boleiro do racha" % [pad, nome])


func _testar_cachorro() -> void:
	var C: GDScript = load("res://scripts/jogo/cachorro.gd")
	var lim := Rect2(90, 700, 900, 800)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lados := {}
	var tipos := {}
	for i in 200:
		var r: Array = C.call("rota", lim, rng)
		var ini: Vector2 = r[0]
		var fim: Vector2 = r[r.size() - 1]
		_checar(ini.x < 0.0 or ini.x > 1080.0, "o cachorro entra de fora da tela")
		_checar(fim.x < 0.0 or fim.x > 1080.0, "o cachorro sai pela borda")
		for p: Vector2 in r:
			_checar(p.y >= lim.position.y and p.y <= lim.end.y, "o cachorro anda na altura do campo")
		for k in range(1, r.size() - 1):
			var m: Vector2 = r[k]
			_checar(lim.has_point(m), "o meio do caminho fica no campo")
		lados[ini.x < 0.0] = true
		tipos[r.size()] = true
	_checar(lados.size() == 2, "o cachorro entra pelos dois lados")
	_checar(tipos.size() == 2, "tem caminho reto e com parada no meio")
	var cs: Dictionary = C.get_script_constant_map()
	var pelagens: Array = cs.get("PELAGENS", [])
	_checar(pelagens.size() >= 6, "tem várias pelagens de cachorro")
	for p: String in pelagens:
		_checar(ResourceLoader.exists("res://art/varzea/cachorros/%s.png" % p), "arte do cachorro " + p)
		_checar(ResourceLoader.exists("res://art/varzea/cachorros/%s_passo.png" % p), "arte do passo do cachorro " + p)


func _testar_estagios() -> void:
	var est: Array = _ler("res://data/stages.json").get("estagios", [])
	_checar(est.size() == 4, "são 4 mundos, da Várzea à Final da Copa")
	var ant := 0
	for e: Dictionary in est:
		var t: Array = e["tiers"]
		_checar(int(t[0]) == ant + 1, "estágio %d começa logo depois do anterior" % int(e["id"]))
		ant = int(t[1])
	_checar(bool(est[0].get("pronto", false)) and bool(est[1].get("pronto", false)), "Várzea e Estádio estão prontos")
	_checar(est.size() == 4 and bool(est[2].get("pronto", false)) and bool(est[3].get("pronto", false)), "Noite europeia e Final da Copa estão prontas")
	_checar(est.size() == 4 and int(est[3]["tiers"][1]) == 30, "a Final da Copa termina no Rei")
	_checar(est.size() == 4 and int(est[0]["tiers"][1]) == 7 and int(est[1]["tiers"][1]) == 15, "Várzea vai até o 7 e o Estádio até o 15")
	# o caixote e a Peneira do Estádio ficam dentro do Estádio
	for i in 30:
		var r := Economia.tier_caixote(13, randf(), 0.3, 0.1, 0, 12, 8)
		_checar(int(r[0]) >= 8 and int(r[0]) <= 12, "caixote do Estádio traz nível do Estádio")
	_checar(int(Economia.tier_caixote(9, 0.001, 0.5, 0.5, 0, 12, 8)[0]) == 8, "no começo do Estádio o caixote traz o primeiro de lá")
	_checar(Economia.tier_peneira(9, 0.0, 5, 3, [0.5, 0.3, 0.2], 8) == 8, "Peneira do Estádio não desce para a Várzea")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var e2: Array[int] = Peneira.escada(14, rng, 5, 7, 8)
	_checar(e2[0] >= 8 and e2[e2.size() - 1] == 14, "escada da Peneira do Estádio fica no Estádio")
	# juntar dois do topo
	_checar(Economia.tier_da_fusao(7, 7, 8) == 8, "dois do topo da Várzea sobem para o Estádio")
	_checar(Economia.tier_da_fusao(15, 15, 15) == -1, "topo do Estádio não sobe enquanto a Noite europeia não chega")
	# clubes de mentirinha
	var clubes: Array = _ler("res://data/clubes.json").get("estagio_2", [])
	_checar(clubes.size() == 20, "são 20 clubes na Série A (achei %d)" % clubes.size())
	var nomes := {}
	for c: Dictionary in clubes:
		var l := MeuTime.limpar(c)
		_checar(l["nome"] == c["nome"] and l["forma"] == c["forma"] and l["simbolo"] == c["simbolo"]
			and l["padrao"] == c["padrao"] and l["cor1"] == c["cor1"] and l["cor2"] == c["cor2"], "clube %s usa opções válidas" % c["nome"])
		_checar(not nomes.has(c["nome"]), "clube %s aparece uma vez só" % c["nome"])
		nomes[c["nome"]] = true
	var nosso := {"nome": "Unidos", "cor1": "#c8102e", "cor2": "#111111"}
	var vis := MeuTime.uniforme_visitante({"nome": "Rival", "cor1": "#c8102e", "cor2": "#ffffff"}, nosso)
	_checar(vis["cor1"] != "#c8102e", "rival com a mesma camisa joga com a segunda")
	# a arte do Estádio
	var sprites := _ler("res://art/varzea/sprites.json")
	for nome: String in ["estadio/fundo_1920", "estadio/fundo_2400", "estadio/kombi", "estadio/placar",
			"estadio/plaquinha", "estadio/placa_estagio"]:
		_checar(sprites.has(nome) and ResourceLoader.exists("res://art/varzea/%s.png" % nome), "arte %s existe" % nome)
	var jogs: Array = _ler("res://data/players.json").get("jogadores", [])
	for j: Dictionary in jogs:
		if int(j["estagio"]) < 2:
			continue
		for pose: String in ["parado", "stand", "run", "juggle", "celebrate"]:
			_checar(sprites.has("jogadores/%s_%s_d" % [j["id"], pose]), "sprite de %s (%s) existe" % [j["id"], pose])
		_checar(sprites.has("racha/%s_parado_e" % j["id"]), "sprite de racha de %s existe" % j["id"])


func _testar_retorno() -> void:
	var dados := _ler("res://data/retorno.json")
	_checar(not dados.is_empty(), "data/retorno.json carregado")
	# teste da volta depois de 3 h: rende o teto de 2 h a 50%, e a tela abre (mais de 5 min fora)
	var prod := 120.0
	_checar(Economia.ganho_offline(prod, 3 * 3600.0, 2.0, 0.5) == prod * 7200.0 * 0.5, "volta de 3 h rende 2 h a 50%")
	_checar(3 * 3600.0 >= float(dados.get("volta_tela_s", 300)) and 60.0 < float(dados.get("volta_tela_s", 300)), "tela da volta abre com 3 h e não com 1 min")
	# presente da semana: um por dia, faltar um dia só pausa
	var r := Retorno.novo()
	var hoje := 20000
	_checar(Retorno.presente_pronto(r, hoje), "presente pronto no primeiro dia")
	var p1 := Retorno.pegar_presente(dados, r, hoje)
	_checar(int(p1.get("dia", 0)) == 1 and String(p1.get("tipo", "")) == "cache", "primeiro envelope é cachê")
	_checar(Retorno.pegar_presente(dados, r, hoje).is_empty(), "não abre dois envelopes no mesmo dia")
	var p2 := Retorno.pegar_presente(dados, r, hoje + 5)
	_checar(int(p2.get("dia", 0)) == 2, "faltar dias pausa a sequência em vez de zerar")
	for d in 5:
		Retorno.pegar_presente(dados, r, hoje + 6 + d)
	_checar(int(r["presente"]["dia"]) == 1, "depois do 7º envelope a semana recomeça")
	var p7 := Retorno.presente_do_dia(dados, 7)
	_checar(String(p7.get("tipo", "")) == "pacote" and String(p7.get("skin", "")) != "", "7º dia traz pacote com camisa")
	_checar(Retorno.premio_cache(20.0, 0.0, 100.0) == 100.0 and Retorno.premio_cache(20.0, 10.0, 100.0) == 12000.0, "prêmio em cachê usa a produção com piso")
	# missões: sorteio fixo no dia, progresso pela contagem, bônus só com as três
	var cont := {"fusao": 100, "compra": 2}
	var lib := ["juntar", "entrar", "kombi", "comprar", "peneira", "cachorro"]
	Retorno.preparar_missoes(dados, r, hoje, cont, lib)
	var ids: Array = (r["missoes"]["lista"] as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
	_checar(ids.size() == 3, "três missões por dia")
	var r2 := Retorno.novo()
	Retorno.preparar_missoes(dados, r2, hoje, cont, lib)
	_checar(str(ids) == str((r2["missoes"]["lista"] as Array).map(func(m: Dictionary) -> String: return String(m["id"]))), "fechar e abrir não troca as missões do dia")
	_checar(not Retorno.preparar_missoes(dados, r, hoje, cont, lib), "missões só sorteiam uma vez por dia")
	_checar(not ("racha" in ids) and not ("contratar" in ids), "missão de racha e de contratar só depois de liberadas")
	var m0: Dictionary = r["missoes"]["lista"][0]
	_checar(Retorno.progresso_missao(m0, cont) == 0, "missão começa do zero mesmo com contagem antiga")
	_checar(Retorno.pegar_missao(dados, r, 0, cont) == 0, "missão sem fazer não paga")
	var feito := cont.duplicate()
	for m: Dictionary in r["missoes"]["lista"]:
		feito[String(m["evento"])] = int(feito.get(String(m["evento"]), 0)) + int(m["meta"])
	_checar(Retorno.pegar_missao(dados, r, 0, feito) == 5 and Retorno.pegar_missao(dados, r, 0, feito) == 0, "missão feita paga 5 uma vez")
	_checar(not Retorno.bonus_pronto(r), "bônus espera as três")
	Retorno.pegar_missao(dados, r, 1, feito)
	Retorno.pegar_missao(dados, r, 2, feito)
	_checar(Retorno.pegar_bonus(dados, r) == 10 and Retorno.pegar_bonus(dados, r) == 0, "bônus das três paga uma vez")
	Retorno.preparar_missoes(dados, r, hoje + 1, feito, lib)
	_checar(not bool(r["missoes"]["bonus"]) and not bool(r["missoes"]["lista"][0]["pego"]), "dia novo, missões novas")
	_checar(Retorno.texto_missao(dados, {"id": "racha", "meta": 1}) == "Faça gol em 1 lance do racha" and Retorno.texto_missao(dados, {"id": "racha", "meta": 2}) == "Faça gol em 2 lances do racha", "texto da missão no singular e no plural")
	# baú: 4 h de cronômetro
	_checar(Retorno.bau_pronto(r, 1000), "baú começa pronto")
	_checar(Retorno.abrir_bau(r, 1000, 4.0) and not Retorno.abrir_bau(r, 1001, 4.0), "baú abre uma vez e fecha")
	_checar(Retorno.bau_falta(r, 1000) == 4 * 3600 and Retorno.bau_pronto(r, 1000 + 4 * 3600), "baú volta em 4 h")
	# conquistas: só pagam figurinha, uma vez
	var conqs: Array = dados.get("conquistas", [])
	_checar(conqs.size() >= 10, "pelo menos 10 conquistas")
	var vistos := {}
	for c: Dictionary in conqs:
		_checar(not vistos.has(String(c["id"])), "conquista %s com id único" % c["id"])
		vistos[String(c["id"])] = true
		_checar(int(c.get("figurinhas", 0)) > 0 and int(c.get("meta", 0)) > 0, "conquista %s paga figurinha e tem meta" % c["id"])
		_checar(String(c.get("tipo", "")) in ["marco", "segredo"], "conquista %s é marco ou segredo" % c["id"])
	var cach: Dictionary = {}
	for c: Dictionary in conqs:
		if String(c["id"]) == "cachorro_50":
			cach = c
	_checar(not Retorno.conquista_pronta(r, cach, {"toque_cachorro": 49}), "segredo do cachorro não sai com 49")
	_checar(Retorno.resgatar_conquista(r, cach, {"toque_cachorro": 50}) == 10 and Retorno.resgatar_conquista(r, cach, {"toque_cachorro": 99}) == 0, "conquista resgata uma vez")
	# o save aguenta lixo
	var lido := Retorno.limpar({"presente": {"dia": 99}, "missoes": "x", "conquistas": {"a": true, "b": false}})
	_checar(int(lido["presente"]["dia"]) == 7 and (lido["missoes"]["lista"] as Array).is_empty() and lido["conquistas"].has("a") and not lido["conquistas"].has("b"), "save do retorno ignora o que não presta")
	# notificações: nunca de madrugada, no máximo 2 por dia, uma de cada
	var cfg: Dictionary = dados.get("notificacoes", {})
	var ag := Retorno.agendar([{"tipo": "meio_fio", "em": 3600.0}, {"tipo": "offline", "em": 2 * 3600.0},
		{"tipo": "racha", "em": 3 * 3600.0}, {"tipo": "meio_fio", "em": 4 * 3600.0}], 23.0, cfg)
	_checar(ag.size() == 3, "uma notificação de cada tipo")
	var madrugada := false
	var por_dia := {}
	for a: Dictionary in ag:
		var abs_h := 23.0 + float(a["em"]) / 3600.0
		var hora := fmod(abs_h, 24.0)
		if hora < 9.0 or hora >= 22.0:
			madrugada = true
		var dia := floori(abs_h / 24.0)
		por_dia[dia] = int(por_dia.get(dia, 0)) + 1
	_checar(not madrugada, "nenhuma notificação de madrugada")
	_checar(por_dia.values().max() <= 2, "no máximo 2 notificações por dia")



func _testar_mundos_de_cima() -> void:
	var sprites := _ler("res://art/varzea/sprites.json")
	for m: String in ["noite", "copa"]:
		for nome: String in ["fundo_1920", "fundo_2400", "kombi", "placar", "plaquinha", "placa_estagio"]:
			_checar(sprites.has("%s/%s" % [m, nome]) and ResourceLoader.exists("res://art/varzea/%s/%s.png" % [m, nome]), "arte %s/%s existe" % [m, nome])
	var Est: GDScript = load("res://scripts/autoload/estado.gd")
	var a: Node = Est.new()
	a.novo_jogo()
	# Peneira de cima: só enche quando o mundo tem alguém 2 níveis acima de quem chega
	a.estagio = 3
	a.estagio_max = 3
	var b3: int = a.base_estagio(3)
	a.descobertos.clear()
	a.descobertos.append_array([1, 2, 3, 4, 5, 6, 7, 8, b3, b3 + 1])
	_checar(not a.peneira_cima_ativa(), "Peneira de cima não enche sem alguém 2 acima de quem chega")
	_checar(not a.juntou_em_cima(), "junção não conta antes da Peneira de cima ligar")
	a.descobertos.append(b3 + 2)
	_checar(a.peneira_cima_ativa(), "Peneira de cima liga com alguém 2 acima de quem chega")
	var cheia := false
	for i in a.meta_peneira_cima():
		cheia = a.juntou_em_cima()
	_checar(cheia and a.barra_peneira() == Vector2i(a.meta_peneira_cima(), a.meta_peneira_cima()), "barra da Peneira de cima enche com as junções")
	a.zerar_peneira_cima()
	_checar(a.barra_peneira().x == 0, "barra da Peneira de cima zera depois do caixote")
	var pr: Dictionary = a.premios_peneira(3, {})
	_checar(int(pr["normal"]) == b3 + 1 and int(pr["craque"]) <= b3 + 1, "prêmio da Peneira de cima fica 1 abaixo do seu melhor (%s)" % str(pr))
	a.descobertos.append_array([b3 + 3, b3 + 4, b3 + 5])
	pr = a.premios_peneira(3, {})
	_checar(int(pr["normal"]) > b3 and int(pr["bom"]) > int(pr["normal"]) and int(pr["craque"]) < b3 + 5, "prêmios da Peneira de cima sobem por faixa sem passar do melhor (%s)" % str(pr))
	# Temporada nova: recomeça o campo e guarda o que é para sempre
	a.descobertos.clear()
	for t in range(1, 31):
		a.descobertos.append(t)
	a.almanaque.clear()
	a.almanaque.append_array(a.descobertos)
	a.moedas = 1.0e12
	a.upgrades = {"kombi": 5}
	a.figurinhas = 77
	a.skins.clear()
	a.skins.append("bola_dourada")
	a.trofeus = 4
	a.contagem = {"embaixadinha_recorde": 31}
	a.campos = {"2": [{"tier": 9, "x": 1.0, "y": 1.0}]}
	a.estagio = 4
	a.estagio_max = 4
	_checar(a.pode_temporada_nova(), "Temporada nova libera com o Rei")
	var m1: float = a.mult_temporada()
	a.nova_temporada()
	_checar(a.temporada == 2 and a.mult_temporada() > m1, "Temporada nova soma o bônus de cachê")
	_checar(a.moedas == 0.0 and a.upgrades.is_empty() and a.descobertos.size() == 1 and a.estagio == 1 and a.estagio_max == 1 and a.campos.is_empty(), "Temporada nova recomeça do terrão")
	_checar(a.figurinhas == 77 and "bola_dourada" in a.skins and a.trofeus == 4 and int(a.contagem.get("embaixadinha_recorde", 0)) == 31, "Temporada nova guarda figurinhas, skins, troféus e recordes")
	_checar(a.almanaque.size() == 30 and a.conhece(30) and not a.pode_temporada_nova(), "Almanaque não esquece ninguém")
	var fig: int = a.figurinhas
	a.registrar_descoberta(2)
	_checar(a.figurinhas == fig and not a.descoberta_rendeu, "redescobrir na Temporada nova não paga figurinha de novo")
	var b: Node = Est.new()
	b.desserializar(Est.migrar(JSON.parse_string(JSON.stringify(a.serializar()))))
	_checar(b.temporada == 2 and b.almanaque.size() == 30, "save guarda a temporada e o Almanaque")
	a.free()
	b.free()


# ------------------------------------------------------------------ lance do racha

func _traco(pontos: Array, n: int = 24) -> PackedVector2Array:
	## Traço na tela passando pelos pontos (em ordem), com n pedacinhos entre cada par.
	var r := PackedVector2Array()
	for i in range(1, pontos.size()):
		var a: Vector2 = pontos[i - 1]
		var b: Vector2 = pontos[i]
		for k in n:
			r.append(a.lerp(b, float(k) / n))
	r.append(pontos[pontos.size() - 1])
	return r


func _jogar_lance(j: LanceJogo, traco: PackedVector2Array, segundos: float = 0.55) -> String:
	var tp := j.soltar(traco, segundos)
	var limite := 0
	while j.estado == LanceJogo.Fase.BOLA and limite < 2000:
		j.passo(1.0 / 120.0)
		limite += 1
	return tp


func _fase(id: String) -> Dictionary:
	for f in LanceJogo.carregar_fases():
		if String(f["id"]) == id:
			return f
	return {}


func _testar_lance() -> void:
	LanceFisica.cx = 540.0
	LanceFisica.oy = 0.0
	var fases := LanceJogo.carregar_fases()
	_checar(fases.size() >= 5, "lance: tem pelo menos 5 fases")
	for f in fases:
		_checar(String(f.get("nome", "")) != "" and (f["objetivo"] as Dictionary).has("texto"), "lance: fase com nome e objetivo")
	# a câmera ida e volta
	for p in [Vector3(0, 0, 14), Vector3(-3, 0, 6), Vector3(2.5, 0, 10)]:
		var volta := LanceFisica.chao(LanceFisica.tela(p))
		_checar(volta.distance_to(p) < 0.01, "lance: tela e chão batem em %s" % str(p))
	var g := LanceFisica.no_gol(LanceFisica.tela(Vector3(-2, 1.5, 0)))
	_checar(g.distance_to(Vector3(-2, 1.5, 0)) < 0.01, "lance: boca do gol bate")
	_checar(absf(LanceFisica.y_linha_gol() - LanceFisica.Y_LINHA) < 0.5, "lance: linha do gol na altura certa")
	_checar(LanceFisica.na_linha(0, 1) == "gol" and LanceFisica.na_linha(4.5, 1) == "trave"
		and LanceFisica.na_linha(6, 1) == "fora" and LanceFisica.na_linha(0, 3.6) == "fora", "lance: gol, trave e fora")

	# chute no canto entra, no meio o goleiro pega
	var f1 := _fase("primeiro_gol")
	var j := LanceJogo.new(f1)
	var de := LanceFisica.tela(j.bola)
	var canto := LanceFisica.tela(Vector3(-3.9, 1.9, 0))
	_checar(j.prever(_traco([de, canto])).get("tipo") == "chute", "lance: traço até o gol é chute")
	_jogar_lance(j, _traco([de, de.lerp(canto, 0.5) + Vector2(-30, 0), canto]), 0.4)
	_checar(j.resultado == "gol", "lance: chute no canto é gol (deu %s)" % j.resultado)
	_checar(j.estrelas()[0] and j.estrelas()[1], "lance: gol com um chute só dá 2 estrelas")
	_checar("angulo" in j.estilos, "lance: canto alto conta ângulo")
	j = LanceJogo.new(f1)
	_jogar_lance(j, _traco([de, LanceFisica.tela(Vector3(0.3, 1.0, 0))]), 0.6)
	_checar(j.resultado == "defesa" or j.resultado == "cortou", "lance: chute no meio não entra (deu %s)" % j.resultado)
	j = LanceJogo.new(f1)
	_jogar_lance(j, _traco([de, LanceFisica.tela(Vector3(-2.0, 5.0, 0))]), 0.5)
	_checar(j.resultado == "fora", "lance: chute alto demais vai pra fora (deu %s)" % j.resultado)
	j = LanceJogo.new(f1)
	_jogar_lance(j, _traco([de, de.lerp(LanceFisica.tela(Vector3(-4.5, 1.2, 0)), 0.5) + Vector2(-30, 0), LanceFisica.tela(Vector3(-4.5, 1.2, 0))]), 0.4)
	_checar(j.resultado == "trave", "lance: na trave (deu %s)" % j.resultado)
	_checar(j.quantas_estrelas() == 0, "lance: sem gol, sem estrela")

	# passe: curvado passa, reto no zagueiro é cortado
	var f2 := _fase("tabela")
	j = LanceJogo.new(f2)
	de = LanceFisica.tela(j.bola)
	var parceiro := LanceFisica.tela(j.nos[1]["pos"])
	var tp := _jogar_lance(j, _traco([de, LanceFisica.tela(Vector3(1.2, 0, 13.0)), parceiro]), 0.7)
	_checar(tp == "passe" and j.dono == 1 and j.estado == LanceJogo.Fase.MIRANDO, "lance: passe chega no parceiro (dono %d, %s)" % [j.dono, j.resultado])
	j = LanceJogo.new(f2)
	var zag := LanceFisica.tela(j.zagueiros[0]["pos"])
	_jogar_lance(j, _traco([de, zag, parceiro]), 0.7)
	_checar(j.resultado == "cortou", "lance: passe em cima do zagueiro é cortado (deu %s)" % j.resultado)

	# passe por cima do zagueiro: chapéu
	var f4 := _fase("lencol")
	j = LanceJogo.new(f4)
	de = LanceFisica.tela(j.bola)
	parceiro = LanceFisica.tela(j.nos[1]["pos"])
	_jogar_lance(j, _traco([de, parceiro]), 0.12)
	_checar(j.alto and j.dono == 1, "lance: risco rápido é passe por cima e chega (dono %d, %s)" % [j.dono, j.resultado])
	_checar("chapeu" in j.estilos, "lance: bola por cima do zagueiro conta chapéu")

	# conduzir não passa do limite
	j = LanceJogo.new(f1)
	de = LanceFisica.tela(j.bola)
	tp = j.soltar(_traco([de, de + Vector2(-400, -60)]), 0.6)
	_checar(tp == "conduzir" and LanceFisica.comprimento3(j.caminho) <= 7.6, "lance: conduzir leva no máximo 7,5 m")
	_checar(j.soltar(_traco([de, de + Vector2(5, -10)]), 0.1) == "", "lance: traço curtinho não vale")

	# desafio do dia: mesmo dia, mesmo lance; dias diferentes mudam; sempre jogável
	var d1 := LanceJogo.desafio_do_dia(20000)
	_checar(JSON.stringify(d1) == JSON.stringify(LanceJogo.desafio_do_dia(20000)), "lance: desafio do dia repete no mesmo dia")
	var mudou := false
	for dia in range(20001, 20030):
		var d := LanceJogo.desafio_do_dia(dia)
		mudou = mudou or JSON.stringify(d) != JSON.stringify(d1)
		_checar((d["zagueiros"] as Array).size() >= 2, "lance: desafio tem zagueiros (dia %d)" % dia)
		var jd := LanceJogo.new(d)
		_checar(jd.nos.size() == 1 + (d["parceiros"] as Array).size(), "lance: desafio monta o time")
	_checar(mudou, "lance: desafio muda com o dia")
	# estrelas guardadas e pagamento
	var est: Node = root.get_node_or_null("Estado")
	if est == null:
		_checar(false, "lance: Estado carregado")
		return
	est.novo_jogo()
	var pago: Dictionary = est.registrar_lance("primeiro_gol", 2)
	_checar(int(est.lances["primeiro_gol"]) == 2 and int(pago["novas"]) == 2 and float(pago["moedas"]) > 0.0, "lance: guarda estrelas e paga")
	_checar(int(est.registrar_lance("primeiro_gol", 1)["novas"]) == 0 and int(est.lances["primeiro_gol"]) == 2, "lance: pior resultado não apaga as estrelas")
	var salvo: Dictionary = est.serializar()
	est.novo_jogo()
	_checar(est.lances.is_empty(), "lance: jogo novo zera os lances")
	est.desserializar(salvo)
	_checar(int(est.lances.get("primeiro_gol", 0)) == 2, "lance: estrelas voltam do save")
	est.lances["dia"] = 3
	est.dia_desafio = 1
	est.conferir_desafio()
	_checar(not est.lances.has("dia") and est.dia_desafio == est.hoje(), "lance: virou o dia, desafio zera")


func _testar_peneira_lance() -> void:
	LanceFisica.cx = 540.0
	LanceFisica.oy = 0.0
	var r1 := RandomNumberGenerator.new()
	r1.seed = 5
	var r2 := RandomNumberGenerator.new()
	r2.seed = 5
	var bolas: Array = []
	for k in 5:
		var b := LanceJogo.bola_peneira(k, r1, 1)
		bolas.append(b)
		_checar(b == LanceJogo.bola_peneira(k, r2, 1), "peneira: mesma semente, mesma bola %d" % k)
		_checar((b.get("pneu", []) as Array).size() == 3, "peneira: bola %d tem pneu" % k)
		var p: Array = b["pneu"]
		_checar(LanceFisica.na_linha(float(p[0]), float(p[1])) == "gol", "peneira: pneu %d dentro do gol" % k)
	_checar((bolas[3]["zagueiros"] as Array).size() == 3 and float(bolas[3]["zaga"]["vel"]) == 0.0, "peneira: bola 4 tem barreira parada")
	_checar((bolas[0]["zagueiros"] as Array).is_empty(), "peneira: primeira bola é livre")
	# chute direto no pneu da primeira bola (no canto alto) entra e vale 3
	var f: Dictionary = bolas[0].duplicate(true)
	f["pneu"] = [-3.2, 2.15, 0.9]
	f["voce"] = [0.0, 14.0]
	var j := LanceJogo.new(f)
	var de := LanceFisica.tela(j.bola)
	_jogar_lance(j, _traco([de, LanceFisica.tela(Vector3(-3.2, 2.15, 0))]), 0.35)
	_checar(j.resultado == "gol" and "pneu" in j.estilos and j.pontos_peneira() >= 3, "peneira: chute no pneu entra e vale 3 (%s %s)" % [j.resultado, str(j.estilos)])
	# gol longe do pneu vale 1 (ou mais com estilo), sem pneu
	f["pneu"] = [3.2, 2.15, 0.7]
	j = LanceJogo.new(f)
	de = LanceFisica.tela(j.bola)
	_jogar_lance(j, _traco([de, LanceFisica.tela(Vector3(-3.4, 1.0, 0))]), 0.35)
	_checar(j.resultado != "gol" or (not "pneu" in j.estilos and j.pontos_peneira() >= 1), "peneira: gol fora do pneu não conta pneu")
	var est: Node = root.get_node_or_null("Estado")
	var cfg: Dictionary = (root.get_node_or_null("GameData") as Node).call("bal", "peneira_lance", {})
	var lim: Array = cfg.get("limiares", [])
	_checar(lim.size() == 2 and int(lim[0]) < int(lim[1]), "peneira: limiares de bom e craque")
	_checar(est != null, "peneira: Estado existe")
