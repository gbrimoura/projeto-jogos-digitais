Você é o subagente de implementação deste repositório (Godot 4.7, Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Leia `AGENTS.md` e `docs/specs/2026-12-09-chefe-final-pendergast/spec.md`. O chefe final Pendergast (frentes B e C, sem commit) passou pelo QA com janela do agente principal, que encontrou os defeitos abaixo.

Material em `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\boss-d\`:
- `qa_boss_runner.gd`: o runner;
- `qa_boss_pausado.log`: execução normal;
- `qa_boss_despausado.log`: execução com despausa forçada após a cutscene, só para diagnóstico;
- capturas em `..\captures_boss2\`.

Confirme cada defeito no código antes de corrigir.

## Defeitos

1. **P1: o jogo fica pausado para sempre na arena final.** O runner percorre a run emitindo `run_progression_ready` em cada sala (também na do Regente) e chega à sala `final_boss` com `get_tree().paused == true`. Nesse momento `_owned_transition_pause`, `_owned_reward_pause`, `_owned_shop_pause`, `_technical_error_pause_owned` e `_result_pause_owned` são todos `false`, e não há `_active_reward_screen`. Como ninguém é dono da pausa, a cutscene `pendergast_intro` não a assume (`owns_pause = pause_already_owned or not tree.paused` dá `false`) e, ao terminar, não despausa. O jogo fica travado: o chefe não ataca e o tween da rotação para.
   - Ache a causa raiz. Hipótese: a transição da sala do Regente para a final começa com a árvore já pausada por outro dono, por exemplo a recompensa do chefe; esse dono solta a posse sem despausar, porque `_owned_transition_pause` estava ativo, e a transição, que não era dona, também não despausa.
   - Corrija o handoff de forma geral: nenhum caminho pode terminar pausado sem dono. Isso vale para as outras transições também.
   - Confira que o Supervisor e o Regente continuam funcionando.
2. **P1: sem vitória depois da derrota.** Depois de `force_defeat_for_qa()` (que chama `_finish_defeat`), em 600 quadros não aparece a cutscene `run_victory`. Confira o caminho do sinal `defeated` até a conclusão da sala e `_advance_after_room` → `_is_final_boss()` → `run_victory` → resumo. Uma derrota real pela vida também precisa concluir. Confira ainda que `_finish_defeat` usa um temporizador que respeita a pausa (`create_timer(t, false)`).
3. **Fase 1: o stagger.** Com o jogo despausado, chamar `_begin_stagger("NÚCLEO EXPOSTO")` na fase 1 não deixa `_state == STAGGERED` 20 quadros depois. Confira se o stagger está sendo sobrescrito ou recusado e garanta que o núcleo exposto aceita dano durante o stagger.
4. **Fase 3: sem rebites.** Com a bola capturada, em cerca de 3,3 s nenhum rebite foi disparado (`_owned_bolts` vazio). A fase 3 depende dos rebites rebatíveis para causar dano, então eles precisam vir de forma regular e legível enquanto a bola estiver presa.
5. **Visual: refletores** (captura `fase2_refletores.png`). Cada refletor desenha a folha inteira de `reflector.png` com os 3 estados lado a lado. Recorte o quadro do estado certo (ativo, inativo ou brilho de acerto), por exemplo com `hframes`/`frame` ou `AtlasTexture`.
6. **Visual: HUD duplicado.** Atrás do painel "PENDERGAST — FASE N" aparece um segundo painel apagado com "PENDERGAST", provavelmente o HUD genérico de chefe junto com o próprio. Deixe um só.
7. **Visual: leitura da arena que gira** (`fase4_girando.png` e `fase4_arena_girada.png`). A geometria interna que gira mal aparece (uma coluna escura) e a mudança não lê bem. Dê às paredes e plataformas internas um visual claro e coerente com a arena (metal, bordas de latão, contorno), para que se veja o giro e que o que era parede virou chão. Os refletores girados também precisam continuar legíveis.

## Arquivos autorizados

- `scripts/enemy/pendergast.gd`, `scenes/boss/pendergast.tscn`, `scenes/boss/arena_pendergast.tscn` e `scripts/world/run_controller.gd`.
- O HUD de chefe, se o item 6 exigir.
- Ganchos mínimos já autorizados nas frentes B e C (`ricochet_ball.gd`, `hostile_rivet.gd`, `ball_launcher.gd`, `racket_controller.gd`).
- Não toque em `assets/` nem em `docs/`.

## Validação

- Rode a compilação (`... -s "C:/Users/danie/AppData/Local/Temp/claude/s/819599395969/scratchpad/check_all.gd"`, `FAILED=0`).
- Rode também o QA com janela do agente principal, sem a despausa forçada:
  `QA2_CAPTURE="C:/Users/danie/AppData/Local/Temp/claude/s/819599395969/scratchpad/captures_boss3" "/c/Users/danie/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --fixed-fps 60 --audio-driver Dummy --path . -s "C:/Users/danie/AppData/Local/Temp/claude/s/819599395969/scratchpad/qa_boss.gd"`
  Crie a pasta de capturas antes. O runner fica no scratchpad; não o altere para esconder falhas. Se uma checagem estiver errada, explique no retorno.
- Não abra revisões nem subagentes. Sem commit, push ou mudança de branch.
- Limite: 30 minutos.

## Retorno (stdout)

```text
STATUS: done | blocked | timeout | needs-input
SUMMARY: resumo curto do resultado
CHANGED_FILES: arquivos alterados ou none
TESTS: comandos executados e resultados
RISKS: riscos, incertezas ou pendências
NEXT_STEP: próxima ação recomendada
```
