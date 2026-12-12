extends Node
## Game feel: sons, vibração, tremor de tela e "congelada" de impacto, num lugar só.
## Todo mundo chama daqui (Juice.som("moeda"), Juice.vibrar(20), Juice.tremer(0.4)...).
## Som e vibração podem ser desligados nos Ajustes (guardado em user://ajustes.cfg).

const ARQ_AJUSTES := "user://ajustes.cfg"
const VOZES := 12
## Volume (dB) e variação de tom de cada som. Sons que repetem muito ficam mais baixos.
const SONS := {
	"toque": [-8.0, 0.06], "abrir": [-9.0, 0.04], "fechar": [-11.0, 0.04],
	"pegar": [-7.0, 0.05], "soltar": [-5.0, 0.08], "encaixe": [-12.0, 0.0], "fusao": [-3.0, 0.0],
	"moeda": [-9.0, 0.0], "moeda_cai": [-17.0, 0.1], "moeda_chega": [-14.0, 0.06],
	"compra": [-5.0, 0.02], "sem_grana": [-8.0, 0.0], "buzina": [-7.0, 0.03],
	"caixote_cai": [-4.0, 0.08], "caixote_abre": [-4.0, 0.04],
	"chute": [-2.0, 0.06], "passe": [-5.0, 0.08], "toque_bola": [-12.0, 0.12], "rede": [-4.0, 0.05],
	"torcida": [-6.0, 0.04], "uuh": [-8.0, 0.06], "defesa": [-3.0, 0.06], "trave": [-6.0, 0.03],
	"apito": [-10.0, 0.02], "apito_fim": [-10.0, 0.0], "tique": [-14.0, 0.05], "acerto": [-7.0, 0.0],
	"erro": [-8.0, 0.0], "subida": [-4.0, 0.0], "vitoria": [-4.0, 0.0], "derrota": [-6.0, 0.0],
	"descoberta": [-6.0, 0.0], "bolha": [-8.0, 0.08], "estouro": [-6.0, 0.06], "carimbo": [-3.0, 0.05],
	"trofeu": [-7.0, 0.0],
}
## Quantas partículas (nós de efeito) podem existir ao mesmo tempo. Acima disso, o efeito novo não nasce.
const MAX_EFEITOS := 14

var som_ligado := true
var vibrar_ligado := true
var musica_ligada := true
## Ajustes > Efeitos: 2 alto, 1 baixo (metade das faíscas), 0 desligado.
var particulas := 2
## Nó que treme com Juice.tremer() (a tela do jogo). A cena principal põe aqui.
var alvo_tremor: Node2D
var efeitos_vivos := 0

var _streams := {}
var _vozes: Array[AudioStreamPlayer] = []
var _ultimo_ms := {}
var _trauma := 0.0
var _base_tremor := Vector2.ZERO
var _tremendo := false
var _ultima_vibracao := 0
var _congelado := false
var _seq_moeda := 0
var _ultima_moeda := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_carregar_ajustes()
	for nome: String in SONS:
		var cam := "res://audio/sfx/%s.wav" % nome
		if ResourceLoader.exists(cam):
			_streams[nome] = load(cam)
	for i in VOZES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_vozes.append(p)


# ------------------------------------------------------------------ ajustes

func _carregar_ajustes() -> void:
	var c := ConfigFile.new()
	if c.load(ARQ_AJUSTES) == OK:
		som_ligado = bool(c.get_value("juice", "som", true))
		vibrar_ligado = bool(c.get_value("juice", "vibrar", true))


func salvar_ajustes() -> void:
	var c := ConfigFile.new()
	c.set_value("juice", "som", som_ligado)
	c.set_value("juice", "vibrar", vibrar_ligado)
	c.save(ARQ_AJUSTES)


func alternar_som() -> void:
	som_ligado = not som_ligado
	if not som_ligado:
		for v in _vozes:
			v.stop()
	salvar_ajustes()


func alternar_vibrar() -> void:
	vibrar_ligado = not vibrar_ligado
	salvar_ajustes()


# ------------------------------------------------------------------ som

