SNAPSHOT: alteracoes.diff=21351a17083c2e169844b23acdde3683c044d06ed6c356b4bf75739c88dd0dd3 novos_arquivos.txt=7fa3362a5f44c66eb7c980d0fb9726633d1896106228a7dc9b39f40b1f51c609 contexto.txt=5dcf397679f61c3a46ead167482bfb4a92e973bbf36e7d7239a908b24a63f94d

## Achados confirmados pelo texto

### 1. [P1] Softlock permanente em `get_tree().paused = true` se `_play_run_cutscene(..., true)` retornar cedo
- **Arquivo e trecho:** `scripts/world/run_controller.gd`, `_finish_managed_transition()` (linhas ~1474–1484) e `_play_run_cutscene()` (linhas ~1509–1519):
  ```gdscript
  _owned_transition_pause = false
  call_deferred("_play_run_cutscene", cutscene_id, true)
  return
  ```
  ```gdscript
  func _play_run_cutscene(cutscene_id: StringName, pause_already_owned: bool = false) -> void:
      if cutscene_id.is_empty() or _shown_run_cutscenes.has(cutscene_id) \
          or is_instance_valid(_active_run_cutscene):
          return
      var definition: Dictionary = RunCutscenesScript.get_cutscene(cutscene_id)
      if definition.is_empty():
          return
      var overlay: DialogueCutscene = DialogueCutsceneScene.instantiate() as DialogueCutscene
      if overlay == null:
          return
  ```
- **Cenário concreto de falha:** `_finish_managed_transition()` transfere a posse da pausa (`_owned_transition_pause = false`, mantendo `tree.paused = true`) para a chamada deferida `_play_run_cutscene(cutscene_id, true)`. Se qualquer um dos 3 `return` iniciais disparar (ex.: cutscene já marcada/ativa até o fim do frame, `definition.is_empty()`, ou falha ao instanciar `DialogueCutsceneScene`), `tree.paused` nunca é restaurado para `false`. Como `PauseMenu._input()` só abre o menu quando `not get_tree().paused`, o jogador fica permanentemente travado sem UI nem resposta ao `ESC`.
- **Correção sugerida:** Em qualquer retorno antecipado de `_play_run_cutscene()` quando `pause_already_owned` for `true` (e não houver `_active_run_cutscene` válido assumindo a pausa), liberar `if tree.paused: tree.paused = false`. Idealmente, validar definição/instância e iniciar a cutscene de forma síncrona (sem `call_deferred`) antes de abrir mão de `_owned_transition_pause`.

### 2. [P1] Timer de `0.9s` na sala de alvos ignora pausa (`process_always = true`) e colide com `PauseMenu`
- **Arquivo e trecho:** `scripts/world/combat_room.gd`, `_on_target_hit()` (linhas ~216–218):
  ```gdscript
  if _required_targets > 0 and _remaining_targets.is_empty():
      await get_tree().create_timer(TARGET_RESULT_REVEAL_SECONDS).timeout
      _clear_room()
  ```
- **Cenário concreto de falha:** Em Godot 4, `SceneTree.create_timer(time_sec)` tem `process_always = true` por padrão. O jogador acerta o último alvo e, durante os `0.9s` de espera, pressiona `ESC` para abrir o `PauseMenu` (`get_tree().paused = true`). O timer continua contando com o jogo pausado e chama `_clear_room()` com o `PauseMenu` ainda aberto. Isso dispara `room_cleared` no `RunController`, abrindo a tela de recompensa ou iniciando transição de sala enquanto `PauseMenu` ainda é dono da pausa. Ao fechar o `PauseMenu`, `_resume()` faz `get_tree().paused = false` com a tela de recompensa ainda visível (deixando o jogo rodar por trás), ou faz `_owned_reward_pause` / `_owned_transition_pause` gravar `false` e corromper a posse da pausa. Além disso, se a sala for descarregada/reiniciada durante os `0.9s`, não há checagem de `is_inside_tree()` após o `await`.
- **Correção sugerida:** Usar `get_tree().create_timer(TARGET_RESULT_REVEAL_SECONDS, false).timeout` (`process_always = false`) e, imediatamente após o `await`, validar `if not is_inside_tree() or _player_was_defeated or _room_was_cleared: return`.

