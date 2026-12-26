# Contexto do projeto

Ponto de partida deste fork (`Dr4ckner/vitrine-LUV`). O guia técnico completo é [docs/tweaks.md](docs/tweaks.md) e as
regras de código estão em [AGENTS.md](AGENTS.md). Este arquivo só resume e aponta; não repita aqui o que já está lá.

## O que é

Um mod (tweak) para o Spotify do iPhone. É uma biblioteca, `spotifyglass.dylib`, injetada em um IPA descriptografado do
Spotify, que troca métodos das classes do app em tempo de execução. Não é um app web nem um app próprio: sem o IPA do
Spotify, não há o que abrir. Fork de [My-Name-Is-Jeff/vitrine](https://github.com/My-Name-Is-Jeff/vitrine), GPL-3.0.

| | |
|---|---|
| Versão base | 1.0.0-beta.29 do original, tag `v1.0.0-beta.29` |
| Spotify | 9.2.10 (principal), 9.1.90 (reserva) |
| iOS | 16.1+ no visual nativo, 26+ no redesenhado, 17+ na Live Activity |
| Linguagens | Objective-C e Logos (hooks), Swift (Live Activity e partes do DJ), C (áudio), Bash e Python (build e checagens) |
| Build | Theos, Xcode com SDK do iOS 26+, cyan (injeção), ldid |

## Arquitetura

Importações só em um sentido, cobrado por `scripts/check-layers.sh`:

    Core <- Settings <- Shared <- Native | Redesigned <- App

| Camada | Papel |
|---|---|
| `Core/` | log, preferências com cache, idiomas, vidro, travessia de views |
| `Settings/` | componentes das telas de ajustes (`SGModPage`, `SGPage`) |
| `Shared/` | o que vale nos dois visuais: letras, áudio, karaokê, DJ, privacidade, Live Activity |
| `Native/` | ajustes sobre as telas do próprio Spotify |
| `Redesigned/` | o visual Liquid Glass; design system em `Kit/SGRTokens.h` |
| `App/` | raiz dos ajustes, tour, sobre, backup |

Os dois visuais nunca rodam juntos: o escolhido é lido uma vez, na abertura (`Core/SGUIMode.m`).

## Rodar e testar

| Onde | O que roda |
|---|---|
| Windows | Edição do código. As checagens precisam de Linux ou WSL |
| Linux ou WSL | `make check`: regras de código, idiomas e testes em C. Não compila o tweak |
| GitHub Actions, Mac Intel | "Build IPA from your own Spotify IPA": gera o app para instalar |
| GitHub Actions, Mac Apple Silicon | Simulador. `app-simulator.yml` abre o app inteiro (`scripts/sim-smoke.sh`), só quando iniciado à mão; ainda não abriu o app nenhuma vez, por falta de Mac livre no GitHub |
| iPhone | Teste final: vibração, Live Activity, tela de bloqueio, AirPods, Neural Engine do karaokê, desempenho real |

O IPA nunca entra no repositório. Segredos vão nos Secrets do GitHub ou em `.signing.env` e `.phone.env`, ignorados pelo git.

## Fluxo do fork

- `main` acompanha o projeto original. Mudanças nossas ficam em branches próprias.
- Nada de commit ou push sem autorização do luv.
- Texto novo na interface passa por `SGL()` e precisa de uma linha nas 12 tabelas de `Core/Languages/`.
- Consulte [ROADMAP.md](ROADMAP.md), [TECHNICAL_DEBT.md](TECHNICAL_DEBT.md) e [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md) ao começar.
