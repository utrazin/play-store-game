# Diário 03: etapa 3, a cara do jogo

Registro do que a IA fez na etapa 3, em ordem, para virar roteiro de vídeo.
Data: 11 de dezembro de 2026.

## 1. O pedido, e a bronca antes dele

- Depois da etapa 2, o Enzo abriu o link do GitHub Pages no celular e achou que o jogo estava travado.
  A tela mostrava só um fundo laranja com "Da Pelada ao Rei / 30 jogadores carregados / de Léo Pelé até Pelé".
- A reação dele, nas palavras dele: "Tá preso nessa tela, cara, quando abro o jogo. Parece uma interface bonita pra você?
  [...] O jogo inteiro você fez desse jeito aí? Tudo genérico? [...] Já é a versão final?"
- A resposta: não é bug nem versão final. Aquela tela é a cena de teste da etapa 1, que só prova que os 30 jogadores
  carregam dos dados. O jogo ainda não tem tela de verdade, porque o próprio prompt manda definir a arte antes de programar a interface.
- Ele respondeu "Sim" para começar a etapa 3: duas ou três direções de arte da tela principal e do álbum, no estágio Várzea,
  com personagens caricatos de verdade e nada de botão retangular genérico.

## 2. O primeiro problema: como desenhar sem programa de desenho

- O plano óbvio era montar as telas no Godot ou numa página web e tirar print. Os dois downloads foram bloqueados
  pela rede do ambiente da IA: o Godot (de novo, como na etapa 1) e o navegador Chromium que tiraria o print.
- A saída foi desenhar tudo em SVG, que é imagem feita de texto, escrevendo o desenho por código em Python.
  Cada jogador, a kombi, o cachorro caramelo, o gol torto e cada botão são formas geométricas escritas à mão.
- Para virar PNG, a IA usou o resvg, um conversor de SVG que instala pelo npm sem baixar navegador.
- Fontes: baixadas do Google Fonts (todas com licença livre OFL), como Anton, Luckiest Guy, Saira Extra Condensed e Kalam.
- O código que gera tudo ficou em `tools/mockups/`, para dar para refazer as imagens depois.

## 3. Os personagens

- Estilo do prompt: cartoon cabeçudo, contorno grosso, cores fortes. Cabeça grande, corpo pequeno, expressão exagerada.
- Cada jogador ganhou uma marca própria, sem foto nem escudo de time real:
  - **Léo Pelé:** black power baixo, bigodinho e camisa listrada tricolor.
  - **Obina:** cabelo raspado com faixa branca na testa e risada aberta.
  - **Fred:** barba e camisa tricolor nº 9, a figurinha nova do álbum.
  - **Hulk:** braço enorme, chuteira neon. **Gabigol:** topete loiro e chuteira rosa. **Cássio:** goleiro alto de luva.
- Primeiros erros: o black power do Léo saiu parecendo chapéu alto, e os braços da comemoração sumiam atrás da cabeça.
  Corrigido redesenhando o cabelo em bolinhas baixas e desenhando os braços levantados depois da cabeça.

## 4. As três direções

Todas mostram o mesmo momento: Fred acabou de entrar no álbum, Léo Pelé está sendo arrastado para juntar com outro
Léo Pelé, uma bola de ouro apareceu no campo e a kombi do olheiro vai soltar o próximo jogador.
O campo de terra, os personagens e a kombi são iguais nas três. O que muda é a interface.

- **A · Prancheta do professor:** placar de LED de estádio, placa de substituição pendurada mostrando a vaga no campo,
  menu de baixo como prancheta de madeira com quadro verde e botões desenhados em giz. Álbum de papel antigo, tipo Copa,
  com fita adesiva nas figurinhas.
- **B · Figurinha pop:** tudo vira adesivo grosso com sombra dura e cores fortes. Aviso chega com a mão do juiz mostrando
  cartão amarelo. Menu de baixo são placas de patrocínio da beira do campo, com patrocinadores inventados
  ("Figurinhas do Zé", "Oficina do Juca"). Spawn é a bolsa de bolas.
- **C · Transmissão de TV:** placar no canto como jogo na TV, "AO VIVO" e faixa de plantão correndo.
  Números com contorno duplo, como número de camisa. Menu de baixo é o varal da várzea: cada botão é uma camisa pendurada.
  Álbum escuro com cards de bronze.

## 5. Problemas e como resolveu

