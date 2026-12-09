SNAPSHOT: f2d4e87bf80e7e8c6740375ec76bcb833c517569097e17441994bc97cb1f3292 21a6019622d5e117799f25ae597b8d83e264566b6daee61a89c0ec56ae0dc40f 5d67ed7147cb5466ae3b87f6d1e11a883089fa2813ed629490901320722d18a6 5f0ed57dbf31f447876d4baa3af0eaaf7535fe4f6437f4802d49c1b35898c8b3

### Achados confirmados pelo material

1. **[P1] Janela de 0,2 s na transição de fase 2 descarta desarmes de relé — quebra o auto-rearme e pode causar softlock permanente**
   - **Local:** `scripts/enemy/regente_cobre.gd:35-37, 244-251, 287-300` e `scripts/enemy/substation_relay.gd:31-49`
   - **Cenário concreto de falha:** Em `_start_phase_two()`, o Regente entra em `State.PHASE_TRANSITION` por `PHASE_TRANSITION_DURATION = 1.0 s`, mas chama `_rearm_relays()`, que inicia `begin_arming(REARM_WARNING)` com `REARM_WARNING = 0.8 s`. Em `t = 0.8 s`, os três relés concluem o rearme e voltam a `RelayState.ENERGIZED` enquanto o chefe ainda permanece `0.2 s` (12 frames a 60 fps) em `PHASE_TRANSITION`. `SubstationRelay.take_damage()` aceita acertos assim que o relé fica `ENERGIZED`, passa o relé para `TRIPPED` e emite `tripped(self)`, mas `RegenteCobre._on_relay_tripped()` retorna cedo porque `_state == State.PHASE_TRANSITION`.
     - Se 1 ou 2 relés forem acertados nessa janela (comum com a bola ainda ricocheteando após o combo de sobrecarga), `schedule_auto_rearm(7.0)` nunca é chamado e esses relés ficam permanentemente desarmados na fase 2, violando a spec.
     - Se os 3 relés forem acertados nessa janela, nenhum recebe `schedule_auto_rearm` e `_begin_overload()` nunca dispara. Em `t = 1.0 s`, o Regente sai de `PHASE_TRANSITION` para `IDLE` blindado (`is_shielded() == true`) com os 3 relés presos em `TRIPPED` (rejeitando qualquer novo acerto). A sobrecarga nunca mais inicia e a luta/run trava em **softlock**.
   - **Correção sugerida:** Só chamar `_rearm_relays()` ao encerrar `PHASE_TRANSITION` (ou passar `maxf(REARM_WARNING, PHASE_TRANSITION_DURATION)` em `_start_phase_two()` para manter os relés em `ARMING` durante toda a transição). Como defesa adicional, ao sair de `PHASE_TRANSITION`, reconciliar os relés já `TRIPPED` (iniciar sobrecarga se todos estiverem desarmados, ou agendar `schedule_auto_rearm` nos desarmados).

2. **[P3] Som de impacto (`ENEMY_HIT`) duplicado quando uma faísca devolvida desarma um relé**
   - **Local:** `scripts/enemy/substation_relay.gd:44-49` e `scripts/projectile/hostile_rivet.gd:161-173`
   - **Cenário concreto de falha:** `SubstationRelay.take_damage()` dispara diretamente `CombatFeedbackScript.play_sfx(..., SoundKind.ENEMY_HIT, self)` e retorna `true`. Em seguida, `HostileRivet._apply_impact()` recebe `damage_result == true` e também enfileira `CombatFeedbackScript.enqueue(..., EffectKind.ENEMY_HIT, ..., accepted_hit_sound_kind(target), self)`. O mesmo acerto toca dois efeitos sonoros simultâneos (diferente de `RegenteCobre.take_damage()`, que delega o feedback de acerto aceito ao chamador).
   - **Correção sugerida:** Remover o `play_sfx(..., ENEMY_HIT)` de dentro de `SubstationRelay.take_damage()` e deixar o feedback de acerto com o projétil/bola (ou usar um som exclusivo de comutação de relé, se a intenção for diferenciar do impacto comum).

3. **[P3] Recorte inconsistente da linha 3 de `estrutura.png` em plataformas da Subestação com altura > 24 px**
   - **Local:** `scripts/world/factory_surface_visual.gd:95-105` vs `133-136`
   - **Cenário concreto de falha:** Em `_draw_block()`, quando `substation_theme == true`, a faixa inferior recorta a linha 3 (`y = 96..128`) a partir da **base** (`bottom_source_y = 96.0 + SOURCE_TILE_SIZE - bottom_source_height`), assumindo que o acabamento inferior está encostado em `y = 128`. Já `_draw_platform()`, quando `surface_size.y > 24.0` (`source_height > lip_height`), recorta a linha 3 a partir do **topo** (`source_y = 96.0`, altura `trim_height`). Qualquer plataforma do andar 2 mais espessa que 24 px desenha o miolo superior da linha 3 em vez da borda inferior de acabamento.
   - **Correção sugerida:** Alinhar `_draw_platform()` usando `96.0 + SOURCE_TILE_SIZE - trim_height` (ou corrigir `_draw_block()` caso o acabamento esteja no topo da linha 3).

