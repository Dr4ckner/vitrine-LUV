# Registro de desenvolvimento do fork

Só o que mudou neste fork. As mudanças do projeto original estão em [CHANGELOG.md](CHANGELOG.md), gerado pelo Release Please.

## 2026-12-29: rodada da madrugada, por que a tradução da letra falhou

- **Corrigido:** quando a tradução da letra falhava, o aviso tinha título no idioma do app e o motivo em inglês (idioma por
  baixar, limite da chave, servidor fora do ar, música longa demais). São 46 frases, agora nas 12 línguas, com os nomes e os
  números no lugar. Vale para a tela de letra, a tradução de playlists inteiras e os pedidos ao DJ.
- Por dentro o motivo continua em inglês, porque o código o compara e o registro o grava; só a tela mostra a tradução
  (`SGLyricsErrorText`). O que o próprio servidor escreveu fica como veio.
- `harness/lyrics-translation` falha quando uma frase nova fica fora da lista.

## 2026-12-26: base atualizada para a beta 29

- Merge do original na tag `v1.0.0-beta.29`: 79 commits depois da base anterior, `4d92063`. O merge guarda o histórico do
  original, então a próxima atualização é `git merge <tag>` e só traz o que for novo.
- Nos conflitos ficou a versão do original em lógica e desempenho (vídeo da tela bloqueada, fontes de letra, altura das
  folhas). Do fork ficaram a borda discreta dos atalhos do Início, no lugar do contorno claro, e os textos traduzidos.
- Os registros que o fork tinha posto em `LockScreenMotion.x`, sobre o que o iOS pede para a tela bloqueada, foram levados
  para o código novo.

## 2027-01-02: rodada da madrugada, seções do álbum e do artista

- As chaves que mostram ou escondem seções das páginas de álbum e de artista só reconheciam os títulos em inglês. Agora
  procuram cada título nas tabelas de texto do próprio Spotify, na língua em que ele está (`SGSpotifyHeading`, StockTabs.m).
- Conferido nas tabelas do Spotify 9.2.10, em 74 línguas. "Discovered on" não está nelas e segue só em inglês; em russo,
  "Featuring" é só o nome do artista e não dá para reconhecer.
- Não testado: dentro do Spotify, no iPhone.

## 2026-12-25: rodada da madrugada, dados de cada conta

- **Corrigido:** quem troca de conta do Spotify no mesmo iPhone não recebe mais o que era da outra. Músicas arrastadas para
  a fila do DJ não entram na fila da conta nova, a página Início dos ajustes lista só as seções da conta atual, e as reproduções
  de outros aparelhos são pedidas na hora para a conta nova, sem esperar a hora da anterior.
- O que foi guardado antes desta versão continua valendo para a primeira conta que entrar.
- Teste novo: `harness/account/`. Falha com o código antigo e passa com o novo. Falta ver a troca de conta dentro do Spotify.

## 2026-12-28: rodada da madrugada, erros de download

- **Corrigido:** quando o download do modelo do Karaokê ou do arquivo do Vitrine DJ falhava, o motivo saía em inglês em
  qualquer idioma e citava nomes de arquivos internos. Agora são frases simples, nas 12 línguas: falta de espaço, servidor
  que não mandou o arquivo, arquivo errado e falha ao salvar. Os detalhes técnicos continuam no registro, em inglês.
- Teste novo: `harness/sing/download/build.sh`, parte `refused`.

## 2026-12-30: rodada da madrugada, respostas dos atalhos

- **Corrigido:** o que a Siri e o app Atalhos respondem depois de curtir a música, ligar o Karaokê ou pôr o timer saía em
  inglês em qualquer idioma. Agora sai na língua do app, nas 12 línguas, e também o aviso de que o Spotify ainda não está pronto.
- Os nomes dos atalhos e as frases que chamam a Siri continuam em inglês: o iOS os lê de um pacote de idiomas que o mod não tem.
- Teste mudado: `harness/shortcuts/`, com o aviso de desistência nas palavras do Spotify.

## 2026-12-31: rodada da madrugada, avisos do DJ

- **Corrigido:** quando o botão **Próximo set do DJ** não conseguia trocar de set, o motivo saía em inglês em qualquer idioma, e às vezes
  o título também. São 8 textos, agora nas 12 línguas, nos dois modos do botão: pular de segmento e pedir um set novo.
- O pedido que o mod manda ao DJ continua em inglês: é o texto do próprio Spotify, e os ajustes dizem isso.
- Teste mudado: `harness/dj-pick/`, que agora acusa um aviso do DJ sem tradução.

## 2026-12-26: rodada da madrugada, textos da letra

- **Corrigido:** dois avisos da tela de letra do visual Redesenhado saíam em inglês em qualquer idioma: a folha com o
  significado de um verso (autor, contagem, Próximo, Ver no Genius) e a pergunta que o microfone do Karaokê faz antes de
  baixar o modelo de voz, com os botões de parar o download e de desativar.
- Continuam em inglês os textos longos sobre o estado do Karaokê, que vêm de `Shared/Sing/Sing.x`.

## 2026-12-27: rodada da madrugada, explicações do Karaokê

- **Corrigido:** o que o Karaokê responde quando não funciona, ou enquanto se prepara, saía em inglês em qualquer idioma:
  AirPlay, outro aparelho, iPhone quente, falta de memória, download esperando Wi-Fi, modelo que não carrega e onde ele roda.
  São 56 textos, agora nas 12 línguas, no botão do microfone, na página Karaokê e na página Palco.
- O registro para diagnóstico continua em inglês.
- Continuam em inglês os erros do download do modelo, que vêm de `Shared/ModelDownload/SGModelStore.m`.

## 2027-01-01: rodada da madrugada, cartão da tela de bloqueio

- **Corrigido:** a Live Activity (cartão da tela de bloqueio e Dynamic Island) falava inglês em qualquer idioma: abas Controles, Fila
  e Timer, botões, "A seguir", o aviso de música sem letra sincronizada e o que o VoiceOver lê. São 37 textos, agora nas 12 línguas.
  A prévia na página Live Activity também.
- O cartão é desenhado por uma extensão, que não alcança as tabelas do mod. `scripts/live-activity-words.py` leva só essas palavras
  para dentro dela na montagem, e `make check` acusa uma que falte. O app manda junto o idioma escolhido.
- Continuam em inglês os botões da Central de Controle e os nomes dos atalhos: o iOS os lê de um pacote de idiomas que o mod não tem.
- Teste novo: `harness/live-activity-card/`.

## 2026-12-24: análise inicial

- Linha de base: `4d92063`. O build do IPA passou no GitHub Actions e o pacote gerado foi inspecionado: Spotify 9.2.10,
  tweak carregado pelo executável, Live Activity presente. Não foi aberto nesta análise.
- **Corrigido:** `scripts/check-traps.sh` não executava no Linux. O GNU find recusa mais de um `{}` por `-exec`, e o programa
  awk tinha dois; o erro era ignorado e a checagem aprovava tudo. Agora executa, e uma falha dela reprova. Testado com um
  erro plantado (antes passava, agora é acusado) e com o código atual (sem ocorrências).
- **Criado, ainda não visto funcionando:** `scripts/sim-smoke.sh` e `.github/workflows/app-simulator.yml`, que abrem o app inteiro no simulador. O GitHub não deu um Mac Apple Silicon na maioria das tentativas de 24/12, então o teste começa à mão, e não a cada PR.
  Passaram no lint; ainda não rodaram em um Mac.
- **Em andamento em outra branch:** novo Compartilhar letra (`claude/project-thread-0qo239`).
