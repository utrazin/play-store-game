class_name Skins
extends RefCounted
## Regras das skins do Vestiário (só dados, nada de desenho; roda nos testes sem autoload).
## `dados` é o data/skins.json; `dono` é a lista de ids comprados; `usando` é {categoria: id}.


static func categorias(dados: Dictionary) -> Array:
	return dados.get("categorias", [])


static func da_categoria(dados: Dictionary, cat: String) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for s: Variant in dados.get("skins", []):
		if s is Dictionary and String((s as Dictionary).get("cat", "")) == cat:
			r.append(s as Dictionary)
	return r


static func pegar(dados: Dictionary, id: String) -> Dictionary:
	for s: Variant in dados.get("skins", []):
		if s is Dictionary and String((s as Dictionary).get("id", "")) == id:
			return s as Dictionary
	return {}


## A que já vem com o jogo (preço 0) é a primeira de cada categoria.
static func padrao(dados: Dictionary, cat: String) -> Dictionary:
	var lista := da_categoria(dados, cat)
	for s in lista:
		if int(s.get("preco", 0)) == 0:
			return s
	return lista[0] if not lista.is_empty() else {}


static func tem(dono: Array, s: Dictionary) -> bool:
	return not s.is_empty() and (int(s.get("preco", 0)) <= 0 or dono.has(String(s["id"])))


## A skin em uso numa categoria (se a escolhida sumiu ou não é sua, volta pra padrão).
static func usando(dados: Dictionary, dono: Array, uso: Dictionary, cat: String) -> Dictionary:
	var s := pegar(dados, String(uso.get(cat, "")))
	if s.is_empty() or String(s.get("cat", "")) != cat or not tem(dono, s):
		return padrao(dados, cat)
	return s


## Tenta comprar. Devolve {"ok": bool, "custo": int, "motivo": "ja_tem"/"falta"/"nao_existe"/""}.
static func comprar(dados: Dictionary, dono: Array, figurinhas: int, id: String) -> Dictionary:
	var s := pegar(dados, id)
	if s.is_empty():
		return {"ok": false, "custo": 0, "motivo": "nao_existe"}
	if tem(dono, s):
		return {"ok": false, "custo": 0, "motivo": "ja_tem"}
	var preco := int(s.get("preco", 0))
	if figurinhas < preco:
		return {"ok": false, "custo": preco, "motivo": "falta"}
	return {"ok": true, "custo": preco, "motivo": ""}


## Uso limpo: só categorias que existem e skins que a pessoa tem.
static func limpar_uso(dados: Dictionary, dono: Array, uso: Variant) -> Dictionary:
	var r := {}
	if not uso is Dictionary:
		return r
	for c: Variant in categorias(dados):
		var cat := String((c as Dictionary).get("id", ""))
		var s := pegar(dados, String((uso as Dictionary).get(cat, "")))
		if not s.is_empty() and String(s.get("cat", "")) == cat and tem(dono, s):
			r[cat] = String(s["id"])
	return r
