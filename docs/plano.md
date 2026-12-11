# Plano de implementação: Da Pelada ao Rei

Idle merge de futebol em Godot 4, do Léo Pelé (tier 1) ao Pelé (tier 30), em 3 estágios. Este plano segue a seção 11 do prompt.

## Decisões técnicas

- **Engine:** Godot **4.7.2 estável** (a 4.8 ainda está em release candidate em dezembro de 2026). GDScript tipado.
- **Renderer:** Compatibility (OpenGL). É o único que exporta para Web e é o mais leve em celular intermediário. Se depois quisermos o renderer Mobile no Android, dá para trocar só para a exportação Android.
- **Tela:** retrato, 1080x1920 de referência, `stretch_mode = canvas_items` com `aspect = expand` para caber em telas mais altas.
- **Android:** target API **36** (exigência da Google Play para apps novos e atualizações desde 31/08/2026). AAB de release via GitHub Secrets, job desligado até a etapa 9.
- **Dados fora do código:** tudo em `data/*.json` (`players.json`, `stages.json`, `balance.json`, `config.json`, depois `upgrades.json` e `achievements.json`). O autoload `GameData` carrega.
- **Nomes:** `USAR_NOMES_REAIS` em `data/config.json`. Fica `true` para teste interno; para a loja vira `false` e o jogo usa os nomes de paródia. Nada de fotos, escudos, nomes de estádio ou hino real.

## Estrutura

```
project.godot
data/      jogadores, estágios, balanceamento, config, pesos do índice
scenes/    main.tscn (provisória) e depois campo, álbum, upgrades, estágios, config
scripts/   autoload/ (GameData, Save, Economia, Audio, Eventos) e scripts das cenas
art/       shaders e SVG gerados por código
audio/     music/ (loops placeholder, troca depois) e sfx/ (wav sintetizados)
tests/     run_tests.gd (headless, roda no Actions)
tools/     calc_indice.py, validar_dados.py e depois a simulação de balanceamento
docs/      plano.md, jogadores.md, mockups/
```

## Arquitetura do jogo (etapas 4 a 7)

- **Autoloads:** `GameData` (dados), `Save` (save local a cada 10 s, ao pausar e ao sair, com versão e migração), `Economia` (moedas, produção por segundo, ganhos offline com limite de horas), `Audio` (barramentos Música, SFX, Torcida), `Eventos` (sinais globais: fusão, descoberta, compra).
- **Campo:** um `Node2D` por estágio com os jogadores como cenas `Jogador` desenhadas com Polygon2D/Line2D (cabeçudos, contorno grosso, paleta de `players.json`). IA simples de vagar, embaixadinha, passe e comemoração.
- **Merge:** arrastar com squash & stretch; ao soltar sobre um igual, os dois viram o próximo tier. Fundir os dois do topo libera o próximo estágio. Cada estágio continua produzindo.
- **Camada Cookie Clicker:** upgrades com custo 1,15x por nível, Bola de Ouro rolando com efeito sorteado, conquistas com bônus pequeno, prestígio (Nova Temporada) com a arquitetura pronta.
- **Interface procedural:** prancheta tática, placas de beira de campo, cartões amarelo e vermelho, placar eletrônico. Sem PNG genérico.
- **Simulação:** `tools/` ganha um script headless que simula jogador ativo e casual e imprime o tempo até cada tier, para bater o ritmo alvo (estágio 1 em 45 a 60 min, Pelé em 7 a 10 dias).

## Ordem de execução

1. Plano, estrutura, tabela dos 30 em `docs/jogadores.md`. Feito.
2. GitHub Actions: build Web no GitHub Pages e APK de debug a cada push na branch; job de AAB preparado e desligado. É aqui que o Godot headless roda os testes. Feito (`.github/workflows/build.yml`).
3. Mockups (2 ou 3) da tela principal e do álbum em `docs/mockups/`. Feito.
4. Protótipo jogável do estágio 1. Feito (aguardando o Enzo testar).
5. Game juice completo no estágio 1.
6. Álbum, configurações, conquistas, offline, Bola de Ouro.
7. Estágios 2 e 3, transições e tela final do Pelé.
8. Simulação de balanceamento e ajuste fino.
9. Job de AAB de release e checklist de publicação.

## O que ficou pendente na etapa 1

- **Godot headless neste ambiente:** não deu para baixar. A rede desta sessão bloqueia os downloads de release do GitHub. A validação de importação e os testes headless passam a rodar no GitHub Actions (etapa 2), que baixa o Godot 4.7.2 e os export templates dos releases oficiais. Enquanto isso, `python3 tools/validar_dados.py` faz as mesmas checagens dos dados.

## Etapa 2

- O workflow instala o Godot 4.7.2 headless no runner, roda importação, testes e a cena principal, exporta Web e APK de debug e publica os dois no GitHub Pages.
- Falta da parte do Enzo: ligar o Pages (Source: GitHub Actions) e liberar a branch `feat/jogo-base` no ambiente `github-pages`.

## Etapa 3

- Três direções de arte, a escolhida (A com o álbum do B) e mais duas rodadas de ajustes. Mockups em `docs/mockups/`.
- Mudança em relação ao plano original: a arte do jogo não é Polygon2D desenhado no Godot. As peças são geradas por
  código Python, com o mesmo desenho dos mockups, e salvas como PNG em `art/varzea/` (`tools/arte/gerar_arte.py`).

## Etapa 4

- Protótipo jogável da Várzea: Kombi do olheiro, arrastar e juntar, produção, moedas no chão, toque, 5 upgrades
  (`data/upgrades.json`), save com versão e migração, ganho offline. Prints em `docs/prints/etapa4/`.
- Autoloads: `GameData` (dados e arte) e `Estado` (cachê, upgrades, campo e save). As contas ficam em
  `scripts/logica/economia.gd`, sem depender de cena, e são testadas no headless.
- Diário: `docs/diario/04-etapa4.md`.

### Etapa 4, rodada de ajustes

- Rebalanceada depois do primeiro teste do Enzo: começa com R$ 0 e um boleiro, campo de 6 a 12, Kombi a cada 11 s.
  `tools/sim/simular_varzea.py` simula jogador ativo e parado (Várzea em ~43 e ~53 min).
- Novidades: caixote com sorte em % e garantia, barra da Peneira, dispensar na Kombi, bolinhas de poder (saco
  embaralhado), efeito de descoberta de 2 s, árvore de 12 melhorias em 3 ramos e o Racha valendo (troféus).
- Save passou para a versão 2. O save da versão 1 recomeça do zero.
- Anúncios: só opcionais com recompensa, que é dada mesmo se o anúncio falhar. Ainda sem código.
- Prints em `docs/prints/etapa4-rodada5/`. Diário: `docs/diario/04b-etapa4-rodada5.md`.
