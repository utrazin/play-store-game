extends Node2D
## Tela principal da Várzea (protótipo da etapa 4).
## Monta as camadas, cuida do toque (pegar, arrastar, juntar, tocar), da produção,
## das moedas no chão, da Kombi do olheiro, dos upgrades e do save.
##
## Modo de captura (para os prints do diário):
##   godot --path . -- --captura=/caminho/da/pasta

const LARG := 1080.0
const ARRASTE_MIN := 14.0
const RAIO_PAR := 110.0
const ALTURAS_FUNDO: Array[int] = [1920, 2160, 2340, 2400]
const COR_CEU := Color("#3c2a6b")
const COR_FORA := Color("#2a160b")
const VINHETA := Color("#1a0800")
const MAX_MOEDAS := 8

var _h := 1920.0
var _tela: Node2D
var _fundo: Sprite2D
var _ceu: ColorRect
var _campo: Node2D
var _efeitos: Node2D
var _arrasto: Node2D
var _vinheta: Node2D
var _hud: Hud
var _voo: Node2D
var _painel: PainelUpgrades
var _avisos: Node2D
var _aviso: Aviso
var _kombi: Kombi

var _boleiros: Array[Boleiro] = []
var _moedas: Array[MoedaChao] = []
var _cachorro: Cachorro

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
var _pausado_em := 0
var _captura := ""
var _sem_save := false


func _ready() -> void:
	randomize()
	_captura = _arg_captura()
	_sem_save = _captura != ""
	if _sem_save:
		Estado.novo_jogo()
	else:
		Estado.carregar()
	Estado.coletar_campo = _coletar_campo
	_montar()
	get_viewport().size_changed.connect(_relayout)
	_relayout()
	_carregar_campo()
	_hud.atualizar_placar(Estado.moedas)
	Estado.descoberta.connect(_ao_descobrir)
	if _captura != "":
		_rodar_captura.call_deferred()
	elif Estado.segundos_fora > 60.0:
		_ganho_offline(Estado.segundos_fora)


func _arg_captura() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--captura="):
			return a.trim_prefix("--captura=")
	return ""


# ------------------------------------------------------------------ montagem

func _montar() -> void:
	_tela = Node2D.new()
	add_child(_tela)
	_ceu = ColorRect.new()
	_ceu.color = COR_CEU
	_ceu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(_ceu)
	_fundo = Sprite2D.new()
	_fundo.centered = false
	_tela.add_child(_fundo)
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

	_kombi = Kombi.new()
	_kombi.progresso = clampf(Estado.spawn_progresso, 0.0, 0.99)
	_kombi.tem_vaga = func() -> bool: return _boleiros.size() < Estado.capacidade()
	_kombi.soltou.connect(_kombi_soltou)
	_kombi.lotado.connect(func() -> void: _avisar_cheio(false))
	_campo.add_child(_kombi)

	Estado.moedas_mudaram.connect(func(v: float) -> void: _hud.atualizar_placar(v))
	Estado.upgrades_mudaram.connect(_ao_comprar)


func _relayout() -> void:
	var vp := get_viewport_rect().size
	_h = maxf(1920.0, vp.y)
	_tela.position = Vector2(floorf((vp.x - LARG) * 0.5), 0)
	var alt := ALTURAS_FUNDO[0]
	for a in ALTURAS_FUNDO:
		if a <= int(_h):
			alt = a
	GameData.aplicar(_fundo, "fundo_%d" % alt)
	_fundo.position = Vector2(0, _h - alt)
	_ceu.position = Vector2(-2000, -10)
	_ceu.size = Vector2(LARG + 4000, _h - alt + 12)
	_kombi.position = Vector2(806, _h - 412)
	if not _kombi.has_meta("balao"):
		_kombi.montar_balao(_efeitos)
		_kombi.set_meta("balao", true)
	_hud.posicionar(_h)
	_aviso.position = Vector2(540, 500)
	_painel.area_tela = Rect2(-_tela.position.x - 10, -10, vp.x + 20, _h + 20)
	var lim := _limites()
	for b in _boleiros:
		b.limites = lim
		b.position = _prender(b.position)
	_vinheta.queue_redraw()
	queue_redraw()


