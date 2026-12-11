class_name MeuTime
extends RefCounted
## O time de várzea do jogador: nome, sigla, cores, escudo e camisa.
## Só dados e regras (nada de desenho). Quem desenha é o Escudo.

const MAX_NOME := 22

## Cores que dá pra escolher, na ordem da paleta da tela.
const CORES := [
	"#c8102e", "#7b1e2b", "#ff6a00", "#ffd23f", "#1f6b3a", "#39b54a",
	"#1d4f91", "#55a8e0", "#0a2a66", "#5b2a86", "#111111", "#ffffff",
]
## Formas de escudo. As últimas lembram escudos de times brasileiros, sem copiar nenhum.
const FORMAS := ["classico", "redondo", "frances", "losango", "triangulo", "bico", "praiano", "nobre", "castelo", "oval"]
const NOMES_FORMA := {"classico": "Clássico", "redondo": "Redondo", "frances": "Francês", "losango": "Losango",
	"triangulo": "Flâmula", "bico": "Bico", "praiano": "Praiano", "nobre": "Nobre", "castelo": "Castelo", "oval": "Oval"}
const SIMBOLOS := ["estrela", "bola", "raio", "coroa", "letra", "cruz", "ancora", "estrelas", "coracao", "sol", "monograma", "cruzeiro"]
const NOMES_SIMBOLO := {"estrela": "Estrela", "bola": "Bola", "raio": "Raio", "coroa": "Coroa", "letra": "Inicial",
	"cruz": "Cruz", "ancora": "Âncora", "estrelas": "Três estrelas", "coracao": "Coração", "sol": "Sol", "monograma": "Siglas", "cruzeiro": "Cruzeiro do Sul"}
const PADROES := ["lisa", "listras", "aros", "faixa", "metade", "finas", "centro", "quartos", "ombros", "v"]
const NOMES_PADRAO := {"lisa": "Lisa", "listras": "Listrada", "aros": "Faixas deitadas", "faixa": "Faixa diagonal",
	"metade": "Meio a meio", "finas": "Listras finas", "centro": "Faixa no meio", "quartos": "Quadrantes",
	"ombros": "Ombros", "v": "Vê no peito"}

const PREFIXOS := ["Unidos", "Grêmio Recreativo", "Esporte Clube", "Associação Atlética", "Juventude",
	"Real", "Atlético", "Sport Club", "Estrela", "Sociedade Esportiva", "Independente", "Flor"]
const LUGARES := ["da Laje", "do Morro", "da Vila", "do Campinho", "Beira-Rio", "da Quebrada", "do Bairro Alto",
	"da Ladeira", "Boa Esperança", "da Várzea", "do Barro", "Jardim Primavera", "da Viela", "do Terrão"]
## Palavras que não viram letra da sigla.
const MIUDAS := ["da", "do", "de", "das", "dos", "e", "fc", "ec"]


static func padrao() -> Dictionary:
	return {"nome": "Unidos da Várzea", "forma": "classico", "simbolo": "estrela",
		"padrao": "listras", "cor1": "#1f6b3a", "cor2": "#ffffff"}


## Garante que o dicionário tem tudo, com valores válidos (save velho ou mexido).
static func limpar(t: Dictionary) -> Dictionary:
	var p := padrao()
	var r := {}
	var nome := limpar_nome(String(t.get("nome", "")))
	r["nome"] = nome if nome != "" else String(p["nome"])
	r["forma"] = _dentro(String(t.get("forma", "")), FORMAS, String(p["forma"]))
	r["simbolo"] = _dentro(String(t.get("simbolo", "")), SIMBOLOS, String(p["simbolo"]))
	r["padrao"] = _dentro(String(t.get("padrao", "")), PADROES, String(p["padrao"]))
	r["cor1"] = _dentro(String(t.get("cor1", "")).to_lower(), CORES, String(p["cor1"]))
	r["cor2"] = _dentro(String(t.get("cor2", "")).to_lower(), CORES, String(p["cor2"]))
	if r["cor1"] == r["cor2"]:
		r["cor2"] = "#ffffff" if r["cor1"] != "#ffffff" else "#111111"
	return r


static func _dentro(v: String, lista: Array, senao: String) -> String:
	return v if lista.has(v) else senao


## Tira espaço sobrando e corta no tamanho máximo.
static func limpar_nome(s: String) -> String:
	var partes := s.strip_edges().split(" ", false)
	var r := " ".join(partes)
	if r.length() > MAX_NOME:
		r = r.substr(0, MAX_NOME).strip_edges()
	return r