- **Texto saindo da tela:** a prancheta da direção A cortava os nomes dos botões. Subiu a prancheta.
- **"VÁRZEA" escrito duas vezes:** o muro grafitado repetia o nome do estágio. O grafite virou "BOLEIROS".
- **Figurinha holográfica do Fred lavada:** o brilho cobria o rosto. Brilho mais fraco e, na direção C, só atrás do jogador.
- **Estrela de "NOVA!" em cima da cara do Fred** na direção B: foi para o canto.
- **Ícone de apito parecendo a letra P** na direção C: redesenhado com bocal, câmara redonda e cordão.
- **"EM CAMPO" encostando no "10/12":** virou só "CAMPO".
- **Erro do conversor** com atributo repetido nos ícones de giz: reescrito o jeito de montar o traço.
- Regra que a IA seguiu: olhar cada PNG antes de mostrar, e só mostrar o que estivesse bom para publicar.

## 6. Decisões

- **Mesmos personagens nas três direções:** assim a comparação é só da interface, que é o que precisa ser escolhido.
- **Nada real:** escudos, patrocinadores e nomes de estádio são inventados, como manda o prompt.
- **`.gdignore` nas pastas de mockup:** são uns 12 MB de PNG. Sem esse arquivo, o Godot importaria tudo à toa a cada build.

## 7. O que o Enzo precisa fazer

- Escolher uma direção: A, B ou C. Pode também misturar peças (por exemplo, o varal de camisas da C com o álbum da B).
- A etapa 4 só começa depois da escolha.

**Lição para o vídeo:** a primeira tela que o Enzo viu era um teste técnico, e pareceu o jogo pronto. Vale mostrar a
direção de arte cedo, nem que seja em imagem parada, porque é ela que diz se o jogo vai parecer genérico ou não.


## 8. A escolha do Enzo, e a segunda bronca

- Ele escolheu a direção A, mas com o álbum no estilo do B: "gostei um pouco mais do estilo do B, das páginas e tal.
  Daí tenta mesclar os dois por um jeito que fique bom."
- E veio a crítica que mais importa: "os bonequinhos capricha mais [...] eu não consigo diferenciar, eles estão com o
  mesmo rosto, mesmo tudo." Ele até cogitou que os bonecos não fossem a solução.
- Ele tinha razão. Na primeira versão, todos tinham a mesma cabeça redonda, os mesmos olhos e o mesmo nariz. Só mudavam
  cor de pele, cabelo e camisa. De longe, viravam o mesmo boneco.

## 9. Como os jogadores ganharam cara própria

- A IA separou o rosto num arquivo novo, `tools/mockups/faces.py`, onde cada parte é uma escolha:
  - **Cabeça:** 6 formatos (redonda, comprida, quadrada, pera, ovo e feijão), com tamanho e largura próprios.
  - **Olhos:** arregalado, bolinha, de sono, fino, torto (um maior que o outro) e bravo.
  - **Sobrancelha:** fina, grossa, monocelha, uma levantada e brava.
  - **Nariz:** botão, largo, narigão e comprido. **Boca:** 9 tipos, de sorriso de canto a dente cerrado.
  - **Cabelo:** o cabelo rente agora segue o formato de cada cabeça, e os volumosos (black power, cacho, topete)
    são desenhados por cima, acompanhando a curva da cabeça.
- Resultado, em uma linha por jogador: Léo Pelé de black power e olhão; Obina de orelha de abano e janelinha no dente;
  Walter bochechudo com olho de sono; Deyverson de cacho doido e olho torto; Diego Souza de cabeção quadrado e cara séria;
  Cássio de queixo comprido; Felipe Melo de monocelha, gritando; Fred de testa grande e narigão; Gabigol de topete e
  sobrancelha levantada; Hulk de cabecinha num corpo enorme.
- O teste foi a folha `docs/mockups/personagens-varzea.png`: os 10 lado a lado, para ver se dá para reconhecer cada um
  sem ler o nome.
- Problemas no caminho: a cabeça de pera do Walter virou um cogumelo (bochecha larga demais), o topete do Gabigol ficou
  alto demais, a barba do Cássio parecia um capuz e os olhos de bolinha sumiam na pele escura. Tudo ajustado.
- As figurinhas do álbum cortavam o black power e o topete. O retrato agora mede a cabeça de cada um, com cabelo, antes
  de enquadrar.

## 10. O álbum mesclado

- A página é a do B: laranja com listras, figurinhas com raios de sol, escudo amarelo com o OVR, anel de progresso e o
  card aberto com os números do Fred.