### 3. [P1] Meta `run_dialogue_cutscene_active` na `SceneTree` nunca é limpa se a cutscene ou `RunController` forem liberados durante o `await`
- **Arquivo e trecho:** `scripts/world/run_controller.gd`, `_play_run_cutscene()` (linhas ~1523–1538) e `scripts/ui/pause/pause_menu.gd`, `_input()` (linhas ~201–202):
  ```gdscript
  if created_pause_meta:
      tree.set_meta(RUN_CUTSCENE_ACTIVE_META, cutscene_id)
  ...
  await overlay.finished
  ...
  if created_pause_meta and tree.has_meta(RUN_CUTSCENE_ACTIVE_META):
      tree.remove_meta(RUN_CUTSCENE_ACTIVE_META)
  ```
- **Cenário concreto de falha:** `RUN_CUTSCENE_ACTIVE_META` é gravada no objeto global `SceneTree`, que persiste entre trocas de cena. Se `RunController` ou `overlay` sair da árvore/for liberado antes de `overlay.finished` emitir (ex.: troca de cena, abort de run ou erro técnico), a continuação após o `await` nunca executa. A meta permanece na `SceneTree` pelo resto da sessão, fazendo `PauseMenu._input()` retornar imediatamente em todo `ESC` (desabilitando o menu de pausa permanentemente em todas as telas seguintes) e mantendo `tree.paused = true`.
- **Correção sugerida:** Limpar `RUN_CUTSCENE_ACTIVE_META` e liberar a pausa possuída no `_exit_tree()` do `RunController` (e/ou `DialogueCutscene`), ou substituir a meta global em `SceneTree` por uma consulta de método na `current_scene` (como `is_pause_menu_available()`).

### 4. [P2] Cronômetro da sala de alvos continua rodando durante o atraso de `0.9s` após acertar o último alvo
- **Arquivo e trecho:** `scripts/world/combat_room.gd`, `_process()` (linhas ~77–90) e `_on_target_hit()` (linhas ~205–218):
  ```gdscript
  func _process(delta: float) -> void:
      if clear_mode != ClearMode.TARGETS or _room_was_cleared or _player_was_defeated:
          return
      ...
      elif not _target_timer_expired:
          _target_time_remaining = maxf(_target_time_remaining - delta, 0.0)
          if _target_time_remaining <= 0.0:
              _target_timer_expired = true
              _target_bonus_missed = true
              _update_hud()
  ```
- **Cenário concreto de falha:** O jogador acerta o último alvo com `0.4s` restantes no cronômetro (`_target_time_remaining = 0.4`). `_on_target_hit()` concede o bônus (`_target_bonus_awarded = true`), mas `_room_was_cleared` só vira `true` `0.9s` depois em `_clear_room()`. Durante essa janela, `_process()` continua subtraindo `delta`; `0.4s` depois o tempo zera, marcando `_target_timer_expired = true` e `_target_bonus_missed = true` mesmo com o bônus já conquistado (estado inconsistente com ambas as flags verdadeiras).
- **Correção sugerida:** Interromper o cronômetro em `_process()` assim que `_remaining_targets.is_empty()` (ou quando `_target_bonus_awarded or _target_bonus_missed` for `true`).

### 5. [P2] Acertar o último alvo antes do primeiro `_process` nega o bônus indevidamente
- **Arquivo e trecho:** `scripts/world/combat_room.gd`, `_process()` (linhas ~80–83) e `_on_target_hit()` (linhas ~205–213):
  ```gdscript
  if _required_targets > 0 and _remaining_targets.is_empty():
      if _target_timer_started and not _target_timer_expired and _target_time_remaining > 0.0:
          ...
      else:
          _target_bonus_missed = true
  ```