## Três letras para o placar: iniciais das palavras que contam, completadas pela última palavra.
static func sigla(nome: String) -> String:
	var palavras: Array[String] = []
	for w in limpar_nome(nome).split(" ", false):
		var limpa := _so_letras(w)
		if limpa != "" and not MIUDAS.has(limpa.to_lower()):
			palavras.append(limpa)
	if palavras.is_empty():
		return "VAR"
	var s := ""
	for w in palavras:
		if s.length() < 3:
			s += w.substr(0, 1)
	var ultima := palavras[palavras.size() - 1]
	var i := 1
	while s.length() < 3 and i < ultima.length():
		s += ultima.substr(i, 1)
		i += 1
	while s.length() < 3:
		s += "C"
	return s.to_upper()


const SEM_ACENTO := {"á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a", "é": "e", "ê": "e", "è": "e",
	"í": "i", "î": "i", "ó": "o", "ô": "o", "õ": "o", "ö": "o", "ú": "u", "ü": "u", "ç": "c", "ñ": "n"}


## Só as letras da palavra, sem acento (a sigla do placar fica em letra de forma simples).
static func _so_letras(w: String) -> String:
	var r := ""
	for c in w:
		var m := c.to_lower()
		if SEM_ACENTO.has(m):
			r += String(SEM_ACENTO[m]) if c == m else String(SEM_ACENTO[m]).to_upper()
		elif c.to_upper() != c.to_lower():
			r += c
	return r


static func nome_sorteado(rng: RandomNumberGenerator) -> String:
	for _i in 10:
		var n := "%s %s" % [PREFIXOS[rng.randi() % PREFIXOS.size()], LUGARES[rng.randi() % LUGARES.size()]]
		if n.length() <= MAX_NOME:
			return n
	return "Unidos da Laje"


## Um time inteiro sorteado (cores sempre diferentes entre si).
static func sortear(rng: RandomNumberGenerator) -> Dictionary:
	var c1 := rng.randi() % CORES.size()
	var c2 := (c1 + 1 + rng.randi() % (CORES.size() - 1)) % CORES.size()
	return limpar({
		"nome": nome_sorteado(rng),
		"forma": FORMAS[rng.randi() % FORMAS.size()],
		"simbolo": SIMBOLOS[rng.randi() % SIMBOLOS.size()],
		"padrao": PADROES[rng.randi() % PADROES.size()],
		"cor1": CORES[c1], "cor2": CORES[c2],
	})


## Próximo valor de uma lista (passo +1 ou -1), dando a volta.
static func girar(lista: Array, atual: String, passo: int) -> String:
	var i := lista.find(atual)
	if i < 0:
		return String(lista[0])
	return String(lista[posmod(i + passo, lista.size())])


## Cor que aparece bem por cima de `fundo` (número da camisa, letra do escudo).
static func cor_contraste(fundo: Color) -> Color:
	return Texto.TINTA if fundo.get_luminance() > 0.62 else Color("#ffffff")


## Cores prontas para o shader do uniforme.
static func kit(t: Dictionary) -> Dictionary:
	var l := limpar(t)
	var c1 := Color(String(l["cor1"]))
	var c2 := Color(String(l["cor2"]))
	return {"padrao": l["padrao"], "cor1": c1, "cor2": c2, "num": cor_numero(c1, c2)}


## Número da camisa: a cor 2 quando ela aparece bem; senão branco (o contorno escuro já separa).
static func cor_numero(_c1: Color, c2: Color) -> Color:
	return c2 if c2.get_luminance() >= 0.3 else Color("#ffffff")


## Uniforme do adversário: sorteado pelo nome dele (sempre o mesmo), sem repetir a sua cor principal.
static func time_rival(nome: String, contra: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nome)
	var t := sortear(rng)
	t["nome"] = nome
	var nosso := String(limpar(contra)["cor1"])
	var tentativas := 0
	while (String(t["cor1"]) == nosso or String(t["cor2"]) == nosso) and tentativas < 12:
		t["cor1"] = CORES[rng.randi() % CORES.size()]
		t = limpar(t)
		tentativas += 1
	return limpar(t)


## Um clube de verdade (de mentirinha) entrando em campo contra o nosso: se a camisa
## principal bate com a nossa, ele joga com a segunda camisa (cores trocadas).
static func uniforme_visitante(t: Dictionary, contra: Dictionary) -> Dictionary:
	var r := limpar(t)
	var nosso := String(limpar(contra)["cor1"])
	if String(r["cor1"]) == nosso:
		var c1 := String(r["cor1"])
		r["cor1"] = r["cor2"]
		r["cor2"] = c1
	if String(r["cor1"]) == nosso:
		r["cor1"] = "#ffffff" if nosso != "#ffffff" else "#111111"
	return limpar(r)