4. **[P3] Sinal `overload_ended` não é emitido quando o Regente morre durante `OVERLOAD`**
   - **Local:** `scripts/enemy/regente_cobre.gd:287-319`
   - **Cenário concreto de falha:** `_start_phase_two()` verifica `if was_overloaded: overload_ended.emit()`, mantendo o par `overload_started`/`overload_ended` balanceado. Porém, `_finish_defeat()` (que na prática sempre ocorre durante `State.OVERLOAD`, único estado que aceita dano) não emite `overload_ended`. Qualquer consumidor ou teste que monitore esse par de sinais fica com estado de sobrecarga pendente após a morte do chefe.
   - **Correção sugerida:** Em `_finish_defeat()`, se `_state == State.OVERLOAD`, emitir `overload_ended.emit()` antes de `defeated.emit()`.

5. **[P3] Divergências menores de comportamento/feedback no Regente e relés**
   - **Local:** `scripts/enemy/substation_relay.gd:82-86`, `scripts/enemy/regente_cobre.gd:218-221, 276-280, 389-406`
   - **Cenários concretos:**
     - **Auto-rearme da fase 2 leva 7,6 s em vez de 7,0 s:** Após `_auto_rearm_remaining` zerar aos `7.0 s`, `substation_relay.gd:86` ainda inicia `begin_arming(0.6)`, adiando a reenergização efetiva para `7.6 s` (a spec diz "reenergiza sozinho após 7 s"). Se o aviso de 0,6 s for desejado dentro dos 7 s, iniciar `begin_arming(0.6)` aos 6,4 s.
     - **Acertos silenciosos após o teto de 12 de dano:** Quando `_overload_damage_taken == 12`, `take_damage()` retorna `false` silenciosamente até o fim dos 3,2 s / 2,6 s de `OVERLOAD`, sem flash, som ou dica — dando impressão de falha de detecção de acerto para builds de alto dano. Sugestão: dar feedback discreto (ex.: som de escudo ou dica de limite) ou encerrar a sobrecarga quando o teto é atingido (se aceitável pela spec).
     - **Recuperação pós-sobrecarga ignora a fase 2:** `_end_overload()` fixa `_state_remaining = RECOVERY_DURATION` (`0.7 s`), enquanto `_finish_attack()` usa `RECOVERY_DURATION_PHASE_TWO` (`0.5 s`).
     - **Áudio empilhado nas faíscas:** `_fire_sparks()` chama `spark.launch()` 3 vezes no mesmo frame, disparando 3 instâncias simultâneas de `GameAudio.play_world(&"enemy_fire", ...)` (em `hostile_rivet.gd:46`).

---

### Suspeitas que dependem de código não fornecido

1. **[Suspeita P1/P2] Colisão dos relés com plataformas herdadas e com o jogador na `arena_regente.tscn` (ou ponto cego das ondas de garra)**
   - **Local:** `scenes/boss/arena_regente.tscn:165-175`, `scenes/boss/substation_relay.tscn`, `scripts/enemy/regente_cobre.gd:351-358`
   - **O que depende de código ausente:** As coordenadas das plataformas herdadas de `arena_supervisor.tscn` e a `collision_mask` de `scenes/player.tscn` não foram fornecidas.
     - `RelayWest` `(100, 300)` e `RelayEast` `(1052, 300)` são `StaticBody2D` (`40×60`, `collision_layer = 8`) a apenas `16 px` das paredes laterais (`x = 64` e `1088`). Se o jogador colide com a camada 8 (como sugere o comentário em `regente_cobre.gd:378`), verificar se os relés não obstruem plataformas laterais nem prendem o jogador no vão de 16 px.
     - No caso inverso (se o jogador **não** colidir com a camada 8), ficar sobre o centro do Regente (`|dx| < 26 - meia_largura_jogador`) desvia de ambas as ondas de garra, que nascem em `±44 px` com meia-largura `18 px` (cobrindo a partir de `±26 px` para fora).

