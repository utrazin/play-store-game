class_name Relatorio
extends RefCounted
## Texto do relatório da jogatina (Ajustes > Relatório). Feito para colar num chat:
## um resumo em cima e a linha do tempo dos últimos eventos embaixo.

const MAX_LINHAS_TEMPO := 200


## `extras`: {"por_segundo": float, "em_campo": Array[int], "vagas": int}
static func gerar(extras: Dictionary) -> String:
	var l: PackedStringArray = []
	l.append("RELATÓRIO DA PELADA (Da Pelada ao Rei)")
	l.append("Gerado em %s (hora do aparelho), %s" % [Time.get_datetime_string_from_system(false, true), OS.get_name()])
	l.append("Tempo jogado: %s em %d sessões" % [_tempo(Estado.tempo_jogado), maxi(1, Estado.sessoes)])
	l.append("Cachê agora: R$ %s | rendendo R$ %s por segundo" % [Economia.milhar(Estado.moedas), Economia.curto(float(extras.get("por_segundo", 0.0)))])
	var mt := Estado.meu_time
	l.append("Time: %s (%s) | escudo %s com %s | camisa %s | cores %s e %s%s" % [String(mt.get("nome", "")),
		MeuTime.sigla(String(mt.get("nome", ""))), String(mt.get("forma", "")), String(mt.get("simbolo", "")),
		String(mt.get("padrao", "")), String(mt.get("cor1", "")), String(mt.get("cor2", "")),
		"" if Estado.time_criado else " (ainda não montou)"])
	var maior := Estado.maior_descoberto()
	l.append("Maior boleiro: %s (nível %d) | descobertos: %s" % [_nome(maior), maior, _lista(Estado.descobertos)])
	var em_campo: Array = extras.get("em_campo", [])
	em_campo.sort()
	l.append("Em campo: %d de %d | níveis: %s" % [em_campo.size(), int(extras.get("vagas", 0)), _lista(em_campo)])
	l.append("Peneira: %d de %d | moleques sem sorte seguidos: %d | troféus: %d" % [Estado.peneira, Estado.meta_peneira(), Estado.sem_sorte, Estado.trofeus])
	var ups: PackedStringArray = []
	for id: String in Estado.upgrades:
		ups.append("%s %d" % [String(GameData.upgrade(id).get("nome", id)), int(Estado.upgrades[id])])
	l.append("Melhorias: %s" % (", ".join(ups) if not ups.is_empty() else "nenhuma"))
	l.append("")
	l.append("TOTAIS")
	var c := Estado.contagem
	l.append("Juntou: %d | moleques que entraram: %d (sorte %d, sorte grande %d, Peneira %d)" % [
		int(c.get("fusao", 0)), int(c.get("caixote", 0)), int(c.get("caixote_sorte", 0)),
		int(c.get("caixote_sorte2", 0)), int(c.get("caixote_peneira", 0))])
	l.append("Toques: Kombi %d, boleiro %d | moedas pegas: %d (gandula %d)" % [
		int(c.get("toque_kombi", 0)), int(c.get("toque_boleiro", 0)), int(c.get("moeda", 0)), int(c.get("moeda_gandula", 0))])
	l.append("Poderes pegos: %d | rachas: %d (ganhou %d) | dispensas: %d (desistiu %d)" % [
		int(c.get("poder", 0)), int(c.get("racha", 0)), int(c.get("racha_vitoria", 0)),
		int(c.get("dispensa_sim", 0)), int(c.get("dispensa_nao", 0))])
	l.append("Campo cheio: %d vezes | compras: %d" % [int(c.get("campo_cheio", 0)), int(c.get("compra", 0))])
	l.append("")
	var evs := Estado.eventos
	var ini := maxi(0, evs.size() - MAX_LINHAS_TEMPO)
	l.append("LINHA DO TEMPO (últimos %d eventos, tempo de jogo)" % (evs.size() - ini))
	for i in range(ini, evs.size()):
		var e: Array = evs[i]
		var txt := _evento(String(e[1]), e[2] if e.size() > 2 else {})
		if txt != "":
			l.append("%s  %s" % [_tempo(float(e[0])), txt])
	return "\n".join(l)