func _draw() -> void:
	# fora da faixa de 1080 (tablets): madeira escura
	draw_rect(Rect2(Vector2(-10, -10), get_viewport_rect().size + Vector2(20, 20)), COR_FORA)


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


# ------------------------------------------------------------------ boleiros

func _carregar_campo() -> void:
	for c: Dictionary in Estado.campo:
		var t := clampi(int(c["tier"]), 1, GameData.tier_max_liberado())
		_criar_boleiro(t, _prender(Vector2(float(c["x"]), float(c["y"]))), false)
	if _boleiros.is_empty():
		_criar_boleiro(1, Vector2(380, 1040), false)
	_atualizar_hud()


func _criar_boleiro(tier: int, pos: Vector2, entrando: bool) -> Boleiro:
	var b := Boleiro.new()
	b.configurar(tier)
	b.lado = "d" if randf() < 0.5 else "e"
	b.position = pos
	b.limites = _limites()
	b.soltou_moeda.connect(_soltar_moeda)
	_campo.add_child(b)
	_boleiros.append(b)
	if entrando:
		b.entrar(false)
	return b


func _remover_boleiro(b: Boleiro) -> void:
	_boleiros.erase(b)
	b.queue_free()


func _coletar_campo() -> Array:
	var out: Array = []
	for b in _boleiros:
		if is_instance_valid(b):
			out.append({"tier": b.tier, "x": roundf(b.position.x), "y": roundf(b.position.y)})
	return out


func _producao() -> float:
	var tiers: Array = []
	for b in _boleiros:
		tiers.append(b.tier)
	return Economia.producao(tiers, GameData.cache_por_tier, Estado.mult_cache())


func _atualizar_hud() -> void:
	_hud.atualizar_campo(_boleiros.size(), Estado.capacidade())
	_hud.atualizar_por_segundo(_producao())
	_hud.atualizar_contador(Estado.quantos_da_pra_comprar())


# ------------------------------------------------------------------ laço

func _process(delta: float) -> void:
	var prod := _producao()
	if prod > 0.0:
		Estado.ganhar(prod * delta)
	_hud.atualizar_por_segundo(prod)
	_hud.atualizar_contador(Estado.quantos_da_pra_comprar())
	_t_aviso_cheio = maxf(0.0, _t_aviso_cheio - delta)
	if _arrastando:
		_atualizar_arrasto()
	_t_cachorro -= delta
	if _t_cachorro <= 0.0 and _cachorro == null:
		_soltar_cachorro()
	if not _sem_save:
		_t_save += delta
		if _t_save >= float(GameData.bal("autosave_s", 10)):
			_t_save = 0.0
			Estado.salvar()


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
					_ganho_offline(fora)


func _ganho_offline(segundos: float) -> void:
	var ganho := Economia.ganho_offline(_producao(), segundos,
		float(GameData.bal("offline_horas_max", 8)), float(GameData.bal("offline_taxa", 0.5)))
	if ganho < 1.0:
		return
	Estado.ganhar(ganho)
	_aviso.mostrar("Enquanto você tava fora, a pelada rendeu R$ %s" % Economia.curto(ganho), 3.6)
	_hud.pulsar_placar()


# ------------------------------------------------------------------ toque

func _unhandled_input(ev: InputEvent) -> void:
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


func _ao_tocar(p: Vector2) -> void:
	_dedo_ini = p
	_dedo_pos = p
	_alvo_toque = null
	_botao = ""
	if _painel.aberto:
		var r := _painel.tocar(p)
		if r != "" and r != "fechar":
			_comprou(r)
		_dedo = -1
		return
	if _hud.na_prancheta(p):
		_botao = _hud.botao_em(p)
		return
	# moedas primeiro (são pequenas e somem)
	for m in _moedas:
		if is_instance_valid(m) and m.area_toque().grow(14).has_point(p):
			_pegar_moeda(m)
			_dedo = -1
			return
	var b := _boleiro_em(p)
	if b:
		_alvo_toque = b
		return
	if _cachorro and _cachorro.area_toque().has_point(p):
		_cachorro.latir()
		_flutuar("au au!", _cachorro.position + Vector2(0, -110), 40, Color("#fff3dc"))
		return
	if _kombi.area_toque().has_point(p):
		_tocar_kombi()


