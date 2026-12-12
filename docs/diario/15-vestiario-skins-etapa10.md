# Diário 15: Vestiário com skins (etapa 10)

## O que mudou
- O botão Vestiário da barra de baixo agora abre um armário com seis abas: Campo, Bola, Kombi, Rede, Gol e Número.
- Cada aba tem de 4 a 6 skins. A primeira já vem com o jogo; as outras se trocam por figurinhas (de 25 a 150).
- Comprou, já está usando. Dá pra voltar pra qualquer uma que você tem, de graça.
- A tela muda na hora: o terrão vira society, grama, areia ou barro; a Kombi do Seu Zé muda de pintura; a bola muda de cor no meio-fio, nos boleiros, na Peneira e no racha; a rede do racha muda de cor; o número da camisa fica prata, neon ou dourado.
- Comemorações do gol no racha: braço pro alto, aviãozinho, cambalhota, deslize de joelho e dancinha.
- O botão MEU TIME (nome, cores e escudo) ficou dentro do armário.
- O envelope do dia 7 do presente da semana agora dá o número dourado.

## Como funciona por dentro
- `data/skins.json` tem as skins. `scripts/logica/skins.gd` tem as regras (testadas sem abrir o jogo).
- Campo e Kombi trocam a cor da arte por um shader (`tinta.gdshader`): só a faixa de cor do terrão (ou da lataria azul) muda, o resto do desenho fica igual.

## Para o vídeo
- Abrir o Vestiário, trocar o terrão por grama e a Kombi por amarela, e mostrar o campo mudando atrás.
