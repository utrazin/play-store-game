# Etapa 5: ajustes do teste longo, minigames e times

## 1. De onde veio

- O Enzo jogou bastante a versão da etapa 4 e voltou com uma lista grande. Em vez de partir direto para som e game
  juice, a etapa 5 virou "ajustes do teste longo, minigames e times". O game feel passa para a etapa 6.
- Durante a etapa ele testou de novo no notebook e no celular e mandou mais uma rodada: cachorro, peneira, racha
  inteiro, escudos e camisas, e o nome do time que não digitava no celular.

## 2. Pesquisa

- **Skill check do Dead by Daylight:** janela curta, faixa boa pequena e uma faixa "great" menor ainda, com um aviso
  antes. Virou a base da Peneira.
- **Soccer Superstar:** chute riscando com curva, muito bem avaliado. As reclamações são IA burra, anúncio no meio do
  lance e começar perdendo. Virou a base do controle do racha.
- **Melhores momentos jogáveis (FIFA 23 em diante):** você só joga os lances de ataque e o resto é simulado. É assim
  que o racha funciona.
- **Times:** sem licença, no estilo PES. Nome parecido, escudo que lembra o clube, sem copiar. A política da Google
  Play cita escudos de clubes como violação comum, então os escudos são sempre nossos.

## 3. Kombi, placa do racha e relatório

- A dispensa agora é só a **porta da Kombi**, e sempre pede confirmação ("FICA" ou "PODE LEVAR").
- A placa do racha virou área que os boleiros evitam.
- O "7 / DE 12" virou um quadrinho escuro na tábua, com as vagas tracejadas.
- **Gerar relatório** em Ajustes: um resumo de tudo o que você fez, para colar no chat.

## 4. Peneira vira skill check

- O Seu Zé gira um ponteiro e você para na faixa boa. Cada acerto sobe um degrau na escada de níveis, e o topo é o
  melhor boleiro que você já tem. Errou, leva o degrau onde parou.
- Funciona com toque, clique, **espaço, enter** e um botão grande. Na primeira vez abre um tutorial.
- Melhoria nova "Cronômetro calmo": a faixa fica maior e o ponteiro mais lento.

## 5. Cachorro

- Raças brasileiras: caramelo, vira-latas de várias cores.
- Entra por lugares diferentes, um por vez, e nunca fora do campo (no PC ele nascia no preto da borda).

## 6. Monte seu time

- Nome, escudo, cores e camisa. Escudos em vários formatos que lembram os de clubes brasileiros, mais símbolos e mais
  padrões de camisa. Tem dado para sortear.
- A camisa do time só aparece **no jogo do racha**, com o número igual ao nível do boleiro. No campo, cada um usa a
  camisa de sempre.
- No celular pela web o teclado não abria. Agora o campo do nome abre a caixa de texto do navegador. No APK o
  Godot abre o teclado do Android.

## 7. Racha refeito

- **Câmeras como na TV:** diagonal da esquerda e da direita, alta no contra-ataque, do lado do escanteio, atrás de
  quem vai chutar e atrás do nosso gol no pênalti contra. A câmera anda suave de uma para outra.
- **O chute segue o risco:** o desenho é suavizado e vira a trajetória da bola. Risco curvo faz curva, risco em arco
  faz cavadinha, risco reto e baixo sai rasteiro. O mouse usa o mesmo caminho do dedo.
- **Tabela:** toca no colega, toca onde ele deve ir, ele corre, e aí você passa.
- **Lances:** contra-ataque, falta com barreira, escanteio, tabela e pênalti.
- **Pênalti contra:** acontece no meio do jogo. Você escolhe o canto do goleiro e ele mergulha. Defende uns 20% na
  base, mais com a melhoria "Paredão". No máximo um pênalti por racha, a favor ou contra.
- **Animações:** chute, passe, cabeceio, comemoração, goleiro pronto e mergulho.
- **Tela VS** nova, com os dois escudos, as cores dos times e a chance.
- **Tutorial** de 5 páginas na primeira vez, com desenhos animados mostrando o gesto.
- Empate fica empate, sem disputa de pênaltis, e só quem ganha leva troféu.

## 8. Árvore de melhorias

- Ganhou um quarto ramo, **Minijogos**: Chute no muro (chute mais preciso no racha), Bobinho (passe mais certo),
  Paredão (goleiro pega mais pênaltis) e Cronômetro calmo (Peneira mais fácil).
- Textos maiores em tudo: nome, preço e o quadro de detalhe.

## 9. Problemas e como resolveu

- **Prints do CI:** a rede desta sessão não baixa o arquivo dos prints. A captura passou a escrever no log o que
  conferiu (racha abriu, chute saiu, pênalti, tabela, empate, peneira, textos vazando), e as cenas novas do racha
  foram conferidas num render feito à parte com a mesma conta de câmera e os mesmos sprites.
- **Câmera virada:** com a câmera girando, um polígono que passa por trás dela vira lixo na tela. Tudo que é desenhado
  no chão e nos muros é cortado no plano da câmera antes de projetar.
- **Batedor tapando a bola:** na câmera atrás do chute, o batedor ficava gigante na frente. A câmera foi um pouco
  para o lado e para cima.
- **Toque no caixote na captura:** às vezes caía em cima de um boleiro. A captura agora põe o caixote num canto livre.

## 10. Como foi testado

- Testes headless: faixa e velocidade da Peneira com a melhoria, chance do racha, chute que termina onde o risco
  termina, câmeras que cabem na tela e voltam da tela para o campo, ~20% de defesa no pênalti contra, quatro ramos na
  árvore.