static func _evento(nome: String, d: Dictionary) -> String:
	match nome:
		"sessao":
			var fora := float(d.get("fora_s", 0.0))
			return "abriu o jogo" + (" (ficou fora %s)" % _tempo(fora) if fora > 60.0 else "")
		"offline":
			return "rendeu R$ %s enquanto estava fora" % Economia.curto(float(d.get("valor", 0.0)))
		"caixote", "entrou":
			var t := int(d.get("tier", 1))
			var extra := ""
			if bool(d.get("peneira", false)):
				extra = " [Peneira]"
			elif int(d.get("sorte", 0)) > 0:
				extra = " [sorte +%d]" % int(d.get("sorte", 0))
			return "entrou em campo: %s (nível %d)%s" % [_nome(t), t, extra]
		"fusao":
			var t := int(d.get("tier", 2))
			return "juntou dois nível %d: virou %s (nível %d)" % [t - 1, _nome(t), t]
		"descoberta":
			var t := int(d.get("tier", 1))
			return "NOVO BOLEIRO: %s (nível %d)" % [_nome(t), t]
		"compra":
			return "comprou %s nível %d por R$ %s" % [String(GameData.upgrade(String(d.get("id", ""))).get("nome", d.get("id", ""))),
				int(d.get("nivel", 0)), Economia.curto(float(d.get("custo", 0.0)))]
		"dispensa_sim":
			var t := int(d.get("tier", 1))
			return "dispensou %s (nível %d)" % [_nome(t), t]
		"dispensa_nao":
			return "desistiu de dispensar (nível %d)" % int(d.get("tier", 1))
		"racha":
			var txt := "racha vs %s: %s (chance %s, mandou níveis %s), +R$ %s" % [String(d.get("rival", "?")),
				"GANHOU" if bool(d.get("venceu", false)) else "perdeu", Economia.porcento(float(d.get("chance", 0.0))),
				_lista(d.get("niveis", [])), Economia.curto(float(d.get("premio", 0.0)))]
			if d.has("modo"):
				txt += " | %s %s" % [String(d["modo"]), String(d.get("placar", ""))]
				if String(d.get("penaltis", "")) != "":
					txt += " (pênaltis %s)" % String(d["penaltis"])
				var lances: Array = d.get("lances", [])
				if not lances.is_empty():
					txt += " | lances " + ", ".join(PackedStringArray(lances))
			return txt
		"time":
			return "montou o time: %s (camisa %s, %s)" % [String(d.get("nome", "")), String(d.get("padrao", "")), String(d.get("cores", ""))]
		"tutorial":
			return "viu o tutorial: %s" % String(d.get("qual", ""))
		"poder":
			return "pegou o poder %s" % String(GameData.poder(String(d.get("tipo", ""))).get("nome", d.get("tipo", "")))
		"peneira":
			var degraus: Array = d.get("escada", [])
			return "Peneira: trouxe %s (nível %d), %d acertos | escada %s" % [_nome(int(d.get("tier", 1))),
				int(d.get("tier", 1)), int(d.get("acertos", 0)), _lista(degraus)]
	return nome


static func _nome(tier: int) -> String:
	return GameData.nome_exibido(GameData.jogador_por_tier(tier))


static func _lista(a: Array) -> String:
	var p: PackedStringArray = []
	for x: Variant in a:
		p.append(str(int(x)))
	return ", ".join(p) if not p.is_empty() else "nenhum"


static func _tempo(s: float) -> String:
	var t := int(s)
	if t >= 3600:
		return "%dh%02d" % [t / 3600, (t % 3600) / 60]
	return "%02d:%02d" % [t / 60, t % 60]
