# Escada dos 30 jogadores

Gerado por `tools/calc_indice.py` a partir de `data/players.json` e `data/indice_pesos.json`.
Pesquisa feita em dezembro de 2026; números de carreira podem ter mudado para quem ainda joga.

## Como o índice funciona

O ICJ (índice comparável do jogador) soma pontos de três blocos:

- **Volume:** 0.1 ponto por gol (clube + seleção), 0.2 por jogo pela seleção principal e 0.3 por gol pela seleção.
- **Títulos:** Copa do Mundo vale mais que tudo, depois Champions, Copa América/Euro, Libertadores, ligas nacionais e assim por diante.
- **Prêmios:** Bola de Ouro, Melhor do Mundo FIFA, melhor jogador de Copa, FIFPro, Bola de Ouro da Placar, artilharias etc.

A tabela de pesos completa está em `data/indice_pesos.json`. Gols e jogos de clube vêm da caixa de informações da Wikipedia,
que em geral conta só jogos de liga, então servem para comparar ordem de grandeza e não como total oficial.
Bolas de Ouro retroativas da France Football (para quem não podia concorrer por não ser europeu) valem um pouco menos que as reais.

Cada estágio tem uma faixa de OVR (Várzea 60 a 79, Estádio 80 a 89, Noite europeia 90 a 98). Dentro da faixa o OVR segue
o índice em escala logarítmica e sempre sobe pelo menos 1 de um tier para o próximo. Pelé é 99 por regra.

A coluna **Índice sugere** mostra onde o jogador ficaria se a ordem dentro do estágio seguisse só o índice
("=" quando não muda). A ordem do jogo continua a da proposta original até ser aprovada; para adotar a sugestão,
rode `python3 tools/calc_indice.py --aplicar`.

## Estágio 1: Várzea

