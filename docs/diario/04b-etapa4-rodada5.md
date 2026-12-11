# Diário 04b: etapa 4, rodada de ajustes depois do primeiro teste

Registro do que a IA fez depois que o Enzo jogou o protótipo da Várzea, para virar roteiro de vídeo.
Data: 11 de dezembro de 2026.

## 1. O pedido

- O Enzo jogou uns 5 minutos no celular e voltou com: "ta muito desbalanceado, ta muito fácil". O jogo já começava
  gerando dinheiro e jogador rápido, as melhorias eram baratas e "roubadas", e 20 vagas no campo era demais.
- Junto vieram: a faixa do BAR DO NECO com manchas em cima, o RESENHA FC escuro demais, jogadores sumindo atrás da
  Kombi, a árvore de melhorias pobre, falta de som, uma loja e skins para o futuro.
- Antes de mexer em código, os pontos foram alinhados um a um. Ficou combinado:
  - Campo de **6 a 12** vagas (número dele).
  - Jogador novo vem com **nível sorteado**, e não "evoluiu a Kombi, vem um nível acima".
  - Uma **caixa** no estilo do Cow Evolution, as **bolinhas de poder** e um **efeito de descoberta** de uns 2 segundos.
  - Dá para **dispensar** um boleiro.
  - A árvore de melhorias: "capriche para nn ficar mt blocado e sem personalidade e também coerente, sem vazar textos".
  - Uma mecânica que **não existe no Cow Evolution**, pesquisada no que o público de idle tem curtido.
  - Som fica para a etapa 5 ("isso é mt importante!"). Loja e skins ficam para depois.
- Ele mandou também 8 prints de avaliações do Cow Evolution na loja. O que a IA tirou delas:
  - Anúncio forçado irrita. Anúncio que trava e não dá a recompensa irrita mais.
  - Sorte que não serve para nada, ou que se repete, cansa.
  - O jogo fica raso no meio do caminho.

## 2. Balanceamento com simulador

- Começa com **R$ 0 e um boleiro**. A Kombi chega a cada 11 segundos (tocar nela adianta 0,2 s).
- O custo das melhorias sobe mais rápido do que o efeito delas. Moeda no chão não ganha mais o bônus do toque.
- Para não chutar números, o script `tools/sim/simular_varzea.py` joga a Várzea inteira sozinho, 20 vezes, de dois
  jeitos: um jogador **ativo** (toca, pega moeda, joga racha, compra o que vale mais) e um **parado** (só junta).
- Resultado: o ativo fecha a Várzea em uns **43 minutos**, o parado em uns **53**. A meta do prompt era 45 a 60.

## 3. Caixote, sorte e Peneira

- A Kombi agora solta um **caixote de madeira**. Toca e ele abre com lascas voando. Se ninguém tocar, ele abre sozinho
  depois de um tempo.
- Dentro vem um boleiro de nível 1 na maioria das vezes, mas com **chance de sorte** de vir um ou dois níveis acima. A
  chance aparece em % na árvore ("Agora: 5% de sorte. Próximo: 6%").
- **Garantia:** depois de 12 caixotes sem sorte, o próximo vem melhor com certeza. Isso resolve a reclamação de sorte
  que nunca vem.
- O caixote de sorte tem brilho verde. O de sorte dupla, dourado.
- **Barra da Peneira:** uma plaquinha pendurada no arame do varal. Cada caixote enche um pouco. Cheia, vem o
  **caixote da Peneira**, azul, com um boleiro sorteado entre os que você já descobriu.

## 4. Dispensar um boleiro

- Arrasta o boleiro até a Kombi: ela fica vermelha e aparece "solta pra dispensar". Soltando, o Seu Zé leva ele embora,
  devolve parte do cachê e libera a vaga. Serve para quando o campo trava com níveis que não casam.

## 5. Bolinhas de poder

- De vez em quando um boleiro solta uma bolinha colorida. Tocar pega o poder por alguns segundos:
  - **Cachê em dobro** (amarela)
  - **Kombi turbo** (azul)
  - **Ímã de moedas** (verde): solta moeda bem mais vezes
  - **Junta sozinho** (roxa): os iguais se juntam sem você arrastar