- **Cenário concreto de falha:** `_target_timer_started` só vira `true` em `_process()`, mas colisões da bola rodam em `_physics_process()` (antes de `_process()` no primeiro frame ativo) e `_target_timer_can_start()` também falha se `_player == null`. Se a sala de alvos for concluída antes de `_target_timer_started` ter virado `true`, o `else` marca `_target_bonus_missed = true` e nega os +4 de sucata mesmo com tempo sobrando. Além disso, fora de um `RunController` (`controller == null`), `_target_bonus_awarded` permanece `false` e o HUD exibe `EXTRA PERDIDO` incorretamente.
- **Correção sugerida:** Se `_on_target_hit()` ocorrer enquanto `not _target_timer_started` e `not _target_timer_expired`, considerar o tempo ainda válido (ou iniciar o timer no primeiro acerto/em `_ready()`).

### 6. [P2] Cutscenes de entrada de sala são ignoradas se `_owned_transition_pause` for `false`
- **Arquivo e trecho:** `scripts/world/run_controller.gd`, `_finish_managed_transition()` (linhas ~1475–1484) e linhas de contexto 991–993 / 1555–1557:
  ```gdscript
  if release_owned_pause and not _run_ended and _owned_transition_pause and tree.paused:
      var cutscene_id: StringName = _cutscene_id_for_room(current_room_instance)
      if not cutscene_id.is_empty() and not _shown_run_cutscenes.has(cutscene_id):
          ...
          call_deferred("_play_run_cutscene", cutscene_id, true)
          return
      tree.paused = false
  ```
- **Cenário concreto de falha:** Se a transição iniciar com `get_tree().paused` já `true` (por exemplo, pela corrida do item 2 ou por outro dono de pausa ainda ativo), `_owned_transition_pause` recebe `false` (linhas 991/1555). Ao finalizar a transição, o `if` inteiro é pulado e as cutscenes `supervisor_intro`, `floor2_arrival` ou `regente_intro` nunca são exibidas.
- **Correção sugerida:** Separar o disparo da cutscene de entrada da condição `_owned_transition_pause`: sempre que `release_owned_pause and not _run_ended`, verificar `_cutscene_id_for_room(current_room_instance)` e passar `pause_already_owned := _owned_transition_pause and tree.paused`.

### 7. [P2] `_play_run_cutscene()` despausa sem checar `_run_ended`/outros donos de pausa e não trata `PauseMenu` aberto em `run_victory`
- **Arquivo e trecho:** `scripts/world/run_controller.gd`, `_advance_after_room()` (linhas ~977–981) e `_play_run_cutscene()` (linhas ~1520–1538):
  ```gdscript
  if _is_final_boss():
      _run_ended = true
      await _play_run_cutscene(&"run_victory")
      _show_victory_screen()
      return
  ```
  ```gdscript
  if owns_pause and tree.paused:
      tree.paused = false
  ```
- **Cenário concreto de falha:**
  1. Se `PauseMenu` estiver aberto no instante em que `_advance_after_room()` dispara `run_victory`, `tree.paused` já é `true`, então `owns_pause` fica `false`. A cutscene roda na camada 350 sobre o `PauseMenu` (camada 300), termina sem fechar o `PauseMenu`, e `_show_victory_screen()` abre com o `PauseMenu` ainda ativo por baixo/sobreposto.
  2. Ao contrário da linha 1475 e da linha 1764 (`and not _run_ended`), `_play_run_cutscene()` faz `tree.paused = false` sem checar `_run_ended` nem outros donos (`_technical_error_pause_owned`, `_active_reward_screen`), podendo despausar o jogo atrás de outra tela modal se o estado mudar durante o `await`.
