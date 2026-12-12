# Diário 18: Som, a parte do código (etapa 13)

## O que mudou
- Três canais de som: efeitos, música e ambiente do campo. Cada um com o seu volume.
- Opções: Sons e Música agora têm 4 níveis (Alto, Médio, Baixo, Mudo). Save antigo com ligado/desligado vira Alto/Mudo.
- O mesmo som toca no máximo 3 vezes por segundo. Era o bug do som repetindo em rajada.
- Quando entra um som importante (junção, descoberta, subida, gol, troféu, compra, carimbo), a música abaixa sozinha e volta devagar.
- Trilha por mundo: o jogo procura audio/music/mundo_1.ogg até mundo_4.ogg. No racha, a música sai e entra audio/music/ambiente_campo.ogg.

## O que falta
- Os arquivos em si. A pasta audio/music está vazia e os 36 sons de efeito ainda são os antigos. Pelo plano, sons gravados ou de licença livre escolhidos a dedo, e a trilha (samba lento ou bossa lo-fi, 85 a 95 bpm) por compor, encomendar ou licenciar: decisão do Enzo.
- Quando os arquivos chegarem, é só colocar com esses nomes: o código já toca, faz o loop, o fade e o abaixar.