func _ao_arrastar(p: Vector2, rel: Vector2) -> void:
	_dedo_pos = p
	if _arrastando:
		_ultimo_x = rel.x
		return
	if _alvo_toque and is_instance_valid(_alvo_toque) and p.distance_to(_dedo_ini) > ARRASTE_MIN:
		_comecar_arrasto(_alvo_toque, p)


func _ao_soltar(p: Vector2) -> void:
	if _arrastando:
		_largar(p)
		return
	if _botao != "":
		var b := _hud.botao_em(p)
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
		if not b.pode_interagir():
			continue
		if b.area_toque().has_point(p):
			if melhor == null or b.position.y > melhor.position.y:
				melhor = b
	return melhor


func _tocar_boleiro(b: Boleiro) -> void:
	if not b.tocar():
		return
	var valor := maxf(1.0, float(GameData.bal("toque_vale_s", 2.0)) * Estado.cache_do_tier(b.tier)) * Estado.mult_toque()
	Estado.ganhar(valor)
	_flutuar("+" + Texto.dinheiro(valor), b.position + Vector2(0, -250), 50)
	_hud.pulsar_placar()


func _tocar_kombi() -> void:
	if _kombi.tocar():
		return
	_avisar_cheio(true)


func _avisar_cheio(forcar: bool) -> void:
	if _t_aviso_cheio > 0.0 and not forcar:
		return
	if _t_aviso_cheio > 1.2:
		return
	_t_aviso_cheio = 4.0
	_aviso.mostrar("Campo cheio! Junta dois iguais.")


func _apertar_botao(id: String) -> void:
	_hud.afundar_botao(id)
	match id:
		"upgrades":
			_painel.abrir()
		"album":
			_aviso.mostrar("O álbum de figurinhas chega numa próxima etapa.")
		"estagios":
			_aviso.mostrar("Os outros estágios chegam numa próxima etapa.")
		"ajustes":
			_aviso.mostrar("Os ajustes chegam numa próxima etapa.")


# ------------------------------------------------------------------ arrastar e juntar

func _comecar_arrasto(b: Boleiro, p: Vector2) -> void:
	_arrastando = b
	_alvo_toque = null
	_pega_offset = b.position - p
	b.reparent(_arrasto)
	b.pegar()
	for o in _boleiros:
		if o != b and o.tier == b.tier and o.pode_interagir():
			o.destaque = 1.0


func _atualizar_arrasto() -> void:
	var b := _arrastando
	var alvo := _prender(_dedo_pos + _pega_offset)
	alvo.y = clampf(_dedo_pos.y + _pega_offset.y, 560.0, _h - 330.0)
	b.position = b.position.lerp(alvo, 0.55)
	b.inclinar(_ultimo_x * 60.0)
	_ultimo_x *= 0.8
	var par := _par_de(b)
	for o in _boleiros:
		if o == b or not o.pode_interagir() or o.tier != b.tier:
			continue
		o.destaque = 2.0 if o == par else 1.0


func _par_de(b: Boleiro) -> Boleiro:
	var melhor: Boleiro = null
	var dist := RAIO_PAR
	for o in _boleiros:
		if o == b or o.tier != b.tier or not o.pode_interagir():
			continue
		var d := o.position.distance_to(b.position)
		if d < dist:
			dist = d
			melhor = o
	return melhor


