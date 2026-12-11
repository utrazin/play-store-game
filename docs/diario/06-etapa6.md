# Etapa 6: game feel e game juice

## 1. De onde veio

- No teste da etapa 5 o Enzo disse que o jogo estava sem efeito nenhum quando você sobe alguma coisa, "o game feel e
  o game juice tá faltando muito", e que estava meio travado no computador dele.
- A ideia da etapa: passar por cada ação do jogo e dar uma resposta de imagem, de som e de vibração, sem pesar.

## 2. Pesquisa

- **Números que se repetem nos artigos de game feel:** congelada de impacto (hit stop) de 50 a 100 ms, clarão de
  50 a 100 ms, tremor de tela de 2 a 3 px no leve e 8 a 10 px no forte, 20 a 30 partículas por estouro, som em até
  uns 15 ms depois do toque, vibração de 80 a 120 ms no normal e 150 a 200 ms no forte, botão afundando para uns 90%.
- **Moeda voando em curva até o contador** (Bézier) e o contador "pulando" quando ela chega: o jogo já fazia isso, só
  ganhou som e brilho na chegada.
- **Merge games (Merge Dragons, Merge Mansion):** a fusão é o momento mais importante, então ela tem o maior estouro do
  campo, e o "tic" quando você passa um boleiro por cima do par avisa que vai juntar antes de soltar.
- **Futebol mobile (Score! Hero):** câmera lenta perto do gol, que o racha já tinha, e agora a rede estufando, a
  torcida e o tranco no celular no gol.

## 3. Um lugar só para o "juice"

- Novo autoload `Juice` (`scripts/autoload/juice.gd`): `Juice.som("moeda")`, `Juice.vibrar(30, 0.5)`,
  `Juice.tremer(0.4)`, `Juice.congelar(0.06)`. Todo mundo chama daqui.
- **Tremor por trauma:** cada pancada soma "trauma" de 0 a 1, o tremor é o quadrado disso e vai sumindo sozinho. Duas
  pancadas seguidas não viram um terremoto.
- **Sons:** 12 vozes reaproveitadas, o mesmo som não toca duas vezes em 35 ms, e cada som varia um pouquinho o tom
  para não ficar robótico. Moedas pegas em sequência sobem a escala (dó, ré, mi...).
- **Vibração:** curta e fraca no toque, forte só em gol, subida e peneira cravada. Precisou da permissão de vibrar no
  APK.
- **Ajustes:** duas chavinhas novas, SOM e VIBRAR, guardadas no aparelho.
- **Partículas desenhadas à mão** (`scripts/jogo/faiscas.gd`): estrelinhas de 4 pontas com contorno de tinta, papel
  picado, moedinhas girando, cal do campo e faíscas. No máximo 14 estouros vivos ao mesmo tempo.

## 4. Os sons

- Não deu para baixar pacote de sons (o site bloqueou), então os 36 sons foram **sintetizados** por um script Python
  (`tools/audio/gerar_sons.py`, com numpy): apito com trinado, buzina de Kombi, torcida, "uuuh", rede, trave
  metálica, moedas, carimbo, trombone triste da derrota...
- Rodar de novo: `python3 tools/audio/gerar_sons.py` (sai em `audio/sfx/`).
- Eu não consigo ouvir. Conferi cada som pelo espectrograma e tirei chiado e estalos, mas o ouvido do Enzo é que decide.
  Se algum ficar feio, dá para trocar o arquivo por um gravado com o mesmo nome.

## 5. Cada ação e o que ela faz

- **Pegar boleiro:** som de levantar e vibração curtinha. **Passar por cima do par:** "tic" e tremidinha.
  **Soltar no vazio:** poeira e som de pé no chão.
- **Fusão:** congela uns 50 a 90 ms, som que sobe de tom com o nível, estrelas, cal no chão, tela tremendo, vibração
  que cresce com o nível e o "+R$ X/s" que o novo boleiro rende a mais.
- **Toque no boleiro:** som de bola e moedinhas. **Kombi:** buzina que sobe de tom com a barra e a Kombi pula quando
  solta o caixote. **Caixote:** som de madeira caindo com cal, e estouro com papel picado quando tem sorte.
- **Moedas:** som caindo no chão, escala subindo ao pegar, brilho e "plim" quando chegam na vaquinha.
- **Melhorias:** som de abrir e fechar a prancheta, "caixa registradora", estrelas no ícone e moedas na placa.
  Sem grana: som de negado, placa tremendo e vibração.
- **Peneira:** cada acerto sobe meio tom; cravar dá vitória e papel picado; errar dá som de erro e tremor.
- **Craque novo e subida de estágio:** fanfarra, papel picado dos dois lados, tela tremendo e a vibração mais forte.
- **Racha:** cartaz do VS batendo no muro, apito no começo, passe e domínio com som, chute com congelada e tranco,
  gol com rede estufando, clarão, torcida e papel picado, defesa, trave, "uuuh" no chute pra fora, apito final,
  fanfarra ou trombone triste no resultado.

## 6. Mais leve

Medido com o próprio jogo (`_medir` na captura, modo sem tela, tempo de lógica por quadro):

| | antes | depois |
| --- | --- | --- |
| Campo parado | 2,1 ms | 1,8 ms |
| Racha esperando o lance | 12,0 ms | 6,5 ms |

- O racha redesenhava o cenário inteiro (céu, grama, linhas, bairro, gol) todo quadro. Agora o cenário só é
  redesenhado quando a câmera mexe ou a rede está balançando; anéis e setinha ficaram numa camada leve por cima.
- O placar e o contador de melhorias faziam contas pesadas todo quadro; agora 4 vezes por segundo.
- Boleiros, moedas, Kombi e caixotes deixaram de redesenhar a sombra quando nada mudou.
- O aviso "Campo cheio" não aparece mais por cima da prancheta de melhorias aberta.

## 7. Como foi testado

- Testes de lógica e o validador de dados: todos passaram.
- Captura com 43 prints e checagens, com três prints novos no meio do efeito: `03b_estouro` (fusão), `05a_comprou`
  (compra) e `09i0_racha_gol` (gol nos pênaltis, quando o primeiro pênalti entra).
- Não testado: o som de verdade (não tenho ouvido nem caixa de som aqui), a vibração num celular de verdade e o
  quanto melhorou no notebook do Enzo.

## Próximo episódio

- Ouvir os sons e trocar os que ficarem feios (ou gravar alguns de verdade).
- Estágio 3 (Noite europeia), com os clubes de lá na subida, e a tela final do Pelé.
