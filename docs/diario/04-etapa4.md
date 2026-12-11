# Diário 04: etapa 4, a Várzea vira jogo

Registro do que a IA fez na etapa 4, em ordem, para virar roteiro de vídeo.
Data: 11 de dezembro de 2026.

## 1. O pedido

- Depois da terceira rodada de mockups, o Enzo deixou combinado antes de dormir: "depois que entregar a parte três pode
  seguir para a parte 4 direto tá". A etapa 4 do prompt é o protótipo jogável do estágio 1: a Kombi soltando jogador,
  arrastar, juntar dois iguais, produção de cachê, moedas, upgrades básicos e save, já com a cara dos mockups.
- No meio do caminho chegou o retorno dele sobre a terceira rodada. Em vez de copiar os mockups do jeito que estavam,
  a IA corrigiu tudo primeiro e só depois montou o jogo com a arte nova.

## 2. A bronca da terceira rodada, ponto por ponto

O que o Enzo apontou, e o que mudou:

- **"A placa da Várzea ficou em cima das camisas do varal":** o varal foi para o espaço entre a placa e a tábua dos
  coletes, com as camisas menores e os dois postes aparecendo.
- **"A escrita boleiros na parede parece algo clicável":** o grafite "BOLEIROS" saiu. No lugar entrou uma propaganda
  pintada e descascada de boteco, "BAR DO NECO, cerveja trincando · tira-gosto", mais apagada, com cara de parede e não
  de botão. Os rabiscos ("Resenha FC", "10", "pelada todo sábado 16h") ficaram finos e sem contorno.
- **"O cofre do dinheiro por segundo ficou muito simples":** a lata virou um cofrinho de cerâmica em forma de vaca, em
  cima de uma prateleirinha: manchas, chifre, sininho na coleira, olho fechado de contente, rachadura colada e uma moeda
  entrando na fenda. O valor continua escrito a caneta numa fita crepe colada na barriga dela.
- **"O olheiro ainda ficou uma bosta":** a Kombi foi refeita do zero em `tools/mockups/kombi.py`. Agora é uma Kombi
  saia e blusa de verdade, vista de lado: lataria azul e creme com friso cromado, grade de ventilação, cortina de
  chita no vidro de trás, porta de correr aberta mostrando o banco e a rede de bolas, "Seu Zé desde 1987" pintado na
  porta, vidro rachado com fita, para-choque amassado, adesivo "FÉ NA BOLA" e bandeirinha do Brasil, barro e ferrugem
  embaixo. No teto vai o bagageiro com a rede de bolas, a tábua "OLHEIRO", a corneta de carro de som e a antena com
  bandeirinha. O Seu Zé aparece de frente na janela: boné vermelho com "Z", costeleta grisalha, bigode branco,
  binóculo, regata e cordão de ouro, com o braço para fora e relógio dourado.
- **"Os jogadores estão com o ombro aparecendo":** o problema era a ordem do desenho. A manga começava no ombro, mas o
  braço era desenhado por cima do tronco, então aparecia pele entre a gola e a manga. Agora o braço é desenhado antes
  do tronco e a manga nasce por dentro da camisa. Nas poses de braço levantado, só o antebraço é redesenhado por cima
  da cabeça.
- **"Pesquise e capriche nas características":** cada jogador ganhou tom de pele revisado e traços pesquisados:
  - **Léo Pelé:** o apelido vem da semelhança com o Pelé, então ganhou cabelo rente e sorrisão, sem bigode.
  - **Gabigol:** platinado com cachinhos, risco na sobrancelha, barba de contorno, brinco e tatuagem.
  - **Deyverson:** cacho descolorido, cavanhaque, barba por fazer e tatuagem. A língua de fora ficou.
  - **Felipe Melo:** barba preta, tatuagem no braço e cara de bravo, gritando.
  - **Obina:** cabeça raspada com a faixa na testa. **Diego Souza:** raspado. **Walter:** cabelo rente e o barrigão.
  - **Hulk:** pele morena e barba de contorno. **Cássio:** pele clara, goleiro alto. **Fred:** o bigode de sempre.
- Os PNGs de `docs/mockups/` foram refeitos (principal, álbum e folha de personagens) para o Enzo comparar.

## 3. Da imagem para o jogo

- O jogo usa a mesma arte dos mockups, peça por peça. O script `tools/arte/gerar_arte.py` pega o código que desenha
  os mockups e salva cada peça separada em `art/varzea/`: o fundo (um para cada altura de tela comum), cada jogador em
  cada pose olhando para os dois lados, a Kombi, as 9 fases do balão "BI-BI!", as plaquinhas, a tábua, os coletes de 1 a
  20, a prancheta, os ícones de giz dos upgrades. São 189 imagens, mais um `sprites.json` dizendo onde fica o "pé" de
  cada uma (o ponto que encosta no chão), para o jogo posicionar tudo igual ao mockup.
- O texto que muda (o cachê, o "10 de 12", o preço) é escrito pelo próprio Godot, com as mesmas fontes livres dos
  mockups, guardadas em `art/fontes/` com as licenças.

## 4. Como o jogo ficou organizado

- `scripts/logica/economia.gd`: só contas (custo de upgrade, produção, ganho offline, quem vira quem na fusão,
  números em português com ponto de milhar e "mil", "mi"). Não depende de tela, para dar para testar.
