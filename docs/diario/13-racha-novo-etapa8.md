# Etapa 8: racha novo e Campeonato do Bairro

O racha virou o motivo de jogar. Saiu a placa antiga do campo e a partida em 3D, e entrou uma partida 2D vista de cima, com lances que você joga com o dedo.

## Como chega

- O racha libera quando o mundo tem 3 níveis descobertos.
- O primeiro convite chega 45 s depois de liberar. Depois chega um a cada 10 min de jogo aberto, e cabem 3 guardados.
- O convite aparece numa pílula de papel lá em cima ("Unidos do Brejo te chamou pro racha!") e numa bolinha vermelha com o número no botão Racha.
- Cada time do bairro tem dono, jeito de jogar e provocação: Seu Valdir do bar (toque de bola), Dona Cida (retranca), MC Tuta (chute de longe), Peixe (correria), Seu Jairo (bate muito), Beto do Beco, Seu Osório (goleirão) e Dona Lurdes. Se já jogaram antes, o dono lembra o placar.

## O vestiário do racha

- Lista os convites com o botão BORA, mostra os 5 melhores do seu campo (escalação automática) e a tabela do campeonato da semana.
- Escolheu o convite, vem o cartaz lambe-lambe: os dois escudos, o dono rival provocando e o que está valendo.

## A partida

- Dura uns 45 s, com placar e relógio de 20 minutos. O time joga sozinho, trocando passe, e de 3 a 5 lances param para você:
  - Passe: três companheiros, dois marcados. Toca no livre antes da zaga fechar.
  - Drible: o zagueiro dá o bote (aparece um "!"). Arrasta pro lado na hora.
  - Chute: arrasta pra cima, a linha mostra a mira (verde, amarela, vermelha) e a faixa vermelha é onde o goleiro alcança. Solta para chutar.
  - Defesa: o atacante deles vira para um lado antes de chutar. Toca no lado certo para o goleiro pular.
- Gol tem câmera lenta, narrador com o nome de quem fez, rede balançando e torcida pulando.
- Empate vai para os pênaltis: 3 para cada e depois morte súbita, com os mesmos gestos.

## O que vale

- Vitória: 3 min de cachê do campo inteiro, Torcida inflamada (cachê x2 por 10 min, o relógio aparece no botão Torcida) e 10 figurinhas na primeira vitória do dia.
- O craque da partida ganha entrosamento (conta como 2 junções do nível dele).
- Derrota: um pouco de cachê de consolo e a revanche fica guardada. Revanche paga o dobro.
- Conquistas novas: "Campeão do bairro" e o segredo "Virada histórica".

## Campeonato do Bairro

- Toda semana sai uma tabela de 8 times: quartas, semifinal e final. Cada jogo usa um convite.
- Perdeu, caiu e espera a tabela nova. Ganhou as 3, leva um troféu para a estante (+4% de cachê para sempre) e 40 figurinhas.
- Cada mundo tem o seu: Campeonato do Bairro, Taça da Cidade, Copa da Liga e Copa do Mundo de Rua.

## Melhorias de treino

- Chute no muro: o goleiro deles cobre 3% menos do gol por nível.
- Bobinho: 6% mais tempo no passe e no drible por nível.
- Paredão: 8% mais tempo para pular no canto por nível.

## Contas

- `scripts/logica/racha_jogo.gd`: convites, força, janelas, roteiro dos lances, pênaltis, prêmios e campeonato. Tudo testado no CI.
- `scripts/jogo/racha_tela.gd`: vestiário, cartaz, partida e tutorial de 3 páginas.
- A captura joga um racha com gestos de verdade, fotografa cada lance, confere o placar com os gols do lance e depois joga 10 rachas seguidos e o campeonato inteiro.

## Decisões que tomei

- A escalação é automática (os 5 melhores). Trocar jogador no vestiário fica para depois.
- O "replay da melhor jogada" no fim ficou para depois.
- Craques dos mundos de cima ainda usam a arte do Romário no racha até a etapa 9 desenhar todos.
- Derrota no campeonato não guarda revanche, para não virar convite infinito.
