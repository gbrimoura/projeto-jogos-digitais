SNAPSHOT: 72f83e669dffc57dd0e85f959e132bf9c26fcc78bea1d5f906768507ef1965b2 ab6477ea4b529627564563a6aff673fbe4b17de87c0683b8e73ac81cad4b856e dc7cadc7179bce0133d7acdc504899e0385bb133ad2513d2f2d7e2f8c056024a

## Achados confirmados pelo texto

### 1. [P1] Race condition com `set_deferred` desabilita todos os refletores no início da Fase 4
- **Arquivo e trecho:** `scripts/enemy/pendergast.gd` — `_set_phase(4)` (`_set_reflectors_active(true)` seguido imediatamente de `_begin_arena_rotation()`), `_set_reflectors_active()` e `_begin_arena_rotation()` / `_restore_arena_collisions()`.
- **Cenário concreto de falha:** Ao sair da Fase 3 (em que os refletores estão inativos com `CollisionShape2D.disabled == true`) e entrar na Fase 4, `_set_phase(4)` chama `_set_reflectors_active(true)`, que enfileira `collision.set_deferred("disabled", false)`. No mesmo frame, ainda de forma síncrona, `_set_phase(4)` chama `_begin_arena_rotation()`. Este percorre `_arena_pivot.find_children("*", "CollisionShape2D", true, false)` — que inclui `ReflectorWest`, `ReflectorCenter` e `ReflectorEast`, pois são filhos de `RotatingArena` — e salva `_arena_collision_states[shape] = shape.disabled`. Como o `set_deferred` anterior ainda não executou, o valor salvo é `true` para os três refletores. Ao terminar a rotação, `_restore_arena_collisions()` restaura `disabled = true`. Pendergast fica com `phase_four_mode == REFLECTORS` (núcleo blindado contra tiros diretos) e os refletores ficam visíveis e brilhando, mas sem colisão alguma; a bola atravessa todos eles e é impossível causar dano durante todo o primeiro ciclo de refletores da Fase 4.
- **Correção sugerida:** Não salvar/restaurar o estado de colisão dos refletores dentro de `_arena_collision_states` (filtrar nós fora do grupo `&"pendergast_reflector"` ou percorrer apenas `RotatingArenaGeometry`) e, ao final da rotação, chamar `_set_reflectors_active(phase == 2 or (phase == 4 and phase_four_mode == PhaseFourMode.REFLECTORS))`.

### 2. [P1] Geometria da `RotatingArena` sobrepõe Pendergast e os refletores em 0°/180° e gira paredes e refletores para fora da arena em 90°/270°
- **Arquivo e trecho:** `scenes/boss/arena_pendergast.tscn` (`RotatingArena` em `(576, 320)`, `Floor` em `Y=[560, 648]`, `CeilingBand` em `Y=[0, 64]`, `InnerWallWest` em `(-300, 0)` tamanho `(32, 400)`, `InnerWallEast` em `(300, 0)` tamanho `(32, 400)`, `ReflectorWest` em `(-296, 10)`, `ReflectorEast` em `(274, 20)`, `Pendergast` em `(944, 560)`) e `scripts/enemy/pendergast.gd` (`_reposition_reflectors()`).
- **Cenário concreto de falha:** A área jogável vertical da arena é `Y = [64, 560]` (semialtura de apenas `248 px` em torno de `Y = 312`), mas o pivô está em `(576, 320)` e as paredes/refletores chegam a `±300 px` / `±316 px` no eixo X local:
  1. Em **0°** (Fases 1, 2 e 3) e **180°** (Fase 4), `InnerWallEast` (ou `InnerWallWest` em 180°) ocupa `X = [860, 892], Y = [120, 520]`, **sobrepondo diretamente a hitbox de Pendergast** (`X = [878, 1010], Y = [414, 554]` — interseção de `14 × 106 px`) e bloqueando ~75% da frente do chefe. Além disso, `ReflectorWest` (`local X = [-348, -244]`) e `ReflectorEast` (`local X = [222, 326]`) nascem cravados dentro de `InnerWallWest` (`[-316, -284]`) e `InnerWallEast` (`[284, 316]`) nos padrões 0 e 2.
  2. Em **90°** e **270°**, `InnerWallWest` e `InnerWallEast` giram para `Y = 20` (`[4, 36]`) e `Y = 620` (`[604, 636]`): ficam **totalmente enterrados dentro de `CeilingBand` e `Floor`**, violando a spec ("o que era parede vira chão"). Da mesma forma, `ReflectorWest` e `ReflectorEast` giram para `Y = 4..24` e `Y = 594..636` (nos padrões 0 e 2; parcialmente enterrados no padrão 1), ficando **fora da arena e inalcançáveis pela bola**.
  3. Na Fase 1, `InnerWallWest` (`X = [260, 292], Y = [120, 520]`) e `InnerWallEast` (`X = [860, 892], Y = [120, 520]`) já ficam ativos o tempo todo, interceptando bolas rebatidas de Pendergast para o jogador e disparos da Fase 2.
