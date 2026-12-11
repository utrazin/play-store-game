# Da Pelada ao Rei (nome provisório)

Jogo idle merge de futebol para Android, feito em Godot 4.7. Você começa com o Léo Pelé na várzea e vai fundindo jogadores até chegar ao Pelé.

- Plano: [docs/plano.md](docs/plano.md)
- Escada dos 30 jogadores, com posições e fontes: [docs/jogadores.md](docs/jogadores.md)
- Diário do processo (para os vídeos): [docs/diario/](docs/diario/)

## Ferramentas

```
python3 tools/calc_indice.py            # mostra a escada com OVR
python3 tools/calc_indice.py --gravar   # atualiza data/players.json e docs/jogadores.md
python3 tools/validar_dados.py          # checa os dados sem precisar do Godot
godot --headless --path . -s res://tests/run_tests.gd   # testes no Godot
```