- `scripts/autoload/estado.gd`: o cachê, os upgrades, quem já foi descoberto e quem está em campo. Salva sozinho a cada
  10 segundos, quando o app vai para segundo plano e quando fecha. O save tem número de versão e uma função de migração.
- `scripts/jogo/`: o boleiro (anda, faz embaixadinha, comemora, é pego pelo dedo), a Kombi, o placar e a tábua (HUD),
  a prancheta de upgrades, a moeda no chão, a poeira, o número que sobe, o aviso de fita crepe e o cachorro.
- `scripts/main.gd`: monta as camadas da tela e cuida do toque. Nada de botão genérico do Godot: cada parte da tela sabe
  a própria área de toque.
- `data/upgrades.json`: os 5 upgrades, com custo, fator de aumento e efeito, fora do código.

## 5. O que dá para fazer no protótipo

- **A Kombi:** o balão da corneta enche sozinho e, cheio, a bola sai pela porta, voa e vira um boleiro no campo.
  Tocar na Kombi enche o balão mais rápido. Nas primeiras vezes aparece "toque pra acelerar".
- **Campo cheio:** a tábua mostra os coletes pendurados. Quando lota, o número fica vermelho e a fita avisa
  "Campo cheio! Junta dois iguais."
- **Juntar:** arrastar um boleiro faz os iguais acenderem um anel amarelo no chão. Perto do par, o anel fica forte.
  Soltando ali, os dois se juntam com flash e poeira, a tela treme e nasce o próximo, comemorando. Jogador novo
  aparece na fita: "Boleiro novo na Várzea: Obina!". O Hulk é o topo da Várzea e avisa que o estádio vem depois.
- **Cachê:** cada boleiro em campo rende por segundo. As plaquinhas do placar balançam quando o número muda e a
  vaquinha mostra quanto entra por segundo.
- **Toque:** tocar num boleiro faz ele fazer embaixadinha e dá um dinheirinho. De vez em quando ele deixa cair uma
  moeda girando no chão, que some em 10 segundos se ninguém pegar. Pegando, ela voa para a vaquinha.
- **Upgrades:** o botão de Upgrades da prancheta abre o "Treino do Prof." por cima do jogo: Kombi no talo, Vaquinha
  gorda, Toque de craque, Mais um prego na tábua e Olheiro de olho bom. Placa amarela é o que dá para comprar, cinza
  o que ainda não dá, verde o que chegou no máximo. O cartão amarelo na prancheta conta quantos dá para comprar agora.
- **Save e offline:** fechando e abrindo, volta tudo onde estava. Ficando mais de 1 minuto fora, o jogo mostra quanto a
  pelada rendeu (metade da produção, até 8 horas).
- **Enfeite:** um vira-lata caramelo atravessa o campo de vez em quando. Tocando nele, ele late.

## 6. Problemas e como resolveu

- **Plaquinhas voando:** no primeiro print, as plaquinhas do placar estavam de cabeça para baixo e espalhadas. Com o
  cachê subindo a cada quadro, o "balançar" começava de onde a plaquinha já estava torta, e ela ia girando cada vez
  mais. Agora cada plaquinha lembra o ângulo original e só balança de novo depois de meio segundo.
- **Texto do upgrade em cima do nível:** a descrição "Embaixadinha e moeda no chão valem mais" quebrava em duas linhas
  e encostava no "nível 3". Ficou "Embaixadinha e moeda valem mais", e o "R$" foi para dentro do preço.
- **Teste que passava com erro:** um erro de tipo no teste do save aparecia no log, mas o teste dizia "OK". O script do
  Actions agora também falha se o log dos testes tiver erro de script.
- **Telas mais altas:** celular com tela comprida (1080x2400) ganha o fundo certo para a altura, sem faixa vazia.

## 7. Como foi testado

- Testes headless (`tests/run_tests.gd`): contas da economia, upgrades com ícone e efeito conhecido, todas as imagens
  da Várzea existem, e o save salva e volta igual.
- Modo de captura: `godot --path . -- --captura=pasta` monta um campo de meio de jogo, tira os prints de
  `docs/prints/etapa4/` (campo, arrastando, juntando, depois, upgrades, aviso e tela alta) e ainda confere o caminho do
  toque de verdade: abre e fecha os upgrades e toca na Kombi com eventos de tela, como o celular manda.

## 8. O que ficou para depois

- **Etapa 5 (game juice completo):** sons, música, partículas mais ricas, a câmera puxando na fusão, vibração, números
  com mais peso, e o capricho de cada animação.
- **Etapa 6:** o álbum (já desenhado), configurações, conquistas e a Bola de Ouro. Os botões de Álbum, Estágios e
  Ajustes por enquanto só avisam que chegam numa próxima etapa.
- **Balanceamento:** os números são provisórios. A calibração é a etapa 8.

**Lição para o vídeo:** o mockup bonito não serve de nada se o jogo redesenha tudo de outro jeito. Gerar as peças do
jogo com o mesmo código dos mockups fez a tela do Godot sair quase igual à imagem aprovada, e cada correção de arte
passa a valer para os dois de uma vez.

## Próximo episódio

Etapa 5: game juice completo no estágio 1. Só começa quando o Enzo pedir.