- **Correção sugerida:** Não despausar ao fim de `_play_run_cutscene()` quando `_run_ended`, `_technical_error_pause_owned` ou `_active_reward_screen` estiverem ativos (no caso de `run_victory`, manter a pausa continuamente até `_show_victory_screen()`), e garantir que `PauseMenu` seja fechado antes de iniciar `run_victory`.

### 8. [P2] Botão `PULAR · ESC` recebe foco inicial e faz `ui_accept` no controle pular a cutscene inteira
- **Arquivo e trecho:** `scripts/narrative/dialogue_cutscene.gd`, `_ready()` (linha ~78) e `_input()` (linhas ~253–270):
  ```gdscript
  _skip_button.grab_focus.call_deferred()
  ```
  ```gdscript
  func _input(event: InputEvent) -> void:
      if _finishing:
          return
      if event is InputEventKey:
          ...
  ```
- **Cenário concreto de falha:** `_skip_button` recebe foco de GUI assim que a cutscene abre. Como `_input()` só intercepta `InputEventKey`, um jogador usando controle/gamepad que aperta `ui_accept` (botão A/confirmar) para avançar o texto não entra no `if event is InputEventKey`; o evento vai para o sistema de foco de GUI, aciona `_skip_button` e pula a cutscene inteira. Além disso, `ui_cancel` no controle também não funciona.
- **Correção sugerida:** Definir `_skip_button.focus_mode = Control.FOCUS_NONE` (não dar foco inicial ao botão destrutivo de pular) e tratar `event.is_action_pressed(&"ui_accept")` e `event.is_action_pressed(&"ui_cancel")` fora do filtro `if event is InputEventKey:` (respeitando `not event.is_echo()`).

### 9. [P2] Pular a introdução de chefe via `PULAR · ESC` ou `ESC` pula também todo o diálogo (divergência da spec)
- **Arquivo e trecho:** `scripts/narrative/dialogue_cutscene.gd`, `_ready()` (linha ~70) e `_input()` (linhas ~259–262) vs `spec.md` seção 5:
  ```gdscript
  _skip_button.pressed.connect(_finish_scene)
  ...
  if is_escape or event.is_action_pressed(&"ui_cancel"):
      get_viewport().set_input_as_handled()
      _finish_scene()
      return
  ```
- **Cenário concreto de falha:** A spec define: *"Antes do diálogo do Supervisor e do Regente, uma introdução cinematográfica curta (cerca de 2,5 s) [...] Pode ser pulada; o diálogo vem em seguida."* Durante `_intro_playing == true`, o único botão visível é `PULAR · ESC`, e tanto clicar nele quanto apertar `ESC` chama `_finish_scene()`, abortando também o diálogo inteiro (inclusive a dica dos 3 relés em `regente_intro`). Apenas `Enter`/`Space`/`E`/clique fora do botão chama `_begin_dialogue_from_intro()`, sem indicação visual.
- **Correção sugerida:** Enquanto `_intro_playing` for `true`, fazer `_skip_button.pressed` e `ESC`/`ui_cancel` chamarem `_begin_dialogue_from_intro()` (passando ao diálogo conforme a spec), e só chamar `_finish_scene()` quando o diálogo já estiver ativo.

### 10. [P2] `Robusto` altera `max_health` sem atualizar `health`
- **Arquivo e trecho:** `scripts/enemy/elite_modifiers.gd`, `apply_to_enemy()` (linhas ~24–26):
  ```gdscript
  if modifier == ROBUST and _has_property(enemy, &"max_health"):
      var current_maximum := maxi(int(enemy.get("max_health")), 1)
      enemy.set("max_health", ceili(float(current_maximum) * ROBUST_HEALTH_MULTIPLIER))
  ```