- Captura automática com toque de verdade no racha (tutorial, pênalti contra, falta, chute, tabela, passe, empate),
  na Peneira, no time e na árvore. Textos vazando: zero.
- Ainda não testado em aparelho de verdade: o teclado do APK.

## 11. Estágio 2: o Estádio brasileiro

- **Como sobe:** juntar os dois craques do topo da Várzea (dois Hulk-paródia, nível 10) vira o primeiro craque do
  Estádio (nível 11). Abre uma festa com papel picado e depois a pergunta: **qual time sobe?** Dá para ficar com o time
  montado na Várzea ou vestir a camisa de um dos 20 clubes da Série A 2027.
- **Clubes de mentirinha:** nome pelo apelido (Rubro-Negro Carioca, Alviverde Paulistano, Galo das Gerais...), cores e
  forma do escudo que lembram o clube, montados com as mesmas peças do Monte seu time. Nada de escudo ou nome
  registrado. A lista da Série A 2027 saiu de uma notícia sobre quem caiu e quem subiu em 2026.
- **O estádio muda tudo em volta:** gramado listrado com torcida, refletores e placas de patrocinador inventadas
  (Pastel da Tia, Guaraná Folia); a vaquinha vira um cofre de aço; o placar de madeira vira placar eletrônico com
  números de LED que viram como plaquinha de aeroporto; a Kombi fica verde e branca, sem ferrugem, "Olheiro Pro".
- **Os 10 do Estádio:** desenhados no mesmo traço dos da Várzea, cada um com o jeito que a torcida lembra (a faixa do
  Ronaldinho, a careca do Roberto Carlos, o cabelo do Taffarel...), com todas as poses do campo e do racha.
- **Botão Estágios:** uma placa por estágio, com quanto o campo de lá rende por segundo. Quem fica na Várzea continua
  jogando e rendendo enquanto você está no Estádio. A Noite europeia aparece com cadeado.
- **Racha no Estádio:** os rivais são os clubes da Série A. Se a camisa do rival bate com a sua, ele joga com a
  segunda camisa.
- **Save:** cada estágio guarda o próprio campo. Save antigo (só Várzea) continua valendo.

## 12. Depois do teste do Enzo: racha justo, pênaltis, cartaz, camisas e escudos

O Enzo jogou e mandou um áudio comprido com quatro prints. O que ele achou, e o que mudou:

- **Racha injusto.** Medimos: o goleiro alcançava 3,65 m para cada lado, quase o gol inteiro (a trave fica a 3,66 m),
  e o chute errava até 40 cm sozinho. A risca também era "puxada" para começar na bola, o que torcia a mira. Agora:
  - o goleiro cobre uns 2 m para cada lado: **no canto, entra; no meio, ele pega**;
  - a bola vai onde o dedo para (o erro caiu para poucos centímetros e encolhe com o nível e o treino);
  - o passe tem folga: soltar perto do colega, ou riscar na direção dele, já conta;
  - ninguém rouba a bola enquanto você pensa. Fomos ver o Score! Hero, o jogo de futebol de riscar mais conhecido no
    celular: lá o lance **espera o jogador** entre um toque e outro. Copiamos a ideia;
  - câmera lenta quando a bola chega no gol, rastro na bola e corpinho que balança ao correr, chutar e comemorar.
- **Pênaltis no empate.** 3 cobranças para cada um, depois alternadas até alguém errar. Os batedores se repetem, do
  menor nível para o maior. Bolinhas no placar mostram quem fez e quem perdeu.
- **Tela do "vs" com cara de IA.** Refeita do zero como um **cartaz de lambe-lambe** colado no muro, igual aos de
  jogo e de baile que a gente vê nos postes do bairro: faixas de papel rosa, branco, amarelo e preto, letra preta grossa,
  fita crepe nos cantos e restos de cartaz velho atrás. O cartaz chega "batido" no muro e assenta torto.
- **Faixa embaixo do escudo:** saiu, em todo lugar.
- **Camisas no campo:** cada boleiro com a camisa do clube que a torcida lembra e o **número igual ao nível**. Léo Pelé
  no São Paulo (1), Obina no Flamengo (2), Walter no Goiás (3), Deyverson no Palmeiras (4), Diego Souza no Vasco (5),
  Cássio no Corinthians (6), Felipe Melo e Fred no Fluminense (7 e 8), Gabigol no Flamengo (9), Hulk no Galo (10).
  Dois Obinas são dois Flamengo número 2.
- **Deyverson:** cabeça raspada pintada de loiro, pele mais clara, camisa do Palmeiras.
- **Escudos:** formas novas que lembram os clubes (o triângulo do São Paulo, as pontas do Santos, o escudo reto do
  Flamengo e do Galo), cruz de Malta de verdade (Vasco), âncora com os remos (Corinthians), o Cruzeiro do Sul e
  siglas de até três letras.
- **Árvore de melhorias:** o verde clarinho virou amarelo com contorno, que dá para ler.
- **Lentidão no computador:** tiramos redesenhos que rodavam toda hora sem precisar. No Chrome, a "economia de
  energia" trava o jogo em 30 quadros, e sem a aceleração gráfica o navegador desenha tudo no processador.

## Próximo episódio

- Game feel e "game juice": o efeito de cada compra, fusão e subida de nível.
- Estágio 3 (Noite europeia), com os clubes de lá na subida, e a tela final do Pelé.
