# Roadmap do fork

Atualizado em 2026-12-24. Regra do produto: usar o que o Spotify atual já faz bem, somar só o que ele não tem, e não
reconstruir o que ele já resolveu. Cada remoção vai em um commit próprio, fácil de reverter.

## 1. Escopo: o que fica e o que sai

| Função do Vitrine | O Spotify atual tem? | Decisão |
|---|---|---|
| Visual Redesenhado (vidro, Início, player, álbum, playlist) | Não | Fica. É a razão de existir do mod |
| Visual Nativo (ajustes sobre as telas do Spotify) | É o próprio Spotify | Fica. É a saída abaixo do iOS 26 e quando o redesenho falha |
| Letras: palavra por palavra, várias fontes, tela de bloqueio, Compartilhar letra | Em parte: letra sincronizada, tradução e letra offline (Premium) | Fica, como complemento |
| AutoMix | Sim, Automix e Crossfade | Fica. Só ajusta o recurso do Spotify, que é o modelo a seguir |
| Timer: tempo do fade | Sim, o timer | Fica. Só completa o do Spotify |
| Estatísticas de audição | Em parte: as últimas 4 semanas | Fica. Mostra períodos maiores e importa o histórico |
| Karaokê, Stage, efeitos de áudio, velocidade e tom da música | Tem equalizador; do resto não encontrei equivalente | Fica |
| Live Activity, vibrações, gestos dos AirPods, SponsorBlock | Não encontrei equivalente | Fica |
| DJ do Vitrine | Sim: o DJ do Spotify fala português desde maio de 2026 e aceita pedidos por texto e voz (só Premium) | Fica como opção, desligado de fábrica. Sem funções novas; só correção de erro |
| Labs: 10 chaves do chat de IA (Martini) e 3 de comentários em podcast | São testes internos do Spotify | **Saiu** da página Labs. Continuam em Todas as flags |
| Contador do menu ⋯ que ninguém lia | - | **Saiu**. Código morto, sem efeito no app |
| Bloqueio de anúncios e Spoof Premium | - | Sem mudança e sem trabalho novo. Conflita com a regra do luv de respeitar os termos de uso; a decisão é dele |

Os dois "saiu" estão na branch `claude/project-thread-k5whuo`, ainda sem compilação no Mac e fora da `main`.

## 2. Agora, com dono

| Ordem | Item | Frente |
|---|---|---|
| 1 | Build para o iPhone Duo e telas pequenas | Adaptar o Vitrine a todos os iPhones |
| 2 | App inteiro abrindo no simulador, iniciado à mão (faltam Macs no GitHub para rodar a cada PR) | Analisar e executar o Vitrine |
| 3 | Vidro igual ao do iPhone e Início mais bonita, mantendo as cores da capa | Melhorar a interface do Vitrine |
| 4 | Português completo e contraste do texto terciário | Melhorar a interface do Vitrine |
| 5 | Rolagem, memória e abertura mais leves | Deixar o Vitrine mais leve |
| 6 | Compartilhar letra: Stories, Salvar e cor livre testados | Instalar mod Vitrine no iPhone |

## 3. Fila da madrugada

Livre para a rodada das 3h33, de cima para baixo. Não precisa de aprovação: corrige ou termina o que já existe.

1. Dados separados por conta: os casos `account` de `scripts/known-mistakes.txt`.
2. Timers que repetem: um arquivo por rodada da regra `repeats`, com o motivo e o fim de cada um. Antes, combinar com
   "Deixar o Vitrine mais leve".
3. Layout da direita para a esquerda: os casos `direction`.
4. Marca "Novo" nos ajustes: a lista em `App/Pages.m` é da beta.20 e o app está na beta.26, então não marca nada.

## 4. Futuro, espera o luv

Função nova ou mudança estrutural. Em ordem de valor para quem usa.

1. **Ajustes essenciais** (escrito, branch `claude/project-thread-k5whuo-ajustes`, falta compilar e ver rodando): a página principal abre só com o que mais se usa, e "Mostrar todos os ajustes" traz o resto no lugar. A busca acha tudo.
2. **Modo economia:** um toque desliga fundo animado, visualizador e karaokê.
3. **Perfis de ajustes:** dirigir, academia e bateria, sobre o exportar e importar que já existe.
4. **DJ do Spotify em primeiro plano:** a página DJ leva ao DJ em português do Spotify, e o do Vitrine fica como alternativa.
5. **Compartilhar música** com o mesmo editor do Compartilhar letra.
6. **Menus de contexto unificados:** cerca de 1.830 linhas iguais em dois arquivos. Precisa de testes antes.

## Fontes sobre o Spotify atual

- [DJ em português, 7 de maio de 2026](https://canaltech.com.br/apps/dj-com-ia-do-spotify-chega-ao-brasil-conheca-e-veja-como-funciona-recurso/)
- [Tradução de letras em todos os países e letra offline, 4 de fevereiro de 2026](https://www.abcdoabc.com.br/spotify-libera-letras-offline-traducao-global/)
- [Estatísticas de audição, novembro de 2025](https://newsroom.spotify.com/2025-11-06/spotify-new-feature-listening-stats/)
