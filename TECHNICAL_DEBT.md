# Dívida técnica

Medido em `4d92063`, 2026-12-24. A lista de casos por arquivo é [scripts/known-mistakes.txt](scripts/known-mistakes.txt),
que só pode diminuir.

| Prioridade | Item | Evidência | Direção |
|---|---|---|---|
| Alta | O app inteiro nunca é aberto pelo CI | `checks.yml` compila e roda checagens; os testes de tela usam telas simuladas | `app-simulator.yml` |
| Alta | Dependência de classes internas do Spotify | Cada versão pode renomear classes e desligar hooks | Skill `spotify-version-check` antes de trocar de versão |
| Média | Textos sempre em inglês | 19 arquivos na regra `english`, entre eles o tour, o menu do player e a letra | Passar por `SGL()` e completar as tabelas |
| Média | Menus de contexto duplicados | `ContextMenu.x` e `ContextMenuNative26.x` têm cerca de 1.830 linhas iguais | Extrair a parte comum, com testes antes. Mudança estrutural: combinar primeiro |
| Média | Arquivos muito grandes | 28 com mais de 1.000 linhas, 8 com mais de 2.000 | Dividir só quando for mexer neles |
| Média | Timers sem justificativa de fim | 37 arquivos na regra `repeats` | Revisar por tela, medindo antes |
| Baixa | Layout da direita para a esquerda | 5 arquivos na regra `direction` | Corrigir junto de outras mudanças |
| Baixa | Dados sem separação por conta | 3 chaves na regra `account` | Usar `SGAccount()` |
| Baixa | Contraste do texto terciário | `SGRTertiary` é branco a 40%: cerca de 3,8:1 sobre #121212, abaixo dos 4,5:1 da WCAG AA | Subir a opacidade, conferindo as telas |

Os itens de `known-mistakes.txt` são suspeitas apontadas por um script; confirme cada um antes de corrigir.