## Toca um som. `tom` multiplica a altura (1.0 = normal); `db` soma ao volume do som.
func som(nome: String, tom: float = 1.0, db: float = 0.0) -> void:
	if not som_ligado or not _streams.has(nome):
		return
	var agora := Time.get_ticks_msec()
	# o mesmo som duas vezes no mesmo instante só soma barulho
	if agora - int(_ultimo_ms.get(nome, -1000)) < 35:
		return
	_ultimo_ms[nome] = agora
	var cfg: Array = SONS[nome]
	var p := _voz_livre()
	p.stream = _streams[nome]
	p.volume_db = float(cfg[0]) + db
	var var_tom := float(cfg[1])
	p.pitch_scale = clampf(tom * (1.0 + randf_range(-var_tom, var_tom)), 0.3, 3.0)
	p.play()


## Moeda pega em sequência sobe de tom (nota por nota), como nos jogos de plataforma.
func som_moeda() -> void:
	var agora := Time.get_ticks_msec()
	_seq_moeda = _seq_moeda + 1 if agora - _ultima_moeda < 1400 else 0
	_ultima_moeda = agora
	var semitons: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12]
	som("moeda", pow(2.0, semitons[mini(_seq_moeda, semitons.size() - 1)] / 12.0))


func _voz_livre() -> AudioStreamPlayer:
	var mais_velha := _vozes[0]
	for v in _vozes:
		if not v.playing:
			return v
		if v.get_playback_position() > mais_velha.get_playback_position():
			mais_velha = v
	return mais_velha


func parar_som(nome: String) -> void:
	if not _streams.has(nome):
		return
	for v in _vozes:
		if v.playing and v.stream == _streams[nome]:
			v.stop()


# ------------------------------------------------------------------ vibração

## Vibra o celular. `forca` de 0 a 1. Toques seguidos muito perto viram um só.
## Liga e desliga som, música, vibração e efeitos pelo que está nos Ajustes.
func aplicar_opcoes(o: Dictionary) -> void:
	som_ligado = bool(o.get("sons", true))
	vibrar_ligado = bool(o.get("vibrar", true))
	musica_ligada = bool(o.get("musica", true))
	particulas = int(o.get("efeitos", 2))


func vibrar(ms: int, forca: float = 0.5) -> void:
	if not vibrar_ligado:
		return
	var agora := Time.get_ticks_msec()
	if agora - _ultima_vibracao < 70 and ms < 60:
		return
	_ultima_vibracao = agora
	Input.vibrate_handheld(ms, clampf(forca, 0.05, 1.0))


# ------------------------------------------------------------------ tremor e congelada

## Tremor de tela por "trauma": quanto mais forte, mais treme, e some sozinho rapidinho.
## `quanto` de 0 a 1 (0.15 = toque, 0.35 = fusão, 0.7 = gol, 1.0 = subida de estágio).
func tremer(quanto: float) -> void:
	if alvo_tremor == null or not is_instance_valid(alvo_tremor):
		return
	if not _tremendo:
		_base_tremor = alvo_tremor.position
		_tremendo = true
	_trauma = minf(1.0, _trauma + quanto)


## A cena mudou a posição de base da tela (relayout): o tremor volta para a nova base.
func base_mudou(p: Vector2) -> void:
	_base_tremor = p


## Congela o jogo por um instante no impacto ("hit stop"). Só a lógica para; som e tela seguem.
func congelar(segundos: float) -> void:
	if _congelado or segundos <= 0.0:
		return
	_congelado = true
	var antes := Engine.time_scale
	Engine.time_scale = 0.02
	get_tree().create_timer(segundos, true, false, true).timeout.connect(func() -> void:
		Engine.time_scale = antes if antes > 0.02 else 1.0
		_congelado = false)


func _process(delta: float) -> void:
	if not _tremendo:
		return
	if alvo_tremor == null or not is_instance_valid(alvo_tremor):
		_tremendo = false
		_trauma = 0.0
		return
	var dt := delta / maxf(0.02, Engine.time_scale)
	_trauma = maxf(0.0, _trauma - dt * 2.2)
	if _trauma <= 0.0:
		alvo_tremor.position = _base_tremor
		alvo_tremor.rotation = 0.0
		_tremendo = false
		return
	var k := _trauma * _trauma
	var t := Time.get_ticks_msec() / 1000.0
	var off := Vector2(sin(t * 61.0) + sin(t * 37.0) * 0.5, cos(t * 53.0) + sin(t * 29.0) * 0.5) * 0.66
	alvo_tremor.position = _base_tremor + off * 22.0 * k
	alvo_tremor.rotation = sin(t * 47.0) * 0.012 * k


# ------------------------------------------------------------------ partículas

## Pode nascer mais um efeito? (limite para não pesar no celular).
func cabe_efeito() -> bool:
	return efeitos_vivos < MAX_EFEITOS
