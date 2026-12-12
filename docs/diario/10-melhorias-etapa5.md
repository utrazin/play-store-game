# Episódio 10: as melhorias em camadas, o Contratar e o Mapa (etapa 5)

## A árvore virou quatro camadas

A prancheta de giz continua 4 por 4, mas agora cada coluna é uma camada do plano novo:

- **Várzea:** Kombi no talo (os degraus de 10 s até 3 s, os mais rápidos só abrem quando você chega em
  outro mundo), Meio-fio maior, Mais um prego (vaga no campo) e Olho clínico.
- **Cachê:** Vaquinha gorda e Toque de craque sem teto (sempre dá para gastar), Gandula e Massagista.
- **Mundos:** Fama do bairro (moleque já desce da Kombi num nível mais alto), Capitão (o ímã),
  Porteiro (quem sobe espera na porta em vez de sumir) e Caseiro do campo (mais horas fora rendendo).
- **Treinos:** os quatro treinos do racha continuam iguais.

Cada bolinha pede a de cima, então a seta de giz diz a verdade. Saíram o Olheiro de confiança, o
Isotônico e o Poste. A Peneira volta reformada na etapa 7.

## Comprar de 10 em 10 ou no Máx

Embaixo da placa de preço tem "x1, x10, Máx" em giz. O Máx compra tudo o que o dinheiro paga de uma vez.
A Vaquinha e o Toque mostram "nível N, sem teto".

## Entrosamento e Festa da subida

- Cada nível tem seu Entrosamento: na 10ª, 25ª, 50ª, 100ª e 200ª junção daquele nível, o cachê dele
  dobra. Aparece um "Entrosou!" em cima da fusão.
- Ao chegar num mundo novo, o cachê de tudo fica x4 para sempre ("Cachê x4!" depois da tela da subida).

## A barra de baixo com 5 botões

Melhorias, Contratar, Mapa, Racha e Vestiário. Álbum e Ajustes viraram dois botões redondos na lateral
até a etapa dos menus. O Racha mostra quanto falta para o próximo convite.

## Contratar

Cartões com os boleiros do mundo em que você está. Dá para contratar do primeiro nível do mundo até 3
abaixo do melhor que você já tem lá; cada contratado encarece o próximo. A loja da Várzea só abre depois
da primeira subida. O "Contratação grátis com vídeo" está só no layout, como combinado.

## Mapa

A tela de estágios virou um mapa de baixo para cima: Várzea embaixo, Final da Copa em cima, um caminho
de giz tracejado entre os cartões, um aviãozinho entre o Estádio e a Noite europeia e a taça no topo.

## Decisões que tomei sozinho (para o Enzo conferir)

- Mantive a prancheta 4 por 4 em vez da lista com abas do plano, porque ela já estava bonita e cabe as
  quatro camadas.
- Os grupos por mundo (Bilheteria e companhia) ficaram para a etapa 14.
- Vestiário abre o editor de time que já existia, até a etapa das skins.
- Os ícones novos (meio-fio, fama, porteiro, capitão, caseiro) foram desenhados por código no mesmo
  traço de giz.

## Como foi testado

- Testes: preço por degrau, Kombi para no último degrau, efeito de tabela, Vaquinha sem teto, lote e
  Máx, Entrosamento dobrando por marco, contratado encarecendo o próximo, save guardando junções e
  contratados, loja da Várzea fechada antes do nível 8.
- tools/validar_dados.py agora confere se upgrades.json e balance.json batem com economia.json.
- Simulação dos mundos: ativo chega no Pelé em 5 dias, casual em 8,6.
- Prints novos na captura: árvore trancada, compra no Máx, contratar, contratado, mapa.
