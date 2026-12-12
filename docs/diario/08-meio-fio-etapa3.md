# Episódio 8: sai o caixote, entra o meio-fio (etapa 3)

O boleiro não sai mais de caixote. Agora a Kombi do Seu Zé encosta, buzina e desce um moleque, que vai
sentar no meio-fio do lado da Kombi e espera a vez dele.

## Como funciona

- A cada 10 segundos (menos com a melhoria Kombi no talo) desce um moleque. Tocar na Kombi adianta.
- Ele anda da porta da Kombi até o meio-fio e fica lá balançando, com o nível escrito a giz na guia.
- Tocar no moleque faz ele levantar e entrar correndo em campo.
- O meio-fio tem 4 lugares no começo (vai até 12 com melhoria, na etapa das melhorias). O contador fica
  pintado na ponta da guia, e fica vermelho quando lota.
- Meio-fio lotado: a Kombi para de descer gente e o Seu Zé avisa "Meio-fio lotado! Toca na molecada pra
  entrar em campo". Nunca trava em silêncio.
- Campo cheio: o moleque balança a cabeça e não entra, e o aviso pede para juntar dois iguais.
- Peneira: a cada 30 moleques desce um com aro azul e a placa PENEIRA. Tocar nele abre o teste do Seu Zé, e o
  nível que você tirar no teste é o nível com que ele entra em campo.
- Moleque de sorte (nível acima do normal) chega com uma estrelinha dourada piscando.
- Com o jogo fechado a Kombi continua descendo moleque até lotar o meio-fio. Quando você volta, tem uma turma
  esperando para entrar.
- O campo agora tem 10 vagas no começo (até 16 com Mais um prego).
- Porteiro: o mecanismo já está pronto (manda o primeiro da fila entrar sozinho quando abre vaga). A melhoria
  que liga ele entra na etapa das melhorias.

## Como foi testado

- Testes novos: o save guarda o meio-fio, começa com 4 lugares e 10 vagas, em 5 segundos fora ninguém chega,
  em uma hora fora o meio-fio lota e para, e quem chega fora é sempre da Várzea.
- Captura: um toque de verdade num moleque do meio-fio põe ele em campo, e meio-fio lotado trava a Kombi
  (print `16b_meio_fio_lotado`).
- Não testado: a sensação na mão, num celular de verdade.

## Próximo episódio

- Topo da tela: cachê, Figurinhas, formato dos números e a barra da Peneira.
