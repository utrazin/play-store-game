extends Node
## Carrega os dados do jogo a partir de data/*.json e a arte gerada em art/.
## Os dados ficam fora do código para serem ajustados sem mexer em script.

const ARQ_JOGADORES := "res://data/players.json"
const ARQ_CONFIG := "res://data/config.json"
const ARQ_BALANCO := "res://data/balance.json"
const ARQ_UPGRADES := "res://data/upgrades.json"
const ARQ_ESTAGIOS := "res://data/stages.json"
const ARQ_CLUBES := "res://data/clubes.json"
const ARQ_RETORNO := "res://data/retorno.json"
const ARQ_SPRITES := "res://art/varzea/sprites.json"
const PASTA_ARTE := "res://art/varzea/"

var jogadores: Array[Dictionary] = []
var config: Dictionary = {}
var balanco: Dictionary = {}
var upgrades: Array[Dictionary] = []
## Ramos da árvore de melhorias (olheiro, treino, estrutura), na ordem das colunas.
var ramos: Array[Dictionary] = []
var estagios: Array[Dictionary] = []
## Clubes de mentirinha de cada estágio (data/clubes.json): "estagio_2" -> [MeuTime...]
var clubes: Dictionary = {}
var sprites: Dictionary = {}
## tier -> cachê por segundo (cache_base de players.json)
var cache_por_tier: Dictionary = {}
## Presente da semana, missões, baú e conquistas (data/retorno.json).
var retorno: Dictionary = {}

var _texturas: Dictionary = {}
const SHADER_UNIFORME := preload("res://scripts/jogo/uniforme.gdshader")
## Sprites de boleiro já vestidos com o uniforme do time (para trocar quando o time muda).
var _vestidos: Array[WeakRef] = []


func _ready() -> void:
	carregar()


func carregar() -> void:
	config = _ler_json(ARQ_CONFIG)
	balanco = _ler_json(ARQ_BALANCO)
	sprites = _ler_json(ARQ_SPRITES)
	jogadores.clear()
	for j: Variant in _ler_json(ARQ_JOGADORES).get("jogadores", []):
		jogadores.append(j as Dictionary)
	jogadores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tier"]) < int(b["tier"]))
	cache_por_tier.clear()
	for j: Dictionary in jogadores:
		cache_por_tier[int(j["tier"])] = float(j["cache_base"])
	upgrades.clear()
	ramos.clear()
	var dados_up := _ler_json(ARQ_UPGRADES)
	for u: Variant in dados_up.get("upgrades", []):
		upgrades.append(u as Dictionary)
	for r: Variant in dados_up.get("ramos", []):
		ramos.append(r as Dictionary)
	estagios.clear()
	for e: Variant in _ler_json(ARQ_ESTAGIOS).get("estagios", []):
		estagios.append(e as Dictionary)
	clubes = _ler_json(ARQ_CLUBES)
	retorno = _ler_json(ARQ_RETORNO)


func nome_exibido(jogador: Dictionary) -> String:
	if bool(config.get("USAR_NOMES_REAIS", false)):
		return String(jogador["nome_real"])
	return String(jogador["nome_parodia"])


func jogador_por_tier(tier: int) -> Dictionary:
	for j: Dictionary in jogadores:
		if int(j["tier"]) == tier:
			return j
	return {}


func upgrade(id: String) -> Dictionary:
	for u: Dictionary in upgrades:
		if String(u["id"]) == id:
			return u
	return {}


## Maior tier do estágio 1 (Várzea). Para o estágio em jogo, use estagio_faixa().
func tier_max_liberado() -> int:
	return estagio_faixa(1)[1]


# ------------------------------------------------------------------ estágios

func estagio(id: int) -> Dictionary:
	for e: Dictionary in estagios:
		if int(e["id"]) == id:
			return e
	return {}


## [primeiro tier, último tier] do estágio.
func estagio_faixa(id: int) -> Array[int]:
	var f: Array[int] = [1, 10]
	var e := estagio(id)
	if not e.is_empty():
		var t: Array = e["tiers"]
		f[0] = int(t[0])
		f[1] = int(t[1])
	return f


## Já dá para jogar o estágio (tem arte e jogadores prontos)?
func estagio_pronto(id: int) -> bool:
	return bool(estagio(id).get("pronto", false))


## Prefixo dos sprites do estágio ("" na Várzea, "estadio/" no Estádio).
func prefixo_arte(id: int) -> String:
	return String(estagio(id).get("arte", ""))


