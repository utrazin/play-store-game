extends Node2D
## Tela principal da Várzea.
## Monta as camadas, cuida do toque (pegar, arrastar, juntar, tocar, dispensar),
## da produção, dos caixotes da Kombi, das moedas no chão, das bolinhas de poder,
## do racha contra os times do bairro, das melhorias e do save.
##
## Modo de captura (para os prints do diário):
##   godot --path . -- --captura=/caminho/da/pasta

const LARG := 1080.0
const ARRASTE_MIN := 14.0
const RAIO_PAR := 110.0
const ALTURAS_FUNDO: Array[int] = [1920, 2160, 2340, 2400]
const COR_CEU := Color("#3c2a6b")
## cor do céu acima do fundo (telas mais altas que a arte), igual ao topo de cada fundo
const CEU_DO_MUNDO := {"": COR_CEU, "estadio/": Color("#2f6fd0"), "noite/": Color("#080e26"), "copa/": Color("#4a348c")}
const COR_FORA := Color("#2a160b")
const VINHETA := Color("#1a0800")
const MAX_MOEDAS := 8
## Onde a tábua da Peneira fica pendurada, relativo ao fundo (entre os postes do varal velho).
const PENEIRA_NO_FUNDO := Vector2(394, 328)
const POSTES_X: Array[float] = [384.0, 626.0]
const PILULAS := Vector2(56, 612)
const TROFEUS := Vector2(1010, 612)

var _h := 1920.0
var _tela: Node2D
var _fundo: Sprite2D
var _ceu: ColorRect
var _placa_peneira: PlacaPeneira
var _campo: Node2D
var _efeitos: Node2D
var _arrasto: Node2D
var _vinheta: Node2D
var _moldura: Node2D
var _sobre_campo: Node2D
var _pilulas: Node2D
var _trofeus: Node2D
var _trofeus_txt: Label
var _hud: Hud
var _voo: Node2D
var _painel: PainelUpgrades
var _avisos: Node2D
var _aviso: Aviso
var _descoberta: Descoberta
var _confirmar: Confirmar
var _time_tela: TimeTela
var _tutorial: Tutorial
var _embaixadinha: EmbaixadinhaTela
var _racha_tela: RachaTela
var _subida: SubidaTela
var _estagios: EstagiosTela
var _contratar: ContratarTela
var _volta: VoltaTela
var _quadro: QuadroTela
var _vestiario: VestiarioTela
var _ajustes: AjustesTela
var _almanaque: AlmanaqueTela
var _loja: LojaTela
var _cerimonia: CerimoniaTela
var _t_laterais := 0.0
## Cachê da última volta (para o x3 da tela "Enquanto você tava fora").
var _ganho_volta := 0.0
var _testes: TestesTela
## Durante a subida de estágio a faixa de "novo boleiro" não aparece (a festa é outra).
var _subindo := false
var _kombi: Kombi
var _meio_fio: MeioFio
var _t_porteiro := 0.0
var _dica_dispensa: Label

var _boleiros: Array[Boleiro] = []
var _caixotes: Array[Caixote] = []
var _moedas: Array[MoedaChao] = []
var _bolinhas: Array[Bolinha] = []
var _cachorro: Cachorro
var _ultimo_cachorro := ""

# toque
var _dedo := -1
var _dedo_ini := Vector2.ZERO
var _dedo_pos := Vector2.ZERO
var _alvo_toque: Boleiro
var _arrastando: Boleiro
var _pega_offset := Vector2.ZERO
var _ultimo_x := 0.0
var _botao := ""

var _t_save := 0.0
var _t_cachorro := 25.0
var _t_aviso_cheio := 0.0
var _t_poder := 40.0
var _t_roupeiro := 0.0
var _t_junta := 0.0
var _ultimo_time := ""
var _rng_racha := RandomNumberGenerator.new()
var _t_convites := 0.0
var _pausado_em := 0
var _captura := ""
var _t_conta := 0.0
var _prod_cache := 0.0
var _sobre_par: Boleiro
var _ultimo_flash: ColorRect
var _sem_save := false
## O ?lance da web só vale na primeira vez (voltar do racha cai no campo).
static var _lance_visto := false


func _ready() -> void:
	randomize()
	_captura = _arg_captura()
	if _captura == "" and not _lance_visto and _pediu_lance():
		_lance_visto = true
		Estado.carregar()
		get_tree().change_scene_to_file.call_deferred("res://scenes/lance.tscn")
		return
	_sem_save = _captura != ""
	if _sem_save:
		Estado.novo_jogo()
	else:
		Estado.carregar()
	# um estágio que não está mais pronto (save de outra versão) volta para a Várzea
	if not GameData.estagio_pronto(Estado.estagio):
		Estado.trocar_estagio(1)
	Estado.coletar_campo = _coletar_campo
	_t_poder = float(GameData.bal("poder_primeiro_s", 40.0))
	_montar()
	get_viewport().size_changed.connect(_relayout)
	_aplicar_tema()
	_relayout()
	_carregar_campo()
	_hud.atualizar_placar(Estado.moedas)
	Estado.descoberta.connect(_ao_descobrir)
	Estado.poderes_mudaram.connect(_montar_pilulas)
	_montar_pilulas()
	_atualizar_trofeus()
	if _captura == "" and not LanceTela.volta_peneira.is_empty():
		_voltar_da_peneira.call_deferred()
	if _captura != "":
		_rodar_captura.call_deferred()
	elif not Estado.time_criado:
		_abrir_time.call_deferred(true)
	elif Estado.recomecou:
		Estado.recomecou = false
		_aviso.mostrar("O jogo mudou bastante, então a pelada recomeçou do zero.", 4.0)
	elif Estado.segundos_fora > 60.0:
		_ganho_offline(Estado.segundos_fora)
	if _captura == "":
		Estado.sessoes += 1
		Estado.registrar_evento("sessao", {"fora_s": Estado.segundos_fora})


func _arg_captura() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--captura="):
			return a.trim_prefix("--captura=")
	return ""


# ------------------------------------------------------------------ montagem

func _montar() -> void:
	_tela = Node2D.new()
	add_child(_tela)
	Juice.alvo_tremor = _tela
	_ceu = ColorRect.new()
	_ceu.color = COR_CEU
	_ceu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(_ceu)
	_fundo = Sprite2D.new()
	_fundo.centered = false
	_tela.add_child(_fundo)
	_placa_peneira = PlacaPeneira.new()
	_tela.add_child(_placa_peneira)
	_campo = Node2D.new()
	_campo.y_sort_enabled = true
	_tela.add_child(_campo)
	_efeitos = Node2D.new()
	_tela.add_child(_efeitos)
	_arrasto = Node2D.new()
	_tela.add_child(_arrasto)
	_vinheta = Node2D.new()
	_vinheta.draw.connect(_desenhar_vinheta)
	_tela.add_child(_vinheta)
	# fora da faixa de 1080 (computador, tablet): tampa o que passa da borda do campo,
	# para o cachorro e as moedas não aparecerem andando no escuro
	_moldura = Node2D.new()
	_moldura.draw.connect(_desenhar_moldura)
	_tela.add_child(_moldura)
	_sobre_campo = Node2D.new()
	_tela.add_child(_sobre_campo)
	_pilulas = Node2D.new()
	_pilulas.position = PILULAS
	_sobre_campo.add_child(_pilulas)
	_trofeus = Node2D.new()
	_trofeus.position = TROFEUS
	_sobre_campo.add_child(_trofeus)
	_trofeus.add_child(GameData.sprite("trofeu"))
	_trofeus_txt = Texto.rotulo("", Texto.BOWLBY, 34, Color("#ffd23f"), Vector2(-40, 14), Texto.Ancora.FIM, 8, Texto.TINTA, 140.0)
	_trofeus.add_child(_trofeus_txt)
	_hud = Hud.new()
	_tela.add_child(_hud)
	_voo = Node2D.new()
	_tela.add_child(_voo)
	_painel = PainelUpgrades.new()
	_tela.add_child(_painel)
	_avisos = Node2D.new()
	_tela.add_child(_avisos)
	_aviso = Aviso.new()
	_avisos.add_child(_aviso)
	_descoberta = Descoberta.new()
	_tela.add_child(_descoberta)
	_embaixadinha = EmbaixadinhaTela.new()
	_tela.add_child(_embaixadinha)
	_confirmar = Confirmar.new()
	_tela.add_child(_confirmar)
	_racha_tela = RachaTela.new()
	_racha_tela.pediu_jogo = _jogar_racha
	_racha_tela.fechou = func() -> void: _atualizar_hud()
	_racha_tela.quer_lobby = _abrir_vestiario_racha
	_tela.add_child(_racha_tela)
	_time_tela = TimeTela.new()
	_tela.add_child(_time_tela)
	_estagios = EstagiosTela.new()
	_tela.add_child(_estagios)
	_contratar = ContratarTela.new()
	_contratar.pedir_contrato = _contratar_boleiro
	_tela.add_child(_contratar)
	_quadro = QuadroTela.new()
	_quadro.producao = func() -> float: return _prod_cache
	_quadro.pegou.connect(_ao_pegar_premio)
	_tela.add_child(_quadro)
	_vestiario = VestiarioTela.new()
	_vestiario.mudou.connect(_ao_mudar_skin)
	_vestiario.quer_time.connect(func() -> void: _abrir_time(false, true))
	_tela.add_child(_vestiario)
	_almanaque = AlmanaqueTela.new()
	_tela.add_child(_almanaque)
	_loja = LojaTela.new()
	_tela.add_child(_loja)
	_cerimonia = CerimoniaTela.new()
	_tela.add_child(_cerimonia)
	_ajustes = AjustesTela.new()
	_ajustes.versao = "versão %s  ·  %s" % [String(ProjectSettings.get_setting("application/config/version", "dev")), OS.get_name()]
	_ajustes.pediu.connect(_ao_pedir_ajuste)
	_tela.add_child(_ajustes)
	Estado.opcoes_mudaram.connect(_aplicar_opcoes)
	_aplicar_opcoes(false)
	_volta = VoltaTela.new()
	_volta.preco_x3 = int(GameData.retorno.get("volta_x3_figurinhas", 15))
	_volta.escolheu.connect(_ao_escolher_volta)
	_tela.add_child(_volta)
	_testes = TestesTela.new()
	_tela.add_child(_testes)
	_subida = SubidaTela.new()
	_tela.add_child(_subida)
	_tutorial = Tutorial.new()
	_tela.add_child(_tutorial)

	_kombi = Kombi.new()
	_kombi.progresso = clampf(Estado.spawn_progresso, 0.0, 0.99)
	_kombi.tem_vaga = func() -> bool: return not Estado.meio_fio_cheio()
	_kombi.soltou.connect(_kombi_soltou)
	_kombi.lotado.connect(func() -> void: _avisar_meio_fio(false))
	_campo.add_child(_kombi)
	_meio_fio = MeioFio.new()
	_campo.add_child(_meio_fio)
	_dica_dispensa = Texto.rotulo("solta pra dispensar", Texto.KALAM, 36, Texto.CREME, Vector2.ZERO, Texto.Ancora.MEIO, 10, Color("#b3001e"), 460.0)
	_dica_dispensa.visible = false
	_efeitos.add_child(_dica_dispensa)

	Estado.moedas_mudaram.connect(func(v: float) -> void: _hud.atualizar_placar(v))
	Estado.upgrades_mudaram.connect(_ao_comprar)


func _relayout() -> void:
	var vp := get_viewport_rect().size
	_h = maxf(1920.0, vp.y)
	_tela.position = Vector2(floorf((vp.x - LARG) * 0.5), 0)
	Juice.base_mudou(_tela.position)
	var alt := ALTURAS_FUNDO[0]
	for a in ALTURAS_FUNDO:
		if a <= int(_h):
			alt = a
	GameData.aplicar(_fundo, "%sfundo_%d" % [GameData.prefixo_arte(Estado.estagio), alt])
	_fundo.position = Vector2(0, _h - alt)
	_aplicar_skin_campo(alt)
	_ceu.position = Vector2(-2000, -10)
	_ceu.size = Vector2(LARG + 4000, _h - alt + 12)
	_placa_peneira.position = _fundo.position + PENEIRA_NO_FUNDO
	_placa_peneira.arame_ini = Vector2(POSTES_X[0] - PENEIRA_NO_FUNDO.x, -6)
	_placa_peneira.arame_fim = Vector2(POSTES_X[1] - PENEIRA_NO_FUNDO.x, -6)
	_kombi.position = Vector2(806, _h - 412)
	_meio_fio.position = Vector2(0, _h - 404)
	_dica_dispensa.position = _kombi.position + Vector2(-210, -470 - Texto.KALAM.get_ascent(36))
	if not _kombi.has_meta("balao"):
		_kombi.montar_balao(_efeitos)
		_kombi.set_meta("balao", true)
	_hud.posicionar(_h)
	_aviso.position = Vector2(540, 500)
	_painel.area_tela = Rect2(-_tela.position.x - 10, -10, vp.x + 20, _h + 20)
	_descoberta.area_tela = Rect2(-_tela.position.x - 10, -10, vp.x + 20, _h + 20)
	_confirmar.area_tela = _descoberta.area_tela
	_embaixadinha.area_tela = _descoberta.area_tela
	_racha_tela.area_tela = _descoberta.area_tela
	_time_tela.area_tela = _descoberta.area_tela
	_tutorial.area_tela = _descoberta.area_tela
	_estagios.area_tela = _descoberta.area_tela
	_contratar.area_tela = _descoberta.area_tela
	_quadro.area_tela = _descoberta.area_tela
	_vestiario.area_tela = _descoberta.area_tela
	_almanaque.area_tela = _descoberta.area_tela
	_loja.area_tela = _descoberta.area_tela
	_cerimonia.area_tela = _descoberta.area_tela
	_ajustes.area_tela = _descoberta.area_tela
	_volta.area_tela = _descoberta.area_tela
	_testes.area_tela = _descoberta.area_tela
	_subida.area_tela = _descoberta.area_tela
	if _time_tela.ativo:
		_time_tela._posicionar()
	_atualizar_evitar()
	for b in _boleiros:
		b.position = _prender(b.position)
	_vinheta.queue_redraw()
	_moldura.queue_redraw()
	queue_redraw()


func _draw() -> void:
	# fora da faixa de 1080 (tablets): madeira escura
	draw_rect(Rect2(Vector2(-10, -10), get_viewport_rect().size + Vector2(20, 20)), COR_FORA)


func _desenhar_moldura() -> void:
	var vp := get_viewport_rect().size
	var x0 := -_tela.position.x
	if x0 < 0.0:
		_moldura.draw_rect(Rect2(x0 - 10.0, -10.0, -x0 + 10.0, vp.y + 20.0), COR_FORA)
		_moldura.draw_rect(Rect2(LARG, -10.0, vp.x + x0 - LARG + 10.0, vp.y + 20.0), COR_FORA)


func _desenhar_vinheta() -> void:
	var cima := _h * 0.2
	var baixo := _h * 0.8
	var c0 := Color(VINHETA, 0.35)
	var c1 := Color(VINHETA, 0.0)
	var c2 := Color(VINHETA, 0.45)
	_vinheta.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(LARG, 0), Vector2(LARG, cima), Vector2(0, cima)]),
		PackedColorArray([c0, c0, c1, c1]))
	_vinheta.draw_polygon(PackedVector2Array([Vector2(0, baixo), Vector2(LARG, baixo), Vector2(LARG, _h), Vector2(0, _h)]),
		PackedColorArray([c1, c1, c2, c2]))


## Área onde os boleiros andam (o ponto do pé).
func _limites() -> Rect2:
	return Rect2(90, 700, 900, _h - 420 - 700)


func _prender(p: Vector2) -> Vector2:
	var l := _limites()
	return Vector2(clampf(p.x, l.position.x, l.end.x), clampf(p.y, l.position.y, l.end.y))


## Áreas onde boleiro e caixote não param: a Kombi e o meio-fio.
func _areas_evitar() -> Array[Rect2]:
	var r: Array[Rect2] = [_kombi.area_corpo().grow_individual(40, 60, 40, 30)]
	if _meio_fio and _meio_fio.visible:
		r.append(_meio_fio.area().grow_individual(0, 30, 0, 0))
	return r


func _atualizar_evitar() -> void:
	var ev := _areas_evitar()
	var lim := _limites()
	for b in _boleiros:
		b.limites = lim
		b.evitar = ev


## Um ponto livre do campo (fora da Kombi e do racha).
func _ponto_livre(perto_de_baixo: bool = false) -> Vector2:
	var ev := _areas_evitar()
	var lim := _limites()
	var p := lim.get_center()
	for i in 14:
		var y0 := lim.position.y + (lim.size.y * 0.35 if perto_de_baixo else 0.0)
		p = Vector2(randf_range(lim.position.x + 40, lim.end.x - 40), randf_range(y0, lim.end.y))
		var ok := true
		for r in ev:
			if r.has_point(p):
				ok = false
		if ok:
			return p
	return p


func _ocupado() -> int:
	return _boleiros.size() + _caixotes.size()


# ------------------------------------------------------------------ boleiros e caixotes

func _carregar_campo() -> void:
	for c: Dictionary in Estado.campo:
		var pos := _prender(Vector2(float(c["x"]), float(c["y"])))
		if bool(c.get("caixote", false)):
			var cx := _criar_caixote(c, pos)
			cx.ja_no_chao()
		else:
			var t := clampi(int(c["tier"]), Estado.base_estagio(), Estado.topo_estagio())
			_criar_boleiro(t, pos, false)
	if _ocupado() == 0:
		_criar_boleiro(Estado.base_estagio(), _prender(Vector2(380, 1040)), false)
	_meio_fio.sincronizar()
	_atualizar_peneira()
	_atualizar_hud()


func _criar_boleiro(tier: int, pos: Vector2, entrando: bool) -> Boleiro:
	var b := Boleiro.new()
	b.configurar(tier)
	b.lado = "d" if randf() < 0.5 else "e"
	b.position = pos
	b.limites = _limites()
	b.evitar = _areas_evitar()
	b.soltou_moeda.connect(_soltar_moeda)
	_campo.add_child(b)
	_boleiros.append(b)
	if entrando:
		b.entrar(false)
	return b


func _criar_caixote(info: Dictionary, pos: Vector2) -> Caixote:
	var c := Caixote.new()
	c.configurar(info)
	c.position = pos
	c.abriu.connect(_abriu_caixote)
	_campo.add_child(c)
	_caixotes.append(c)
	return c


