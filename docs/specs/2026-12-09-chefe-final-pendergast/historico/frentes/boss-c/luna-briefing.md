Você é o subagente de implementação deste repositório (Godot 4.7, Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Leia `AGENTS.md` e `docs/specs/2026-12-09-chefe-final-pendergast/spec.md`. Você faz a **frente C do chefe final Pendergast: fases 3 e 4**. A frente B já está no workspace, sem commit; preserve-a. Ela inclui `scripts/enemy/pendergast.gd`, `scenes/boss/pendergast.tscn`, `scenes/boss/arena_pendergast.tscn`, o fluxo `final_boss` no `run_controller.gd`, a cutscene `pendergast_intro`, a música e as fases 1 (duelo de rebatida) e 2 (refletores). Os ganchos para as fases 3 e 4 estão centralizados em `_set_phase()`, e existe `force_phase_for_qa(n)`. Use `git diff` e `git status` para ver o estado.

## Assets (`assets/boss/pendergast/`, não redesenhe)

- Animações `magnet`, `fire`, `rotate_brace`, `hurt`, `defeat` no atlas (`pendergast.json`).
- `arena/magnet-warning.png` e `arena/pendergast-projectile.png`.
- `arena/core-*.png`.

## O que implementar

1. **Fase 3, o chefe rouba a bola.**
   - Aviso legível com o marcador do ímã e a animação `magnet`. Depois ele captura a bola, que fica visível presa ao ímã.
   - Sem a bola, o jogador luta só com a raquete, devolvendo os projéteis de Pendergast (`fire`).
   - Use os projéteis rebatíveis já existentes (`scripts/projectile/hostile_rivet.gd`, ou um equivalente com a arte do Pendergast) e a rebatida do jogador (`racket_controller.gd`). Projéteis devolvidos que acertam o chefe causam dano e contam como devoluções certeiras.
   - Depois de N devoluções certeiras (valor de teste) ou de um tempo máximo, a bola volta ao jogador com um retorno claro. A bola nunca fica perdida: se o jogador morrer, a fase acabar ou a sala for descartada, o estado da bola volta ao normal.
   - Confira como o jogo representa "sem bola" (lançador, mira, HUD) e bloqueie o lançamento enquanto a bola estiver presa, sem quebrar a rebatida.
2. **Fase 4, a arena gira.**
   - No começo da fase, e depois de golpes fortes (valor de teste), a arena interna (plataformas e paredes internas) gira 90° em torno do centro, com aviso e `rotate_brace`.
   - O que era parede vira chão e os ângulos de ricochete mudam, porque a colisão gira junto.
   - O jogador fica protegido durante o giro (sem dano, sem ficar preso dentro de colisão e sem cair fora da arena; reposicione-o num ponto seguro se precisar) e continua de pé com a gravidade para baixo. As paredes e o chão externos da arena continuam fechando a área.
   - Nesta fase, as mecânicas anteriores voltam em versão curta e alternada: uma troca de rebatida, um refletor e um roubo curto.
3. **Derrota.**
   - Animação `defeat`, conclusão da sala e encadeamento com a vitória (`run_victory` e depois o resumo), que a frente B já ligou.
   - Transições de fase com aviso visual e sonoro e sem dano injusto.
   - A luta não pode travar: sempre existe um jeito de causar dano.
4. **QA.**
   - Estenda `force_phase_for_qa(3)` e `(4)`.
   - Exponha estado legível para o QA: fase atual, bola capturada, devoluções, ângulo da arena e se ela está girando.
   - Inclua no retorno os nomes de métodos e variáveis que forçam cada momento (captura, devolução, retorno da bola, giro, derrota).

## Arquivos autorizados

- `scripts/enemy/pendergast.gd`, scripts novos em `scripts/enemy/pendergast/`, `scenes/boss/pendergast.tscn` e `scenes/boss/arena_pendergast.tscn`.
- Ganchos mínimos, sem mudar o comportamento normal, em `scripts/projectile/ricochet_ball.gd`, `scripts/projectile/hostile_rivet.gd`, `scripts/player/ball_launcher.gd` e `scripts/player/racket_controller.gd`.
- Não toque em `assets/`, `docs/` nem nos outros chefes.

## Restrições

- Não abra revisões nem subagentes: a revisão adversarial do projeto acontece no final, com o agente principal.
- Sem commit, push ou mudança de branch.
- A compilação tem de dar `FAILED=0`: `"/c/Users/danie/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s "C:/Users/danie/AppData/Local/Temp/claude/s/819599395969/scratchpad/check_all.gd"`.
- Limite: 30 minutos. Priorize terminar as duas fases funcionando; refinamentos depois.

## Retorno (stdout)

```text
STATUS: done | blocked | timeout | needs-input
SUMMARY: resumo curto do resultado
CHANGED_FILES: arquivos alterados ou none
TESTS: comandos executados e resultados
RISKS: riscos, incertezas ou pendências
NEXT_STEP: próxima ação recomendada
```
