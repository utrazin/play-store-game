# Episódio 7: o jogo recomeça (etapa 1 do plano novo)

O Enzo pediu para refazer o jogo inteiro, com Cow Evolution e Cookie Clicker como referência. O plano novo
ficou num documento de game design, com 15 etapas. Esta é a primeira: a base em cima da qual o resto vai ser
construído.

## 1. Quatro mundos até o Rei

Antes eram 3 estágios de 10 níveis. Agora são 4 mundos, e cada um termina num craque que marca época:

| Mundo | Níveis | Quem fecha |
| --- | --- | --- |
| Várzea | 1 a 7 | o Pitbull |
| Estádio brasileiro | 8 a 15 | o Kafu |
| Noite europeia | 16 a 23 | o Ronaldo Fenomenal |
| Final da Copa | 24 a 30 | o Rei |

A Várzea ficou mais curta de propósito: o primeiro mundo é para ensinar e viciar, não para cansar.

## 2. A Kombi só desce na Várzea

No mundo de cima ninguém aparece do nada. Quem chega no Estádio chegou porque subiu. Tocar na Kombi lá em cima
mostra o aviso "A Kombi do Seu Zé só desce na Várzea. Aqui só chega quem sobe!".

## 3. Subir de novo não tira você da tela

A primeira subida para um mundo continua sendo uma festa com a escolha do clube. Da segunda em diante, quem sobe
vai direto para o campo do mundo de cima, e você fica onde está. Se o campo de lá estiver cheio, ele espera no
vestiário e entra em campo assim que abrir uma vaga.

## 4. Save novo

A versão de hoje "é como se não tivesse existido": o save passou para a versão 4 e qualquer save antigo
recomeça do zero.

## 5. A economia é conferida pelo robô

A simulação dos 4 mundos (`tools/sim/simular_mundos.py`) lê os números de `data/economia.json` e roda no CI a
cada envio. Se a Várzea ficar curta ou longa demais, ou o Pelé chegar cedo ou tarde demais, o build falha.

| Marco | Jogando ativo | Casual (3 sessões por dia) |
| --- | --- | --- |
| Fim da Várzea | 9 min | |
| Primeiro do Estádio | 14 min | 4,5 h |
| Fim da Noite europeia | 4 dias | |
| Pelé | 5 dias | 8,6 dias |

## 6. Também entrou

- O pacote da etapa 7 que tinha ficado pela metade: painel de testes (MODO TESTE), checagem de texto vazando
  da tela na captura e ajustes nas telas de aviso, confirmar, melhorias e subida.
- O cachê de cada nível agora é 2,6 vezes o anterior, e a Kombi chega a cada 10 segundos no começo.

## Próximo episódio

- Guia de estilo do jogo novo e o campo com o meio-fio no lugar do caixote.
