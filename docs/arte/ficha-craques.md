# Ficha dos craques

Cada craque tem que ser reconhecido de longe, sem ser realista: nome parecido, camisa do clube que marcou a carreira, número e uma marca registrada (pose, cabelo, gesto).

A arte sai de `tools/arte/gerar_arte.py` com os rostos de `tools/mockups/lib.py`. Os 10 dos mundos de cima já têm rosto e roupa descritos no `lib.py`, mas o PNG ainda não foi gerado: falta rodar o gerador com o renderizador de SVG. Até lá o jogo usa uma arte de reserva.

| Nível | Nome no jogo | Camisa | Nº | Marca registrada | Arte |
|---|---|---|---|---|---|
| 1 | Léo Pelí | preta com faixa diagonal branca | 3 | braços cruzados de capitão, zagueiro alto | pronta |
| 2 | Obiná | listras horizontais vermelhas e pretas | 9 | correndo para a torcida com a faixa "melhor que o Etô" | pronta |
| 3 | Uálter, o Bigorna | verde e branca | 18 | barrigudo e habilidoso, toque de calcanhar | pronta |
| 4 | Deiverso | verde | 4 | alto, magro e tatuado, a queda teatral rolando no chão | pronta |
| 5 | Diogo Sousa | listras horizontais vermelhas e pretas | 87 | careca e barbudo, apontando o 87 nas costas | pronta |
| 6 | Cácio | preta e branca | 12 | goleiro gigante de braços abertos | pronta |
| 7 | Filipe Melô, o Pitbull | verde | 30 | careca, barba e tatuagens, latindo "ruf ruf" | pronta |
| 8 | Fredi | listras verticais verde, grená e branca | 9 | bigodão grosso, alisando o bigode | pronta |
| 9 | Gabigou | listras horizontais vermelhas e pretas | 9 | braços erguidos mostrando o bíceps, cabelo descolorido | pronta |
| 10 | Hulque | listras verticais pretas e brancas | 7 | físico enorme fazendo o sinal do Hulk | pronta |
| 11 | Tafarél | amarela de goleiro | 1 | cabelo comprido, defendendo o pênalti de 1994 | pronta |
| 12 | Adrião Imperador | listras verticais azuis e pretas | 10 | forte, o chute de canhota | pronta |
| 13 | Tiago Selva | amarela | 3 | zagueiro elegante de braçadeira | pronta |
| 14 | Roberto Carlão | branca | 3 | careca, coxas enormes, a falta com curva | pronta |
| 15 | Kafu | amarela | 2 | levantando a taça em cima do pedestal (2002) | pronta |
| 16 | Rivaldi | listras verticais azul e grená | 10 | a bicicleta | pronta |
| 17 | Romaro, o Baixinho | preta com faixa diagonal branca | 11 | baixinho, o "embala neném" | pronta |
| 18 | Cacá | listras verticais vermelhas e pretas | 22 | apontando para o céu com as duas mãos | pronta |
| 19 | Ronaldim Gaúcho | listras verticais azul e grená | 10 | sorrisão, cabelo comprido com faixa, hang loose | pronta |
| 20 | Zicó, o Galinho | listras horizontais vermelhas e pretas | 10 | batendo falta | pronta |
| 21 | Iachin | preta | 1 | goleiro todo de preto, de boina preta | falta gerar |
| 22 | Maldino | listras verticais vermelhas e pretas | 3 | cabelo comprido, o carrinho limpo | falta gerar |
| 23 | Zidani | branca | 5 | careca, a roleta | falta gerar |
| 24 | Bekenbaua | branca | 4 | braço na tipoia (1970) | falta gerar |
| 25 | Croiff | laranja | 14 | o giro famoso | falta gerar |
| 26 | Ronaldo Fenomenal | amarela | 9 | cabelo de 2002, correndo com o dedo erguido | falta gerar |
| 27 | Maradono | listras verticais celeste e branca | 10 | cachos, bola colada no pé | falta gerar |
| 28 | Cristiano Ronalto | branca | 7 | o pulo do "Siuuu" | falta gerar |
| 29 | Lio Mezzi | listras verticais azul e grená | 10 | barba, os dois indicadores apontando para o céu | falta gerar |
| 30 | Edson Rei | amarela | 10 | o soco no ar (1970) | falta gerar |

## Escudos do bairro

Os oito times do Campeonato do Bairro têm escudo próprio em `data/balance.json` (campo `escudo` de cada time): forma, símbolo, padrão, duas cores e estrelas de título. Quando a cor bate com a do seu time, eles entram com a camisa trocada.