- **Correção sugerida:** Dimensionar `RotatingArenaGeometry` e todas as posições de refletores dentro de um raio máximo `<= 210 px` em torno de `(576, 312)` (respeitando `Y = [64, 560]` e sem sobrepor Pendergast em `X >= 878`), manter refletores fora das paredes internas em todos os padrões e considerar ativar/posicionar a geometria interna sem bloquear o corpo do chefe.

### 3. [P2] Ímã da Fase 3 e Fase 4 aborta a captura no frame seguinte quando a bola está com o jogador
- **Arquivo e trecho:** `scripts/enemy/pendergast.gd` — `_capture_player_ball()` e `_update_captured_ball()` (chamado todo frame em `_process()`).
- **Cenário concreto de falha:** Se o jogador ainda não atirou a bola quando `MAGNET_WARNING` termina (situação comum logo após a transição de fase ou depois de a bola retornar), não há nenhum nó primário no grupo `&"ricochet_ball"`. `_capture_player_ball()` marca `ball_captured = true`, trava o `BallLauncher`, deixa `_captured_ball_ref = null` e coloca `_magnet_cycle_remaining = MAGNET_RECAPTURE_DELAY` (`7.5s`). No `_process()` imediatamente seguinte, `_update_captured_ball()` avalia `if not is_instance_valid(ball) or not ball.is_boss_captured(): _return_captured_ball()`. Como `ball` é `null`, a captura é cancelada em 1 frame, o lançador é destravado, aparece `"BOLA DEVOLVIDA — VOCÊ PODE LANÇÁ-LA DE NOVO"` e o ímã entra em recarga de `7.5s`. Na Fase 4, como `PHASE_FOUR_MODE_DURATION` é `5.5s` (`< 7.5s`), o ímã nunca consegue capturar a bola durante todo o submodo `MAGNET` se a bola não estiver em voo no instante exato do disparo do ímã.
- **Correção sugerida:** Permitir captura "lógica" da bola guardada no jogador (mantendo `ball_captured = true` e o `BallLauncher` travado enquanto `_captured_ball_ref == null`, ou instanciando um visual de bola presa no ímã) e só encerrar antecipadamente em `_update_captured_ball()` quando `_captured_ball_ref != null` e o objeto previamente capturado deixou de existir ou de estar capturado.

### 4. [P2] Na Fase 3, recuperar a bola não permite causar dano com ela e exibe dica falsa `"SEM A BOLA"`
- **Arquivo e trecho:** `scripts/enemy/pendergast.gd` — `_take_ball_damage()`:
  ```gdscript
  if phase == 3 or (phase == 4 and phase_four_mode == PhaseFourMode.MAGNET):
      _deflect_ball(ball)
      _hint("SEM A BOLA — REBATA OS REBITES")
      return false
  ```
- **Cenário concreto de falha:** Na Fase 3 (e Fase 4 `MAGNET`), depois que o jogador devolve 3 rebites (ou aguarda `MAGNET_CAPTURE_MAX_DURATION`) e recebe a mensagem `"BOLA DEVOLVIDA — VOCÊ PODE LANÇÁ-LA DE NOVO"`, se lançar a bola contra Pendergast durante a janela de `7.5s` em que `ball_captured == false`, Pendergast continua imune à bola, rebate-a de volta e mostra `"SEM A BOLA — REBATA OS REBITES"` mesmo acabando de ser atingido pela bola.
- **Correção sugerida:** Condicionar o bloqueio de dano da bola em Fase 3 / Fase 4 `MAGNET` a `ball_captured` (ou definir explicitamente que a bola causa dano normal na janela em que está liberada), corrigindo a mensagem caso o bloqueio seja intencional.

