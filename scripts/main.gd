extends Control
## Cena provisória da etapa 1: só confirma que o projeto abre e lê os dados.
## A tela de jogo de verdade entra na etapa 4.

@onready var _titulo: Label = $Centro/Titulo
@onready var _info: Label = $Centro/Info


func _ready() -> void:
	var primeiro: Dictionary = GameData.jogador_por_tier(1)
	var ultimo: Dictionary = GameData.jogador_por_tier(30)
	_titulo.text = "Da Pelada ao Rei"
	_info.text = "%d jogadores carregados\nde %s até %s" % [
		GameData.jogadores.size(),
		GameData.nome_exibido(primeiro),
		GameData.nome_exibido(ultimo),
	]