## "no" ou "na" antes do nome do mundo ("chegar no Estádio", "na Noite europeia").
func preposicao(id: int) -> String:
	return String(estagio(id).get("prep", "no"))


func estagio_do_tier(tier: int) -> int:
	for e: Dictionary in estagios:
		var t: Array = e["tiers"]
		if tier >= int(t[0]) and tier <= int(t[1]):
			return int(e["id"])
	return 1


## Os clubes de mentirinha que dá para escolher ao subir para o estágio.
func clubes_do_estagio(id: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Variant in clubes.get("estagio_%d" % id, []):
		out.append(MeuTime.limpar(c as Dictionary))
	return out


func bal(chave: String, padrao: Variant) -> Variant:
	return balanco.get(chave, padrao)


## Um valor do bloco "desafio" do balance.json (o racha).
func racha(chave: String, padrao: Variant) -> Variant:
	var d: Dictionary = balanco.get("desafio", {})
	return d.get(chave, padrao)


## Definição de uma bolinha de poder (balance.json > poderes).
func poder(tipo: String) -> Dictionary:
	var d: Dictionary = balanco.get("poderes", {})
	return d.get(tipo, {})


func tipos_de_poder() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in (balanco.get("poderes", {}) as Dictionary):
		out.append(String(k))
	return out


# ------------------------------------------------------------------ arte

func textura(nome: String) -> Texture2D:
	if _texturas.has(nome):
		return _texturas[nome]
	var caminho := PASTA_ARTE + nome + ".png"
	var tex: Texture2D = null
	if ResourceLoader.exists(caminho):
		tex = load(caminho) as Texture2D
	else:
		push_error("Falta a arte %s" % caminho)
	_texturas[nome] = tex
	return tex


## Ponto de apoio do sprite (pé do jogador, prego da plaquinha...), em pixels da imagem.
func ancora(nome: String) -> Vector2:
	var s: Dictionary = sprites.get(nome, {})
	return Vector2(float(s.get("ax", 0.0)), float(s.get("ay", 0.0)))


## Cria um Sprite2D com a arte e o ponto de apoio certos (a posição do nó é o ponto de apoio).
## No racha ("racha/..."), o boleiro sai com o uniforme do seu time; `kit` (de MeuTime.kit)
## veste outro time, como o rival. No campo ("jogadores/...") cada um usa a camisa de sempre.
func sprite(nome: String, kit: Dictionary = {}) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.centered = false
	if not kit.is_empty():
		sp.set_meta("kit", kit)
	aplicar(sp, nome)
	return sp


func aplicar(sp: Sprite2D, nome: String) -> void:
	sp.texture = textura(nome)
	sp.offset = -ancora(nome)
	if nome.begins_with("racha/"):
		_vestir(sp, nome)
	elif sp.material is ShaderMaterial and (sp.material as ShaderMaterial).shader == SHADER_UNIFORME:
		sp.material = null


## Põe o shader do uniforme no boleiro, com a máscara da pose e do padrão da camisa.
func _vestir(sp: Sprite2D, nome: String) -> void:
	var kit: Dictionary = sp.get_meta("kit") if sp.has_meta("kit") else MeuTime.kit(Estado.meu_time)
	var mat := sp.material as ShaderMaterial
	if mat == null or mat.shader != SHADER_UNIFORME:
		mat = ShaderMaterial.new()
		mat.shader = SHADER_UNIFORME
		sp.material = mat
		_vestidos.append(weakref(sp))
	var masc := "racha_kit/%s/%s" % [String(kit["padrao"]), nome.trim_prefix("racha/")]
	mat.set_shader_parameter("mascara", textura(masc))
	mat.set_shader_parameter("cor1", kit["cor1"])
	mat.set_shader_parameter("cor2", kit["cor2"])
	mat.set_shader_parameter("cor_num", kit["num"])
	sp.set_meta("arte", nome)


## O time mudou: veste de novo todo boleiro que usa o uniforme da casa.
func revestir() -> void:
	var vivos: Array[WeakRef] = []
	for w in _vestidos:
		var sp := w.get_ref() as Sprite2D
		if sp == null or not is_instance_valid(sp):
			continue
		vivos.append(w)
		if not sp.has_meta("kit"):
			_vestir(sp, String(sp.get_meta("arte", "")))
	_vestidos = vivos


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