2. **[Suspeita P2] `WallVisuals/CeilingVisual` e `Left/RightWallVisual` com o atlas 7×4 `estrutura.png` e ordem de `_ready()`**
   - **Local:** `scripts/world/main.gd:1526-1540` e `scenes/boss/arena_regente.tscn:65-85`
   - **O que depende de código ausente:** `factory_wall_visual.gd` e `factory_ceiling_visual.gd` não foram fornecidos.
     - `Main._apply_floor_theme()` roda em `Main._ready()` (depois do `_ready()` dos filhos) e faz `wall.set("atlas_texture", ...)` / `ceiling.set("atlas_texture", ...)` sem chamar `queue_redraw()`. Se esses scripts construírem subnós/caches em `_ready()` ou não chamarem `queue_redraw()` no setter, salas comuns do andar 2 podem manter o visual do andar 1.
     - `CeilingVisual` troca apenas `atlas_texture` para `estrutura.png` (grade 7×4: tampas 0 e 6, acabamento na linha 3), sem ajustar `atlas_coordinates` ou tema. Se `factory_ceiling_visual.gd` depender do layout do atlas do andar 1 (tampa direita na coluna 2, acabamento na linha 2), o teto amostrará tiles errados no andar 2 e em `arena_regente.tscn`.
     - Conferir também se `atlas_coordinates` `(1, 1)` e `(5, 1)` (miolos, não tampas `0` e `6`) em `LeftWallVisual`/`RightWallVisual` são intencionais com `estrutura.png`.

3. **[Suspeita P2] Estado remanescente ou escala em `FactoryFloorBackground.apply_floor_texture()`**
   - **Local:** `scripts/world/factory_floor1_background.gd:63-74`
   - **O que depende de código ausente:** As linhas 1–59 de `factory_floor1_background.gd` e `scenes/main.tscn` não foram fornecidas. Como `FactoryFloorBackground._ready()` executa antes de `Main._ready()`, qualquer outro nó filho criado para `_glass_gallery`, ou ajuste de `scale`/`offset`/`region_enabled` feito para a resolução dos fundos do andar 1, não é revertido por `apply_floor_texture()` ao trocar para `subestacao.png` (`576×324`).

4. **[Suspeita P2] Premissas de `BodySprite` e interação com `HoverBob` em `TrainingTarget` e `RivetWorker`**
   - **Local:** `scripts/enemy/floor2_variants.gd:46-74` e `scripts/enemy/hover_bob.gd`
   - **O que depende de código ausente:** `scenes/training_target.tscn`, `scenes/rivet_worker.tscn` e o restante de `rivet_worker.gd` não foram fornecidos. `Floor2Variants` posiciona `BodySprite` assumindo `scale = Vector2(2, 2)`, `offset = Vector2.ZERO` e `texture_filter = NEAREST` herdados da cena base, e `HoverBob` sobrescreve `BodySprite.position.y` todo `_process()`. Se `RivetWorker` animar `BodySprite.position.y` ou tocar uma animação fora de `{idle, walk, aim, fire, recovery}`, haverá conflito visual ou erro de animação ausente.

5. **[Suspeita P2] Aceitação de dano com `source` no grupo `"player"` que não seja faísca devolvida**
   - **Local:** `scripts/enemy/substation_relay.gd:35-36` e `scripts/enemy/regente_cobre.gd:211-213`
   - **O que depende de código ausente:** `player.gd`, `racket_controller.gd` e upgrades de build não foram fornecidos. Ambos os scripts identificam "faísca devolvida" apenas por `source.is_in_group("player")`. Se existir qualquer ataque direto do jogador ou efeito de upgrade que chame `take_damage(amount, player)`, ele desarmará relés e ferirá o Regente sem bola nem faísca devolvida.

6. **[Suspeita P3] Falta de guarda em `main.gd` para exclusividades do andar 1 (`Guarda de Eixo` e `moving_targets`)**
   - **Local:** `scripts/world/main.gd:1281-1292`
   - **O que depende de código ausente:** O trecho de `run_controller.gd` que gera `room_objective` e `ranged_enemy_variant` não foi fornecido (o QA com 2 seeds não gerou nenhum no andar 2). Contudo, `main.gd` não valida `get_floor_index() != SUBSTATION_FLOOR` antes de chamar `_configure_target_objective()` ou `_configure_ranged_enemy_variant()` — se um descritor do andar 2 vier com `ranged_enemy_variant`, `ShaftGuard` substituirá o `Arco-Volta`.

7. **[Suspeita P3] Vazamento de instâncias e recursos reportado ao encerrar o QA**
   - **Local:** Log de QA (`WARNING: 18 ObjectDB instances were leaked at exit`, `ERROR: 6 resources still in use at exit`) e caches estáticos em `scripts/enemy/floor2_variants.gd:25-28` / `scripts/audio/soundtrack.gd:33`
   - **O que depende de código ausente:** Sem a saída `--verbose` nem o script de QA, não dá para atribuir a origem exata do leak, mas vale rodar o QA com `--verbose` para confirmar que não foi introduzido por `Floor2Variants` (`static var` retendo `SpriteFrames`/`AtlasTexture`) ou pela `arena_regente.tscn`.
