# Diário 02: etapa 2, o robô que testa e monta o jogo

Registro do que a IA fez na etapa 2, em ordem, para virar roteiro de vídeo.
Data: 11 de dezembro de 2026.

## 1. O pedido

- Etapa 2 do prompt: um workflow do GitHub Actions que, a cada push na branch `feat/jogo-base`:
  - importa o projeto e roda os testes com o Godot em modo headless (sem tela);
  - exporta uma build Web (HTML5) e publica no GitHub Pages, para jogar no navegador do celular;
  - exporta um APK de debug, para instalar no Android;
  - deixa pronto, mas desligado, um job que gera o AAB de release para a Play Store.
- Regra: tem que ficar verde mesmo com uma cena quase vazia.
- O Enzo também perguntou se dava para testar no celular dele, e se a IA conseguia abrir um túnel da Cloudflare com um link temporário.

## 2. Por que o Actions resolve o tropeço da etapa 1

- Na etapa 1, a rede do ambiente da IA bloqueou o download do Godot.
- O Actions roda num computador do GitHub, que baixa o Godot 4.7.2 e os export templates direto dos releases oficiais.
- Resultado: o primeiro run já mostrou `Godot Engine v4.7.2.stable.official` e `OK: todos os testes passaram`.

## 3. Como o workflow ficou (`.github/workflows/build.yml`)

1. **Testes:** importa o projeto, roda `tests/run_tests.gd`, abre a cena principal por alguns quadros e falha se aparecer erro de script, e roda o validador Python dos dados.
2. **Build Web:** exporta para `build/web/`, sem multithread (o GitHub Pages não manda os cabeçalhos que o modo com threads exige). Confere que os JSON de `data/` entraram no pacote.
3. **APK de debug:** instala o Java 17, aponta o Godot para o Android SDK que já vem no runner, cria uma keystore de debug descartável e exporta o APK (arm64 e armv7). Sobe o APK como artifact.
4. **Pages:** junta a build Web e o APK num site só. O jogo abre na raiz e o APK fica em `/baixar/`. Antes, um passo confere se o Pages está ligado; se não estiver, pula sem deixar o pipeline vermelho.
5. **AAB de release:** desligado. Só roda se existir a variável `HABILITAR_AAB_RELEASE=true` e os secrets da keystore. Usa build com Gradle e target API 36.

Peças auxiliares:
- `.github/actions/setup-godot`: baixa o Godot e os templates uma vez e guarda em cache para os próximos runs.
- `tools/ci/`: scripts de instalação, preparo do Android, testes e a página de download.
- `export_presets.cfg`: as três exportações (Web, Android, Android AAB).

## 4. Decisões

- **APK também no Pages, não só como artifact:** o artifact do Actions exige login no GitHub e vem dentro de um zip, o que é chato no celular. No Pages é um botão de download direto.
- **Pipeline verde antes do Pages existir:** ligar o Pages é uma configuração do repositório, coisa que o dono faz. Até lá, o workflow avisa e pula a publicação.
- **Ícone provisório em SVG:** o primeiro build reclamou que o projeto não tinha ícone. A IA desenhou um à mão em SVG (bola com coroa) para o Android ter algo no lançador.
- **Túnel da Cloudflare:** não compensa. O ambiente da IA é temporário, a rede dele bloqueia downloads de ferramentas e o link morreria junto com a sessão. O GitHub Pages dá um link fixo que se atualiza sozinho a cada push.

## 5. Problemas e como resolveu

- **Erro "No project icon specified" no export:** não quebrava o build, mas aparecia como ERROR no log. Resolvido com o `icon.svg`.
- **Avisos de versão das actions:** o GitHub avisou que `setup-java@v4` e outras actions usam Node 20, que está saindo. Atualizado para `checkout@v5` e `setup-java@v5`.

## 6. O que o Enzo precisa fazer

- Ligar o GitHub Pages: Settings, Pages, Source: GitHub Actions.
- Liberar a branch de trabalho no ambiente do Pages: Settings, Environments, github-pages, e adicionar `feat/jogo-base` nas branches permitidas.

**Lição para o vídeo:** quando o ambiente da IA não deixa instalar algo, a saída é mandar o trabalho para um computador que deixa. O GitHub Actions virou o "PC" do projeto.

## Próximo episódio

Etapa 3: mockups de direção de arte em `docs/mockups/`, quando o Enzo pedir.