### 5. [P2] Na Fase 4, golpes fortes com a bola nunca disparam rotação da arena
- **Arquivo e trecho:** `scripts/enemy/pendergast.gd` — `_register_phase_four_strong_hit()`, `_take_parried_bolt_damage()` e `_take_ball_damage()`.
- **Cenário concreto de falha:** `_register_phase_four_strong_hit()` só é chamado em `_take_parried_bolt_damage()`, nunca em `_take_ball_damage()` nem em `_apply_health_loss()`. A Fase 4 começa com 12 de vida em `REFLECTORS`, segue para `DUEL` e só depois chega a `MAGNET` (que dura `5.5s`). Todos os acertos de bola refletida ou no núcleo exposto em `DUEL` jamais incrementam `_phase_four_hits_since_rotation`, e o chefe morre (ou fica o tempo todo no mesmo ângulo de 90°) sem nunca disparar novos giros por golpes fortes — divergindo da spec ("Entre o começo da fase e golpes fortes, a arena interna gira 90°"). O QA só viu o segundo giro porque chamou `force_arena_rotation_for_qa()`.
- **Correção sugerida:** Chamar `_register_phase_four_strong_hit()` quando um acerto de bola (ou qualquer golpe em `_apply_health_loss()`) causar dano válido enquanto `phase == 4` e `health > 0`.

### 6. [P2] Handoff de pausa em `run_controller.gd` rouba a pausa do menu de pausa / outros donos
- **Arquivo e trecho:** `scripts/world/run_controller.gd` — `_advance_after_room()` (linhas 1058–1063) e `_finish_managed_transition()` (linhas 1550–1568).
- **Cenário concreto de falha:** `_advance_after_room()` agora força `_owned_transition_pause = true` incondicionalmente, mesmo quando `get_tree().paused` já é `true` por causa de outro dono (por exemplo, o `PauseMenu` aberto pelo jogador). Em seguida:
  1. Em `_finish_managed_transition(true)`, ao entrar numa sala com cutscene não vista (`supervisor_intro`, `regente_intro` ou `pendergast_intro`), chama `_play_run_cutscene(cutscene_id, owned_pause)` passando `pause_already_owned = true` **sem verificar `_has_other_pause_owner()`** (o diff inclusive removeu o comentário que documentava essa restrição). Quando a cutscene termina, ela despausa a árvore enquanto o outro dono da pausa ainda está ativo.
  2. Em `_finish_managed_transition(false)` (falha de transição), transfere a pausa para `_result_pause_owned = true` ou `_technical_error_pause_owned = true` sem checar `_has_other_pause_owner()`, criando dupla titularidade da pausa; fechar a tela de erro pode despausar o jogo por baixo do menu de pausa.
- **Correção sugerida:** Só assumir `_owned_transition_pause = true` quando `not get_tree().paused or not _has_other_pause_owner()` (ou quando a pausa vier especificamente do overlay de recompensa da `completed_room` que será destruída), e checar `not _has_other_pause_owner()` antes de passar `owned_pause = true` para `_play_run_cutscene` ou transferir para `_result_pause_owned` / `_technical_error_pause_owned`.

### 7. [P2] `capture_for_boss()` captura bola que já está retornando (`_is_returning == true`), quebrando o contrato de `release_from_boss()`
- **Arquivo e trecho:** `scripts/projectile/ricochet_ball.gd` — `capture_for_boss()`, `release_from_boss()` e `_start_returning()`.
- **Cenário concreto de falha:** `capture_for_boss()` não verifica `if _is_returning: return false` (e `is_primary_projectile()` não exclui bolas em retorno). Se o ímã capturar a bola enquanto `_is_returning == true`, ela tem `velocity = Vector2.ZERO`, `collision_shape.disabled = true` e é teleportada ao chefe com `_is_returning` ainda `true`. Ao chamar `release_from_boss(true)`, `_start_returning()` retorna imediatamente por causa do guard `if _has_finished or _is_returning: return`, pulando toda a inicialização de retorno. Se `release_from_boss(false)` for chamado (ex.: morte do jogador), reabilita `collision_shape` enquanto `_is_returning` continua `true` e restaura a velocidade antiga de retorno.
- **Correção sugerida:** Recusar captura quando `_is_returning` for `true` em `capture_for_boss()` (ou limpar `_is_returning = false` ao capturar para que `_start_returning()` reinicialize o retorno corretamente ao soltar).

