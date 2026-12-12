# Episódio 9: o placar que errava a vírgula e as Figurinhas (etapa 4)

## O bug do placar

O Enzo viu o cachê de 11 milhões aparecer como 1 vírgula alguma coisa. A causa: as plaquinhas do placar
só eram remontadas quando o texto mudava de tamanho. "1,24 mi" e "11,2 mi" têm o mesmo tamanho, então o
jogo trocava só os números e deixava a vírgula no lugar velho. Agora o placar compara a forma do número
(onde ficam o ponto e a vírgula) e remonta sempre que ela muda. Entrou teste para isso.

## Figurinhas, a segunda moeda

- Um maço de figurinhas preso entre a placa do mundo e a tábua do EM CAMPO, com o saldo do lado.
- Por enquanto vem de uma fonte só: cada craque novo no álbum vale 5 figurinhas, com um "+5 figurinhas"
  subindo na hora. Conquistas, presente da semana e missões entram na etapa do retorno.
- Gastar vem no Vestiário (skins). Tocar no maço explica o que é.

## Como foi testado

- Testes: placar remonta quando a vírgula muda de lugar, 11,23 milhões aparece como "11,2 mi", o save
  guarda as figurinhas, craque novo dá 5 e repetido não dá.
- Não testado: o visual do maço num celular de verdade.
