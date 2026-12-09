Você é o subagente de implementação deste repositório (Godot 4.7, Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

**Continuação da frente B do chefe final Pendergast.** A execução anterior atingiu o limite de 30 minutos no meio de uma correção. O briefing original está em `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\boss-b2\brief-original.md`; leia-o inteiro, porque escopo, arquivos autorizados e restrições continuam valendo. Leia também `AGENTS.md` e `docs/specs/2026-12-09-chefe-final-pendergast/spec.md`.

## Estado atual (sem commit, preserve)

Já existem `scripts/enemy/pendergast.gd` (616 linhas), `scenes/boss/pendergast.tscn`, `scenes/boss/arena_pendergast.tscn` e mudanças em `run_root.tscn`, `soundtrack.gd`, `dialogue_cutscene.gd`, `run_cutscenes.gd`, `ricochet_ball.gd`, `pause_menu.gd` (etapa `final_boss`) e `run_controller.gd`. Use `git diff` e `git status` para ver tudo. Agora a importação dá exit 0 e a compilação `CHECKED=145 FAILED=0`.

A última mensagem da execução anterior foi esta: "O revisor confirmou que a fase 1 podia ser vencida só esperando e que a área ampliada do refletor causava carga falsa; ambos os pontos estão sendo corrigidos com estado explícito do duelo e colisão identificada pelo collider. A revisão também pediu que o limite de velocidade use o valor anterior ao impacto."

## Tarefa

1. Confira no código se essas três correções foram concluídas e conclua as que faltarem:
   - a fase 1 não pode ser vencida só esperando; o stagger exige rebatidas do jogador;
   - a carga da bola só acontece ao tocar o collider do refletor de fato;
   - o limite de velocidade usa a velocidade anterior ao impacto.
2. Termine o que faltar do briefing original: fluxo `final_boss` depois do Regente, vitória só depois de Pendergast, cutscene `pendergast_intro` com cartão e falas, música `pendergast`, fases 1 e 2 com avisos, valores de teste marcados e ganchos centralizados para as fases 3 e 4.
3. Não abra novas revisões nem subagentes: a revisão adversarial do projeto acontece no final, com o agente principal. Vá direto às correções.
4. Rode a compilação até `FAILED=0`.

Limite: 30 minutos. Sem commit, push ou mudança de branch.

## Retorno (stdout)

Inclua como o QA alcança a arena final e força cada fase: nomes de métodos, metas ou variáveis.

```text
STATUS: done | blocked | timeout | needs-input
SUMMARY: resumo curto do resultado
CHANGED_FILES: arquivos alterados ou none
TESTS: comandos executados e resultados
RISKS: riscos, incertezas ou pendências
NEXT_STEP: próxima ação recomendada
```