### 8. [P2] `Pendergast` e `BossHUD` não são removidos nem ocultados antes da cutscene de vitória e da tela de resumo
- **Arquivo e trecho:** `scripts/enemy/pendergast.gd` (`_finish_defeat()`), `scenes/boss/pendergast.tscn` (`BossHUD` em `CanvasLayer` `layer = 15`) e `scripts/world/run_controller.gd` (`_on_final_boss_room_cleared()` / `_advance_after_room()`).
- **Cenário concreto de falha:** Ao derrotar Pendergast, `_finish_defeat()` emite `defeated` e inicia `await get_tree().create_timer(DEFEAT_CLEANUP_DELAY, false).timeout` (pausável). O sinal `defeated` conclui `CombatRoom`, aciona `_notify_final_boss_progression_ready` no mesmo frame (deferred) e `_advance_after_room()` inicia imediatamente `await _play_run_cutscene(&"run_victory")`, pausando a árvore antes que `1.1s` passem. Como o timer de limpeza respeita pausa, ele congela durante toda a cutscene de vitória e toda a tela de resumo; `Pendergast` nunca chama `queue_free()` e seu `BossHUD` (`layer = 15`, exibindo `"PENDERGAST DERROTADO"` e barra `0 / 72`) permanece vivo e visível durante a cutscene e o resumo.
- **Correção sugerida:** Ocultar `$BossHUD` em `_finish_defeat()` (e também durante cutscenes ativas) ou liberar o HUD assim que `defeated` for emitido.

### 9. [P2] Divergência da spec: recorte de HUD (`pendergast-hud.png`) nunca é exibido em lugar nenhum
- **Arquivo e trecho:** `scripts/ui/hud/run_hud_bridge.gd` (linhas 367–372), `scripts/enemy/pendergast.gd` (linhas 107–112), `scenes/boss/pendergast.tscn` (`BossHUD`), `scripts/narrative/dialogue_cutscene.gd` (linha 466) e `scripts/narrative/run_cutscenes.gd`.
- **Cenário concreto de falha:** A spec exige "recorte para o HUD". `pendergast.gd` configura `set_meta(&"hud_portrait", portrait)` usando `pendergast-hud.png`, mas `run_hud_bridge.gd` agora chama `_hud.call("clear_target")` sempre que `nearest.get_node_or_null("BossHUD") != null`. O próprio `BossHUD` em `pendergast.tscn` tem apenas labels e barra de vida (nenhum `TextureRect`/`Sprite2D` para o retrato). Além disso, `dialogue_cutscene.gd` adicionou o branch `elif portrait_key == "pendergast_hud":`, mas `run_cutscenes.gd` usa `"res://assets/boss/pendergast/pendergast-portrait.png"`, deixando o branch morto. Resultado: `pendergast-hud.png` nunca aparece no jogo.
- **Correção sugerida:** Adicionar um `TextureRect` exibindo `pendergast-hud.png` dentro de `Pendergast/BossHUD/Panel` e remover o branch morto `"pendergast_hud"` em `dialogue_cutscene.gd` se não for utilizado.

### 10. [P2] Divergência da spec: música de Pendergast não tem mudança de intensidade nas últimas fases
- **Arquivo e trecho:** `scripts/audio/soundtrack.gd` (`TRACK_PATHS`, `_resolve_context()`) e `scripts/enemy/pendergast.gd` (`_set_phase()`).
- **Cenário concreto de falha:** A spec pede "música própria [...] com loop sem emenda e mudança de intensidade nas últimas fases". O código registra apenas uma faixa única `&"pendergast"` (`pendergast.ogg`) e `_set_phase()` nunca notifica `Soundtrack` nem altera faixa, camada, volume, filtro ou pitch ao entrar nas fases 3 e 4.
- **Correção sugerida:** Adicionar suporte a faixa/camada intensa (ou troca de contexto musical como `&"pendergast_climax"` / variação de mix em `Soundtrack`) disparada por `Pendergast.phase_changed` a partir da fase 3 ou 4.

