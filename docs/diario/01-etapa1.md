# Diário 01: etapa 1, plano e escada de jogadores

Registro do que a IA fez na etapa 1, em ordem, para virar roteiro de vídeo.
Data: 11 de dezembro de 2026.

## 1. O pedido

- O Enzo escreveu um prompt longo (no Google Drive) descrevendo um jogo idle merge de futebol: começa com o Léo Pelé na várzea e termina com o Pelé.
- A etapa 1 pedia: plano técnico, estrutura de pastas em Godot 4, instalar o Godot em modo headless e pesquisar os 30 jogadores, com tabela e fontes.
- Regra combinada: a IA só commita na branch `feat/jogo-base`. Quem revisa e faz merge na `main` é o Enzo.

## 2. Decisões técnicas

- **Godot 4.7.2 estável:** a 4.8 ainda está em versão candidata em dezembro de 2026.
- **Renderer de compatibilidade:** roda leve no Android e permite exportar para web.
- **Tela em pé, 1080x1920:** jogo de celular para jogar com uma mão.
- **Dados em JSON (`data/`):** jogadores, estágios e balanceamento ficam fora do código, para ajustar sem programar.
- **Android API 36:** exigência do Google Play desde 31/08/2026.

## 3. O primeiro tropeço: instalar o Godot

- A rede do ambiente da IA bloqueou o download do Godot no GitHub e no site antigo de downloads.
- Decisão: não procurar cópias em outros sites. Os testes do Godot vão rodar no GitHub Actions, na etapa 2.
- Enquanto isso, a IA escreveu um validador em Python (`tools/validar_dados.py`) que checa os mesmos dados sem precisar do Godot.

## 4. Pesquisa dos jogadores

- Fonte principal: Wikipedia em inglês de cada jogador (gols, jogos, seleção, títulos e prêmios).
- Para cada um, uma curiosidade verificada para a figurinha.
- Dois cuidados:
  - "Souza" era ambíguo; a IA assumiu o Caveirão e avisou.
  - A história do Léo Pelé no campo de barro não tinha fonte; a figurinha usa o apelido, que tem fonte.

## 5. Primeira versão da escada (rejeitada)

- A IA criou um "índice de currículo": pontos por gols, jogos de seleção, títulos e prêmios.
- A tabela mostrava duas colunas: o tier pedido e o tier que o índice sugeria.
- Reação do Enzo:
  - Não entendeu as duas colunas de tier.
  - Achou polêmico: Romário abaixo do Iniesta, por exemplo.
  - Faltavam posições: nenhum goleiro, nenhum zagueiro.

**Lição para o vídeo:** um número "objetivo" não convence torcedor. Ranking de futebol precisa de um critério que as pessoas aceitem, e de variedade de posições para o jogo ficar divertido.

## 6. Segunda versão da escada

- **Uma ordem só:** saiu a coluna de sugestão do índice. O tier é a ordem do jogo e cada jogador tem uma frase de "por que aqui".
- **Critério aceito para o topo:** o estágio 3 usa só lendas do time dos sonhos da Bola de Ouro (France Football, 2020).
  - Saíram Iniesta e Modrić (Iniesta ficou no terceiro time e Modrić não entrou).
  - Entraram Yashin (goleiro) e Maldini (zagueiro), que estão no primeiro time.
- **Goleiro e defensor em cada estágio:**
  - Várzea: Cássio (goleiro) e Felipe Melo (volante e zagueiro) no lugar de Souza e Jô.
  - Estádio: Taffarel (goleiro) e Thiago Silva (zagueiro) no lugar de Edmundo e Marcelinho Carioca.
- **OVR mais simples:** sobe de forma regular dentro de cada estágio. O índice de currículo ficou só como referência nos dados.

## 7. Terceira rodada: ajuste do topo e revisão dos números

- O Enzo aprovou a escada e o top 5, com um ajuste: Cristiano Ronaldo passa à frente de Maradona (28 e 27).
- Ele também pediu para revisar os números com pesquisa de verdade.
- O problema da versão anterior: os gols vinham da caixa de resumo da Wikipedia, que conta só jogos de liga.
  Maradona aparecia com 293 gols, quando na carreira toda foram 345.
- A correção: para cada jogador, a IA leu a tabela de estatística de carreira (liga, copas, continentais e estaduais)
  e somou clube e seleção. Amistosos ficaram de fora.
- Casos especiais anotados na própria tabela:
  - Pelé: 757 gols oficiais em cerca de 815 jogos (com amistosos passam de 1.280).
  - Cruyff: só clubes europeus, porque as fontes não trazem a passagem pelos EUA completa.
  - Obina e Walter: a tabela da fonte termina antes do fim da carreira.
- Também conferiu os títulos de quem ainda joga: Messi foi vice da Copa de 2026 (a Espanha foi campeã) e ganhou a MLS Cup 2025.
  Cristiano ganhou a Liga das Nações 2025 e a liga saudita 2025-26.

**Lição para o vídeo:** pedir para a IA "pesquisar melhor" funciona quando você diz qual número quer. Aqui a diferença era liga só versus todas as competições.

## 8. Onde está cada coisa

- Plano técnico: `docs/plano.md`
- Escada com fontes: `docs/jogadores.md`
- Dados: `data/players.json`
- Script que gera a tabela: `tools/calc_indice.py`

## Próximo episódio

Etapa 2: GitHub Actions para rodar os testes do Godot e gerar o build, assim que o Enzo aprovar a escada.