- **Cenário concreto de falha:** `apply_to_enemy()` nunca atualiza a propriedade `health`. Se `configure_level()` já tiver preenchido `health` com a vida base e `_ready()` não sobrescrever `health = max_health` incondicionalmente (ou se `apply_to_enemy()` for chamado em um inimigo já na árvore/instanciado dinamicamente), o inimigo `Robusto` entra em combate com a vida normal em vez de +50%.
- **Correção sugerida:** Após atualizar `max_health`, também definir `enemy.set("health", new_maximum)` quando `_has_property(enemy, &"health")`.

### 11. [P2] `Acelerado` em `TrainingTarget` não acelera os ataques (divergência da spec)
- **Arquivo e trecho:** `scripts/world/training_target.gd` (linhas ~268–275, ~770, ~1505) e `scripts/enemy/elite_modifiers.gd` (linhas ~27–38):
  - Em `training_target.gd`, `_elite_speed_multiplier` só é usado em `_jump_cooldown_remaining`, `PURSUIT_SPEED` e `PATROL_SPEED`. Nada em `match _attack_state:` foi alterado.
- **Cenário concreto de falha:** A spec exige: *"Acelerado: move e ataca cerca de 30% mais rápido, sem encurtar os avisos abaixo do mínimo legível."* Um `TrainingTarget` com modificador `accelerated` se move e pula mais rápido, mas seu ciclo/cadência de ataque não é acelerado (a menos que possua uma propriedade `recovery_duration` externa não visível no diff, e mesmo assim sem afetar cooldowns/investidas próprias).
- **Correção sugerida:** Aplicar `_elite_speed_multiplier` também ao cooldown/recuperação de ataque do `TrainingTarget`, preservando um piso mínimo legível para o aviso/telegraph do golpe.

### 12. [P2] `Blindado` faz `take_damage()` retornar `false` ao absorver o primeiro acerto
- **Arquivo e trecho:** `scripts/enemy/rivet_worker.gd` (linhas ~138–140) e `scripts/world/training_target.gd` (linhas ~204–206):
  ```gdscript
  func take_damage(amount: int, _source: Node = null) -> bool:
      if _defeated_emitted or health <= 0 or amount <= 0:
          return false
      if EliteModifiers.absorb_first_hit(self):
          return false
  ```
- **Cenário concreto de falha:** O retorno `false` torna um golpe absorvido pela armadura indistinguível de um golpe ignorado (inimigo morto ou dano `<= 0`). Qualquer chamador (bola, rebite aparado, ataque corpo a corpo) que dependa de `take_damage() == true` para consumir o projétil, quicar a bola, aplicar hitstop ou registrar cooldown de colisão tratará o acerto como não ocorrido — permitindo que o mesmo projétil/bola continue sobreposto e acerte novamente no frame físico seguinte, quebrando a armadura e aplicando dano completo com um único ataque (ver também suspeita 6).
- **Correção sugerida:** Retornar `true` quando `EliteModifiers.absorb_first_hit(self)` absorver o acerto (pois o golpe foi validamente interceptado e consumido pelo inimigo), ou expor um enum/resultado explícito caso algum chamador precise diferenciar quebra de armadura de perda de HP.

### 13. [P2] `EliteDeathExplosion` não libera `_pending_elite_effects` se removida antes de terminar (risco de travar conclusão da sala)
- **Arquivo e trecho:** `scripts/enemy/elite_explosion.gd` (linhas ~25–33 e ~60–65):
  ```gdscript
  func _process(delta: float) -> void:
      _elapsed += delta
      if not _detonated and _elapsed >= _warning_seconds:
          _detonate()
      if _elapsed >= _warning_seconds + 0.18:
          _finish_effect()
          queue_free()
  ```
