# Gerador dos mockups da etapa 3

Os mockups de `docs/mockups/` foram desenhados à mão em SVG, por código, e convertidos
para PNG com o [resvg](https://github.com/yisibl/resvg-js). Não usam nenhuma imagem de fora:
cada jogador, a kombi, o campo de terra e os botões são formas desenhadas aqui.

## Arquivos

- `faces.py`: cabeças e rostos de cada jogador (formato, olhos, sobrancelha, nariz, boca, cabelo, barba).
- `lib.py`: base comum. Personagens caricatos (`player`), bola, moeda, kombi, cachorro caramelo, cenário da Várzea.
- `album.py`: lista das figurinhas da Várzea, busto do jogador e escudo fictício.
- `dir_a.py`: direção A, prancheta do professor.
- `dir_b.py`: direção B, figurinha pop.
- `dir_c.py`: direção C, transmissão de TV.
- `dir_ab.py`: a escolhida, tela do A e álbum do B.
- `main_v3.py`: tela de jogo da terceira rodada (placar de plaquinhas, vaquinha, tábua de coletes, kombi nova, campo).
- `dir_final.py`: álbum aberto como janela por cima do jogo (gera também a tela de jogo que fica atrás).
- `lineup.py`: folha com os 10 jogadores da Várzea.
- `render.js`: converte um SVG em PNG usando as fontes da pasta `fonts/`.

## Como gerar de novo

1. `npm install` nesta pasta.
2. Crie `fonts/` e baixe do Google Fonts (licença OFL), em TTF: Anton, Bowlby One, Kalam 700,
   Luckiest Guy, Rubik 700 e 900, Saira Extra Condensed 800 e 900, Permanent Marker, Caveat Brush,
   Teko 700, Oswald 700. As fontes não vão para o repositório.
3. `mkdir -p out && python3 dir_final.py && python3 lineup.py`
4. `node render.js out/final_album.svg out/final_album.png 1080` e `node render.js out/lineup.svg out/lineup.png 2300`.

A pasta tem `.gdignore` para o Godot não importar nada daqui.