func _remover_boleiro(b: Boleiro) -> void:
	_boleiros.erase(b)
	b.queue_free()


func _coletar_campo() -> Array:
	var out: Array = []
	for b in _boleiros:
		if is_instance_valid(b):
			out.append({"tier": b.tier, "x": roundf(b.position.x), "y": roundf(b.position.y)})
	for c in _caixotes:
		if is_instance_valid(c) and not c.aberto:
			out.append({"tier": c.tier, "x": roundf(c.position.x), "y": roundf(c.position.y),
				"caixote": true, "peneira": c.peneira, "sorte": c.sorte})
	return out


func _producao() -> float:
	var tiers: Array = []
	for b in _boleiros:
		if not b.no_racha:
			tiers.append(b.tier)
	return Economia.producao(tiers, Estado.tabela_cache(), Estado.mult_cache())


func _atualizar_hud() -> void:
	_t_conta = 0.0
	_hud.atualizar_campo(_ocupado(), Estado.capacidade())
	_hud.atualizar_por_segundo(_producao() + Estado.producao_fora())
	_hud.atualizar_contador(Estado.quantos_da_pra_comprar())


func _atualizar_peneira() -> void:
	var b := Estado.barra_peneira()
	_placa_peneira.atualizar(b.x, b.y)


# ------------------------------------------------------------------ laço

func _process(delta: float) -> void:
	_t_conta -= delta
	if _t_conta <= 0.0:
		_t_conta = 0.25
		_prod_cache = _producao() + Estado.producao_fora()
		_hud.atualizar_por_segundo(_prod_cache)
		_hud.atualizar_contador(Estado.quantos_da_pra_comprar())
	_t_laterais -= delta
	if _t_laterais <= 0.0:
		_t_laterais = 0.5
		_hud.atualizar_laterais(Estado.novidades(), Estado.bau_falta(), Estado.torcida_falta())
	if _prod_cache > 0.0:
		Estado.ganhar(_prod_cache * delta)
	_t_aviso_cheio = maxf(0.0, _t_aviso_cheio - delta)
	if _arrastando:
		_atualizar_arrasto()
	_t_cachorro -= delta
	if _t_cachorro <= 0.0 and _cachorro == null:
		_soltar_cachorro()
	_passar_poderes(delta)
	_passar_ajudantes(delta)
	_passar_porteiro(delta)
	_passar_racha(delta)
	_kombi_transparente()
	if not _sem_save:
		_t_save += delta
		if _t_save >= float(GameData.bal("autosave_s", 10)):
			_t_save = 0.0
			Estado.salvar()


## A Kombi fica meio transparente quando tem alguém atrás dela.
func _kombi_transparente() -> void:
	var corpo := _kombi.area_lataria()
	var atras := false
	for b in _boleiros:
		if b.visible and b.get_parent() == _campo and b.position.y < _kombi.position.y and corpo.intersects(b.area_toque()):
			atras = true
			break
	if not atras:
		for c in _caixotes:
			if c.position.y < _kombi.position.y and corpo.intersects(c.area_toque()):
				atras = true
				break
	_kombi.transparente(atras)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			if not _sem_save and is_node_ready():
				Estado.salvar()
				_pausado_em = int(Time.get_unix_time_from_system())
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if _pausado_em > 0 and not _sem_save:
				var fora := float(int(Time.get_unix_time_from_system()) - _pausado_em)
				_pausado_em = 0
				if fora > 60.0:
					Estado.sessoes += 1
					Estado.registrar_evento("sessao", {"fora_s": fora})
					_ganho_offline(fora)


func _ganho_offline(segundos: float) -> void:
	var chegaram := Estado.chegadas_offline(segundos)
	if chegaram > 0:
		_meio_fio.sincronizar()
		Estado.registrar_evento("chegaram_offline", {"quantos": chegaram})
	var ganho := Economia.ganho_offline(_producao() + Estado.producao_fora(), segundos, Estado.horas_offline(), Estado.taxa_offline())
	# o cachê entra já, para fechar o jogo na tela da volta não perder nada
	if ganho >= 1.0:
		Estado.ganhar(ganho)
		Estado.registrar_evento("offline", {"valor": ganho})
	if segundos >= float(GameData.retorno.get("volta_tela_s", 300)):
		_ganho_volta = ganho
		_volta.abrir({"segundos": segundos, "ganho": ganho, "fila": Estado.fila.size(), "racha": not (Estado.racha["convites"] as Array).is_empty(),
			"presente": Estado.presente_pronto(), "bau": Estado.bau_pronto()})
		return
	if ganho < 1.0:
		return
	_aviso.mostrar("Enquanto você tava fora, a pelada rendeu R$ %s" % Economia.curto(ganho), 3.6)
	_hud.pulsar_placar()


## Pegar na tela da volta: a lata despeja as moedas no placar; o x3 paga o dobro a mais.
func _ao_escolher_volta(mult: float) -> void:
	var extra := 0.0
	if mult > 1.0 and Estado.gastar_figurinhas(_volta.preco_x3):
		extra = _ganho_volta * (mult - 1.0)
		Estado.ganhar(extra)
		Estado.registrar_evento("volta_x3", {"extra": extra})
	var total := _ganho_volta + extra
	if total >= 1.0:
		_flutuar("+" + Texto.dinheiro(total), Vector2(540, 380), 60)
		Faiscas.soltar(_voo, Vector2(540, 300), Faiscas.Tipo.MOEDAS, 16, 1.0)
	_hud.pulsar_placar()
	Juice.som("moeda")
	_ganho_volta = 0.0
	var lembrar: Array[String] = []
	if Estado.presente_pronto():
		lembrar.append("o presente do dia")
	if Estado.bau_pronto():
		lembrar.append("o baú")
	if not lembrar.is_empty():
		_aviso.mostrar("Na lateral esquerda tem %s esperando." % " e ".join(lembrar), 3.0)


## Baú do vestiário: abre na hora se o cronômetro zerou; senão diz quanto falta.
func _abrir_bau() -> void:
	var r := Estado.abrir_bau(_prod_cache)
	var onde := _hud.centro_lateral("bau")
	if r.is_empty():
		_aviso.mostrar("O baú do vestiário abre de novo em %s." % Economia.segundos(float(Estado.bau_falta())), 2.6)
		return
	var txt := "+" + Texto.dinheiro(float(r["cache"]))
	if int(r["figurinhas"]) > 0:
		txt += " e %d figurinhas" % int(r["figurinhas"])
	_ao_pegar_premio(txt, onde + Vector2(150, 0), int(r["figurinhas"]), float(r["cache"]))
	Juice.som("compra")
	_hud.atualizar_laterais(Estado.novidades(), Estado.bau_falta(), Estado.torcida_falta())


## Um prêmio saiu da lousa ou do baú: texto subindo, faíscas e placar pulando.
func _ao_pegar_premio(texto: String, onde: Vector2, figurinhas: int, cache: float) -> void:
	_flutuar(texto, onde + Vector2(0, -60), 44, Color("#fff3dc"))
	if cache > 0.0:
		Faiscas.soltar(_voo, onde, Faiscas.Tipo.MOEDAS, 10, 0.9)
		_hud.pulsar_placar()
	if figurinhas > 0:
		Faiscas.soltar(_voo, onde, Faiscas.Tipo.ESTRELAS, 10, 0.9)
	_hud.atualizar_laterais(Estado.novidades(), Estado.bau_falta(), Estado.torcida_falta())


# ------------------------------------------------------------------ toque

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey:
		var k := ev as InputEventKey
		if k.pressed and not k.echo and k.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_tecla_acao()
		return
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		var p := t.position - _tela.position
		if t.pressed:
			if _dedo != -1:
				return
			_dedo = t.index
			_ao_tocar(p)
		elif t.index == _dedo:
			_dedo = -1
			_ao_soltar(p)
	elif ev is InputEventScreenDrag:
		var d := ev as InputEventScreenDrag
		if d.index == _dedo:
			_ao_arrastar(d.position - _tela.position, d.relative)


## Espaço ou Enter: o "toque" dos minijogos no computador.
func _tecla_acao() -> void:
	if _tutorial.ativo:
		_tutorial.avancar()
	elif _embaixadinha.ativo:
		_embaixadinha.tecla()
	elif _racha_tela.ativo:
		_racha_tela.tecla()


func _ao_tocar(p: Vector2) -> void:
	_dedo_ini = p
	_dedo_pos = p
	_alvo_toque = null
	_botao = ""
	if _tutorial.ativo:
		_tutorial.tocar(p)
		return
	if _subida.ativo:
		_subida.tocar(p)
		return
	if _estagios.ativo:
		_estagios.tocar(p)
		return
	if _contratar.ativo:
		_contratar.tocar(p)
		return
	if _volta.ativo:
		_volta.tocar(p)
		return
	if _quadro.ativo:
		_quadro.tocar(p)
		return
	if _vestiario.ativo:
		_vestiario.tocar(p)
		return
	if _almanaque.ativo:
		_almanaque.tocar(p)
		return
	if _loja.ativo:
		_loja.tocar(p)
		return
	if _cerimonia.ativo:
		_cerimonia.tocar(p)
		return
	if _ajustes.ativo:
		_ajustes.tocar(p)
		return
	if _testes.ativo:
		_testes.tocar(p)
		return
	if _time_tela.ativo:
		_time_tela.tocar(p)
		return
	if _racha_tela.ativo:
		_racha_tela.tocar(p)
		return
	if _descoberta.ativo:
		_descoberta.pular()
		_dedo = -1
		return
	if _confirmar.ativo:
		_confirmar.tocar(p)
		return
	if _embaixadinha.ativo:
		_embaixadinha.tocar(p)
		return
	if _painel.aberto:
		var r := _painel.tocar(p)
		if r != "" and r != "fechar":
			_comprou(r)
		_dedo = -1
		return
	if _hud.figurinhas.area().has_point(p):
		_aviso.mostrar("Figurinhas! Você ganha descobrindo craque novo. Logo dá pra trocar por camisa, bola e campo.", 3.4)
		_dedo = -1
		return
	if _hud.na_prancheta(p):
		_botao = _hud.botao_em(p)
		return
	if _hud.area_convite().has_point(p):
		Juice.som("toque")
		_abrir_vestiario_racha()
		_dedo = -1
		return
	var lateral := _hud.lateral_em(p)
	if lateral != "":
		_botao = lateral
		return
	# coisas pequenas que somem primeiro: bolinhas e moedas
	for bo in _bolinhas:
		if is_instance_valid(bo) and bo.area_toque().has_point(p):
			_pegar_bolinha(bo)
			_dedo = -1
			return
	for m in _moedas:
		if is_instance_valid(m) and m.area_toque().grow(14).has_point(p):
			_pegar_moeda(m)
			_dedo = -1
			return
	# o meio-fio fica na frente de todo mundo
	if _meio_fio.visible:
		var i := _meio_fio.moleque_em(p)
		if i >= 0:
			_tocar_meio_fio(i)
			_dedo = -1
			return
	# boleiro ou caixote: vale o que está mais à frente
	var b := _boleiro_em(p)
	var cx := _caixote_em(p)
	if cx and (b == null or cx.position.y >= b.position.y):
		if cx.peneira:
			_jogar_peneira(cx)
		else:
			cx.abrir()
		_dedo = -1
		return
	if b:
		_alvo_toque = b
		return
	if _cachorro and _cachorro.area_toque().has_point(p):
		_cachorro.latir()
		Estado.contar("toque_cachorro")
		_flutuar("au au!", _cachorro.position + Vector2(0, -110), 40, Color("#fff3dc"))
		return
	if _kombi.area_toque().has_point(p):
		_tocar_kombi()


func _ao_arrastar(p: Vector2, rel: Vector2) -> void:
	_dedo_pos = p
	if _time_tela.ativo or _tutorial.ativo or _subida.ativo or _estagios.ativo or _contratar.ativo or _testes.ativo or _volta.ativo or _quadro.ativo or _vestiario.ativo or _almanaque.ativo or _loja.ativo or _cerimonia.ativo or _ajustes.ativo or _embaixadinha.ativo:
		return
	if _racha_tela.ativo:
		_racha_tela.arrastar(p)
		return
	if _arrastando:
		_ultimo_x = rel.x
		return
	if _alvo_toque and is_instance_valid(_alvo_toque) and p.distance_to(_dedo_ini) > ARRASTE_MIN:
		_comecar_arrasto(_alvo_toque, p)


func _ao_soltar(p: Vector2) -> void:
	if _tutorial.ativo:
		_tutorial.soltar(p)
		return
	if _embaixadinha.ativo:
		_embaixadinha.soltar(p)
		return
	if _subida.ativo:
		_subida.soltar(p)
		return
	if _estagios.ativo:
		_estagios.soltar(p)
		return
	if _contratar.ativo:
		_contratar.soltar(p)
		return
	if _volta.ativo:
		_volta.soltar(p)
		return
	if _quadro.ativo:
		_quadro.soltar(p)
		return
	if _vestiario.ativo:
		_vestiario.soltar(p)
		return
	if _almanaque.ativo:
		_almanaque.soltar(p)
		return
	if _loja.ativo:
		_loja.soltar(p)
		return
	if _cerimonia.ativo:
		_cerimonia.soltar(p)
		return
	if _ajustes.ativo:
		_ajustes.soltar(p)
		return
	if _testes.ativo:
		_testes.soltar(p)
		return
	if _time_tela.ativo:
		_time_tela.soltar(p)
		return
	if _racha_tela.ativo:
		_racha_tela.soltar(p)
		return
	if _confirmar.ativo:
		_confirmar.soltar(p)
		return
	if _arrastando:
		_largar(p)
		return
	if _botao != "":
		var b := _hud.botao_em(p)
		if b == "":
			b = _hud.lateral_em(p)
		if b == _botao:
			_apertar_botao(b)
		_botao = ""
		return
	if _alvo_toque and is_instance_valid(_alvo_toque):
		_tocar_boleiro(_alvo_toque)
	_alvo_toque = null


## O boleiro mais à frente (maior y) cuja área contém o ponto.
func _boleiro_em(p: Vector2) -> Boleiro:
	var melhor: Boleiro = null
	for b in _boleiros:
		if not b.pode_interagir() or b.no_racha:
			continue
		if b.area_toque().has_point(p):
			if melhor == null or b.position.y > melhor.position.y:
				melhor = b
	return melhor


func _caixote_em(p: Vector2) -> Caixote:
	for c in _caixotes:
		if is_instance_valid(c) and not c.aberto and c.area_toque().has_point(p):
			return c
	return null


func _tocar_boleiro(b: Boleiro) -> void:
	if not b.tocar():
		return
	Estado.contar("toque_boleiro")
	var valor := maxf(1.0, float(GameData.bal("toque_vale_s", 1.0)) * Estado.cache_do_tier(b.tier)) * Estado.mult_toque()
	Estado.ganhar(valor)
	_flutuar("+" + Texto.dinheiro(valor), b.position + Vector2(0, -250), 50)
	_hud.pulsar_placar()
	Juice.som("toque_bola")
	Juice.vibrar(8, 0.15)
	Faiscas.soltar(_efeitos, b.position + Vector2(0, -170), Faiscas.Tipo.MOEDAS, 3, 0.6)


func _tocar_kombi() -> void:
	Estado.contar("toque_kombi")
	if not _kombi.ativa:
		_aviso.mostrar("A Kombi do Seu Zé só desce na Várzea. Aqui só chega quem sobe!", 2.6)
		return
	if _kombi.tocar():
		return
	Juice.som("sem_grana")
	Juice.vibrar(40, 0.4)
	_avisar_meio_fio(true)


func _avisar_cheio(forcar: bool) -> void:
	if _t_aviso_cheio > 0.0 and not forcar:
		return
	# com a prancheta de melhorias aberta o aviso ficava por cima dela: espera fechar
	if _painel.aberto and not forcar:
		return
	if _t_aviso_cheio > 1.2:
		return
	_t_aviso_cheio = 4.0
	Estado.contar("campo_cheio")
	if _tem_par():
		_aviso.mostrar("Campo cheio! Junta dois iguais.")
	else:
		_aviso.mostrar("Campo cheio! Arrasta alguém pra Kombi pra liberar vaga.", 3.2)


func _tem_par() -> bool:
	var vistos := {}
	for b in _boleiros:
		if b.no_racha:
			continue
		if vistos.has(b.tier) and b.tier < Estado.teto_fusao():
			return true
		vistos[b.tier] = true
	return not _caixotes.is_empty()


func _apertar_botao(id: String) -> void:
	_hud.afundar_botao(id)
	Juice.som("toque")
	Juice.vibrar(10, 0.2)
	match id:
		"upgrades":
			_painel.abrir()
		"contratar":
			_contratar.abrir()
		"mapa", "estagios":
			_abrir_estagios()
		"racha":
			_abrir_vestiario_racha()
		"vestiario":
			_vestiario.abrir()
		"album":
			_almanaque.abrir()
		"loja":
			_loja.abrir("pacotes")
		"torcida":
			var falta := Estado.torcida_falta()
			if falta > 0:
				_aviso.mostrar("Torcida inflamada! Cachê x%s por mais %d min. Ganhe outro racha para esticar." % [Economia.curto(float(GameData.racha("torcida_mult", 2.0))), ceili(falta / 60.0)], 3.2)
			else:
				_aviso.mostrar("Ganhe um racha e a torcida inflama: cachê em dobro por %d min. Na Banca, o vídeo de 2 h chega no lançamento." % int(GameData.racha("torcida_min", 10)), 3.4)
		"bau":
			_abrir_bau()
		"presente", "missoes", "conquistas":
			_quadro.abrir(id)
		"ajustes":
			_ajustes.abrir()


# ------------------------------------------------------------------ modo teste

