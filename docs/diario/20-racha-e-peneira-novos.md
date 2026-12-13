# Diário 20: Racha e Peneira novos (13/12)

O Enzo jogou a versão das etapas e não gostou do racha nem da Peneira: "parece jogabilidade de IA". Pediu o racha "igual ao Score! Hero" e manteve o merge como base do jogo, com o racha e a Peneira como o motivo de voltar.

## O racha: lance desenhado com o dedo
- Câmera atrás do seu jogador, com o gol lá em cima. Você desenha da bola até onde quer.
- O traço decide o que acontece:
  - Terminou no pé de um parceiro: passe. Traço rápido vira passe por cima.
  - Terminou na boca do gol: chute, e a bola segue a curva que você desenhou.
  - Terminou no campo vazio: você leva a bola no pé.
- Zagueiros correm para o ponto do caminho mais perto deles e cortam se a bola passar baixa. Bola por cima da cabeça conta chapéu.
- O goleiro espera um pouco, lê o chute e mergulha. Chute com curva ou alto engana mais.
- Estrelas: gol, objetivo do lance e gol bonito (dois estilos no mesmo lance: curva, ângulo, cobertura, chapéu, drible).
- 5 lances da várzea e o Desafio do dia, sorteado pela data (todo mundo pega o mesmo no mesmo dia).
- Cada estrela nova dá figurinhas e todo gol paga um cachê do tamanho do campo. O campo continua rendendo enquanto você joga.

## A Peneira: chutes no pneu
- O caixote da Peneira (e o moleque da Peneira no meio-fio) agora levam para o campo do olheiro.
- 5 bolas com um pneu pendurado no gol: livre, com marcação, no ângulo, falta com barreira e a última com dois marcando.
- Gol vale 1, dentro do pneu mais 2, curva, ângulo ou cobertura mais 1. Com 4 pontos vem um bom de bola, com 10 um craque.
- No fim, a prancheta do olheiro mostra o ponto de cada bola, um por um.

## Game feel
- Câmera lenta e zoom de leve quando a bola chega no gol, tela tremendo, vibração, confete, rede balançando, pneu balançando.
- Toda a arte ainda é provisória, desenhada no código. A final vem do GPT Image (prompts no doc do jogo novo).

## Consertos de texto
- Acentos em cima de letra maiúscula (VÁRZEA) cortavam na fonte Luckiest. Agora o rótulo ganha uma margem em cima.
- Um rótulo que encolhia a fonte para caber não se redesenhava, então o texto vazava. Agora redesenha.

## Para testar
- Racha direto: https://utrazin.github.io/play-store-game/?lance
- Peneira direto (só teste, não dá jogador): https://utrazin.github.io/play-store-game/?peneira
