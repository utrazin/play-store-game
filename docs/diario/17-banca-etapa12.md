# Diário 17: A Banca, loja e vídeos só de layout (etapa 12)

## O que mudou
- Botão novo na lateral direita, a Banca: uma banca de jornal com toldo listrado.
- Aba Pacotes: pacote de iniciante em destaque (150 figurinhas, Kombi vermelha e 2 h de Torcida, só uma vez), sem anúncios, envelope (50), maço (300) e caixa da banca (1.000 figurinhas).
- Aba Vídeos: Torcida inflamada (cachê x2 por 2 h), dobrar o ganho de fora, contratação grátis (um por dia de cada nível) e nova tentativa na Peneira. Cada um diz onde aparece no jogo.
- Todo botão mostra "EM BREVE" e, ao tocar, avisa que chega no lançamento. Nada cobra, nada toca vídeo.
- Os itens moram em data/loja.json, pra mudar nome, quantidade e texto sem mexer em código.

## Decisões
- Sem preço na tela: o preço de verdade vem da Play Store quando a loja for ligada.
- Os botões de vídeo que já existiam (contratar, volta e Peneira) continuam no lugar, também "em breve".

## Para ligar depois
- Google Play Billing nos pacotes e uma rede de vídeo com recompensa. O ponto de ligar é LojaTela._em_breve.