- **Cenário concreto de falha:** `_finish_effect()` só é chamado ao concluir o temporizador em `_process()`. Se o nó `EliteDeathExplosion` for liberado/removido antecipadamente por qualquer limpeza de cena ou efeito antes de completar `0.68s`, `complete_pending_elite_effect()` nunca roda, `_pending_elite_effects` permanece `> 0` em `CombatRoom` e `_clear_room()` fica bloqueado indefinidamente.
- **Correção sugerida:** Adicionar `_exit_tree()` em `elite_explosion.gd` chamando `_finish_effect()` apenas se `is_instance_valid(_encounter) and not _encounter.is_queued_for_deletion()` (evitando emitir `room_cleared` durante o descarregamento inteiro da sala).

### 14. [P3] `managed_encounter.elite_room` é marcado antes de checar `_target_objective_active`
- **Arquivo e trecho:** `scripts/world/main.gd`, `configure_run_managed()` (linhas ~1280–1285 vs ~1308):
  ```gdscript
  var elite_room := bool(room_descriptor.get("elite", false)) \
      and StringName(room_descriptor.get("room_kind", &"combat")) == &"combat" \
      and not fixed_boss_arena
  var managed_encounter := get_node_or_null("CombatRoom") as CombatRoom
  if managed_encounter != null:
      managed_encounter.elite_room = elite_room
  ...
  if elite_room and not _target_objective_active:
      _apply_managed_elite_modifiers()
  ```
- **Cenário concreto de falha:** Se algum descritor (ex.: teste/debug ou regressão no gerador) tiver `elite: true` numa sala de alvos, `_apply_managed_elite_modifiers()` não roda, mas `CombatRoom` ainda exibe o banner `"ELITE"` na entrada.
- **Correção sugerida:** Atribuir `managed_encounter.elite_room = elite_room and not _target_objective_active` apenas depois de `_target_objective_active` ser calculado.

### 15. [P3] Explosão de elite fica condicionada a `_run_controller_managed`, sem SFX e com checagem apenas ponto-a-ponto
- **Arquivo e trecho:** `scripts/world/main.gd` (linhas ~1937–1944) e `scripts/enemy/elite_explosion.gd` (linhas ~50–58):
  - `EliteModifiers.trigger_on_defeated(enemy)` está dentro de `if _run_controller_managed`, diferentemente dos outros 3 modificadores.
  - `_detonate()` não toca SFX de aviso nem de explosão e mede `player.global_position.distance_to(global_position) <= _radius` apenas de centro a centro (ignorando o raio/altura da hurtbox do jogador em relação ao anel visual).
- **Correção sugerida:** Chamar `EliteModifiers.trigger_on_defeated(enemy)` fora de `if _run_controller_managed`, adicionar feedback sonoro na detonação e usar uma área/distância coerente com o corpo de colisão do jogador.

### 16. [P3] Glitches visuais e de áudio na transição para cutscene e na introdução de chefe
- **Arquivos e trechos:**
  - `scripts/world/run_controller.gd`, `_finish_managed_transition()` (linhas ~1471–1482): libera `_transition_fade_layer` imediatamente e adia `_play_run_cutscene()` com `call_deferred`, causando 1 frame com a arena visível sem fade e sem overlay da cutscene.
  - `scripts/narrative/dialogue_cutscene.gd`, `_prepare_dialogue_transition()` (linhas ~184–198) e `_complete_boss_intro()` (linhas ~201–214): o `DialoguePanel` faz fade-in por `0.20s` completamente vazio (sem retrato/nome/texto) antes de `_show_line(0)` preencher o conteúdo e tingir os personagens inativos; além disso, `_complete_boss_intro()` não reseta `_interlocutor.frame = 0` (ao contrário de `_begin_dialogue_from_intro()`).
  - `scripts/narrative/dialogue_cutscene.gd`, `_process()` (linhas ~103–109): em queda de framerate, o `while` chama `GameAudio.play_ui(&"dialogue")` múltiplas vezes no mesmo frame.
- **Correção sugerida:** Chamar `_play_run_cutscene()` sem `call_deferred`, popular a linha 0 (com `visible_characters = 0`) em `_prepare_dialogue_transition()`, resetar `_interlocutor.frame = 0` em `_complete_boss_intro()`, e tocar no máximo um tick de áudio por frame.