## Atalhos do caderno de testes (Ajustes > MODO TESTE).
func _teste(id: String) -> void:
	if id == "":
		return
	Estado.registrar_evento("teste", {"acao": id})
	match id:
		"grana":
			var v := maxf(5000.0, _producao() * 3600.0)
			Estado.ganhar(v)
			_flutuar("+" + Texto.dinheiro(v), Vector2(540, 420), 60)
		"craque":
			var t := mini(Estado.maior_no_estagio() + 1, Estado.topo_estagio())
			_teste_boleiros([t])
		"par_topo":
			var t := Estado.topo_estagio()
			_teste_boleiros([t, t])
			_aviso.mostrar("Junta os dois pra subir de estágio.", 2.6)
		"subir":
			var prox := Estado.estagio + 1
			if not GameData.estagio_pronto(prox):
				_aviso.mostrar("O próximo estágio ainda não está pronto.", 2.4)
				return
			_festa_subida(Estado.topo_estagio() + 1)
		"racha":
			_novo_convite(false)
			_abrir_vestiario_racha()
		"racha_vence", "racha_perde":
			_teste_racha(id == "racha_vence")
		"peneira":
			Estado.peneira = Estado.meta_peneira()
			var info := Estado.sortear_caixote()
			_abrir_vaga(1)
			if Estado.estagio != 1:
				_aviso.mostrar("A Peneira é na Várzea.", 2.0)
				return
			if Estado.meio_fio_cheio():
				Estado.fila.pop_back()
				_meio_fio.sincronizar()
			_kombi_soltou(info, _kombi.position + Kombi.PORTA)
			_atualizar_peneira()
		"cachorro":
			if _cachorro == null:
				_soltar_cachorro()
		"poder":
			_t_poder = 0.0
		"melhorias":
			for u: Dictionary in GameData.upgrades:
				var uid := String(u["id"])
				Estado.upgrades[uid] = mini(Estado.nivel(uid) + 5, int(u.get("max", 10)))
			Estado.upgrades_mudaram.emit()
			_aviso.mostrar("Melhorias +5.", 1.6)
		"zerar":
			_confirmar.perguntar_simples("ZERAR?", "Apagar o jogo todo e começar do zero?", "NÃO", "ZERAR",
				func(sim: bool) -> void:
					if sim:
						Estado.apagar_save()
						get_tree().reload_current_scene())


## Coloca boleiros de teste no campo (tira os mais fracos se faltar vaga).
func _teste_boleiros(tiers: Array) -> void:
	_abrir_vaga(tiers.size())
	for t: int in tiers:
		var b := _criar_boleiro(t, _ponto_livre(), false)
		b.entrar(true)
		Estado.registrar_descoberta(t)
	_atualizar_hud()


func _abrir_vaga(n: int) -> void:
	while _ocupado() + n > Estado.capacidade():
		var pior: Boleiro = null
		for b in _boleiros:
			if not b.no_racha and (pior == null or b.tier < pior.tier):
				pior = b
		if pior == null:
			return
		_remover_boleiro(pior)
		pior.queue_free()


## Fecha um racha na hora (botão de teste): o robô joga a partida inteira em velocidade.
func _teste_racha(venceu: bool) -> void:
	if (Estado.racha["convites"] as Array).is_empty():
		_novo_convite(false)
	_racha_tela.robo = 1.0 if venceu else 0.05
	_racha_tela.velocidade = 4.0
	_jogar_racha(0, false)
	if _racha_tela.fase == RachaTela.Fase.VS:
		_racha_tela.acionar("jogar")


# ------------------------------------------------------------------ estágios

## O chão do Vestiário só vale para o campinho da Várzea. A linha de cima do campo
## fica a 560 px do pé do céu no fundo de 1920; o que está acima (casas, muro) não muda.
func _aplicar_skin_campo(alt: int = -1) -> void:
	if alt < 0:
		alt = int(_fundo.texture.get_height()) if _fundo.texture else 1920
	if GameData.prefixo_arte(Estado.estagio) != "":
		_fundo.material = null
		return
	var m := GameData.material_skin("campo")
	m.set_shader_parameter("y_min", float(560 + alt - 1920) / float(alt))
	_fundo.material = m


## Fundo, Kombi, placar e céu do estágio na tela.
func _aplicar_tema() -> void:
	var prefixo := GameData.prefixo_arte(Estado.estagio)
	# só a Várzea tem Kombi trazendo moleque; nos mundos de cima só chega quem sobe
	_kombi.ativa = Estado.estagio == 1
	_meio_fio.visible = Estado.estagio == 1
	_hud.aplicar_tema(prefixo)
	_kombi.aplicar_tema(prefixo)
	Juice.tocar_musica("mundo_%d" % Estado.estagio)
	_aplicar_skin_campo()
	_ceu.color = CEU_DO_MUNDO.get(prefixo, COR_CEU)
	_hud.atualizar_placar(Estado.moedas)


## Botão Estágios: a placa de cada estágio, com quanto o campo de lá rende.
func _abrir_estagios() -> void:
	var rende := {}
	for k: Variant in Estado.campos:
		var tiers: Array = []
		for c: Variant in Estado.campos[k]:
			if not bool((c as Dictionary).get("caixote", false)):
				tiers.append(int((c as Dictionary)["tier"]))
		rende[int(str(k))] = Economia.producao(tiers, Estado.tabela_cache(), Estado.mult_cache())
	_estagios.rende = rende
	_estagios.abrir(func(id: int) -> void:
		if id == EstagiosTela.ID_TEMPORADA:
			_abrir_cerimonia()
		elif id > 0:
			_trocar_estagio(id))


## Cerimônia do Rei: abre quando o último craque chega ao campo (e de novo pelo Mapa).
## Na Temporada nova o Estado recomeça com o bônus, salva e a cena monta tudo do zero.
func _abrir_cerimonia() -> void:
	Estado.registrar_evento("cerimonia", {"temporada": Estado.temporada})
	_cerimonia.abrir(func(escolha: String) -> void:
		Estado.registrar_evento("cerimonia_escolha", {"escolha": escolha})
		if escolha != "temporada":
			return
		Estado.coletar_campo = Callable()
		Estado.nova_temporada()
		if _sem_save:
			return
		Estado.salvar()
		get_tree().reload_current_scene())


## Leva o time para outro estágio: guarda o campo de cá (que continua rendendo) e monta o de lá.
## `chegando` são boleiros que entram no campo novo (o craque que acabou de subir).
func _trocar_estagio(e: int, chegando: Array = []) -> void:
	if e == Estado.estagio and chegando.is_empty():
		return
	_racha_tela.fechar()
	var cortina := ColorRect.new()
	cortina.color = Color(0, 0, 0, 0)
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cortina.position = Vector2(-_tela.position.x - 10, -10)
	cortina.size = Vector2(get_viewport_rect().size.x + 20, _h + 20)
	_tela.add_child(cortina)
	var tw := cortina.create_tween()
	tw.tween_property(cortina, "color:a", 1.0, 0.25)
	tw.tween_callback(func() -> void:
		_montar_estagio(e, chegando))
	tw.tween_property(cortina, "color:a", 0.0, 0.35)
	tw.tween_callback(cortina.queue_free)


func _montar_estagio(e: int, chegando: Array) -> void:
	var antigo := Estado.estagio
	Estado.trocar_estagio(e)
	for b in _boleiros:
		if is_instance_valid(b):
			b.queue_free()
	_boleiros.clear()
	for c in _caixotes:
		if is_instance_valid(c):
			c.queue_free()
	_caixotes.clear()
	# as moedas que estavam no chão vão direto pro placar
	for m in _moedas.duplicate():
		if is_instance_valid(m):
			_pegar_moeda(m, true)
	for item: Dictionary in chegando:
		Estado.campo.append(item)
	for t: Variant in Estado.puxar_espera(Estado.capacidade() - Estado.campo.size()):
		Estado.campo.append({"tier": int(t), "x": randf_range(260.0, 820.0), "y": randf_range(900.0, 1250.0)})
	_aplicar_tema()
	_relayout()
	_carregar_campo()
	_atualizar_trofeus()
	Estado.registrar_evento("estagio", {"de": antigo, "para": e})
	_aviso.mostrar("Bem-vindo ao %s!" % String(GameData.estagio(e).get("nome", "")), 2.4)
	if not _sem_save:
		Estado.salvar()


## Juntou os dois craques do topo: os dois viram o primeiro do estágio de cima, o time
## escolhe com que camisa sobe e a tela vai para lá.
func _subir(a: Boleiro, b: Boleiro, tier: int) -> void:
	var destino := b.position
	_boleiros.erase(a)
	_boleiros.erase(b)
	if a.get_parent() != _campo:
		a.reparent(_campo)
	a.fundir_em(destino, 0.16)
	var tw := b.fundir_em(destino, 0.16)
	_tremer_tela(10.0)
	tw.chain().tween_callback(func() -> void:
		a.queue_free()
		b.queue_free()
		_poeira(destino, true)
		Estado.fusoes += 1
		var entrosou := Estado.registrar_juncao(tier - 1)
		if entrosou:
			_festejar_entrosamento(tier - 1, destino)
		_festa_subida(tier))


## Festa da subida e troca de time: o craque `tier` (o primeiro do estágio de cima) chega lá.
func _festa_subida(tier: int) -> void:
	var prox := GameData.estagio_do_tier(tier)
	Estado.registrar_evento("subida", {"tier": tier, "estagio": prox})
	if prox <= Estado.estagio_max:
		# já conhece o mundo de cima: o craque sobe sozinho e o jogo continua aqui embaixo
		Estado.registrar_descoberta(tier)
		var entrou := Estado.mandar_para(prox, tier)
		var nome := GameData.nome_exibido(GameData.jogador_por_tier(tier))
		var mundo := String(GameData.estagio(prox).get("nome", ""))
		_flutuar("Subiu!", Vector2(540, _h * 0.42), 72, Color("#ffe14d"))
		if entrou:
			_aviso.mostrar("%s subiu pro %s!" % [nome, mundo], 2.6)
		else:
			_aviso.mostrar("%s subiu, mas o campo do %s está cheio. Ele espera no vestiário." % [nome, mundo], 3.2)
		Juice.som("subida")
		_atualizar_hud()
		if not _sem_save:
			Estado.salvar()
		return
	_subindo = true
	Estado.registrar_descoberta(tier)
	_subindo = false
	_atualizar_hud()
	_subida.abrir(prox, tier, func(time: Dictionary, manteve: bool) -> void:
		if not manteve:
			Estado.definir_time(time)
		Estado.registrar_evento("time_subida", {"nome": time["nome"], "manteve": manteve})
		_trocar_estagio(prox, [{"tier": tier, "x": 540.0, "y": 1080.0}])
		_festa_do_mundo_novo(prox))


## Festa da subida: chegar num mundo novo multiplica o cachê de tudo, para sempre.
func _festa_do_mundo_novo(mundo: int) -> void:
	var fator := float(GameData.bal("festa_mundo", 4.0))
	var nome := String(GameData.estagio(mundo).get("nome", ""))
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		_flutuar("Cachê x%s!" % Economia.curto(fator), Vector2(540, _h * 0.38), 76, Color("#ffd23f"))
		_aviso.mostrar("Festa da subida! Chegar %s %s deixou o cachê de tudo x%s, para sempre." % [GameData.preposicao(mundo), nome, Economia.curto(fator)], 4.0)
		_hud.pulsar_placar()
		_atualizar_hud())


## Os rivais do racha: os times do bairro na Várzea, os clubes de mentirinha no Estádio.
func _rivais() -> Array:
	var nomes: Array = []
	for c in GameData.clubes_do_estagio(Estado.estagio):
		if String(c["nome"]) != String(Estado.meu_time.get("nome", "")):
			nomes.append(String(c["nome"]))
	if nomes.is_empty():
		for t: Variant in GameData.racha("times", []):
			nomes.append(String((t as Dictionary).get("nome", "")) if t is Dictionary else String(t))
	if nomes.is_empty():
		nomes = ["Rua de Cima FC"]
	return nomes


func _clube_por_nome(nome: String) -> Dictionary:
	for c in GameData.clubes_do_estagio(Estado.estagio):
		if String(c["nome"]) == nome:
			return c
	return {}


## Tela do time (primeira vez ou pelos Ajustes).
func _abrir_time(primeira: bool, volta_vestiario: bool = false) -> void:
	_time_tela.abrir(primeira, func(salvou: bool) -> void:
		if salvou:
			Estado.salvar()
			_aviso.mostrar("%s em campo!" % String(Estado.meu_time["nome"]), 2.6)
		if volta_vestiario:
			_vestiario.abrir())


## Botões da aba Sobre dos Ajustes.
func _ao_pedir_ajuste(acao: String) -> void:
	match acao:
		"meu_time":
			_abrir_time(false)
		"relatorio":
			_copiar_relatorio()
		"teste":
			_testes.abrir(_teste)


## Opções dos Ajustes valendo: som, música, vibração, efeitos e jeito de escrever número.
func _aplicar_opcoes(salvar: bool = true) -> void:
	Juice.aplicar_opcoes(Estado.opcoes)
	var cient := String(Estado.opcoes.get("numeros", "curto")) == "cientifico"
	if cient != Economia.cientifico:
		Economia.cientifico = cient
		_hud.atualizar_placar(Estado.moedas)
	if salvar and not _sem_save:
		Estado.salvar()


## Comprou ou trocou skin no Vestiário: a tela inteira já muda (Kombi, bola, campo, camisa).
func _ao_mudar_skin(id: String, comprou: bool) -> void:
	GameData.atualizar_skins()
	_aplicar_skin_campo()
	Estado.salvar()
	if comprou:
		var s := Skins.pegar(GameData.skins, id)
		_aviso.mostrar("%s é sua!" % String(s.get("nome", "Skin nova")), 2.2)


# ------------------------------------------------------------------ arrastar, juntar, dispensar

func _comecar_arrasto(b: Boleiro, p: Vector2) -> void:
	_arrastando = b
	_alvo_toque = null
	_pega_offset = b.position - p
	b.reparent(_arrasto)
	b.pegar()
	_sobre_par = null
	Juice.som("pegar")
	Juice.vibrar(12, 0.25)
	_kombi.mostrar_porta(true)
	for o in _boleiros:
		if o != b and o.tier == b.tier and o.pode_interagir() and not o.no_racha:
			o.destaque = 1.0


## O dedo está na porta da Kombi (só ali dispensa).
func _sobre_kombi(p: Vector2) -> bool:
	return _kombi.area_porta().has_point(p)


func _atualizar_arrasto() -> void:
	var b := _arrastando
	var alvo := _prender(_dedo_pos + _pega_offset)
	alvo.y = clampf(_dedo_pos.y + _pega_offset.y, 560.0, _h - 330.0)
	alvo.x = clampf(_dedo_pos.x + _pega_offset.x, 60.0, LARG - 60.0)
	b.position = b.position.lerp(alvo, 0.55)
	b.inclinar(_ultimo_x * 60.0)
	_ultimo_x *= 0.8
	var na_kombi := _sobre_kombi(_dedo_pos)
	_kombi.destacar_dispensa(na_kombi)
	_dica_dispensa.visible = na_kombi
	var par := null if na_kombi else _par_de(b)
	if par != _sobre_par:
		_sobre_par = par
		if par != null:
			# encaixou em cima do par: um "tic" e um tremidinho no dedo
			Juice.som("encaixe", 1.0 + minf(0.5, b.tier * 0.04))
			Juice.vibrar(10, 0.25)
	for o in _boleiros:
		if o == b or not o.pode_interagir() or o.tier != b.tier or o.no_racha:
			continue
		o.destaque = 2.0 if o == par else 1.0


func _par_de(b: Boleiro) -> Boleiro:
	var melhor: Boleiro = null
	var dist := RAIO_PAR
	for o in _boleiros:
		if o == b or o.tier != b.tier or not o.pode_interagir() or o.no_racha:
			continue
		var d := o.position.distance_to(b.position)
		if d < dist:
			dist = d
			melhor = o
	return melhor


func _largar(p: Vector2) -> void:
	var b := _arrastando
	_arrastando = null
	_kombi.mostrar_porta(false)
	_dica_dispensa.visible = false
	for o in _boleiros:
		o.destaque = 0.0
	if _sobre_kombi(p):
		_pedir_dispensa(b)
		return
	var par := _par_de(b)
	b.reparent(_campo)
	b.position = _prender(b.position)
	if par == null:
		b.soltar()
		_poeira(b.position, false)
		Juice.som("soltar")
		Juice.vibrar(8, 0.15)
		if b.esta_em_area_evitada(b.position):
			b.ir_para(b.ponto_livre())
		return
	var novo := Economia.tier_da_fusao(b.tier, par.tier, Estado.teto_fusao())
	if novo == -1:
		b.soltar()
		Juice.som("sem_grana")
		b.ir_para(_prender(b.position + Vector2(randf_range(-90, 90), 70)))
		var nome := GameData.nome_exibido(GameData.jogador_por_tier(b.tier))
		var aqui := String(GameData.estagio(Estado.estagio).get("nome", "Várzea"))
		_aviso.mostrar("%s já é o craque do %s! O próximo estágio chega numa próxima etapa." % [nome, aqui] if Estado.estagio > 1
			else "%s já é o craque da Várzea! O próximo estágio chega depois." % nome, 3.0)
		return
	if novo > Estado.topo_estagio():
		_subir(b, par, novo)
		return
	_fundir(b, par, novo)


## Ajustes > Relatório: copia o texto da jogatina para colar no chat (e guarda uma cópia no aparelho).
func _copiar_relatorio() -> void:
	var tiers: Array = []
	for b in _boleiros:
		tiers.append(b.tier)
	var txt := Relatorio.gerar({"por_segundo": _producao(), "em_campo": tiers, "vagas": Estado.capacidade()})
	DisplayServer.clipboard_set(txt)
	var f := FileAccess.open("user://relatorio.txt", FileAccess.WRITE)
	if f:
		f.store_string(txt)
		f.close()
	if not _sem_save:
		Estado.salvar()
	_aviso.mostrar("Relatório copiado! Cola no chat do Claude.", 3.0)


## Soltou na porta da Kombi: o boleiro espera na porta e a plaquinha pergunta antes.
func _pedir_dispensa(b: Boleiro) -> void:
	b.reservado = true
	b.position = _kombi.position + Kombi.VAO_PORTA.get_center() + Vector2(0, 70)
	var nome := GameData.nome_exibido(GameData.jogador_por_tier(b.tier))
	var valor := float(GameData.bal("dispensa_reembolso_s", 20.0)) * Estado.cache_do_tier(b.tier)
	_confirmar.perguntar_dispensa(b.tier, nome, valor, func(sim: bool) -> void:
		if not is_instance_valid(b):
			return
		b.reservado = false
		Estado.registrar_evento("dispensa_" + ("sim" if sim else "nao"), {"tier": b.tier})
		if sim:
			_dispensar(b)
			return
		b.reparent(_campo)
		b.position = _ponto_livre(true)
		b.soltar()
		_poeira(b.position, false))


