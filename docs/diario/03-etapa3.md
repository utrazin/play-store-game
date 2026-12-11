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

## Próximo episódio

Etapa 4: começar a interface de verdade no Godot, na direção escolhida pelo Enzo.