- O mundo em volta é o do A: a página está aberta em cima da prancheta de madeira, os estágios são abas de papel saindo
  da folha, e embaixo fica a mesma prancheta de giz da tela de jogo. Assim o álbum parece um objeto de verdade dentro
  do mesmo mundo, em vez de outra tela de outro jogo.

**Lição para o vídeo:** personagem não se diferencia por cor de camisa. Se dá para trocar a cabeça de dois jogadores e
ninguém perceber, eles ainda não têm cara. Vale montar a folha com todos lado a lado antes de pôr no jogo.

## 11. Terceira rodada: menos "tela de app", mais várzea

O Enzo gostou da evolução dos jogadores, mas pediu mais capricho. E apontou o que ainda tinha cara de gerado por IA:
o fundo do álbum e das figurinhas (listras laranja e raios de sol), o campo, a kombi do olheiro, o placar de LED do
cachê e a plaquinha "10 > 12" de jogadores em campo. Também pediu que o álbum abrisse como uma janela por cima do jogo.

A regra desta rodada: cada número da tela tem que ser um objeto que existe num campo de várzea.

- **Cachê:** saiu o LED de estádio. Agora é um placar de madeira pintado de verde, com plaquinhas de metal penduradas
  em prego, uma por dígito, cada uma um pouco torta e com ferrugem.
- **Dinheiro por segundo:** virou a lata da vaquinha, com o valor escrito a caneta numa fita crepe e moeda caindo dentro.
- **Boleiros em campo:** uma tábua com 12 pregos. Cada jogador em campo é um colete pendurado; os pregos vazios mostram
  quantas vagas sobram. Dá para ler o número grande ("10 de 12") ou contar os coletes.
- **Olheiro:** a kombi foi refeita do zero. Saia e blusa, ferrugem perto da roda, calota trocada, "OLHEIRO" pintado à
  mão na lataria, adesivo "FÉ NA BOLA", rede de bolas e corneta de carro de som no teto. O Seu Zé aparece na janela de
  boné e bigode, olhando o campo de binóculo. A próxima bola sai pela porta de correr, e o tempo até ela aparece num
  balão saindo da corneta ("BI-BI!"), com 8 gomos que vão enchendo.
- **Campo:** linha de cal jogada à mão (torta, falhada, com pó em volta), terra rachada nas partes secas, terra mais
  escura onde todo mundo pisa, pegadas de trava, marca de pneu da kombi, mato invadindo as laterais, balde de cal,
  isopor "GELADA", poça refletindo o pôr do sol e a sombra do muro no fim da tarde.
- **Jogadores:** gola em V com friso, escudinho no peito, número centralizado (e não mais espelhado quando o boneco
  vira de lado), friso na manga, meião com duas faixas, chuteira com trava e cadarço, mão com polegar, short com faixa
  lateral, barriga no Walter e poses novas (mão na cintura, braço cruzado, apontando).
- **Álbum:** agora abre por cima do jogo, que fica escurecido e desfocado atrás. É um álbum de capa dura grená com
  cantoneira de metal e fechar num cartão vermelho. A página é papel impresso em duas cores (terracota e azul-marinho,
  um pouco fora de registro, como impressão barata de banca), com o campo riscado de leve no fundo e a lista "coladas 8
  de 10" no lugar do anel. Cada figurinha ganhou um fundo de várzea próprio: muro pintado (Léo), alambrado (Obina),
  tijolo (Walter), pipa no fim de tarde (Deyverson), arquibancada de madeira (Diego), rede do gol (Cássio), muro
  descascado "RAÇA" (Felipe) e varal de camisas (Fred). A figurinha nova é dourada com listras chapadas e um carimbo
  "NOVA" de borracha.

Arquivos: `docs/mockups/escolhida-principal.png`, `escolhida-album.png` e `personagens-varzea.png`. Código novo em
`tools/mockups/main_v3.py` (tela de jogo) e `tools/mockups/dir_final.py` (álbum).

**Lição para o vídeo:** "cara de IA" quase sempre é degradê, brilho e raio de sol sem motivo. O que dá personalidade
é escolher objetos reais do mundo do jogo e deixar eles imperfeitos: prego torto, ferrugem, cal falhada, fita crepe.

## Próximo episódio

Etapa 4: começar a interface de verdade no Godot, com a tela de jogo e o álbum desta terceira rodada.