| Tier | Índice sugere | Jogador | Posição | País | Gols | Seleção (J/G) | Principais títulos | Principais prêmios | ICJ | OVR | Fontes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | = | **Léo Pelé** | Zagueiro / lateral-esquerdo | Brasil | 6 | 0/0 | Campeonato Paulista 2021 (São Paulo) | - | 1.6 | 60 | [1](https://en.wikipedia.org/wiki/L%C3%A9o_Pel%C3%A9) [2](https://www.netvasco.com.br/n/305265/apelidos-e-comparacoes-com-pele-impactaram-carreiras-no-brasil-e-no-exterior-zagueiro-vascaino-leo-e-um-dos-exemplos) |
| 2 | **4** | **Obina** | Centroavante | Brasil | 110 | 0/0 | Brasileirão 2009; Copa do Brasil 2006; 4 estaduais (Baiano 2004, Carioca 2007, 2008, 2009) | Artilheiro do Vitória no Brasileirão 2004 (19 gols) | 21.0 | 62 | [1](https://en.wikipedia.org/wiki/Obina) |
| 3 | = | **Walter** | Centroavante | Brasil | 97 | 0/0 | A fonte não lista os títulos | Artilheiro do Sul-Americano Sub-20 2009 (5 gols) | 10.7 | 64 | [1](https://en.wikipedia.org/wiki/Walter_Henrique_da_Silva) |
| 4 | **5** | **Deyverson** | Atacante | Brasil | 122 | 0/0 | Libertadores 2021; Brasileirão 2018; 4 estaduais | Melhor em campo na final da Libertadores 2021 | 29.2 | 66 | [1](https://en.wikipedia.org/wiki/Deyverson) |
| 5 | **2** | **Souza** | Centroavante | Brasil | n/d | 0/0 | Copa do Brasil 2009; 5 estaduais (Goiano 2006, Carioca 2007, 2008, Paulista 2009, Baiano 2012) | Artilheiro do Brasileirão 2006 (17 gols) | 10.0 | 68 | [1](https://en.wikipedia.org/wiki/Rodrigo_de_Souza_Cardoso) [2](https://www.lance.com.br/lancepedia/por-onde-anda-souza-caveirao-flamengo-vasco-corinthians.html) |
| 6 | **7** | **Jô** | Centroavante | Brasil | 165 | 20/5 | Copa das Confederações 2013; Libertadores 2013; Brasileirão 2017; Copa do Brasil 2014 | Bola de Ouro 2017; Craque e artilheiro do Brasileirão 2017; Artilheiro da Libertadores 2013 | 67.5 | 71 | [1](https://en.wikipedia.org/wiki/J%C3%B4) |
| 7 | **6** | **Diego Souza** | Meia-atacante | Brasil | 257 | 7/2 | Copa do Brasil 2011; 5 Gaúchos (2007, 2020 a 2023) | Artilheiro do Brasileirão 2016 (dividido); Maior artilheiro do futebol brasileiro em 2020 (28 gols) | 38.7 | 73 | [1](https://en.wikipedia.org/wiki/Diego_de_Souza_Andrade) |
| 8 | **9** | **Fred** | Centroavante | Brasil | 334 | 39/18 | Copa América 2007; Copa das Confederações 2013; 3 Ligue 1; 2 Brasileirões | Craque do Brasileirão 2012; Artilheiro do Brasileirão 2012, 2014, 2016; Bola de Prata 2011, 2012 | 104.6 | 75 | [1](https://en.wikipedia.org/wiki/Fred_(footballer,_born_1983)) |
| 9 | **8** | **Gabigol** | Centroavante | Brasil | 205 | 18/5 | Ouro olímpico 2016; 2 Libertadores (2019, 2022); 2 Brasileirões; 2 Copas do Brasil | Rei da América 2019; Bola de Ouro 2019; Artilheiro do Brasileirão 2018, 2019 | 94.6 | 77 | [1](https://en.wikipedia.org/wiki/Gabriel_Barbosa) |
| 10 | = | **Hulk** | Atacante | Brasil | 354 | 49/11 | Copa das Confederações 2013; Liga Europa 2010-11; 4 Ligas portuguesas; 1 Liga russa | Bola de Ouro e Craque do Brasileirão 2021; Artilheiro de 4 ligas (J2, Portugal, Rússia, Brasil) | 109.0 | 79 | [1](https://en.wikipedia.org/wiki/Hulk_(footballer)) |

## Estágio 2: Estádio brasileiro

| Tier | Índice sugere | Jogador | Posição | País | Gols | Seleção (J/G) | Principais títulos | Principais prêmios | ICJ | OVR | Fontes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 11 | **12** | **Edmundo** | Atacante | Brasil | 186 | 37/9 | Copa América 1997; 3 Brasileirões (1993, 1994, 1997); 3 estaduais | Bola de Ouro 1997; Artilheiro do Brasileirão 1997; Bola de Prata 1993, 1997 | 68.7 | 80 | [1](https://en.wikipedia.org/wiki/Edmundo_(footballer)) |
| 12 | **11** | **Marcelinho Carioca** | Meia | Brasil | 230 | 4/2 | Mundial de Clubes 2000; 3 Brasileirões; Copa do Brasil 1995; 7 estaduais | Bola de Ouro 1999; Bola de Prata 1994, 1999, 2003; Seleção sul-americana 1998 | 59.9 | 81 | [1](https://en.wikipedia.org/wiki/Marcelinho_Carioca) |
| 13 | = | **Adriano Imperador** | Centroavante | Brasil | 160 | 48/27 | Copa América 2004; Copa das Confederações 2005; 3 Serie A italianas; 2 Brasileirões | Melhor jogador e artilheiro da Copa América 2004; Melhor jogador e artilheiro da Confederações 2005; Top 10 da Bola de Ouro 2004, 2005 | 106.2 | 82 | [1](https://en.wikipedia.org/wiki/Adriano_(footballer,_born_February_1982)) |
| 14 | **17** | **Roberto Carlos** | Lateral-esquerdo | Brasil | 81 | 125/10 | Copa do Mundo 2002; 3 Champions; 2 Copas América; Copa das Confederações 1997 | Vice da Bola de Ouro 2002; Vice do Melhor do Mundo FIFA 1997; Seleção da Copa 1998, 2002 | 174.1 | 83 | [1](https://en.wikipedia.org/wiki/Roberto_Carlos) |
| 15 | = | **Cafu** | Lateral-direito | Brasil | 49 | 142/5 | 2 Copas do Mundo (1994, 2002); 2 Libertadores; Champions 2007; 2 Copas América | Melhor jogador sul-americano 1994; FIFPro World XI 2005; Seleção da Copa 2002 | 171.8 | 84 | [1](https://en.wikipedia.org/wiki/Cafu) |
| 16 | **19** | **Rivaldo** | Meia-atacante | Brasil | 334 | 74/35 | Copa do Mundo 2002; Champions 2003; Copa América 1999; Copa das Confederações 1997 | Bola de Ouro 1999; Melhor do Mundo FIFA 1999; Melhor jogador e artilheiro da Copa América 1999 | 194.7 | 85 | [1](https://en.wikipedia.org/wiki/Rivaldo) |
| 17 | **20** | **Romário** | Centroavante | Brasil | 597 | 70/55 | Copa do Mundo 1994; 2 Copas América; Copa das Confederações 1997; 3 Eredivisies | Melhor do Mundo FIFA 1994; Melhor jogador da Copa de 1994; Bola de Ouro 1994 retroativa (France Football) | 222.2 | 86 | [1](https://en.wikipedia.org/wiki/Rom%C3%A1rio) [2](https://trivela.com.br/america-do-sul/e-se-os-sul-americanos-concorressem-a-bola-de-ouro-no-inicio-france-football-revisou-premio-e-mudou-12-vencedores/) |
| 18 | **14** | **Kaká** | Meia-atacante | Brasil | 178 | 92/29 | Copa do Mundo 2002; Champions 2007; Mundial de Clubes 2007; 2 Copas das Confederações | Bola de Ouro 2007; Melhor do Mundo FIFA 2007; 3 FIFPro World XI | 157.9 | 87 | [1](https://en.wikipedia.org/wiki/Kak%C3%A1) |
| 19 | **18** | **Ronaldinho Gaúcho** | Meia-atacante / ponta | Brasil | 238 | 97/33 | Copa do Mundo 2002; Champions 2006; Libertadores 2013; Copa América 1999 | Bola de Ouro 2005; 2 vezes Melhor do Mundo FIFA; 3 FIFPro World XI | 188.1 | 88 | [1](https://en.wikipedia.org/wiki/Ronaldinho) |
| 20 | **16** | **Zico** | Meia-atacante | Brasil | 479 | 71/48 | Libertadores 1981; Intercontinental 1981; 3 Brasileirões; 7 Cariocas | 3 vezes melhor jogador sul-americano; Melhor jogador do mundo pela World Soccer 1983; Seleção da Copa 1982 | 172.0 | 89 | [1](https://en.wikipedia.org/wiki/Zico_(footballer,_born_1953)) |

## Estágio 3: Noite europeia

| Tier | Índice sugere | Jogador | Posição | País | Gols | Seleção (J/G) | Principais títulos | Principais prêmios | ICJ | OVR | Fontes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 21 | **24** | **Iniesta** | Meio-campista | Espanha | 79 | 131/13 | Copa do Mundo 2010; 2 Euros; 4 Champions; 3 Mundiais de Clubes | Vice da Bola de Ouro 2010; Melhor jogador da Europa 2012; Melhor jogador da Euro 2012 | 228.0 | 90 | [1](https://en.wikipedia.org/wiki/Andr%C3%A9s_Iniesta) |
| 22 | **26** | **Modrić** | Meio-campista | Croácia | 113 | 208/30 | 6 Champions; 5 Mundiais de Clubes; 4 La Ligas; Vice da Copa 2018 e 3º em 2022 | Bola de Ouro 2018; The Best FIFA 2018; Melhor jogador da Copa 2018 | 235.9 | 91 | [1](https://en.wikipedia.org/wiki/Luka_Modri%C4%87) |
| 23 | **21** | **Zidane** | Meia-atacante | França | 126 | 108/31 | Copa do Mundo 1998; Euro 2000; Champions 2002; 2 Intercontinentais | Bola de Ouro 1998; 3 vezes Melhor do Mundo FIFA; Melhor jogador da Copa 2006 | 186.5 | 92 | [1](https://en.wikipedia.org/wiki/Zinedine_Zidane) |
| 24 | **23** | **Beckenbauer** | Líbero | Alemanha | 93 | 103/14 | Copa do Mundo 1974; Euro 1972; 3 Copas dos Campeões; Recopa Europeia 1967 | 2 Bolas de Ouro (1972, 1976); Pódio da Bola de Ouro 1966, 1974, 1975; Seleção da Copa 1966, 1970, 1974 | 218.1 | 93 | [1](https://en.wikipedia.org/wiki/Franz_Beckenbauer) |
| 25 | = | **Cruyff** | Atacante / meia | Holanda | 327 | 48/33 | 3 Copas dos Campeões; Intercontinental 1972; 10 ligas (9 Eredivisies e La Liga 1974); Vice da Copa 1974 | 3 Bolas de Ouro (1971, 1973, 1974); Melhor jogador da Copa 1974; 5 vezes melhor jogador holandês | 229.2 | 94 | [1](https://en.wikipedia.org/wiki/Johan_Cruyff) |
| 26 | **27** | **Ronaldo Fenômeno** | Centroavante | Brasil | 342 | 98/62 | 2 Copas do Mundo (1994, 2002); 2 Copas América; Copa das Confederações 1997; Copa da UEFA 1998 | 2 Bolas de Ouro (1997, 2002); 3 vezes Melhor do Mundo FIFA; Melhor jogador da Copa 1998 | 277.4 | 95 | [1](https://en.wikipedia.org/wiki/Ronaldo_(Brazilian_footballer)) |
| 27 | **28** | **Cristiano Ronaldo** | Atacante | Portugal | 754 | 234/146 | Euro 2016; 2 Ligas das Nações; 5 Champions; 8 ligas nacionais | 5 Bolas de Ouro; 5 vezes Melhor do Mundo FIFA; 4 Chuteiras de Ouro europeias | 485.0 | 96 | [1](https://en.wikipedia.org/wiki/Cristiano_Ronaldo) |
| 28 | **22** | **Maradona** | Meia-atacante | Argentina | 293 | 91/34 | Copa do Mundo 1986; Mundial Sub-20 1979; Copa da UEFA 1989; 2 Serie A | Melhor jogador da Copa de 1986; Jogador do Século FIFA (dividido com Pelé); Bolas de Ouro 1986 e 1990 retroativas (France Football) | 201.7 | 97 | [1](https://en.wikipedia.org/wiki/Diego_Maradona) [2](https://trivela.com.br/america-do-sul/e-se-os-sul-americanos-concorressem-a-bola-de-ouro-no-inicio-france-football-revisou-premio-e-mudou-12-vencedores/) |
| 29 | = | **Messi** | Atacante | Argentina | 709 | 208/126 | Copa do Mundo 2022; 2 Copas América; Ouro olímpico 2008; 4 Champions | 8 Bolas de Ouro; 8 vezes Melhor do Mundo FIFA; 6 Chuteiras de Ouro europeias | 642.3 | 98 | [1](https://en.wikipedia.org/wiki/Lionel_Messi) |
| 30 | = | **Pelé** | Atacante | Brasil | 683 | 92/77 | 3 Copas do Mundo (1958, 1962, 1970); 2 Libertadores; 2 Intercontinentais; 6 Brasileirões | Melhor jogador da Copa de 1970; Jogador do Século FIFA; Atleta do Século do COI | 460.8 | 99 | [1](https://en.wikipedia.org/wiki/Pel%C3%A9) [2](https://trivela.com.br/america-do-sul/e-se-os-sul-americanos-concorressem-a-bola-de-ouro-no-inicio-france-football-revisou-premio-e-mudou-12-vencedores/) |

## Frases das figurinhas

- **1. Léo Pelé** (Léo Pelézinho): Cria do Fluminense, ganhou o apelido pela semelhança física: o próprio Pelé o viu no começo da carreira e brincou que ele era seu filho.
- **2. Obina** (Obinão): Fez seu primeiro hat-trick pelo Palmeiras num 3 a 0 sobre o Corinthians, em julho de 2009.
- **3. Walter** (Walterzão): Marcou 4 gols numa goleada de 8 a 0 do Porto pela Taça de Portugal, em 2011.
- **4. Deyverson** (Deyversão): Saiu do banco e fez o gol do título na prorrogação da final da Libertadores de 2021.
- **5. Souza** (Souza Caveirinha): Foi o artilheiro isolado do Brasileirão de 2006 pelo Goiás, com 17 gols.
- **6. Jô** (Jôzão): Estreou pelo Corinthians aos 16 anos e virou o mais jovem a jogar e marcar pelo time profissional.
- **7. Diego Souza** (Diego Souzão): Em 2020 foi o maior artilheiro do futebol brasileiro, com 28 gols, um a mais que o Gabigol.
- **8. Fred** (Fredão): Marcou um gol 3,17 segundos depois do pontapé inicial, um dos mais rápidos da história.
- **9. Gabigol** (Gabigolaço): Em 2022 virou o jogador mais jovem a chegar a 100 gols no Brasileirão.
- **10. Hulk** (Hulkão): O apelido veio do pai, fã da série O Incrível Hulk dos anos 70.
- **11. Edmundo** (Edmundo Fera): Em 1997, pelo Vasco, foi campeão, artilheiro e Bola de Ouro do Brasileirão.
- **12. Marcelinho Carioca** (Marcelinho Pé de Anjo): É apontado como o recordista de gols de falta da história, com 78 gols oficiais.
- **13. Adriano Imperador** (Imperadorzão): Empatou a final da Copa América de 2004 contra a Argentina aos 93 minutos, e o Brasil levou nos pênaltis.
- **14. Roberto Carlos** (Roberto Canhão): Em 1997, contra a França, cobrou de uns 35 metros a falta de curva que fez até o gandula se abaixar.
- **15. Cafu** (Capitão Cafuzão): Único jogador a disputar três finais de Copa do Mundo, e as três foram seguidas.
- **16. Rivaldo** (Rivalduzo): Faz parte do grupo raro que ganhou Copa do Mundo, Champions e Bola de Ouro.
- **17. Romário** (Baixinho Romarinho): Um dos poucos jogadores da história com 100 gols por três clubes diferentes.
- **18. Kaká** (Kakazinho): Foi artilheiro da Champions 2006-07, o mesmo ano em que ganhou a Bola de Ouro.
- **19. Ronaldinho Gaúcho** (Bruxinho Gaúcho): Ganhou o prêmio de Melhor do Mundo da FIFA duas vezes e se aposentou no grupo raro de campeões de Copa, Champions e Bola de Ouro.
- **20. Zico** (Galinho): É o maior artilheiro da história do Flamengo, com 508 gols.
- **21. Iniesta** (Iniestinha): Único eleito o melhor em campo numa final de Copa, numa final de Euro e numa final de Champions.
- **22. Modrić** (Modriquinho): Sua Bola de Ouro de 2018 foi a primeira desde 2007 que não ficou com Messi nem com Cristiano.
- **23. Zidane** (Zizouzão): Ganhou o prêmio de Melhor do Mundo da FIFA três vezes: 1998, 2000 e 2003.
- **24. Beckenbauer** (Kaiserzão): Único defensor da história a ganhar a Bola de Ouro duas vezes.
- **25. Cruyff** (Cruijffinho): A partir de 1970 passou a usar a camisa 14, coisa rara para um titular na época.
- **26. Ronaldo Fenômeno** (Fenomenão): Aos 21 anos virou o mais jovem a ganhar a Bola de Ouro.
- **27. Cristiano Ronaldo** (Cristiano Siuuu): Único jogador a ser artilheiro de quatro ligas nacionais diferentes: Inglaterra, Espanha, Itália e Arábia Saudita.
- **28. Maradona** (Pibe Dieguito): Primeiro jogador a quebrar o recorde mundial de transferência duas vezes, indo para Barcelona e depois Napoli.
- **29. Messi** (Pulguinha): Primeiro jogador a ganhar duas vezes o prêmio de melhor da Copa do Mundo, em 2014 e 2022.
- **30. Pelé** (Edsinho, o Rei): Com 17 anos e 249 dias, virou o mais jovem a ganhar uma Copa do Mundo, em 1958.