---

## Suspeitas (dependem de código não incluído)

### S1. [P1/P2] `_shown_run_cutscenes` pode não ser limpo ao reiniciar uma run
- **Arquivo e trecho:** `scripts/world/run_controller.gd`, linha 105 (`var _shown_run_cutscenes: Dictionary = {}`).
- **Risco:** `_shown_run_cutscenes` não é limpo em nenhum trecho do diff. Se o reinício de run (`KEY_R` ou botão reiniciar no `PauseMenu`) resetar campos do `RunController` in-place (como `_completed_combat_rooms` logo acima) em vez de recarregar a cena inteira, nenhuma das 4 cutscenes tocará nas runs seguintes.
- **Verificação:** Checar se a rotina de restart recarrega a cena (`reload_current_scene`/`change_scene_to_file`) ou limpa `_shown_run_cutscenes.clear()`.

### S2. [P1/P2] `current_stage_index == 1` para `floor2_arrival` pode disparar na 2ª sala em vez da 1ª
- **Arquivo e trecho:** `scripts/world/run_controller.gd`, `_cutscene_id_for_room()` (linha ~1501):
  `if room_kind == &"combat" and current_floor == 2 and current_stage_index == 1:`
- **Risco:** Se `current_stage_index` for 0-based (como os índices de `_floor_room_descriptors`), `floor2_arrival` tocará na segunda sala do andar 2 (ou nem tocará se a segunda sala não for `combat`) em vez da primeira sala exigida pela spec.
- **Verificação:** Confirmar se `current_stage_index` inicia em `1` ou `0` no início de cada andar.

### S3. [P2] `register_temporary_scrap` chamado sem o 2º argumento no time attack pode sofrer teto de sucata da sala
- **Arquivo e trecho:** `scripts/world/combat_room.gd` (linha ~209: `controller.call("register_temporary_scrap", TARGET_TIME_BONUS_SCRAP)`) vs `scripts/world/scrap_pickup.gd` (linhas ~60–64: `controller.call("register_temporary_scrap", amount, not _enemy_drop)`).
- **Risco:** `scrap_pickup.gd` passa `false` no 2º parâmetro para drops de inimigos e `true` para sucata não-inimiga. Se o 2º parâmetro tiver default `true` e impuser limite por sala (ex.: teto de destrutíveis), quebrar objetos na sala de alvos antes de concluir o tempo pode fazer `register_temporary_scrap(4)` retornar `false`, negando o bônus e exibindo `EXTRA PERDIDO`.
- **Verificação:** Conferir a assinatura e o default do 2º parâmetro de `register_temporary_scrap()` em `run_controller.gd` e passar explicitamente `false` se aplicável.

### S4. [P2] Nomes de nós e casts fixos em `_apply_managed_elite_modifiers()` podem excluir reforços ou variantes do andar 2
- **Arquivo e trecho:** `scripts/world/main.gd`, `_apply_managed_elite_modifiers()` (linhas ~1312–1325).
- **Risco:** O método busca apenas `"TrainingTarget" as TrainingTarget`, `"RivetWorker" as RivetWorker`, `"RivetWorkerReinforcement1" as RivetWorker` e `"RivetWorkerReinforcement2" as RivetWorker` logo após `_configure_combat_group()`. Se houver reforços corpo a corpo (`TrainingTargetReinforcement*`), mais de 2 reforços, reforços instanciados depois de `configure_run_managed()` (em `_ready()` ou ondas), ou variantes do andar 2 com outro nome de nó/classe, eles não receberão modificador nem derrubarão sucata dobrada.
- **Verificação:** Conferir `_configure_combat_group()`, `_configure_ranged_enemy_variant()` e `scripts/enemy/floor2_variants.gd`.