### 11. [P3] Descritor de `final_boss` só existe após derrotar o Regente, corrompe `exit_offset` e pode ser duplicado em `_next_stage_proposal()`
- **Arquivo e trecho:** `scripts/world/run_controller.gd` — `_next_stage_proposal()` (linhas 489–512) e `_is_boss_room()` (linha 563).
- **Cenário concreto de falha:**
  1. Em `PauseRouteMap` durante todo o Andar 2 (inclusive na sala do Regente), a etapa `final_boss` não aparece no mapa porque só é anexada a `_floor_room_descriptors` depois de derrotar o Regente.
  2. As linhas `final_boss_descriptor["entry_offset"] = float(final_boss_descriptor.get("exit_offset", 496.0))` seguidas de `final_boss_descriptor["exit_offset"] = float(final_boss_descriptor.get("entry_offset", 496.0))` leem o `entry_offset` recém-sobrescrito em vez do valor original.
  3. Como `_is_boss_room()` passou a retornar `true` também para `&"final_boss"`, se `_next_stage_proposal()` for invocado estando já no chefe final (ex.: em um fluxo de erro técnico), ele anexa um segundo `&"final_boss"` em `proposed_descriptors` em vez de retornar proposta inválida.
- **Correção sugerida:** Guardar o `entry_offset` antigo em variável local antes de sobrescrever, recusar `_next_stage_proposal()` quando `_is_final_boss()` for `true`, e considerar incluir o descritor `final_boss` na construção do último andar para o minimapa refletir a rota real.

### 12. [P3] Reentrância e mutação não-deferred durante rotação da arena e derrota simultânea
- **Arquivo e trecho:** `scripts/enemy/pendergast.gd` — `_begin_arena_rotation()`, `_finish_defeat()`, `_take_ball_damage()`, `_take_parried_bolt_damage()`, `_restore_player_after_rotation()`.
- **Cenário concreto de falha:**
  1. `_take_ball_damage()` e `_take_parried_bolt_damage()` não bloqueiam acertos enquanto `arena_rotating == true`. Se Pendergast morrer enquanto `_begin_arena_rotation()` está suspenso em `await get_tree().physics_frame`, o coroutine retoma no frame seguinte (pois `is_inside_tree()` ainda é `true` durante o `DEFEAT_CLEANUP_DELAY`), sem checar `if _defeated_emitted: return`, sobrescrevendo o texto `"PENDERGAST DERROTADO"` por `"ARENA GIRADA..."`.
  2. `_restore_player_after_rotation()` altera `shape.disabled` diretamente (não `set_deferred`), mesmo podendo ser chamado de `_finish_defeat()` dentro do passo de física, e não verifica `if _player.is_dead:` antes de teleportar e restaurar colisões do jogador.
  3. Reabilitar as paredes internas em `_restore_arena_collisions()` não verifica se há uma `RicochetBall` ativa atravessando a área onde a parede rotacionada reaparece.
- **Correção sugerida:** Checar `if not is_inside_tree() or _defeated_emitted: return` após cada `await` em `_begin_arena_rotation()`, usar `set_deferred("disabled", ...)` em `_restore_player_after_rotation()`, ignorar dano durante `arena_rotating` e não restaurar física/colisão se `_player.is_dead`.