func _largar(_p: Vector2) -> void:
	var b := _arrastando
	_arrastando = null
	var par := _par_de(b)
	for o in _boleiros:
		o.destaque = 0.0
	b.reparent(_campo)
	b.position = _prender(b.position)
	if par == null:
		b.soltar()
		_poeira(b.position, false)
		return
	var novo := Economia.tier_da_fusao(b.tier, par.tier, GameData.tier_max_liberado())
	if novo == -1:
		b.soltar()
		b.ir_para(_prender(b.position + Vector2(randf_range(-90, 90), 70)))
		var nome := GameData.nome_exibido(GameData.jogador_por_tier(b.tier))
		_aviso.mostrar("%s já é o craque da Várzea! O estádio chega depois." % nome, 3.0)
		return
	_fundir(b, par, novo)


func _fundir(a: Boleiro, b: Boleiro, tier: int) -> void:
	var destino := b.position
	_boleiros.erase(a)
	_boleiros.erase(b)
	a.fundir_em(destino, 0.16)
	var tw := b.fundir_em(destino, 0.16)
	tw.chain().tween_callback(func() -> void:
		a.queue_free()
		b.queue_free()
		var n := _criar_boleiro(tier, destino, false)
		n.entrar(true)
		_poeira(destino, true)
		_tremer_tela(6.0)
		Estado.fusoes += 1
		var nome := GameData.nome_exibido(GameData.jogador_por_tier(tier))
		_flutuar(nome + "!", destino + Vector2(0, -290), 52, Color("#fff3dc"))
		Estado.registrar_descoberta(tier)
		_atualizar_hud())


func _poeira(p: Vector2, forte: bool) -> void:
	var po := Poeira.new()
	po.forte = forte
	po.position = p
	_efeitos.add_child(po)


func _tremer_tela(forca: float) -> void:
	var tw := create_tween()
	var base := _tela.position
	for i in 5:
		var f := forca * (1.0 - i / 5.0)
		tw.tween_property(_tela, "position", base + Vector2(randf_range(-f, f), randf_range(-f, f)), 0.03)
	tw.tween_property(_tela, "position", base, 0.03)


func _ao_descobrir(tier: int) -> void:
	if tier <= 1:
		return
	var nome := GameData.nome_exibido(GameData.jogador_por_tier(tier))
	_aviso.mostrar("Boleiro novo na Várzea: %s!" % nome, 2.8)
	if not _sem_save:
		Estado.salvar()


# ------------------------------------------------------------------ Kombi

func _kombi_soltou(tier: int, porta: Vector2) -> void:
	var destino := _prender(Vector2(randf_range(160, 900), randf_range(_h - 760, _h - 470)))
	var bola := GameData.sprite("bola")
	bola.position = porta
	bola.scale = Vector2.ONE * 1.1
	_efeitos.add_child(bola)
	var ini := porta
	var meio := (porta + destino) * 0.5 + Vector2(0, -200)
	var tw := bola.create_tween().set_parallel(true)
	tw.tween_method(func(t: float) -> void:
		bola.position = ini.lerp(meio, t).lerp(meio.lerp(destino, t), t), 0.0, 1.0, 0.42)
	tw.tween_property(bola, "rotation", -TAU, 0.42)
	tw.chain().tween_callback(func() -> void:
		bola.queue_free()
		var b := _criar_boleiro(tier, destino, true)
		_poeira(destino, false)
		Estado.registrar_descoberta(tier)
		_atualizar_hud()
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			if is_instance_valid(b) and b.modo == Boleiro.Modo.PARADO:
				b.embaixadinha(0.8)))


# ------------------------------------------------------------------ moedas no chão

func _soltar_moeda(b: Boleiro) -> void:
	_moedas = _moedas.filter(func(m: MoedaChao) -> bool: return is_instance_valid(m))
	if _moedas.size() >= MAX_MOEDAS or b.get_parent() != _campo:
		return
	var m := MoedaChao.new()
	m.valor = float(GameData.bal("moeda_chao_vale_s", 5.0)) * Estado.cache_do_tier(b.tier) * Estado.mult_toque()
	m.dura = float(GameData.bal("moeda_chao_dura_s", 10.0))
	m.position = _prender(b.position + Vector2(randf_range(-60, 60), randf_range(10, 40)))
	_campo.add_child(m)
	_moedas.append(m)


