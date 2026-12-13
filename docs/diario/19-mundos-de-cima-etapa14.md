# Diário 19: Mundos de cima, Cerimônia do Rei e Temporada nova (etapa 14)

## O que mudou
- Noite europeia e Final da Copa abertas. Cada uma tem fundo, céu, Kombi, placar e placas próprios (arte por código, como combinado até alinharmos a arte final).
- Os 10 craques de cima (do goleiro de preto ao Rei) ganharam todas as poses do campo e do racha.
- Peneira de cada mundo, no mesmo esquema da janela que aperta da embaixadinha:
  - Estádio: desafio do travessão (truques: de calcanhar, de trivela).
  - Noite europeia: falta na barreira, com goleiro e barreira pulando (folha seca, na gaveta).
  - Copa: pênalti decisivo (cavadinha, paradinha).
  - Cada um tem o seu "como funciona" na primeira vez.
- Como lá em cima a Kombi não desce, a barra da Peneira enche com as junções feitas no próprio mundo (25 junções; o Olheiro de confiança diminui igual à Várzea). Ela só começa a contar quando você já tem alguém 2 níveis acima de quem chega. Quando enche, cai um caixote da Peneira no campo.
- O prêmio da Peneira de cima fica sempre pelo menos 1 nível abaixo do seu melhor naquele mundo, para nunca pular etapas.
- Cerimônia do Rei: quando o Rei chega ao campo, depois da tela de descoberta, abre a festa dourada com o resumo da temporada (tempo de jogo, junções, troféus, recorde da Peneira).
- Temporada nova (pede dois toques, porque não tem volta):
  - Fica com você: figurinhas, skins, Almanaque, conquistas, troféus, seu clube e os recordes.
  - Recomeça: os quatro campos, o cachê, as melhorias, o Entrosamento e as contratações.
  - Ganha: +50% de cachê para sempre a cada temporada nova.
  - Redescobrir um craque na temporada nova não paga figurinha de novo.
- Quem escolhe "ficar nesta temporada" acha a Temporada nova depois no Mapa, num botão dourado ao lado do VOLTAR.

## Economia
- O preço da loja no terceiro mundo subiu de 1,35 para 1,4 por nível.
- Simulação (tools/sim/simular_mundos.py): o Rei chega em 8 dias para quem joga ativo (alvo: 7 a 9) e em cerca de 10 dias e meio para quem joga casual (alvo: 12 a 16, então ficou um pouco rápido).
- A economia é muito sensível nesse ponto: 1,41 já leva o ativo para 10 dias e 1,45 faz o Rei nunca chegar. Por isso fiquei no 1,4. O ajuste fino do casual fica para o teste com gente de verdade.

## Ferramentas
- tools/arte/svg_pil.py: um rasterizador de SVG em Python (Pillow + numpy). O gerar_arte.py usa o resvg quando ele está instalado e cai nesse aqui quando não está. Ficou praticamente igual ao resvg nas comparações (mesmos desenhos, diferença de 1 ou 2 pixels nas bordas).

## O que falta
- A arte final dos mundos de cima e dos craques (alinhar com o Enzo).
- O tempo do jogador casual até o Rei ficou um pouco abaixo do alvo.