### 13. [P3] Ordem de marcação de `_result_pause_owned` em `_show_run_summary` e `_show_legacy_game_over_screen`
- **Arquivo e trecho:** `scripts/world/run_controller.gd` — `_show_run_summary()` (linhas 1226–1228) e `_show_legacy_game_over_screen()` (linhas 1463–1465).
- **Cenário concreto de falha:** Diferente de `_present_technical_error()`, que testa `if not tree.paused:` primeiro e sempre marca posse quando pausa a árvore, `_show_run_summary()` e `_show_legacy_game_over_screen()` fazem `_result_pause_owned = _result_pause_owned or not _has_other_pause_owner()` antes de `if not tree.paused: tree.paused = true`. Se `tree.paused` for `false` enquanto `_has_other_pause_owner()` retornar `true`, a árvore é pausada sem que `_result_pause_owned` vire `true`.
- **Correção sugerida:** Alinhar com `_present_technical_error()`: se `not tree.paused`, definir `_result_pause_owned = true` e `tree.paused = true`; `elif not _has_other_pause_owner(): _result_pause_owned = true`.

### 14. [P3] Aviso visual de `SWING_WARNING` na Fase 4 `DUEL` desenha mira de tiro em vez de linha de duelo; `PERFECT_PARRY_RANGE` exige aproximação extrema
- **Arquivo e trecho:** `scripts/enemy/pendergast.gd` — `_draw()` e `_on_ball_parry_succeeded()` (`PERFECT_PARRY_RANGE = 300.0`).
- **Cenário concreto de falha:**
  1. Em `_draw()`, `if _state == BossState.SWING_WARNING and phase == 1` não inclui `or (phase == 4 and phase_four_mode == PhaseFourMode.DUEL)`, fazendo a Fase 4 `DUEL` cair no `elif phase >= 2` e desenhar a linha de disparo fixo (`WARNING_DRAW_REACH`) mesmo que Pendergast não vá disparar nada.
  2. Em `_on_ball_parry_succeeded()`, o parry perfeito exige `ball.global_position.distance_to(global_position) <= 300.0`. Com o jogador em `X = 176` e Pendergast em `X = 944` (768 px de distância, com `InnerWallWest` e `InnerWallEast` no meio), rebater do lado do jogador nunca ativa parry perfeito — apenas `OVERSPEED_THRESHOLD`.
- **Correção sugerida:** Incluir `(phase == 4 and phase_four_mode == PhaseFourMode.DUEL)` no primeiro branch de `_draw()`, e revisar `PERFECT_PARRY_RANGE` (ou remover a restrição de proximidade se a janela temporal `PERFECT_PARRY_WINDOW` já bastar).

---

## Suspeitas (dependem de código não incluído)

### 15. [Suspeita P1] Mudança incompatível na aridade do sinal `RicochetBall.bounced` (3 -> 4 argumentos)
- **Arquivo e trecho:** `scripts/projectile/ricochet_ball.gd` — `signal bounced(bounce_index: int, impact_position: Vector2, surface_normal: Vector2, collider: Object)` e `bounced.emit(_bounce_count, impact_position, surface_normal, collider)`.
- **Cenário potencial de falha:** Em Godot 4, se qualquer script não incluído no diff (HUD, áudio, cartas/efeitos de build, Supervisor, Regente ou testes) conectar-se a `RicochetBall.bounced` com um callback de 3 parâmetros, o Godot rejeita a chamada em runtime (`Method expected 3 arguments, but called with 4`) e o callback simplesmente deixa de executar.
- **Correção sugerida:** Verificar todos os conectores de `bounced` no projeto ou manter `bounced` com 3 argumentos e emitir um novo sinal separado (ex.: `bounced_with_collider`) para Pendergast.

### 16. [Suspeita P1] `collision_mask = 2` nos rebites da Fase 3 / Fase 4 `MAGNET` após o parry do jogador
- **Arquivo e trecho:** `scripts/enemy/pendergast.gd` — `_fire_ranged_attack()`: `bolt.collision_mask = 2`.
- **Cenário potencial de falha:** Depende de como `HostileRivet` altera `collision_mask` quando o jogador rebate o rebite:
  - Se `HostileRivet` reescrever `collision_mask` incluindo a camada 1 (mundo), o rebite devolvido pelo jogador colidirá em `InnerWallWest`/`InnerWallEast` antes de atingir Pendergast (e lembre que `InnerWallEast` cobre `Y=[120, 520]` logo à frente de Pendergast).
  - Se `HostileRivet` não adicionar a camada 8 (inimigos) explicitamente e depender de bits pré-existentes na máscara, o rebite nunca acertará Pendergast (`collision_layer = 8`), travando a Fase 3.
