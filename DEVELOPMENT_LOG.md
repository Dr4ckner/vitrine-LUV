# Registro de desenvolvimento do fork

Só o que mudou neste fork. As mudanças do projeto original estão em [CHANGELOG.md](CHANGELOG.md), gerado pelo Release Please.

## 2026-12-24: análise inicial

- Linha de base: `4d92063`. O build do IPA passou no GitHub Actions e o pacote gerado foi inspecionado: Spotify 9.2.10,
  tweak carregado pelo executável, Live Activity presente. Não foi aberto nesta análise.
- **Corrigido:** `scripts/check-traps.sh` não executava no Linux. O GNU find recusa mais de um `{}` por `-exec`, e o programa
  awk tinha dois; o erro era ignorado e a checagem aprovava tudo. Agora executa, e uma falha dela reprova. Testado com um
  erro plantado (antes passava, agora é acusado) e com o código atual (sem ocorrências).
- **Criado, ainda não visto funcionando:** `scripts/sim-smoke.sh` e `.github/workflows/app-simulator.yml`, que abrem o app inteiro no simulador. O GitHub não deu um Mac Apple Silicon na maioria das tentativas de 24/12, então o teste começa à mão, e não a cada PR.
  Passaram no lint; ainda não rodaram em um Mac.
- **Em andamento em outra branch:** novo Compartilhar letra (`claude/project-thread-0qo239`).