- Os poderes saem de um **saco embaralhado**: os quatro saem antes de repetir e nunca dois iguais seguidos.
- Os poderes ativos aparecem em pílulas no canto, com os segundos que faltam. A bolinha pisca antes de sumir.

## 6. Efeito de descoberta

- Boleiro inédito escurece a tela, acende raios e uma aura atrás dele e dá um zoom com ele comemorando, com a faixa
  vermelha "NOVO BOLEIRO!", o nome e o nível. Dura **2 segundos**, e um toque pula.

## 7. A árvore de melhorias no quadro do Prof.

- A prancheta virou um **quadro-negro** com título a giz, três ramos com cor própria e setas de giz tracejadas ligando
  uma melhoria à de baixo:
  - **Olheiro:** Kombi no talo, Olho clínico, Peneira caprichada, Olheiro esperto
  - **Treino:** Vaquinha gorda, Toque de craque, Massagista, Isotônico
  - **Estrutura:** Mais um prego, Gandula, Roupeiro, Poste aceso
- Cada uma pede a de cima, e algumas pedem mais (Olheiro esperto pede Kombi nível 8 e 5 boleiros descobertos). O que
  está trancado aparece apagado com cadeado de giz.
- Tocar numa melhoria abre o detalhe embaixo: o que faz, o efeito agora e no próximo nível, ou o que falta para
  destrancar, e a placa de preço para comprar.
- **Gandula** recolhe as moedas do chão. **Roupeiro** junta dois iguais sozinho de tempos em tempos. Ele confere o campo
  de verdade a cada vez, para não repetir o bug do Cow Evolution em que a junção automática "esquecia" de funcionar.

## 8. O diferencial: Racha valendo

- A pesquisa sobre o que o público de idle tem gostado apontou eventos curtos de risco e recompensa, troféus que
  ficam para sempre e decisões de verdade no meio do jogo. O Cow Evolution não tem nada disso.
- Depois de uns minutos, um time da rua chama "pro racha" e uma placa aparece no campo. Você arrasta até **3 boleiros**
  para ela, vê a **chance de ganhar em %** e toca **BORA!**.
- O jogo dura 18 segundos com o placar mudando na placa. Ganhou, leva um bom prêmio e um **troféu**, que dá +4% de
  cachê para sempre. Perdeu, leva um consolo. Os boleiros sempre voltam.
- A graça é a decisão: mandar os melhores aumenta a chance, mas eles param de render enquanto jogam.

## 9. Texto e Kombi

- A faixa do BAR DO NECO ficou limpa, sem manchas por cima. O RESENHA FC ficou amarelo e bem legível.
- Boleiro e caixote não param mais atrás da Kombi. Se alguém passar atrás, a Kombi fica meio transparente.

## 10. Anúncios

- Combinado e anotado, ainda sem código: nada de anúncio forçado. Só anúncio opcional com recompensa, e se o anúncio
  falhar a recompensa vem do mesmo jeito.

## 11. Problemas e como resolveu

- **Desenho por baixo da arte:** no Godot, o que um nó desenha fica embaixo dos filhos dele. A barra da Peneira e as
  vagas do racha sumiam atrás da plaquinha. Passaram para um nó filho próprio, desenhado depois.
- **Toque no caixote:** quando um boleiro estava perto, o toque ia para ele. Agora vale o que está mais à frente.
- **Texto encavalado na árvore:** o nome e o preço de uma linha batiam na de baixo. As linhas foram reespaçadas e o
  nível foi para baixo da placa de preço.
- **Dica cortada:** "solta pra dispensar" ficava atrás do balão da Kombi. Subiu e o "toque pra acelerar" some enquanto
  ela aparece.
- **Save antigo:** o jogo mudou demais, então o save da versão anterior recomeça do zero, com um aviso.

## 12. Como foi testado

- Testes headless: custos, requisitos da árvore, sorte e garantia, faixa da Peneira, saco de poderes, chance do racha,
  save e migração.
- Captura automática em 1080x1920 e 1080x2400, com toque de verdade no painel, na Kombi e no caixote, e uma checagem
  de texto vazando (zero). Prints em `docs/prints/etapa4-rodada5/`.

## Próximo episódio

- Etapa 5: som e game juice.