- **Correção sugerida:** Inspecionar o método de parry em `scripts/projectile/hostile_rivet.gd` para garantir que o rebite amigável atinja camada 8 e atravessar (ou contornar) as paredes internas da arena.

### 17. [Suspeita P2] Supressão do painel de alvo em `run_hud_bridge.gd` para chefes anteriores e sobreposição de `CombatRoom/HUD` com `BossHUD`
- **Arquivo e trecho:** `scripts/ui/hud/run_hud_bridge.gd` (linhas 369–372) e `scenes/boss/arena_pendergast.tscn` (`CombatRoom/HUD`).
- **Cenário potencial de falha:**
  1. Se `Supervisor` ou `Regente` também tiverem um nó filho chamado `BossHUD`, a nova checagem `nearest.get_node_or_null("BossHUD") != null` ocultará o painel genérico de alvo deles também, podendo remover informações/retrato esperados.
  2. Em `arena_pendergast.tscn`, `CombatRoom/HUD/StatusLabel` (`X=[32, 560], Y=[54, 88]`) sobrepõe `Pendergast/BossHUD/Panel` (`X=[304, 848], Y=[18, 110]` em 1152 px), caso `run_hud_bridge.gd` não oculte `CombatRoom/HUD` (e certamente sobrepõe rodando a arena isolada).
  3. Se `DialogueCutscene` usar um `CanvasLayer.layer <= 15`, o `BossHUD` (`layer = 15`) ficará desenhado por cima das cutscenes `pendergast_intro` e `run_victory`.
- **Correção sugerida:** Conferir os layers de `DialogueCutscene` e dos demais chefes, e ocultar `BossHUD` durante cutscenes.

### 18. [Suspeita P2] Sobreposição de coordenada no minimapa do Andar 2 e colisão do jogador com os vãos de `InnerWallWest`
- **Arquivo e trecho:** `scripts/world/run_controller.gd` (`final_boss_descriptor["coord"] = ... + boss_exit`) e `scenes/boss/arena_pendergast.tscn` (`InnerWallWest` deixando vão de 40 px abaixo e 56 px acima).
- **Cenário potencial de falha:**
  1. Depende de `RoomRunLayout.build_floor`: se `boss_coord + boss_exit` já estiver ocupado por outra sala do Andar 2, o nó de `final_boss` será desenhado sobreposto a outra sala em `PauseRouteMap`.
  2. Depende da altura da `CollisionShape2D` de `Player`: se o jogador tiver altura `> 40 px`, ele não consegue passar por baixo de `InnerWallWest` (`Y = [520, 560]`), e se tiver `> 56 px` não passa nem por cima (`Y = [64, 120]`), ficando confinado no quadrante esquerdo (`X = [64, 260]`) durante todas as Fases 1–3.
- **Correção sugerida:** Garantir coordenada livre para o `final_boss` no layout do Andar 2 e conferir a altura de colisão do jogador frente aos vãos de `InnerWallWest`.

### 19. [Suspeita P3] Reinício de run durante `await _play_run_cutscene(&"run_victory")` e música ao abrir `arena_pendergast.tscn` isolada
- **Arquivo e trecho:** `scripts/world/run_controller.gd` (linha 1043) e `scripts/audio/soundtrack.gd` (linhas 101–107).
- **Cenário potencial de falha:**
  1. Se `restart_run()` reinicializar o mesmo nó `RunRoot` sem destruí-lo enquanto `_advance_after_room()` aguarda `await _play_run_cutscene(&"run_victory")`, `is_inside_tree()` e `not is_queued_for_deletion()` continuam verdadeiros e `_show_victory_screen()` pode abrir sobre a nova run.
  2. Em `soundtrack.gd`, ao rodar `arena_pendergast.tscn` diretamente sem `RunRoot`, a cena `Main` não tem `get_boss_music_context()`, caindo no loop do grupo `&"boss_enemy"` (linhas seguintes não incluídas), que pode tocar `&"regente"` (por `floor_theme_override = 2`) em vez de `&"pendergast"`.
- **Correção sugerida:** Validar um token/geração de run após o `await` da cutscene de vitória e checar `boss is Pendergast` no fallback de `soundtrack.gd`.