## Confirmou na plaquinha: o boleiro vai embora e devolve parte do cachê.
func _dispensar(b: Boleiro) -> void:
	_boleiros.erase(b)
	var valor := float(GameData.bal("dispensa_reembolso_s", 20.0)) * Estado.cache_do_tier(b.tier)
	Estado.ganhar(valor)
	var porta := _kombi.position + Kombi.PORTA
	var tw := b.create_tween().set_parallel(true)
	tw.tween_property(b, "position", porta, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(b, "scale", Vector2.ONE * 0.2, 0.25)
	tw.tween_property(b, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(b.queue_free)
	var nome := GameData.nome_exibido(GameData.jogador_por_tier(b.tier))
	_flutuar("+" + Texto.dinheiro(valor), porta + Vector2(0, -200), 48)
	_aviso.mostrar("Valeu, %s! Vaga liberada." % nome, 2.0)
	_hud.pulsar_placar()
	_atualizar_hud()


func _fundir(a: Boleiro, b: Boleiro, tier: int) -> void:
	var destino := b.position
	_boleiros.erase(a)
	_boleiros.erase(b)
	if a.get_parent() != _campo:
		a.reparent(_campo)
	a.fundir_em(destino, 0.16)
	var tw := b.fundir_em(destino, 0.16)
	tw.chain().tween_callback(func() -> void:
		a.queue_free()
		b.queue_free()
		var n := _criar_boleiro(tier, destino, false)
		n.entrar(true)
		_poeira(destino, true)
		_impacto_fusao(tier, destino)
		Estado.fusoes += 1
		var entrosou := Estado.registrar_juncao(tier - 1)
		Estado.registrar_evento("fusao", {"tier": tier})
		var nome := GameData.nome_exibido(GameData.jogador_por_tier(tier))
		_flutuar(nome + "!", destino + Vector2(0, -290), 52, Color("#fff3dc"))
		var ganho := Estado.cache_do_tier(tier) - 2.0 * Estado.cache_do_tier(tier - 1)
		if ganho > 0.0:
			_flutuar("+" + Texto.dinheiro(ganho) + "/s", destino + Vector2(0, -215), 36, Color("#8ff08a"))
		if entrosou:
			_festejar_entrosamento(tier - 1, destino)
		Estado.registrar_descoberta(tier)
		_peneira_de_cima(destino)
		_atualizar_hud())


## Mundo de cima: cada junção enche a barra da Peneira de lá. Cheia, cai um caixote da
## Peneira perto de quem juntou (a junção acabou de liberar a vaga dele).
func _peneira_de_cima(perto: Vector2) -> void:
	if Estado.estagio <= 1:
		return
	var cheia := Estado.juntou_em_cima()
	_atualizar_peneira()
	if not cheia or _ocupado() >= Estado.capacidade():
		return
	Estado.zerar_peneira_cima()
	var premios := Estado.premios_peneira(Estado.estagio, GameData.bal("embaixadinha", {}))
	var pos := _prender(perto + Vector2(randf_range(-180.0, 180.0), randf_range(-60.0, 140.0)))
	var c := _criar_caixote({"tier": int(premios["normal"]), "peneira": true, "sorte": 0}, pos)
	c.ja_no_chao()
	_flutuar("Peneira!", pos + Vector2(0, -260), 54, Color("#9fd8ff"))
	Juice.som("caixote_cai")
	_atualizar_peneira()


## Bateu um marco de Entrosamento: o cachê daquele nível dobra para sempre.
func _festejar_entrosamento(tier: int, onde: Vector2) -> void:
	var nome := GameData.nome_exibido(GameData.jogador_por_tier(tier))
	var mult := Estado.mult_entrosa(tier)
	_flutuar("Entrosamento!", onde + Vector2(0, -380), 50, Color("#ffd23f"))
	var prox := Estado.proximo_marco(tier)
	var falta := "" if prox < 0 else " Próximo marco: %d junções." % prox
	_aviso.mostrar("%s entrosou! Cachê dele x%s.%s" % [nome, Economia.curto(mult), falta], 3.2)
	Juice.som("descoberta")
	Estado.registrar_evento("entrosamento", {"tier": tier, "mult": mult})


## Junta sozinho o par mais baixo do campo (roupeiro e bolinha de juntar).
## Devolve true se juntou alguém.
func _juntar_sozinho(quem: String) -> bool:
	var por_tier := {}
	for b in _boleiros:
		if b.no_racha or not b.pode_interagir() or b == _arrastando or b == _alvo_toque:
			continue
		if b.tier >= Estado.topo_estagio():
			continue
		if not por_tier.has(b.tier):
			por_tier[b.tier] = []
		(por_tier[b.tier] as Array).append(b)
	var tiers := por_tier.keys()
	tiers.sort()
	for t: int in tiers:
		var lista: Array = por_tier[t]
		if lista.size() >= 2:
			var a: Boleiro = lista[0]
			var b: Boleiro = lista[1]
			_flutuar(quem, b.position + Vector2(0, -330), 34, Color("#fff3dc"))
			_fundir(a, b, t + 1)
			return true
	return false


## O "estouro" da fusão: congela um tiquinho, som que sobe com o nível, estrelinhas,
## cal no chão, tela tremendo e o celular vibrando. Quanto maior o craque, mais forte.
func _impacto_fusao(tier: int, p: Vector2) -> void:
	var k := clampf((tier - 1) / 9.0, 0.0, 1.0)
	Juice.som("fusao", 1.0 + (tier - 1) * 0.045)
	Juice.congelar(0.05 + k * 0.04)
	Juice.vibrar(30 + int(k * 50.0), 0.35 + k * 0.4)
	Juice.tremer(0.28 + k * 0.3)
	Faiscas.soltar(_efeitos, p + Vector2(0, -130), Faiscas.Tipo.ESTRELAS, 12 + int(k * 10.0), 1.0 + k * 0.4)
	Faiscas.soltar(_efeitos, p + Vector2(0, -6), Faiscas.Tipo.CAL, 10, 1.2, Color("#f4e3c1"))


func _poeira(p: Vector2, forte: bool) -> void:
	var po := Poeira.new()
	po.forte = forte
	po.position = p
	_efeitos.add_child(po)


func _tremer_tela(forca: float) -> void:
	Juice.tremer(forca / 16.0)


func _ao_descobrir(tier: int) -> void:
	if tier <= 1 or _subindo:
		return
	Estado.registrar_evento("descoberta", {"tier": tier})
	if Estado.descoberta_rendeu:
		_flutuar("+%d figurinhas" % int(GameData.bal("figurinhas_por_craque", 5)), _hud.figurinhas.position + Vector2(60, 110), 38, Color("#ffd23f"))
	_descoberta.mostrar(tier)
	# o Rei chegou: depois da tela de descoberta vem a Cerimônia
	if tier == GameData.jogadores.size():
		_descoberta.terminou.connect(_abrir_cerimonia, CONNECT_ONE_SHOT)
	if not _sem_save:
		Estado.salvar()


# ------------------------------------------------------------------ Kombi e caixote

## A Kombi encostou: o moleque desce e vai sentar no meio-fio.
func _kombi_soltou(info: Dictionary, porta: Vector2) -> void:
	Estado.fila.append(info)
	_meio_fio.chegou(porta)
	Estado.registrar_evento("chegou", {"tier": int(info["tier"]), "sorte": int(info.get("sorte", 0)), "peneira": bool(info.get("peneira", false))})
	if bool(info.get("peneira", false)):
		_flutuar("Peneira!", porta + Vector2(-60, -260), 50, Color("#9fd8ff"))
	elif int(info.get("sorte", 0)) > 0:
		_flutuar("Sorte!", porta + Vector2(-60, -260), 46, Color("#ffd23f"))
	_atualizar_hud()


## Tocou num moleque do meio-fio: ele levanta e corre pro campo (ou faz a Peneira).
func _tocar_meio_fio(i: int) -> void:
	if i < 0 or i >= Estado.fila.size():
		return
	var info: Dictionary = Estado.fila[i]
	if bool(info.get("em_teste", false)):
		return
	if _ocupado() >= Estado.capacidade():
		_meio_fio.negar(i)
		Juice.som("sem_grana")
		Juice.vibrar(30, 0.3)
		_avisar_cheio(true)
		return
	if bool(info.get("peneira", false)):
		_jogar_peneira_fila(info)
		return
	_entrar_em_campo(i, int(info["tier"]))


## O moleque `i` da fila entra em campo como nível `tier`.
func _entrar_em_campo(i: int, tier: int) -> void:
	var info: Dictionary = Estado.fila[i]
	Estado.fila.remove_at(i)
	var de := _meio_fio.saiu(i)
	var peneira := bool(info.get("peneira", false))
	var sorte := int(info.get("sorte", 0))
	Estado.abriu_caixote(peneira)
	Estado.registrar_evento("entrou", {"tier": tier, "sorte": sorte, "peneira": peneira})
	Estado.contar("entrou_em_campo")
	_atualizar_peneira()
	var b := _criar_boleiro(tier, Vector2(clampf(de.x, 90.0, 990.0), _limites().end.y), false)
	b.correr_para(_ponto_livre())
	Juice.som("caixote_abre", 1.0 + sorte * 0.06)
	Juice.vibrar(20 + sorte * 15, 0.3 + sorte * 0.15)
	_poeira(b.position, sorte > 0 or peneira)
	if sorte > 0 or peneira:
		Faiscas.soltar(_efeitos, b.position + Vector2(0, -90), Faiscas.Tipo.CONFETE, 14, 0.9)
	Estado.registrar_descoberta(tier)
	_atualizar_hud()


## Contratação (botão Contratar): paga e põe o boleiro em campo, se tem vaga.
func _contratar_boleiro(t: int) -> bool:
	if _ocupado() >= Estado.capacidade():
		_aviso.mostrar("Campo cheio! Junta dois iguais antes de contratar.", 2.6)
		return false
	if Estado.moedas < Estado.preco_contrato(t):
		_aviso.mostrar("Falta cachê pra esse contrato.", 2.0)
		return false
	if not Estado.contratar(t):
		return false
	var b := _criar_boleiro(t, Vector2(540.0, _limites().end.y), false)
	b.correr_para(_ponto_livre())
	_poeira(b.position, true)
	Estado.registrar_evento("contratou", {"tier": t})
	_flutuar("Contratado!", Vector2(540.0, _limites().end.y - 260.0), 52, Color("#ffd23f"))
	_atualizar_hud()
	return true


## O Porteiro manda o primeiro da fila entrar sozinho quando abre vaga (quem é da Peneira espera você).
func _passar_porteiro(delta: float) -> void:
	if Estado.estagio != 1 or Estado.efeito("porteiro", 0.0) <= 0.0 or Estado.fila.is_empty():
		return
	_t_porteiro -= delta
	if _t_porteiro > 0.0:
		return
	_t_porteiro = float(GameData.bal("porteiro_intervalo_s", 1.5))
	if _ocupado() >= Estado.capacidade() or _arrastando or _embaixadinha.ativo:
		return
	for i in Estado.fila.size():
		var info: Dictionary = Estado.fila[i]
		if not bool(info.get("peneira", false)):
			_entrar_em_campo(i, int(info["tier"]))
			return


func _avisar_meio_fio(forcar: bool) -> void:
	if (_t_aviso_cheio > 0.0 and not forcar) or (_painel.aberto and not forcar):
		return
	_t_aviso_cheio = 4.0
	Estado.contar("meio_fio_cheio")
	_aviso.mostrar("Meio-fio lotado! Toca na molecada pra entrar em campo.", 3.0)


## Tocou no caixote da Peneira: abre a embaixadinha do Seu Zé. O caixote fica no campo até o
## fim (guarda a vaga e, se o jogo fechar no meio, a Peneira volta no próximo jogo).
func _jogar_peneira(cx: Caixote) -> void:
	if cx.em_teste or cx.aberto:
		return
	if _captura == "":
		_ir_para_peneira({"origem": "caixote", "x": cx.position.x, "y": cx.position.y})
		return
	cx.em_teste = true
	_abrir_embaixadinha({"tier": cx.tier, "mundo": Estado.estagio}, func(tier: int, _toques: int) -> void:
		if not is_instance_valid(cx):
			return
		cx.tier = tier
		cx.em_teste = false
		cx.abrir())


## A Peneira de quem está no meio-fio: a embaixadinha decide o nível de quem entra.
func _jogar_peneira_fila(info: Dictionary) -> void:
	if _captura == "":
		_ir_para_peneira({"origem": "fila", "indice": Estado.fila.find(info)})
		return
	info["em_teste"] = true
	_abrir_embaixadinha(info, func(tier: int, _toques: int) -> void:
		info.erase("em_teste")
		var i := Estado.fila.find(info)
		if i >= 0:
			_entrar_em_campo(i, tier))


## A Peneira do olheiro (chutes no pneu, no motor do racha). O caixote ou o moleque do
## meio-fio fica guardado no save; na volta, `_voltar_da_peneira` dá o nível que ele ganhou.
func _ir_para_peneira(pedido: Dictionary) -> void:
	pedido["mundo"] = Estado.estagio
	pedido["premios"] = Estado.premios_peneira(Estado.estagio, GameData.bal("embaixadinha", {}))
	LanceTela.pedido_peneira = pedido
	LanceTela.volta_peneira = {}
	Juice.som("apito")
	Estado.salvar()
	Estado.coletar_campo = Callable()
	get_tree().change_scene_to_file("res://scenes/lance.tscn")


func _voltar_da_peneira() -> void:
	var v: Dictionary = LanceTela.volta_peneira
	LanceTela.volta_peneira = {}
	var tier := int(v.get("tier", 0))
	# a Peneira aberta pelo link é só para testar: não mexe no campo
	if tier <= 0 or String(v.get("origem", "")) == "link":
		return
	Estado.registrar_evento("peneira", {"tier": tier, "pontos": int(v.get("pontos", 0)), "faixa": String(v.get("faixa", ""))})
	if String(v.get("origem", "")) == "fila":
		var i := int(v.get("indice", -1))
		if i < 0 or i >= Estado.fila.size() or not bool(Estado.fila[i].get("peneira", false)):
			i = -1
			for k in Estado.fila.size():
				if bool(Estado.fila[k].get("peneira", false)):
					i = k
					break
		if i >= 0 and _ocupado() < Estado.capacidade():
			_entrar_em_campo(i, tier)
	elif String(v.get("origem", "")) == "caixote":
		var perto: Caixote = null
		var d := INF
		var onde := Vector2(float(v.get("x", 0.0)), float(v.get("y", 0.0)))
		for c in _caixotes:
			if c.peneira and not c.aberto and c.position.distance_to(onde) < d:
				d = c.position.distance_to(onde)
				perto = c
		if perto != null:
			perto.tier = tier
			perto.abrir()
	if String(v.get("faixa", "")) == "craque":
		_aviso.mostrar("O olheiro trouxe um craque!", 2.4)
	if not _sem_save:
		Estado.salvar()


## Abre a embaixadinha (com o "como funciona" na primeira vez) e registra o resultado.
func _abrir_embaixadinha(info: Dictionary, depois: Callable) -> void:
	var abrir := func() -> void:
		_embaixadinha.abrir(info, func(tier: int, toques: int) -> void:
			Estado.registrar_evento("peneira", {"tier": tier, "toques": toques})
			depois.call(tier, toques))
	# cada mundo tem o seu desafio: o "como funciona" aparece na primeira vez de cada um
	var mundo := int(info.get("mundo", 1))
	var chave := "peneira" if mundo <= 1 else "peneira_%d" % mundo
	if not Estado.viu_tutorial(chave):
		_tutorial.abrir(EmbaixadinhaTela.paginas_tutorial(mundo), func() -> void:
			Estado.marcar_tutorial(chave)
			abrir.call())
		return
	abrir.call()


func _abriu_caixote(c: Caixote) -> void:
	_caixotes.erase(c)
	Estado.abriu_caixote(c.peneira)
	Estado.registrar_evento("caixote", {"tier": c.tier, "sorte": c.sorte, "peneira": c.peneira})
	if c.peneira:
		Estado.contar("caixote_peneira")
	elif c.sorte >= 2:
		Estado.contar("caixote_sorte2")
	elif c.sorte == 1:
		Estado.contar("caixote_sorte")
	_atualizar_peneira()
	var pos := c.position
	var b := _criar_boleiro(c.tier, pos, false)
	b.entrar(c.sorte > 0 or c.peneira)
	Juice.som("caixote_abre", 1.0 + c.sorte * 0.06)
	Juice.vibrar(25 + c.sorte * 15, 0.35 + c.sorte * 0.15)
	Juice.tremer(0.12 + c.sorte * 0.1)
	Faiscas.soltar(_efeitos, pos + Vector2(0, -90), Faiscas.Tipo.CONFETE if (c.sorte > 0 or c.peneira) else Faiscas.Tipo.ESTRELAS,
		16 if c.sorte > 0 else 9, 0.9)
	_poeira(pos, c.sorte > 0 or c.peneira)
	if c.peneira:
		_flutuar("Peneira!", pos + Vector2(0, -300), 54, Color("#9fd8ff"))
	elif c.sorte == 2:
		_flutuar("Sorte grande!", pos + Vector2(0, -300), 50, Color("#ffd23f"))
	elif c.sorte == 1:
		_flutuar("Sorte!", pos + Vector2(0, -300), 48, Color("#7fe08a"))
	Estado.registrar_descoberta(c.tier)
	_atualizar_hud()


# ------------------------------------------------------------------ moedas no chão, gandula, roupeiro

func _soltar_moeda(b: Boleiro) -> void:
	for i in range(_moedas.size() - 1, -1, -1):
		if not is_instance_valid(_moedas[i]):
			_moedas.remove_at(i)
	if _moedas.size() >= MAX_MOEDAS or b.get_parent() != _campo or b.no_racha:
		return
	var m := MoedaChao.new()
	m.valor = float(GameData.bal("moeda_chao_vale_s", 3.0)) * Estado.cache_do_tier(b.tier)
	m.dura = float(GameData.bal("moeda_chao_dura_s", 10.0))
	m.position = _prender(b.position + Vector2(randf_range(-60, 60), randf_range(10, 40)))
	_campo.add_child(m)
	_moedas.append(m)
	Juice.som("moeda_cai")


func _pegar_moeda(m: MoedaChao, gandula: bool = false) -> void:
	if not m.pegar():
		return
	_moedas.erase(m)
	Estado.ganhar(m.valor)
	Estado.contar("moeda_gandula" if gandula else "moeda")
	_flutuar("+" + Texto.dinheiro(m.valor), m.position + Vector2(0, -80), 40 if gandula else 46)
	if gandula:
		Juice.som("moeda", 1.0, -6.0)
	else:
		Juice.som_moeda()
		Juice.vibrar(10, 0.2)
		Faiscas.soltar(_efeitos, m.position + Vector2(0, -30), Faiscas.Tipo.ESTRELAS, 5, 0.5)
	m.reparent(_voo)
	m.voar_para(Hud.VACA)
	get_tree().create_timer(0.55).timeout.connect(func() -> void:
		_hud.pulsar_placar()
		Juice.som("moeda_chega")
		Faiscas.soltar(_voo, Hud.VACA, Faiscas.Tipo.FAISCA, 6, 0.6, Color("#fff3a0")))


func _passar_ajudantes(delta: float) -> void:
	var atraso := Estado.atraso_gandula()
	if atraso > 0.0:
		for m in _moedas.duplicate():
			if is_instance_valid(m) and m.idade() >= atraso:
				_pegar_moeda(m, true)
	var intervalo := Estado.intervalo_roupeiro()
	if intervalo > 0.0:
		_t_roupeiro += delta
		if _t_roupeiro >= intervalo:
			_t_roupeiro = 0.0 if _juntar_sozinho("Roupeiro!") else intervalo * 0.8
	if Estado.poder_ativo("junta"):
		_t_junta += delta
		if _t_junta >= float(GameData.poder("junta").get("junta_intervalo_s", 1.2)):
			_t_junta = 0.0
			_juntar_sozinho("Junta!")


# ------------------------------------------------------------------ bolinhas de poder

func _passar_poderes(delta: float) -> void:
	Estado.passar_poderes(delta)
	_atualizar_pilulas()
	for i in range(_bolinhas.size() - 1, -1, -1):
		if not is_instance_valid(_bolinhas[i]):
			_bolinhas.remove_at(i)
	_t_poder -= delta
	if _t_poder > 0.0:
		return
	_t_poder = Estado.intervalo_poder()
	if not _bolinhas.is_empty():
		return
	var candidatos: Array[Boleiro] = []
	for b in _boleiros:
		if not b.no_racha and b.pode_interagir() and b.get_parent() == _campo:
			candidatos.append(b)
	if candidatos.is_empty():
		return
	var quem: Boleiro = candidatos[randi() % candidatos.size()]
	var bo := Bolinha.new()
	bo.tipo = Estado.proximo_poder()
	bo.dura = float(GameData.bal("poder_some_s", 15.0))
	bo.position = _prender(quem.position + Vector2(70 if quem.lado == "e" else -70, 12))
	for r in _areas_evitar():
		if r.has_point(bo.position):
			bo.position = _ponto_livre()
	_campo.add_child(bo)
	_bolinhas.append(bo)
	quem.comemorar(0.6)


func _pegar_bolinha(bo: Bolinha) -> void:
	var slot := PILULAS + Vector2(_pilulas.get_child_count() * 150.0 + 40.0, 0)
	if not bo.pegar(slot):
		return
	_bolinhas.erase(bo)
	Juice.som("bolha")
	Juice.vibrar(25, 0.4)
	Faiscas.soltar(_efeitos, bo.position + Vector2(0, -40), Faiscas.Tipo.ESTRELAS, 10, 0.8, Color(GameData.poder(bo.tipo).get("cor", "#ffe14d")))
	var dados := GameData.poder(bo.tipo)
	Estado.ativar_poder(bo.tipo)
	Estado.registrar_evento("poder", {"tipo": bo.tipo})
	if bo.tipo == "ima":
		for b in _boleiros:
			b.encurtar_moeda()
	_aviso.mostrar("%s por %d s!" % [String(dados.get("nome", bo.tipo)), int(roundf(Estado.duracao_poder()))], 2.0)


## Pílulas dos poderes ativos no alto do campo: ícone e segundos que faltam.
func _montar_pilulas() -> void:
	for c in _pilulas.get_children():
		_pilulas.remove_child(c)
		c.queue_free()
	var i := 0
	var tipos := Estado.poderes.keys()
	tipos.sort()
	for tipo: String in tipos:
		var p := Node2D.new()
		p.position = Vector2(i * 150.0, 0)
		p.set_meta("tipo", tipo)
		p.draw.connect(func() -> void:
			p.draw_rect(Rect2(-8, -34, 140, 68), Color(0.11, 0.06, 0.03, 0.72), true)
			p.draw_rect(Rect2(-8, -34, 140, 68), Color(GameData.poder(tipo).get("cor", "#ffffff")), false, 4.0))
		var sp := GameData.sprite("poder_" + tipo)
		sp.scale = Vector2.ONE * 0.62
		sp.position = Vector2(28, 0)
		p.add_child(sp)
		var l := Texto.rotulo("", Texto.BOWLBY, 30, Texto.CREME, Vector2(94, 12), Texto.Ancora.MEIO, 6, Texto.TINTA, 70.0)
		l.name = "seg"
		p.add_child(l)
		_pilulas.add_child(p)
		i += 1
	_atualizar_pilulas()


func _atualizar_pilulas() -> void:
	for p in _pilulas.get_children():
		if p.is_queued_for_deletion():
			continue
		var tipo := String(p.get_meta("tipo", ""))
		var l := p.get_node_or_null("seg") as Label
		if l:
			l.text = "%d" % int(ceilf(float(Estado.poderes.get(tipo, 0.0))))


# ------------------------------------------------------------------ racha: convites, vestiário e partida

func _cfg_racha() -> Dictionary:
	return GameData.balanco.get("racha", {})


## O racha libera quando o mundo já tem alguns níveis descobertos.
func _racha_liberado() -> bool:
	return Estado.maior_no_estagio() - Estado.base_estagio() + 1 >= int(GameData.racha("liberar_descobertos", 3))


## Relógio dos convites: anda com o jogo aberto, guarda até `max_convites`.
func _passar_racha(delta: float) -> void:
	if RachaJogo.tique(Estado.racha, delta, _racha_liberado(), _cfg_racha()):
		_novo_convite(true)
	_t_convites -= delta
	if _t_convites <= 0.0:
		_t_convites = 1.0
		_atualizar_convites()


## Um time do bairro chama pro racha.
func _novo_convite(avisar: bool) -> void:
	var nome := RachaJogo.sortear_rival(Estado.racha, _rivais(), _rng_racha, _ultimo_time)
	_ultimo_time = nome
	RachaJogo.adicionar_convite(Estado.racha, nome, false, _cfg_racha())
	_atualizar_convites()
	if avisar and not _racha_tela.ativo:
		var f := _ficha_rival(nome)
		_aviso.mostrar("%s, do %s, te chamou pro racha! Toca no convite lá em cima." % [String(f["dono"]), nome], 3.2)
		Juice.som("apito", 1.2, -6.0)


## Tudo que a tela precisa saber de um rival: dono, jeito de jogar, uniforme e provocação.
func _ficha_rival(nome: String) -> Dictionary:
	var cfg := _cfg_racha()
	var dados := {}
	for t: Variant in cfg.get("times", []):
		if t is Dictionary and String((t as Dictionary).get("nome", "")) == nome:
			dados = t
	var h := absi(hash(nome))
	var jeitos: Dictionary = cfg.get("jeitos", {})
	var chaves: Array = jeitos.keys()
	var jeito := String(dados.get("jeito", chaves[h % chaves.size()] if not chaves.is_empty() else "toque"))
	var donos: Array = cfg.get("donos", ["Seu Zé"])
	var falas: Array = cfg.get("falas", ["Bora ver se vocês aguentam."])
	var dono := String(dados.get("dono", donos[h % donos.size()]))
	var fala := String(dados.get("fala", falas[(h / 7) % falas.size()]))
	var hist: Dictionary = (Estado.racha["historico"] as Dictionary).get(nome, {})
	if not hist.is_empty():
		var n := int(hist["nos"])
		var e := int(hist["eles"])
		if n > e:
			fala = "Da última vez deu %d x %d pra vocês. Hoje é diferente." % [n, e]
		elif e > n:
			fala = "Da última vez deu %d x %d pra gente. Vieram apanhar de novo?" % [e, n]
	var clube := _clube_por_nome(nome)
	var time: Dictionary
	if not clube.is_empty():
		time = MeuTime.uniforme_visitante(clube, Estado.meu_time)
	elif dados.get("escudo") is Dictionary:
		# os times do bairro têm escudo desenhado à mão (forma, símbolo, padrão e cores próprios)
		var esc: Dictionary = (dados["escudo"] as Dictionary).duplicate()
		esc["nome"] = nome
		time = MeuTime.uniforme_visitante(esc, Estado.meu_time)
		time["estrelas"] = int(esc.get("estrelas", 0))
	else:
		time = MeuTime.time_rival(nome, Estado.meu_time)
	var j: Dictionary = jeitos.get(jeito, {})
	return {"nome": nome, "dono": dono, "fala": fala, "jeito": jeito, "jeito_dados": j,
		"jeito_texto": String(j.get("texto", "joga de tudo")), "time": time, "kit": MeuTime.kit(time)}


## Os cinco melhores do campo vão pro racha (automático).
func _escalacao() -> Array:
	var tiers: Array = []
	for b in _boleiros:
		tiers.append(b.tier)
	var out: Array = []
	for t: Variant in RachaJogo.escalar(tiers, Estado.base_estagio()):
		var j := GameData.jogador_por_tier(int(t))
		out.append({"tier": int(t), "id": String(j.get("id", "romario")), "nome": GameData.nome_exibido(j) if not j.is_empty() else "Boleiro"})
	return out


func _campeonato() -> Dictionary:
	var semana := RachaJogo.semana_de(Estado.hoje()) * 10 + Estado.estagio
	return RachaJogo.campeonato(Estado.racha, semana, _rivais())


func _nome_campeonato() -> String:
	var nomes: Array = GameData.racha("campeonatos", ["Campeonato do Bairro"])
	var i := clampi(Estado.estagio - 1, 0, nomes.size() - 1)
	return String(nomes[i])


func _dados_racha() -> Dictionary:
	var convites: Array = []
	for c: Dictionary in Estado.racha["convites"]:
		var f := _ficha_rival(String(c["rival"]))
		convites.append({"nome": f["nome"], "time": f["time"], "dono": f["dono"], "jeito_texto": f["jeito_texto"], "revanche": bool(c["revanche"])})
	var camp := _campeonato()
	return {"convites": convites, "proximo_s": int(ceilf(float(Estado.racha["t_convite"]))),
		"escalacao": _escalacao(),
		"campeonato": {"nome": _nome_campeonato(), "rodada": mini(int(camp["rodada"]), 2), "adversarios": camp["adversarios"],
			"fora": bool(camp["fora"]), "campeao": bool(camp["campeao"])}}


## Abre o vestiário do racha (convites, seu time e o campeonato).
func _abrir_vestiario_racha() -> void:
	if not _racha_liberado():
		_aviso.mostrar("O racha libera quando você descobrir %d níveis neste mundo." % int(GameData.racha("liberar_descobertos", 3)), 2.8)
		Juice.som("erro")
		return
	if _captura == "":
		_ir_para_o_lance()
		return
	if not Estado.viu_tutorial("racha"):
		_tutorial.abrir(RachaTela.paginas_tutorial(), func() -> void:
			Estado.marcar_tutorial("racha")
			_racha_tela.abrir_lobby(_dados_racha()))
		return
	_racha_tela.abrir_lobby(_dados_racha())


## O racha novo é o lance desenhado com o dedo (cena própria). Guarda tudo e vai.
func _ir_para_o_lance() -> void:
	Juice.som("apito")
	Estado.salvar()
	Estado.coletar_campo = Callable()
	get_tree().change_scene_to_file("res://scenes/lance.tscn")


## Abre direto no racha: --lance na linha de comando ou ?lance no endereço da web.
## Abrir direto no racha (?lance) ou na Peneira (?peneira), para testar pelo link da web.
func _pediu_lance() -> bool:
	var busca := ""
	if OS.has_feature("web"):
		var b: Variant = JavaScriptBridge.eval("window.location.search", true)
		if b is String:
			busca = String(b)
	if "--peneira" in OS.get_cmdline_user_args() or "peneira" in busca:
		LanceTela.pedido_peneira = {"origem": "link", "mundo": 1}
		return true
	return "--lance" in OS.get_cmdline_user_args() or "lance" in busca


## Monta a partida a partir do convite `i` (ou do jogo do campeonato) e entra no VS.
func _jogar_racha(i: int, campeonato: bool) -> void:
	var cfg := _cfg_racha()
	var convite := RachaJogo.usar_convite(Estado.racha, i)
	if convite.is_empty():
		return
	var rodada := -1
	var nome := String(convite["rival"])
	var revanche := bool(convite["revanche"])
	if campeonato:
		var camp := _campeonato()
		if not RachaJogo.campeonato_aberto(camp):
			return
		rodada = int(camp["rodada"])
		nome = RachaJogo.adversario(camp)
		revanche = false
	var ficha := _ficha_rival(nome)
	if revanche:
		var rv: Array = cfg.get("revanche", ["Hoje tem revanche."])
		ficha["fala"] = String(rv[_rng_racha.randi() % rv.size()])
	var nossos := _escalacao()
	var tiers: Array = []
	for n: Dictionary in nossos:
		tiers.append(int(n["tier"]))
	var nossa := RachaJogo.media(tiers)
	var faixa := GameData.estagio_faixa(Estado.estagio)
	var nivel := RachaJogo.nivel_rival(nossa, rodada, [faixa[0], faixa[1]], _rng_racha)
	var f := RachaJogo.fator(nossa, float(nivel), cfg)
	var jeito: Dictionary = ficha["jeito_dados"]
	var ids: Array = []
	for k in 5:
		var t := clampi(nivel + _rng_racha.randi_range(-1, 1), faixa[0], faixa[1])
		ids.append(String(GameData.jogador_por_tier(t).get("id", "romario")))
	var prod := Economia.producao(tiers_do_campo(), Estado.tabela_cache(), Estado.mult_cache())
	var pr := RachaJogo.premio(Estado.racha, true, revanche, prod, Estado.hoje(), cfg)
	var valendo := Texto.dinheiro(float(pr["cache"]))
	if int(pr["figurinhas"]) > 0:
		valendo += " + %d figurinhas" % int(pr["figurinhas"])
	var info := {
		"nossos": nossos,
		"rival": {"nome": nome, "time": ficha["time"], "kit": ficha["kit"], "dono": ficha["dono"], "fala": ficha["fala"],
			"nivel": nivel, "ids": ids, "jeito_texto": ficha["jeito_texto"]},
		"revanche": revanche, "rodada": rodada, "campeonato": _nome_campeonato(),
		"janelas": {
			"passe": RachaJogo.janela("passe", f, Estado.nivel("treino_passe"), jeito, cfg),
			"drible": RachaJogo.janela("drible", f, Estado.nivel("treino_passe"), jeito, cfg),
			"defesa": RachaJogo.janela("defesa", f, Estado.nivel("treino_goleiro"), jeito, cfg)},
		"cobre": RachaJogo.cobre(f, Estado.nivel("treino_chute"), jeito, cfg),
		"roteiro": RachaJogo.roteiro(_rng_racha, f, jeito, cfg),
		"tempo_chute": float(cfg.get("chute_tempo_s", 4.0)),
		"jogo_s": float(cfg.get("jogo_s", 45.0)),
		"minutos": int(cfg.get("minutos", 20)),
		"goleiro_vel": clampf(2.2 + 0.4 * (float(nivel) - nossa), 1.6, 3.6),
		"valendo": valendo}
	_atualizar_convites()
	_racha_tela.comecar_partida(info, _fim_racha)


func tiers_do_campo() -> Array:
	var tiers: Array = []
	for b in _boleiros:
		tiers.append(b.tier)
	return tiers


## Fim do racha: paga, conta, guarda revanche e devolve as linhas do cartão final.
func _fim_racha(res: Dictionary) -> Array:
	var cfg := _cfg_racha()
	var venceu := bool(res["venceu"])
	var revanche := bool(res.get("revanche", false))
	var rodada := int(res.get("rodada", -1))
	var prod := Economia.producao(tiers_do_campo(), Estado.tabela_cache(), Estado.mult_cache())
	var pr := RachaJogo.premio(Estado.racha, venceu, revanche, prod, Estado.hoje(), cfg)
	RachaJogo.registrar(Estado.racha, String(res["rival"]), int(res["nos"]), int(res["eles"]), venceu,
		Estado.hoje(), Estado.agora(), pr, cfg, rodada < 0)
	var linhas: Array = []
	Estado.ganhar(float(pr["cache"]))
	linhas.append("+%s de cachê" % Texto.dinheiro(float(pr["cache"])))
	if int(pr["figurinhas"]) > 0:
		Estado.ganhar_figurinhas(int(pr["figurinhas"]), "racha")
		linhas.append("+%d figurinhas (primeira vitória do dia)" % int(pr["figurinhas"]))
	if venceu:
		Estado.contar("racha_vitoria")
		linhas.append("Torcida inflamada: cachê x%s por %d min" % [Economia.curto(float(cfg.get("torcida_mult", 2.0))), int(cfg.get("torcida_min", 10))])
		var craque: Dictionary = res.get("craque", {})
		if not craque.is_empty():
			for k in int(cfg.get("craque_entrosa", 2)):
				Estado.registrar_juncao(int(craque["tier"]))
			linhas.append("Craque da partida: %s (+entrosamento)" % String(craque["nome"]))
		if bool(res.get("virada", false)):
			Estado.contar("racha_virada")
	if rodada >= 0:
		var camp := _campeonato()
		if RachaJogo.campeonato_jogou(camp, venceu):
			Estado.trofeus += 1
			Estado.ganhar_figurinhas(int(cfg.get("campeao_figurinhas", 40)), "campeonato")
			Estado.contar("campeao_bairro")
			linhas.append("CAMPEÃO! Troféu na estante e +%d figurinhas" % int(cfg.get("campeao_figurinhas", 40)))
			_atualizar_trofeus(true)
		elif not venceu:
			linhas.append("Caiu no campeonato. Tabela nova na segunda.")
		else:
			linhas.append("Passou de fase no campeonato!")
	elif not venceu:
		linhas.append("Revanche guardada: vale o dobro")
	Estado.rachas += 1
	var lances: Array = []
	for l: Dictionary in res.get("lances", []):
		lances.append("%s:%s" % [l["jogada"], l["res"]])
	Estado.registrar_evento("racha", {"rival": res["rival"], "venceu": venceu, "placar": "%d x %d" % [int(res["nos"]), int(res["eles"])],
		"penaltis": res.get("penaltis", ""), "lances": lances, "rodada": rodada, "revanche": revanche})
	_atualizar_convites()
	_atualizar_hud()
	if not _sem_save:
		Estado.salvar()
	return linhas


## Pílula de convite no topo, badge no botão e o relógio da Torcida.
func _atualizar_convites() -> void:
	var lista: Array = Estado.racha["convites"]
	var texto := ""
	if not lista.is_empty():
		var f := _ficha_rival(String(lista[0]["rival"]))
		texto = ("%s quer revanche!" if bool(lista[0]["revanche"]) else "%s chamou pro racha!") % String(f["nome"])
	_hud.mostrar_convites(lista.size() if _racha_liberado() else 0, texto)


func _atualizar_trofeus(animar: bool = false) -> void:
	_trofeus.visible = Estado.trofeus > 0
	_trofeus_txt.text = "x%d" % Estado.trofeus
	if animar:
		_trofeus.scale = Vector2.ONE * 1.8
		var tw := _trofeus.create_tween()
		tw.tween_property(_trofeus, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ outros

func _soltar_cachorro() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_cachorro = Cachorro.sortear(_limites(), rng, _ultimo_cachorro)
	_ultimo_cachorro = _cachorro.pelagem
	_cachorro.saiu.connect(func() -> void:
		_cachorro = null
		_t_cachorro = randf_range(40.0, 75.0))
	_campo.add_child(_cachorro)


func _flutuar(texto: String, pos: Vector2, tamanho: int = 56, cor: Color = Color("#ffe14d")) -> void:
	# texto que nasce perto da borda (lateral, Kombi) desliza pra dentro da tela
	var meia := minf(Texto.LUCKIEST.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x * 0.5 + 24.0, 500.0)
	pos.x = clampf(pos.x, meia, 1080.0 - meia)
	# dois textos nascendo no mesmo lugar não se atropelam: o novo sobe por cima do outro
	for _volta_i in 4:
		var mexeu := false
		for c in _voo.get_children():
			var f := c as Flutuante
			if f == null or f.is_queued_for_deletion():
				continue
			var centro := f.position + f.size * 0.5
			var meia_f := Texto.LUCKIEST.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, f.get_theme_font_size("font_size")).x * 0.5
			var alto := (f.size.y + tamanho * 1.4) * 0.5
			if absf(centro.x - pos.x) < meia + meia_f and absf(centro.y - pos.y) < alto:
				pos.y = centro.y - alto - 4.0
				mexeu = true
		if not mexeu:
			break
	_voo.add_child(Flutuante.criar(texto, pos, tamanho, cor))


func _comprou(id: String) -> void:
	var nivel := Estado.nivel(id)
	Estado.registrar_evento("compra", {"id": id, "nivel": nivel, "custo": Economia.custo(GameData.upgrade(id), nivel - 1)})
	var p := _painel.centro_placa(id)
	_flutuar("Feito!", p + Vector2(0, -70), 44, Color("#fff3dc"))
	Juice.som("compra", 1.0 + minf(0.3, nivel * 0.03))
	Juice.vibrar(30, 0.5)
	Juice.tremer(0.12)
	var no := _painel.centro_no(id)
	Faiscas.soltar(_voo, no, Faiscas.Tipo.ESTRELAS, 14, 0.9)
	Faiscas.soltar(_voo, p, Faiscas.Tipo.MOEDAS, 8, 0.9)


func _ao_comprar() -> void:
	if _meio_fio._lugares != Estado.lugares_meio_fio():
		_meio_fio.sincronizar()
	_atualizar_evitar()
	_atualizar_peneira()
	_atualizar_hud()


# ------------------------------------------------------------------ captura de prints

func _rodar_captura() -> void:
	DirAccess.make_dir_recursive_absolute(_captura)
	# um campo de meio de jogo
	for b in _boleiros.duplicate():
		_remover_boleiro(b)
	for c in _caixotes.duplicate():
		_caixotes.erase(c)
		c.queue_free()
	Estado.moedas = 48720.0
	Estado.upgrades = {"kombi": 3, "meio_fio": 2, "olho_clinico": 2, "vaquinha": 5, "toque": 3, "campo_maior": 4, "gandula": 1}
	Estado.descobertos = [1, 2, 3, 4, 5, 6, 7]
	Estado.peneira = 21
	Estado.trofeus = 2
	Estado.toques_kombi = 0
	Estado.upgrades_mudaram.emit()
	var elenco := [[7, 270, 930], [2, 840, 880], [3, 600, 1250], [1, 330, 1300], [4, 640, 1040],
		[6, 540, 790], [7, 470, 1440], [5, 930, 1020], [3, 260, 1110]]
	for e: Array in elenco:
		_criar_boleiro(int(e[0]), Vector2(float(e[1]), float(e[2])), false)
	Estado.fila = [{"tier": 1, "peneira": false, "sorte": 0}, {"tier": 3, "peneira": false, "sorte": 1},
		{"tier": 2, "peneira": false, "sorte": 0}]
	_meio_fio.sincronizar()
	_atualizar_evitar()
	for b in _boleiros:
		b.parar()
	Estado.ativar_poder("dobro")
	Estado.ativar_poder("turbo")
	Estado.poderes["turbo"] = 6.0
	var bo := Bolinha.new()
	bo.tipo = "ima"
	bo.position = Vector2(440, 1420)
	_campo.add_child(bo)
	_bolinhas.append(bo)
	_atualizar_trofeus()
	_atualizar_peneira()
	Estado.moedas_mudaram.emit(Estado.moedas)
	_atualizar_hud()
	await _esperar(1.6)
	await _print("01_campo")
	await _medir("campo parado", 3.0)
	# monte seu time: abre como na primeira vez, sorteia e confirma
	_abrir_time(true)
	await _esperar(0.4)
	await _print("00_time")
	print("captura: tela do time abriu = ", _time_tela.ativo)
	_time_tela._apertar("sortear")
	_time_tela._apertar("simbolo:1")
	await _esperar(0.2)
	await _print("00b_time_sorteado")
	var escolhido: Dictionary = _time_tela._t.duplicate()
	_toque_falso(_time_tela._rotulos.position + TimeTela.BOTAO_PRONTO.get_center())
	await _esperar(0.5)
	print("captura: time criado = ", Estado.time_criado and not _time_tela.ativo, " | ", Estado.meu_time)
	print("captura: time é o escolhido = ", String(Estado.meu_time["cor1"]) == String(escolhido["cor1"]) and String(Estado.meu_time["padrao"]) == String(escolhido["padrao"]))
	# no campo cada um com a camisa de sempre; o uniforme do time é só no racha
	print("captura: no campo, camisa de sempre = ", _boleiros[0]._corpo.material == null)
	var teste_kit := GameData.sprite("racha/leo_pele_parado_d")
	var mat := teste_kit.material as ShaderMaterial
	print("captura: no racha, uniforme do time = ", mat != null and mat.get_shader_parameter("mascara") != null,
		" | cor1 = ", Color(mat.get_shader_parameter("cor1")).to_html(false) if mat else "-")
	teste_kit.free()
	await _print("01b_campo_com_time")
	# arrastando um Walter perto do outro
	var a := _boleiros[2]
	_comecar_arrasto(a, a.position + Vector2(0, -120))
	_dedo_pos = Vector2(330, 1000)
	_pega_offset = Vector2(0, 120)
	await _esperar(0.5)
	await _print("02_arrastando")
	_largar(_dedo_pos)
	await _esperar(0.12)
	await _print("03_juntando")
	await _esperar(0.6)
	# a fusão em si: dois iguais viram um, com o estouro de estrelas e cal
	var f1 := _criar_boleiro(2, Vector2(600, 1130), false)
	var f2 := _criar_boleiro(2, Vector2(690, 1150), false)
	await _esperar(0.3)
	var fusoes_antes := Estado.fusoes
	Estado.juncoes["2"] = 9
	_fundir(f1, f2, 3)
	await _esperar(0.3)
	print("captura: fusão fez o estouro = ", Estado.fusoes == fusoes_antes + 1, " | efeitos vivos ", Juice.efeitos_vivos)
	print("captura: 10ª junção do nível 2 entrosou = ", is_equal_approx(Estado.mult_entrosa(2), 2.0), " | próximo marco ", Estado.proximo_marco(2))
	await _print("03b_estouro")
	_remover_boleiro(_boleiros.back())
	await _esperar(0.8)
	_descoberta.pular()
	await _esperar(0.2)
	await _print("04_depois")
	# árvore de melhorias: um item que dá pra comprar e um trancado
	_painel.abrir()
	_painel.escolher("olho_clinico")
	await _esperar(0.6)
	await _print("05_arvore")
	# comprando: estrelinhas e moedas saindo da placa
	var nivel_antes := Estado.nivel("olho_clinico")
	Estado.ganhar(Estado.custo_upgrade("olho_clinico") * 2.0)
	var comprou := _painel.tocar(_painel.centro_placa())
	if comprou != "" and comprou != "fechar":
		_comprou(comprou)
	await _esperar(0.12)
	print("captura: comprou pela placa = ", comprou == "olho_clinico")
	await _print("05a_comprou")
	if nivel_antes == 0:
		Estado.upgrades.erase("olho_clinico")
	else:
		Estado.upgrades["olho_clinico"] = nivel_antes
	_painel.escolher("olho_clinico")
	_painel.escolher("fama")
	await _esperar(0.3)
	await _print("06_arvore_trancado")
	print("captura: Fama abre no Estádio = ", Estado.requisito_pendente("fama") == "chegar no Estádio brasileiro", " | ", Estado.requisito_pendente("fama"))
	print("captura: degrau da Kombi pede mundo = ", Estado.requisito_pendente("kombi") == "chegar no Estádio brasileiro", " | ", _painel._d_efeito.text)
	# Vaquinha sem teto com o Máx: compra tudo o que dá de uma vez
	_painel.escolher("vaquinha")
	_painel._lote = 2
	var vaq_antes := Estado.nivel("vaquinha")
	Estado.ganhar(Economia.custo_lote(GameData.upgrade("vaquinha"), vaq_antes, 6))
	var qtd := _painel.qtd_lote("vaquinha")
	_painel.tocar(_painel.centro_placa())
	await _esperar(0.3)
	await _print("06a_arvore_maximo")
	print("captura: Máx comprou de uma vez = ", Estado.nivel("vaquinha") - vaq_antes >= 6, " | ", qtd, " níveis")
	_painel._lote = 0
	Estado.upgrades["vaquinha"] = vaq_antes
	Estado.upgrades["treino_chute"] = 2
	Estado.upgrades["treino_passe"] = 1
	_painel.escolher("treino_goleiro")
	await _esperar(0.3)
	print("captura: ramo dos minijogos = ", Estado.liberado("treino_goleiro"), " | ", _painel._d_efeito.text)
	await _print("06b_arvore_minijogos")
	Estado.upgrades.erase("treino_chute")
	Estado.upgrades.erase("treino_passe")
	_painel.fechar()
	await _esperar(0.4)
	# boleiro novo
	_descoberta.mostrar(9)
	await _esperar(0.7)
	await _print("07_descoberta")
	_descoberta.pular()
	await _esperar(0.3)
	await _captura_racha()
	# dispensar: arrastando por cima da Kombi
	var d := _boleiros[1]
	_comecar_arrasto(d, d.position + Vector2(0, -120))
	_pega_offset = Vector2(0, 120)
	_dedo_pos = _kombi.position + Kombi.VAO_PORTA.get_center()
	await _esperar(0.5)
	await _print("10_dispensar")
	var antes_d := _boleiros.size()
	_largar(_dedo_pos)
	await _esperar(0.5)
	await _print("10b_dispensar_confirma")
	print("captura: dispensa pediu confirmação = ", _confirmar.ativo and _boleiros.size() == antes_d)
	# toque no FICA!: o boleiro volta pro campo
	_toque_falso(_confirmar._placa.position + Confirmar.BOTAO_NAO.get_center())
	await _esperar(0.6)
	print("captura: FICA manteve o boleiro = ", not _confirmar.ativo and _boleiros.size() == antes_d)
	# soltar fora da porta, encostado na Kombi, não dispensa nada
	var e := _boleiros[1]
	_comecar_arrasto(e, e.position + Vector2(0, -120))
	_pega_offset = Vector2(0, 120)
	_dedo_pos = _kombi.position + Vector2(-230, -120)
	await _esperar(0.3)
	_largar(_dedo_pos)
	await _esperar(0.3)
	print("captura: soltar na lataria não pede dispensa = ", not _confirmar.ativo)
	# Ajustes: as três abas, as opções valendo de verdade e o relatório pelo Sobre
	await _captura_ajustes()
	# Peneira: a embaixadinha do Seu Zé (12 toques, com a letra no 10º, e deixa cair)
	var cp := {"tier": 3, "peneira": true, "sorte": 0}
	Estado.fila.append(cp)
	_meio_fio.sincronizar()
	_jogar_peneira_fila(cp)
	await _esperar(0.6)
	print("captura: tutorial da peneira abriu = ", _tutorial.ativo and not _embaixadinha.ativo)
	await _print("13a_tutorial_peneira")
	_tecla_acao()
	await _esperar(1.2)
	await _print("13b_tutorial_peneira_2")
	_tecla_acao()
	await _esperar(0.5)
	print("captura: tutorial fechou e a peneira abriu = ", not _tutorial.ativo and _embaixadinha.ativo,
		" | viu = ", Estado.viu_tutorial("peneira"))
	await _print("13_peneira_prepara")
	var em := _embaixadinha
	for k in 12:
		await _bola_no_ponto()
		if k == 9:
			# a letra: toca na bola e arrasta pra cima
			var na_bola := em._palco.position + em._bola
			em.tocar(na_bola)
			await _esperar(0.08)
			em.soltar(na_bola + Vector2(0, -140))
			await _esperar(0.05)
			await _print("14b_peneira_letra")
		else:
			_tecla_acao()  # espaço/enter também vale
		if k == 2:
			await _esperar(0.05)
			await _print("14_peneira_acerto")
	print("captura: embaixadinha contou com a letra = ", em.toques == 14, " | toques ", em.toques, " | perfeitos ", em.perfeitos)
	await _esperar(0.3)
	await _print("15_peneira_subindo")
	for i in 400:
		if em.fase == EmbaixadinhaTela.Fase.CAIU:
			break
		await get_tree().process_frame
	await _esperar(0.3)
	await _print("15b_peneira_caiu")
	await _esperar(1.6)
	var bom_esperado := int(EmbaixadinhaTela.premios_agora(GameData.bal("embaixadinha", {}))["bom"])
	print("captura: resultado da peneira = ", em.fase == EmbaixadinhaTela.Fase.RESULTADO,
		" | leva o bom de bola = ", em.premio_de(em.melhor) == bom_esperado, " | recorde ", Estado.contagem.get("embaixadinha_recorde", 0))
	await _print("16_peneira_fim")
	var antes_p := _boleiros.size()
	_toque_falso(em.centro_botao("levar"))
	await _esperar(3.0)
	print("captura: peneira trouxe o boleiro = ", not em.ativo and _boleiros.size() == antes_p + 1)
	await _esperar(1.0)
	_aviso.mostrar("Campo cheio! Junta dois iguais.", 5.0)
	await _esperar(0.5)
	await _print("11_aviso")
	await _esperar(12.0)
	print("captura: racha fechado depois de tudo = ", not _racha_tela.ativo, " | troféus = ", Estado.trofeus)
	_conferir_textos(self)
	# confere o caminho de toque de verdade (eventos de tela, como no celular)
	_toque_falso(Vector2(150, _h - 162))
	await _esperar(0.5)
	print("captura: painel abriu pelo toque = ", _painel.aberto)
	_conferir_textos(_painel)
	_toque_falso(Vector2(1060, 20))
	await _esperar(0.4)
	print("captura: painel fechou pelo toque = ", not _painel.aberto)
	var antes := Estado.toques_kombi
	_toque_falso(_kombi.position + Vector2(-60, -120))
	await _esperar(0.1)
	print("captura: toque na Kombi contou = ", Estado.toques_kombi == antes + 1)
	await _captura_retorno()
	await _captura_vestiario()
	# toque de verdade num moleque do meio-fio: ele levanta e corre pro campo
	while _ocupado() >= Estado.capacidade():
		_remover_boleiro(_boleiros[0])
	if Estado.fila.is_empty():
		_kombi_soltou({"tier": 2, "peneira": false, "sorte": 1}, _kombi.position + Kombi.PORTA)
		await _esperar(0.8)
	var antes_b := _boleiros.size()
	var antes_f := Estado.fila.size()
	var era_peneira := bool(Estado.fila[0].get("peneira", false))
	var ponto_mf := _meio_fio.position + _meio_fio.centro_moleque(0) + Vector2(0, -60)
	var moeda_no_ponto := false
	for m in _moedas:
		if is_instance_valid(m) and m.area_toque().grow(14).has_point(ponto_mf):
			moeda_no_ponto = true
	var bolinha_no_ponto := false
	for bol in _bolinhas:
		if is_instance_valid(bol) and bol.area_toque().has_point(ponto_mf):
			bolinha_no_ponto = true
	var diag := "dedo %d | moleque_em %d | prancheta %s | lateral '%s' | topo %d | ponto %s | moeda %s | bolinha %s | figurinhas %s | ocupado %d | em_teste %s | painel %s" % [_dedo, _meio_fio.moleque_em(ponto_mf),
		str(_hud.na_prancheta(ponto_mf)), _hud.lateral_em(ponto_mf), _camada_do_topo(), str(ponto_mf), str(moeda_no_ponto), str(bolinha_no_ponto),
		str(_hud.figurinhas.area().has_point(ponto_mf)), _ocupado(), str(Estado.fila[0].get("em_teste", false)), str(_painel.aberto)]
	for t: Node in [_tutorial, _subida, _estagios, _contratar, _volta, _quadro, _vestiario, _almanaque, _loja, _cerimonia, _ajustes, _testes, _time_tela, _racha_tela, _descoberta, _confirmar, _embaixadinha]:
		if "ativo" in t and bool(t.get("ativo")):
			diag += " | ATIVO " + String(t.name) + " " + t.get_script().resource_path.get_file()
	var entrou_antes := int(Estado.contagem.get("entrou_em_campo", 0))
	_toque_falso(ponto_mf)
	await _esperar(0.3)
	diag += " | boleiros %d->%d | fila %d->%d" % [antes_b, _boleiros.size(), antes_f, Estado.fila.size()]
	print("captura: toque no meio-fio pôs o moleque em campo = ", int(Estado.contagem.get("entrou_em_campo", 0)) == entrou_antes + 1,
		" | campo ", antes_b, " de ", Estado.capacidade(), " | era peneira ", era_peneira, " | ", diag)
	# meio-fio lotado: a Kombi para e o Seu Zé avisa
	Estado.fila.clear()
	for k in Estado.lugares_meio_fio():
		Estado.fila.append({"tier": 1 + k % 3, "peneira": false, "sorte": 0})
	_meio_fio.sincronizar()
	print("captura: meio-fio lotado trava a Kombi = ", not _kombi.tem_vaga.call())
	await _esperar(0.6)
	await _print("16b_meio_fio_lotado")
	# volta da Peneira do olheiro: o caixote guardado abre com o nível que ela deu
	var cxp := _criar_caixote({"tier": 1, "peneira": true, "sorte": 0}, _prender(Vector2(540, 1100)))
	cxp.ja_no_chao()
	LanceTela.volta_peneira = {"origem": "caixote", "x": cxp.position.x, "y": cxp.position.y, "tier": 3, "faixa": "bom", "pontos": 6, "gols": 2}
	_voltar_da_peneira()
	await _esperar(0.3)
	print("captura: volta da peneira abriu o caixote = ", not is_instance_valid(cxp) or cxp.aberto, " | tier ", cxp.tier if is_instance_valid(cxp) else -1,
		" | limpou ", LanceTela.volta_peneira.is_empty())
	await _captura_estagio2()
	await _captura_mundos_de_cima()
	print("captura: textos vazando = ", _vazamentos)
	get_tree().quit()


## Sobe para o Estádio juntando dois craques do topo da Várzea, escolhe um clube e volta.
func _captura_estagio2() -> void:
	if _racha_tela.ativo:
		_racha_tela.fechar()
		await _esperar(0.5)
	for b in _boleiros.duplicate():
		_remover_boleiro(b)
	Estado.descobertos = [1, 2, 3, 4, 5, 6, 7]
	var topo := Estado.topo_estagio()
	var a := _criar_boleiro(topo, Vector2(420, 1100), false)
	var b := _criar_boleiro(topo, Vector2(640, 1100), false)
	_criar_boleiro(6, Vector2(300, 900), false)
	_criar_boleiro(7, Vector2(760, 900), false)
	await _esperar(0.3)
	print("captura: dá pra subir do topo = ", Estado.teto_fusao() == topo + 1)
	_subir(a, b, topo + 1)
	await _esperar(0.8)
	print("captura: festa da subida abriu = ", _subida.ativo and _subida.etapa == "festa")
	await _print("17_subida_festa")
	_subida._mostrar_time()
	await _esperar(0.3)
	print("captura: times na grade = ", _subida.opcoes().size())
	await _print("18_subida_time")
	var clube := _subida.opcoes()[3]
	_subida.escolher(3)
	await _esperar(1.2)
	print("captura: no estádio = ", Estado.estagio == 2, " | time ", Estado.meu_time["nome"], " = ", clube["nome"])
	print("captura: festa da subida deixou o cachê x4 = ", is_equal_approx(Estado.mult_festa(), 4.0))
	print("captura: craque novo no campo = ", _boleiros.size() == 1 and _boleiros[0].tier == topo + 1)
	print("captura: a várzea continua rendendo = ", Estado.producao_fora() > 0.0)
	# um campo de estádio com alguns boleiros (a Kombi só desce na Várzea)
	Estado.descobertos.append_array([9, 10, 11, 12])
	for e: Array in [[10, 300, 950], [11, 760, 980], [9, 560, 1300], [12, 420, 1450]]:
		_criar_boleiro(int(e[0]), Vector2(float(e[1]), float(e[2])), false)
	print("captura: a kombi não desce no estádio = ", not _kombi.ativa)
	for bo in _boleiros:
		bo.parar()
	_atualizar_hud()
	await _esperar(1.0)
	await _print("19_estadio")
	# Contratar: no Estádio, até 3 níveis abaixo do melhor de lá (12), então 8 e 9
	print("captura: loja do estádio = ", Estado.tiers_contrataveis() == [8, 9], " | ", Estado.tiers_contrataveis())
	_contratar.abrir()
	await _esperar(0.3)
	await _print("19b_contratar")
	Estado.ganhar(Estado.preco_contrato(8) * 3.0)
	var antes_c := _boleiros.size()
	var preco_1 := Estado.preco_contrato(8)
	var ok_c := _contratar.contratar(8)
	print("captura: contratou no estádio = ", ok_c and _boleiros.size() == antes_c + 1, " | o próximo encarece ", Estado.preco_contrato(8) > preco_1)
	print("captura: o 12 não dá pra contratar = ", not _contratar.contratar(12))
	await _esperar(0.3)
	await _print("19c_contratou")
	_conferir_textos(_contratar)
	_contratar.fechar()
	print("captura: loja da várzea abriu com a subida = ", Estado.tiers_contrataveis(1) == [1, 2, 3, 4])
	_abrir_estagios()
	await _esperar(0.3)
	await _print("20_estagios")
	_estagios._fechar(1)
	await _esperar(1.0)
	print("captura: voltou pra várzea = ", Estado.estagio == 1, " | estádio guardado ", (Estado.campos.get("2", []) as Array).size())
	await _print("21_varzea_de_novo")


## Etapa 14: Noite europeia e Copa, a Peneira de cada mundo de cima (travessão, falta e
## pênalti), o Mapa com a Temporada nova e a Cerimônia do Rei.
func _captura_mundos_de_cima() -> void:
	Estado.estagio_max = 4
	Estado.descobertos.clear()
	for t in range(1, GameData.jogadores.size()):
		Estado.descobertos.append(t)
	_montar_estagio(3, [])
	await _esperar(0.4)
	for b in _boleiros.duplicate():
		_remover_boleiro(b)
	var base3 := Estado.base_estagio()
	for e: Array in [[base3, 300, 950], [base3 + 1, 760, 980], [base3 + 2, 540, 1250], [base3 + 3, 420, 1450]]:
		_criar_boleiro(int(e[0]), Vector2(float(e[1]), float(e[2])), false)
	for bo in _boleiros:
		bo.parar()
	_atualizar_hud()
	await _esperar(1.0)
	print("captura: noite europeia montada = ", Estado.estagio == 3 and _ceu.color == CEU_DO_MUNDO["noite/"])
	await _print("22_noite_europeia")
	# a Peneira de cima: a barra enche com junções no mundo e solta um caixote no campo
	Estado.peneira_cima["3"] = Estado.meta_peneira_cima() - 1
	var cx_antes := _caixotes.size()
	_peneira_de_cima(Vector2(540, 1100))
	await _esperar(0.6)
	var cx_pen: Caixote = null
	for c in _caixotes:
		if is_instance_valid(c) and c.peneira:
			cx_pen = c
	print("captura: peneira de cima soltou caixote = ", _caixotes.size() == cx_antes + 1 and cx_pen != null,
		" | barra zerou = ", Estado.barra_peneira().x == 0, " | meta ", Estado.meta_peneira_cima())
	await _print("22b_peneira_de_cima_caixote")
	if cx_pen != null:
		_jogar_peneira(cx_pen)
		await _jogar_roupa(3, "23")
	# a Copa
	_montar_estagio(4, [])
	await _esperar(0.4)
	var base4 := Estado.base_estagio()
	for e: Array in [[base4, 300, 950], [base4 + 1, 760, 980], [base4 + 2, 540, 1250]]:
		_criar_boleiro(int(e[0]), Vector2(float(e[1]), float(e[2])), false)
	for bo in _boleiros:
		bo.parar()
	_atualizar_hud()
	await _esperar(1.0)
	print("captura: copa montada = ", Estado.estagio == 4 and _ceu.color == CEU_DO_MUNDO["copa/"])
	await _print("24_copa")
	_abrir_embaixadinha({"tier": base4, "mundo": 4}, func(_t: int, _n: int) -> void: pass)
	await _jogar_roupa(4, "25")
	_abrir_embaixadinha({"tier": Estado.base_estagio(2), "mundo": 2}, func(_t: int, _n: int) -> void: pass)
	await _jogar_roupa(2, "25c")
	# o Rei chegou: o Mapa ganha a Temporada nova e a Cerimônia abre
	var temp_antes := Estado.temporada
	Estado.registrar_descoberta(GameData.jogadores.size())
	await _esperar(0.3)
	print("captura: rei abriu descoberta e depois a cerimônia = ", _descoberta.ativo)
	await _esperar(1.2)
	await _print("25d_rei_descoberto")
	_descoberta.pular()
	await _esperar(0.8)
	print("captura: cerimônia do rei abriu = ", _cerimonia.ativo and _camada_do_topo() == _cerimonia.get_index())
	await _print("26_cerimonia_do_rei")
	_conferir_textos(_cerimonia)
	_cerimonia.acionar("temporada")
	await _esperar(0.3)
	print("captura: temporada nova pede confirmação = ", _cerimonia.ativo and _cerimonia.etapa == "confirmar")
	await _print("27_temporada_nova_confirma")
	_conferir_textos(_cerimonia)
	_cerimonia.acionar("voltar")
	await _esperar(0.2)
	_cerimonia.acionar("ficar")
	await _esperar(0.4)
	print("captura: ficar nesta temporada fecha sem recomeçar = ", not _cerimonia.ativo and Estado.temporada == temp_antes)
	_abrir_estagios()
	await _esperar(0.4)
	await _print("28_mapa_temporada")
	_conferir_textos(_estagios)
	var bt := _estagios._temporada().get_center()
	print("captura: mapa tem a temporada nova = ", Estado.pode_temporada_nova() and _estagios._item_em(bt) == -3)
	_estagios.tocar(bt)
	_estagios.soltar(bt)
	await _esperar(0.5)
	print("captura: mapa abriu a cerimônia = ", _cerimonia.ativo and not _estagios.ativo)
	_cerimonia.acionar("ficar")
	await _esperar(0.3)


## Joga uma Peneira dos mundos de cima: passa o "como funciona", acerta 4 e deixa passar.
func _jogar_roupa(mundo: int, prefixo: String) -> void:
	await _esperar(0.5)
	var tut := _tutorial.ativo
	if tut:
		await _print("%s_tutorial_peneira_%d" % [prefixo, mundo])
	for i in 6:
		if not _tutorial.ativo:
			break
		_tecla_acao()
		await _esperar(0.7)
	var em := _embaixadinha
	print("captura: peneira do mundo %d abriu = " % mundo, em.ativo and em.mundo == mundo, " | tutorial ", tut,
		" | ", String(em.roupa()["placa"]))
	for k in 4:
		await _bola_no_ponto()
		_tecla_acao()
		if k == 1:
			await _esperar(0.25)
			await _print("%s_peneira_%d_acerto" % [prefixo, mundo])
	print("captura: peneira do mundo %d contou = " % mundo, em.toques == 4, " | toques ", em.toques)
	for i in 600:
		if em.fase == EmbaixadinhaTela.Fase.RESULTADO:
			break
		await get_tree().process_frame
	await _esperar(1.8)
	var pr := Estado.premios_peneira(mundo, GameData.bal("embaixadinha", {}))
	var teto := maxi(Estado.base_estagio(mundo) + 1, Estado.maior_no_estagio(mundo) - 1)
	print("captura: resultado da peneira %d = " % mundo, em.fase == EmbaixadinhaTela.Fase.RESULTADO,
		" | prêmio no teto = ", em.premio_de(em.melhor) <= teto and int(pr["normal"]) > Estado.base_estagio(mundo))
	await _print("%s_peneira_%d_fim" % [prefixo, mundo])
	_conferir_textos(em)
	_toque_falso(em.centro_botao("levar"))
	await _esperar(2.0)
	print("captura: peneira do mundo %d fechou = " % mundo, not em.ativo)


## Espera o anel da embaixadinha encostar na bola (só na captura).
func _bola_no_ponto() -> void:
	for i in 600:
		if _embaixadinha.falta_contato() <= 0.0:
			return
		await get_tree().process_frame


var _vazamentos := 0


## Confere todo texto visível na tela: (1) não pode passar da própria caixa nem no menor
## tamanho de fonte, (2) não pode sair da tela, (3) não pode ficar por cima de outro texto.
## Roda a cada print do modo de captura; no fim, o total vai pro log e o CI falha se > 0.
func _conferir_textos(raiz: Node, nome: String = "") -> void:
	var tela := get_viewport().get_visible_rect()
	var caixas: Array[Dictionary] = []
	# o que está atrás de uma tela cheia aberta (racha, tutorial, painel...) não aparece
	var tampa := _camada_do_topo()
	for n in raiz.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.text.strip_edges() == "" or _alfa(l) < 0.15:
			continue
		var camada := _camada(l)
		if camada < tampa:
			continue
		var tinta := _tinta_do_rotulo(l)
		if tinta.size.x <= 0.0:
			continue
		if l is RotuloSeguro:
			var rs := l as RotuloSeguro
			rs.encaixar()
			if rs.estourou:
				_vazar(nome, "não cabe na caixa", l)
				continue
		elif l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var fonte := l.get_theme_font("font")
			var w := fonte.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
			if w > l.size.x + 1.0:
				_vazar(nome, "mais largo que o rótulo", l)
				continue
		# só vale para o que está parado: animação de entrada pode passar da borda por um instante
		if not tela.grow(2.0).encloses(tinta) and tela.intersects(tinta) and not l.has_meta("pode_cortar"):
			_vazar(nome, "saindo da tela %s" % str(tinta), l)
			continue
		caixas.append({"l": l, "r": _tinta_do_rotulo(l, true), "c": camada})
	for i in caixas.size():
		for k in range(i + 1, caixas.size()):
			if caixas[i]["c"] != caixas[k]["c"]:
				continue
			var a: Rect2 = caixas[i]["r"]
			var b: Rect2 = caixas[k]["r"]
			var inter := a.intersection(b)
			if inter.get_area() > 0.12 * minf(a.get_area(), b.get_area()):
				var la: Label = caixas[i]["l"]
				var lb: Label = caixas[k]["l"]
				if la.has_meta("pode_sobrepor") or lb.has_meta("pode_sobrepor"):
					continue
				_vazar(nome, "por cima de '%s'" % lb.text.left(30), la)


## Índice do filho de _tela que contém o nó (as telas são empilhadas nessa ordem).
func _camada(n: Node) -> int:
	var c := n
	while c != null and c.get_parent() != _tela:
		c = c.get_parent()
	return c.get_index() if c != null else -1


## Etapa 6: a volta depois de 3 h, o presente, as missões, o baú e as conquistas.
## Captura dos Ajustes e do Almanaque.
func _captura_ajustes() -> void:
	_apertar_botao("ajustes")
	await _esperar(0.5)
	print("captura: ajustes abriram = ", _ajustes.ativo and _ajustes.aba == "opcoes")
	await _print("12_ajustes")
	_conferir_textos(_ajustes)
	_ajustes.acionar("opcao_sons")
	var sons_medio := Juice.nivel_sons == 2 and Juice.som_ligado
	_ajustes.acionar("opcao_sons")
	_ajustes.acionar("opcao_sons")
	var som_off := not Juice.som_ligado and Juice.nivel_sons == 0
	_ajustes.acionar("opcao_sons")
	print("captura: volume dos sons em 4 níveis = ", sons_medio and som_off and Juice.nivel_sons == 3, " | música nível ", Juice.nivel_musica)
	_ajustes.acionar("opcao_efeitos")
	var efeitos := Juice.particulas
	_ajustes.acionar("opcao_efeitos")
	_ajustes.acionar("opcao_efeitos")
	_ajustes.acionar("opcao_numeros")
	var cient := Economia.curto(1234567.0)
	await _print("12b_ajustes_cientifico")
	_ajustes.acionar("opcao_numeros")
	print("captura: opções valem = ", som_off and Juice.som_ligado and efeitos == 1 and Juice.particulas == 2 and cient == "1,23e6" and Economia.curto(1234567.0) == "1,23 mi",
		" | ", cient, " | efeitos ", efeitos)
	_ajustes.acionar("aba_numeros")
	await _esperar(0.3)
	await _print("12c_ajustes_numeros")
	_conferir_textos(_ajustes)
	print("captura: estatísticas = ", AjustesTela.estatisticas().size() >= 12, " | ", AjustesTela.estatisticas().slice(0, 4))
	_ajustes.acionar("aba_sobre")
	await _esperar(0.3)
	await _print("12d_ajustes_sobre")
	_conferir_textos(_ajustes)
	_ajustes.acionar("relatorio")
	await _esperar(0.3)
	print("captura: relatório tem linhas = ", DisplayServer.clipboard_get().count("\n"), " | ajustes fecharam ", not _ajustes.ativo)
	_ajustes.aba = "opcoes"
	# Almanaque: grade do mundo, ficha de um descoberto e as sombras
	_apertar_botao("album")
	await _esperar(0.4)
	print("captura: almanaque abriu = ", _almanaque.ativo)
	await _print("26a_almanaque")
	_conferir_textos(_almanaque)
	var t := Estado.descobertos[Estado.descobertos.size() - 1]
	_almanaque.acionar("ficha_%d" % t)
	await _esperar(0.3)
	print("captura: ficha do nível ", t, " = ", _almanaque.ficha == t, " | valor ", Texto.dinheiro(AlmanaqueTela.valor(t)))
	await _print("26b_almanaque_ficha")
	_conferir_textos(_almanaque)
	_almanaque.acionar("voltar")
	_almanaque.acionar("mundo_4")
	await _esperar(0.3)
	await _print("26c_almanaque_copa")
	_conferir_textos(_almanaque)
	_almanaque.acionar("voltar")
	print("captura: almanaque fechou = ", not _almanaque.ativo)
	# Banca: loja e vídeos só de layout, nada cobra
	var fig_banca := Estado.figurinhas
	_apertar_botao("loja")
	await _esperar(0.4)
	print("captura: banca abriu pelo botão = ", _loja.ativo and _camada_do_topo() == _loja.get_index())
	await _print("27a_banca_pacotes")
	_conferir_textos(_loja)
	var comprou_banca := _loja.acionar("comprar_iniciante")
	print("captura: banca não cobra nada = ", not comprou_banca and _loja.ultimo_pedido == "comprar_iniciante" and Estado.figurinhas == fig_banca and _loja.ativo)
	_loja.acionar("aba_videos")
	await _esperar(0.3)
	var viu := _loja.acionar("video_torcida")
	print("captura: vídeos só de layout = ", not viu and _loja.ultimo_pedido == "video_torcida", " | itens ", (GameData.loja.get("videos", []) as Array).size())
	await _print("27b_banca_videos")
	_conferir_textos(_loja)
	_loja.acionar("voltar")
	print("captura: banca fechou = ", not _loja.ativo)


## Captura do Vestiário: abre pelo botão, compra uma skin de cada categoria e vê a tela mudar.
func _captura_vestiario() -> void:
	Estado.ganhar_figurinhas(600, "teste")
	_apertar_botao("vestiario")
	await _esperar(0.4)
	print("captura: vestiário abriu pelo botão = ", _vestiario.ativo and _camada_do_topo() == _vestiario.get_index())
	await _print("25a_vestiario")
	_conferir_textos(_vestiario)
	var fig := Estado.figurinhas
	var comprou_k := _vestiario.acionar("aba_kombi") or _vestiario.acionar("comprar_kombi_vermelha")
	var mat_k := _kombi._corpo.material as ShaderMaterial
	print("captura: comprou e pintou a Kombi = ", comprou_k and Estado.figurinhas == fig - 30 and String(Estado.skin("kombi")["id"]) == "kombi_vermelha"
		and mat_k != null and float(mat_k.get_shader_parameter("faixa")) > 0.0, " | figurinhas ", fig, " -> ", Estado.figurinhas)
	await _esperar(0.3)
	await _print("25b_vestiario_kombi")
	_conferir_textos(_vestiario)
	var compras := {"campo": "campo_society", "bola": "bola_laranja", "rede": "rede_verde_amarela", "comemoracao": "gol_cambalhota", "numero": "numero_dourado"}
	var todas := true
	for cat: String in compras.keys():
		_vestiario.acionar("aba_" + cat)
		await _esperar(0.25)
		_conferir_textos(_vestiario)
		await _print("25c_vestiario_" + cat)
		var id := String(compras[cat])
		var ja := Skins.tem(Estado.skins, Skins.pegar(GameData.skins, id))
		var ok := _vestiario.acionar("usar_" + id) if ja else _vestiario.acionar("comprar_" + id)
		if not ok or String(Estado.skin(cat)["id"]) != id:
			todas = false
			print("captura: skin não entrou: ", cat, " ", id)
	print("captura: uma skin de cada categoria = ", todas)
	var mat_c := _fundo.material as ShaderMaterial
	var mat_b := GameData.material_skin("bola")
	print("captura: campo virou society = ", mat_c != null and is_equal_approx(float(mat_c.get_shader_parameter("matiz_para")), 0.29),
		" | bola laranja = ", (mat_b.get_shader_parameter("cor") as Color).is_equal_approx(Color("#ff8a1f")))
	await _print("25d_vestiario_numero")
	# sem figurinha não compra
	Estado.gastar_figurinhas(Estado.figurinhas)
	_vestiario.acionar("aba_bola")
	print("captura: sem figurinha não compra = ", not _vestiario.acionar("comprar_bola_dourada"))
	# MEU TIME leva pra tela do time e volta pro armário
	_vestiario.acionar("meu_time")
	await _esperar(0.3)
	print("captura: MEU TIME abre o time = ", _time_tela.ativo and not _vestiario.ativo)
	_time_tela._fechar(false)
	await _esperar(0.3)
	print("captura: fechar o time volta pro armário = ", _vestiario.ativo)
	_vestiario.acionar("voltar")
	await _esperar(0.5)
	await _print("25e_campo_com_skins")
	# o save guarda o que está em uso
	var uso := Estado.skins_usando.duplicate()
	var d := Estado.serializar()
	var lido := JSON.parse_string(JSON.stringify(d)) as Dictionary
	print("captura: skins vão pro save = ", Skins.limpar_uso(GameData.skins, lido["skins"], lido["skins_usando"]) == uso and (lido["skins"] as Array).has("campo_society"))
	# volta tudo pro padrão, para os prints seguintes ficarem como antes
	for c: Variant in Skins.categorias(GameData.skins):
		Estado.usar_skin(String(Skins.padrao(GameData.skins, String((c as Dictionary)["id"]))["id"]))
	_ao_mudar_skin("", false)


func _captura_retorno() -> void:
	# a volta depois de 3 h: rende 2 h (o teto) a 50% e abre a tela da Tia
	var prod := _producao() + Estado.producao_fora()
	var antes_m := Estado.moedas
	Estado.ganhar_figurinhas(20, "teste")
	_ganho_offline(3 * 3600.0)
	await _esperar(0.6)
	await _print("21a_volta")
	var esperado := prod * 7200.0 * 0.5
	print("captura: volta de 3 h abriu a tela = ", _volta.ativo, " | rendeu o teto de 2 h = ", is_equal_approx(_ganho_volta, esperado),
		" | ", Economia.curto(_ganho_volta))
	_conferir_textos(_volta)
	var fig_antes := Estado.figurinhas
	_volta.escolher("x3")
	await _esperar(0.4)
	print("captura: x3 pagou o triplo = ", absf(Estado.moedas - antes_m - esperado * 3.0) <= prod * 5.0 + 1.0, " | gastou ", fig_antes - Estado.figurinhas, " figurinhas")
	# presente da semana: abre o de hoje e não abre de novo
	_apertar_botao("presente")
	await _esperar(0.4)
	await _print("21b_presente")
	_conferir_textos(_quadro)
	var abriu := _quadro.acionar("abrir_presente")
	await _esperar(0.3)
	await _print("21c_presente_aberto")
	print("captura: presente abriu uma vez = ", abriu and not _quadro.acionar("abrir_presente"), " | próximo dia ", int(Estado.retorno["presente"]["dia"]))
	_quadro.fechar()
	# missões: completa a primeira e resgata
	_apertar_botao("missoes")
	await _esperar(0.3)
	var ms := Estado.missoes()
	print("captura: missões do dia = ", ms.size() == 3, " | ", ms.map(func(m: Dictionary) -> String: return Retorno.texto_missao(GameData.retorno, m)))
	Estado.contar(String(ms[0]["evento"]), int(ms[0]["meta"]))
	_quadro.abrir("missoes")
	await _esperar(0.3)
	await _print("21d_missoes")
	_conferir_textos(_quadro)
	print("captura: missão pronta pagou = ", _quadro.acionar("missao_0"), " | não paga duas vezes ", not _quadro.acionar("missao_0"))
	_quadro.fechar()
	# conquistas: o segredo do cachorro aparece quando completa
	Estado.contar("toque_cachorro", 50)
	_apertar_botao("conquistas")
	await _esperar(0.3)
	await _print("21e_conquistas")
	_conferir_textos(_quadro)
	print("captura: conquista do cachorro resgatou = ", _quadro.acionar("conquista_cachorro_50"))
	_quadro.fechar()
	# baú: abre agora e liga o cronômetro de 4 h
	var bau_pronto := Estado.bau_pronto()
	_apertar_botao("bau")
	await _esperar(0.3)
	print("captura: baú abriu = ", bau_pronto and not Estado.bau_pronto(), " | volta em ", Estado.bau_falta(), " s")
	_hud.atualizar_laterais(Estado.novidades(), Estado.bau_falta(), Estado.torcida_falta())
	await _esperar(0.2)
	await _print("21f_laterais")
	_conferir_textos(self)


## A tela cheia aberta mais de cima: o que estiver em camadas abaixo dela fica coberto.
func _camada_do_topo() -> int:
	var topo := -1
	for t: Node in [_painel, _descoberta, _embaixadinha, _confirmar, _racha_tela, _time_tela, _estagios, _contratar, _quadro, _vestiario, _almanaque, _loja, _cerimonia, _ajustes, _volta, _testes, _subida, _tutorial]:
		var aberta := false
		if "ativo" in t:
			aberta = bool(t.get("ativo"))
		if "aberto" in t:
			aberta = aberta or bool(t.get("aberto"))
		if aberta and (t as CanvasItem).visible:
			topo = maxi(topo, t.get_index())
	return topo


func _vazar(nome: String, motivo: String, l: Label) -> void:
	_vazamentos += 1
	print("captura: TEXTO VAZANDO [%s] '%s' %s (%s)" % [nome, l.text.replace("\n", " / ").left(60), motivo, l.get_path()])


## Transparência somando a de todos os pais.
func _alfa(n: CanvasItem) -> float:
	var a := 1.0
	var c: Node = n
	while c is CanvasItem:
		a *= (c as CanvasItem).modulate.a * (c as CanvasItem).self_modulate.a
		c = c.get_parent()
	return a


## Retângulo da tinta do texto, em coordenadas da tela (sem o espaço vazio do rótulo).
func _tinta_do_rotulo(l: Label, so_letras := false) -> Rect2:
	var fonte := l.get_theme_font("font")
	var tam := l.get_theme_font_size("font_size")
	var contorno := float(l.get_theme_constant("outline_size"))
	var larg := 0.0
	var alt := 0.0
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		larg = l.size.x
		alt = (l as RotuloSeguro).altura_texto(fonte, tam) if l is RotuloSeguro else l.get_line_count() * l.get_line_height()
	else:
		for linha in l.text.split("\n"):
			larg = maxf(larg, fonte.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
		alt = fonte.get_height(tam) * l.text.split("\n").size()
	var x := 0.0
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			x = (l.size.x - larg) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			x = l.size.x - larg
	var y := 0.0
	match l.vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER:
			y = (l.size.y - alt) * 0.5
		VERTICAL_ALIGNMENT_BOTTOM:
			y = l.size.y - alt
	var local := Rect2(x - contorno * 0.5, y, larg + contorno, alt).grow(-2.0)
	if so_letras:
		# Para ver se um texto cobre outro: só a faixa onde as letras ficam de fato
		# (do topo das maiúsculas até um pouco abaixo da linha de base), sem a folga da fonte.
		var topo := fonte.get_ascent(tam) - tam * 0.74
		var baixo := fonte.get_descent(tam) - tam * 0.12
		local = Rect2(local.position.x, local.position.y + topo, local.size.x, maxf(4.0, local.size.y - topo - baixo))
	var xf := l.get_global_transform_with_canvas()
	var p0 := xf * local.position
	var p1 := xf * local.end
	return Rect2(p0, Vector2.ZERO).expand(p1)



## Captura do racha: convite, vestiário, VS, um jogo com gestos de verdade e 10 rachas seguidos.
func _captura_racha() -> void:
	# libera o racha (3 descobertos no mundo) e chega um convite
	_racha_tela.robo = 0.0
	Estado.racha = RachaJogo.novo()
	Estado.marcar_tutorial("racha")
	_novo_convite(true)
	_atualizar_convites()
	await _esperar(0.6)
	print("captura: convite chegou = ", (Estado.racha["convites"] as Array).size() == 1, " | pílula aparece = ", _hud.area_convite().size.x > 0.0)
	await _print("24a_convite_racha")
	_novo_convite(false)
	_novo_convite(false)
	_novo_convite(false)
	print("captura: convites param em 3 = ", (Estado.racha["convites"] as Array).size() == 3)
	# toque na pílula abre o vestiário
	_toque_falso(_hud.area_convite().get_center())
	await _esperar(0.5)
	print("captura: vestiário do racha abriu = ", _racha_tela.ativo and _racha_tela.fase == RachaTela.Fase.LOBBY)
	print("captura: no racha sai a música e entra o campo = ", Juice.no_campo, " | trilha ", Juice.trilha, " tocando ", Juice.trilha_tocando)
	await _print("24b_vestiario_racha")
	_toque_falso(_racha_tela.centro_botao("convite_0"))
	await _esperar(0.6)
	print("captura: VS do racha = ", _racha_tela.fase == RachaTela.Fase.VS, " | convite usado = ", (Estado.racha["convites"] as Array).size() == 2)
	await _print("24c_vs_racha")
	_toque_falso(_racha_tela.centro_botao("jogar"))
	await _esperar(0.4)
	print("captura: partida começou = ", _racha_tela.fase == RachaTela.Fase.JOGO or _racha_tela.fase == RachaTela.Fase.LANCE)
	await _print("24d_partida")
	# o robô joga com gestos de verdade (toque, arrasto, soltar) e a gente fotografa cada lance
	_racha_tela.robo = 0.85
	var fotos := {}
	var limite := 240.0
	while _racha_tela.fase != RachaTela.Fase.FIM and limite > 0.0:
		await _esperar(0.1)
		limite -= 0.1
		var tipo := String(_racha_tela.lance_atual.get("jogada", ""))
		if _racha_tela.fase == RachaTela.Fase.LANCE and tipo != "" and not fotos.has(tipo):
			fotos[tipo] = true
			await _esperar(0.35)
			await _print("24e_lance_%s" % tipo)
		if _racha_tela.fase == RachaTela.Fase.GOL and not fotos.has("gol"):
			fotos["gol"] = true
			await _print("24f_gol")
	print("captura: racha acabou = ", _racha_tela.fase == RachaTela.Fase.FIM, " | lances fotografados = ", fotos.keys())
	await _esperar(0.6)
	await _print("24g_fim_racha")
	var res := _racha_tela.resultado()
	print("captura: placar do fim confere = ", _placar_confere(res), " | ", res.get("nos", -1), " x ", res.get("eles", -1), " pen ", res.get("penaltis", ""))
	_toque_falso(_racha_tela.centro_botao("valeu"))
	await _esperar(0.5)
	print("captura: VALEU volta pro vestiário = ", _racha_tela.fase == RachaTela.Fase.LOBBY)
	_toque_falso(_racha_tela.centro_botao("voltar"))
	await _esperar(0.4)
	print("captura: racha voltou pro campo = ", not _racha_tela.ativo)
	# 10 rachas seguidos, rápido, sem travar
	var ok := 0
	var vitorias := 0
	var penaltis := 0
	_racha_tela.velocidade = 6.0
	for k in 10:
		_racha_tela.robo = 0.8 if k % 3 != 2 else 0.15
		_novo_convite(false)
		_jogar_racha(0, false)
		_racha_tela.acionar("jogar")
		var t := 120.0
		while _racha_tela.fase != RachaTela.Fase.FIM and t > 0.0:
			await _esperar(0.1)
			t -= 0.1
		var r := _racha_tela.resultado()
		if _racha_tela.fase == RachaTela.Fase.FIM and _placar_confere(r):
			ok += 1
		if bool(r.get("venceu", false)):
			vitorias += 1
		if String(r.get("penaltis", "")) != "":
			penaltis += 1
		_racha_tela.acionar("valeu")
		await _esperar(0.1)
	_racha_tela.fechar()
	print("captura: 10 rachas seguidos sem travar = ", ok == 10, " | ok ", ok, " | vitórias ", vitorias, " | pênaltis ", penaltis)
	print("captura: torcida ligada depois de vencer = ", vitorias == 0 or Estado.torcida_falta() > 0, " | revanche guardada = ",
		vitorias == 10 or (Estado.racha["convites"] as Array).any(func(c: Dictionary) -> bool: return bool(c["revanche"])))
	# campeonato: três vitórias dão o troféu
	var trofeus := Estado.trofeus
	_racha_tela.robo = 1.0
	for k in 3:
		_novo_convite(false)
		_abrir_vestiario_racha()
		await _esperar(0.2)
		if k == 0:
			await _print("24h_campeonato")
		_racha_tela.acionar("campeonato")
		_racha_tela.acionar("jogar")
		var t := 120.0
		while _racha_tela.fase != RachaTela.Fase.FIM and t > 0.0:
			await _esperar(0.1)
			t -= 0.1
		if not bool(_racha_tela.resultado().get("venceu", false)):
			break
		_racha_tela.acionar("valeu")
		await _esperar(0.1)
	var camp := _campeonato()
	print("captura: campeonato do bairro deu troféu = ", bool(camp["campeao"]) == (Estado.trofeus > trofeus), " | campeão ", camp["campeao"], " | rodada ", camp["rodada"])
	await _print("24i_campeao")
	_racha_tela.fechar()
	_racha_tela.robo = 0.0
	_racha_tela.velocidade = 1.0
	await _esperar(0.3)


## O placar bate com os gols dos lances (gols nossos e deles registrados no log).
func _placar_confere(res: Dictionary) -> bool:
	if res.is_empty():
		return false
	var n := 0
	var e := 0
	for l: Dictionary in res.get("lances", []):
		if String(l.get("jogada", "")) == "chute" and String(l.get("res", "")) == "gol":
			n += 1
		elif String(l.get("res", "")) == "gol_deles":
			e += 1
	return n == int(res["nos"]) and e == int(res["eles"])


func _toque_falso(p: Vector2) -> void:
	for apertado: bool in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.pressed = apertado
		ev.position = p + _tela.position
		get_viewport().push_input(ev, true)


## Mede o custo por quadro por `s` segundos e imprime no log da captura.
func _medir(nome: String, s: float) -> void:
	var t0 := Time.get_ticks_usec()
	var fim := t0 + int(s * 1000000.0)
	var n := 0
	var soma := 0.0
	var pior := 0.0
	var chamadas := 0.0
	while Time.get_ticks_usec() < fim:
		await get_tree().process_frame
		n += 1
		var p := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		soma += p
		pior = maxf(pior, p)
		chamadas += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var dt := (Time.get_ticks_usec() - t0) / 1000000.0
	print("medida: %s | quadros/s %.1f | lógica média %.2f ms | pior %.2f ms | desenhos por quadro %.0f | nós %d" % [
		nome, n / dt, soma / maxf(1.0, n), pior, chamadas / maxf(1.0, n), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])


func _esperar(s: float) -> Signal:
	return get_tree().create_timer(s).timeout


## Espera até `cond` ficar verdadeira (ou o limite de tempo passar).
func _ate(cond: Callable, limite: float) -> void:
	var fim := Time.get_ticks_msec() + int(limite * 1000.0)
	while not bool(cond.call()) and Time.get_ticks_msec() < fim:
		await get_tree().process_frame


func _print(nome: String) -> void:
	_conferir_textos(self, nome)
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_captura.path_join(nome + ".png"))
	print("print: ", nome)