### S5. [P2] Nomes de propriedades checadas por `_has_property()` e inicialização de `health` em `_ready()`
- **Arquivo e trecho:** `scripts/enemy/elite_modifiers.gd` (linhas ~24–38): checa silenciosamente `max_health`, `move_speed`, `patrol_speed`, `minimum_shot_interval`, `recovery_duration`.
- **Risco:** Se `TrainingTarget` ou `RivetWorker` usar outro nome para vida máxima (note que `Player` usa `maximum_health` em `combat_room.gd:63`) ou para velocidades de movimento/tiro, o modificador falha silenciosamente sem erro nem warning. Além disso, se `_ready()` não sobrescrever `health = max_health` após `configure_level()`, o bug do item 10 faz `Robusto` não conceder vida extra nenhuma.
- **Verificação:** Conferir as propriedades declaradas e o `_ready()`/`configure_level()` em `rivet_worker.gd` e `training_target.gd`.

### S6. [P2] Reação dos chamadores de `take_damage() == false` no primeiro acerto de `Blindado`
- **Arquivo e trecho:** `scripts/enemy/rivet_worker.gd` (linha ~139) e `scripts/world/training_target.gd` (linha ~205).
- **Risco:** Ligado ao achado 12: se a bola (`ball.gd`) ou projéteis refletidos (`rivet_projectile.gd`) só quicarem/se destruírem/aplicarem cooldown de hit quando `take_damage()` retorna `true`, o golpe que quebra a armadura atravessará ou atingirá novamente no frame seguinte, causando dano imediato.
- **Verificação:** Conferir todos os chamadores de `take_damage()` no projeto.

### S7. [P2] `_show_victory_screen()` após o despausar de `_play_run_cutscene(&"run_victory")`
- **Arquivo e trecho:** `scripts/world/run_controller.gd`, `_advance_after_room()` (linhas ~977–981) e `_play_run_cutscene()` (linhas ~1537–1538).
- **Risco:** `_play_run_cutscene(&"run_victory")` define `tree.paused = false` antes de retornar para `_show_victory_screen()`. Se `_show_victory_screen()` não definir `get_tree().paused = true` imediatamente (sem `await` prévio), a arena volta a rodar por trás da tela de vitória.
- **Verificação:** Confirmar se a linha 1433 (`get_tree().paused = true`) pertence a `_show_victory_screen()` e executa de forma síncrona.

### S8. [P2] Valor de `room_objective` em salas comuns de combate
- **Arquivo e trecho:** `scripts/world/run_controller.gd`, `_assign_elite_encounter()` (linha ~272):
  `if StringName(descriptor.get("room_objective", &"")) != &"": continue`
- **Risco:** Se `RoomRunLayout` preencher `"room_objective": &"combat"` em salas de combate comuns em vez de `&""`/ausente, `eligible_indices` ficará sempre vazio e nenhuma sala de elite será gerada.
- **Verificação:** Confirmar em `room_run_layout.gd` que apenas salas especiais (como alvos) definem `room_objective` não vazio.

### S9. [P3] Caminhos de assets e chaves de áudio referenciados nas cutscenes (fora do texto)
- **Arquivos e trechos:** `scripts/narrative/run_cutscenes.gd` e `scripts/narrative/dialogue_cutscene.gd` (`fundo-caldeira.png`, `fundo-subestacao.png`, `fundo-topo-torre.png`, `pecunia-stage.png`, `pecunia-portrait.png`, `supervisor-dialogue-portrait.png`, `GameAudio.play_ui(&"boss_phase")`, `GameAudio.play_ui(&"dialogue")`).
- **Risco:** Como `load(...) as Texture2D` falha silenciosamente retornando `null`, qualquer divergência de caminho/nome ou chave ausente em `GameAudio` deixará o fundo/retrato invisível ou o impacto/digitação mudo.
- **Verificação:** Conferir a existência exata desses arquivos em disco e o mapeamento das chaves `&"boss_phase"` e `&"dialogue"` em `GameAudio`.
