# Etapa 7 do plano novo: a Peneira de embaixadinha

O skill check do cronômetro saiu. A Peneira agora é embaixadinha no terrão, com o Seu Zé contando em voz alta.

## Como funciona

- O moleque que desceu da Kombi faz embaixadinha na frente do muro pichado "PENEIRA DO ZÉ".
- A bola cai e um anel fecha em volta dela. Tocar quando o anel encosta na bola é **perfeito** (anel verde), perto disso é **ok** (anel amarelo), fora disso a bola cai.
- A primeira bola cai devagar e a janela é larga (0,2 s para cada lado). A cada 5 toques a bola cai 7% mais rápido e a janela fica 14% menor, até um piso.
- Toque logo que a bola começa a cair é ignorado: é dedo escorregando, não erro.
- A cada 10 toques vem um truque com gesto próprio, anunciado embaixo: **letra** (toca e arrasta pra cima) no 10º, 30º... e **carretilha** (dois toques rápidos) no 20º, 40º... Truque feito vale 3. Se o gesto não sai, o toque vale 1 e a bola segue: o truque é bônus, nunca castigo.
- O Seu Zé conta "UM! DOIS! TRÊS!" num balão e o placar grande pula a cada toque.
- Em cima fica a plaquinha com os três prêmios e quem você leva em cada um: até 9 o moleque normal, 10 ou mais um **bom de bola**, 25 ou mais um **craque** (2 níveis abaixo do seu melhor da Várzea). A faixa atual fica marcada com marca-texto.
- No fim aparece o resultado: quantas embaixadinhas, o recorde, quem o Seu Zé leva e o que faltava para o próximo prêmio. Botões: **Levar**, **De novo** (10 figurinhas, fica com a melhor tentativa) e **Vídeo** (só layout, "em breve").

## Contas

- `scripts/logica/embaixadinha.gd`: regras puras (queda, janela, julgar, anel, truques e prêmio), testadas no CI.
- O prêmio nunca é o seu melhor nem passa dele, e nunca fica abaixo do moleque que a Kombi traria. No começo do jogo (só nível 1 e 2) a Peneira traz nível 1.
- A melhoria "Cronômetro calmo" virou **Bola murchinha**: cada nível deixa a janela 8% maior e a bola 7% mais lenta.

## Ligado ao resto

- Estatística: `embaixadinha` soma todos os toques e `embaixadinha_recorde` guarda a melhor sequência.
- Missão nova "Faça 15/25/40 embaixadinhas" (só aparece depois da primeira Peneira).
- Conquistas novas: "Pé calibrado" (25 seguidas) e o segredo "Bola grudada no pé" (50 seguidas).
- Tutorial novo de duas páginas na primeira Peneira.

## Decisões que tomei

- Truque perdido não derruba a bola. Assim a primeira Peneira é divertida mesmo para quem não pegou o gesto.
- "De novo" guarda a melhor das tentativas, nunca a última.
- O ícone da Bola murchinha ainda é o desenho do cronômetro; troca junto com o guia de estilo.