func _pegar_moeda(m: MoedaChao) -> void:
	if not m.pegar():
		return
	_moedas.erase(m)
	Estado.ganhar(m.valor)
	_flutuar("+" + Texto.dinheiro(m.valor), m.position + Vector2(0, -80), 46)
	m.reparent(_voo)
	m.voar_para(Hud.VACA)
	get_tree().create_timer(0.55).timeout.connect(_hud.pulsar_placar)


# ------------------------------------------------------------------ outros

func _soltar_cachorro() -> void:
	_cachorro = Cachorro.new()
	_cachorro.direcao = 1.0 if randf() < 0.5 else -1.0
	_cachorro.position = Vector2(-140.0 if _cachorro.direcao > 0 else 1220.0, randf_range(720, 800))
	_cachorro.saiu.connect(func() -> void:
		_cachorro = null
		_t_cachorro = randf_range(40.0, 75.0))
	_campo.add_child(_cachorro)


func _flutuar(texto: String, pos: Vector2, tamanho: int = 56, cor: Color = Color("#ffe14d")) -> void:
	_voo.add_child(Flutuante.criar(texto, pos, tamanho, cor))


func _comprou(id: String) -> void:
	var p := _painel.centro_placa(id)
	_flutuar("Feito!", p + Vector2(0, -70), 44, Color("#fff3dc"))


func _ao_comprar() -> void:
	for b in _boleiros:
		b.limites = _limites()
	_atualizar_hud()


# ------------------------------------------------------------------ captura de prints

func _rodar_captura() -> void:
	DirAccess.make_dir_recursive_absolute(_captura)
	# um campo de meio de jogo, parecido com o mockup
	for b in _boleiros.duplicate():
		_remover_boleiro(b)
	Estado.moedas = 48720.0
	Estado.upgrades = {"olheiro_rapido": 6, "cache_mult": 4, "toque": 3, "campo_maior": 1}
	Estado.descobertos = [1, 2, 3, 4, 5, 6, 7, 8]
	Estado.toques_kombi = 0
	var elenco := [[8, 270, 930], [2, 840, 880], [3, 600, 1250], [1, 330, 1300], [4, 640, 1040],
		[6, 540, 790], [7, 470, 1440], [5, 930, 1020], [1, 180, 1460], [3, 260, 1110]]
	for e: Array in elenco:
		_criar_boleiro(int(e[0]), Vector2(float(e[1]), float(e[2])), false)
	Estado.moedas_mudaram.emit(Estado.moedas)
	_atualizar_hud()
	await _esperar(1.6)
	await _print("01_campo")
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
	await _esperar(1.4)
	await _print("04_depois")
	_painel.abrir()
	await _esperar(0.6)
	await _print("05_upgrades")
	_painel.fechar()
	await _esperar(0.4)
	_aviso.mostrar("Campo cheio! Junta dois iguais.", 5.0)
	await _esperar(0.5)
	await _print("06_aviso")
	# confere o caminho de toque de verdade (eventos de tela, como no celular)
	_toque_falso(Vector2(415, _h - 162))
	await _esperar(0.5)
	print("captura: painel abriu pelo toque = ", _painel.aberto)
	_toque_falso(Vector2(1060, 20))
	await _esperar(0.4)
	print("captura: painel fechou pelo toque = ", not _painel.aberto)
	var antes := Estado.toques_kombi
	_toque_falso(_kombi.position + Vector2(-60, -120))
	await _esperar(0.1)
	print("captura: toque na Kombi contou = ", Estado.toques_kombi == antes + 1)
	get_tree().quit()


func _toque_falso(p: Vector2) -> void:
	for apertado: bool in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.pressed = apertado
		ev.position = p + _tela.position
		get_viewport().push_input(ev)


func _esperar(s: float) -> Signal:
	return get_tree().create_timer(s).timeout


func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_captura.path_join(nome + ".png"))
	print("print: ", nome)
