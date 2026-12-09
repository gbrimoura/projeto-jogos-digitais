# Frente boss-e — correções pós-revisão + remoção do painel do chefe

Você é o implementador desta frente (gpt-6-luna xhigh). **Não abra revisões, subagentes nem outras sessões.** Não faça commit, push nem troca de branch. Não rode testes (o agente principal roda a QA). Ao terminar, responda no formato STATUS/SUMMARY/CHANGED_FILES/TESTS/RISKS/NEXT_STEP do `AGENTS.md`.

Leia antes: `AGENTS.md`, `docs/README.md`, `docs/specs/2026-12-09-chefe-final-pendergast/spec.md` e `plano.md`. Os pareceres brutos estão em `docs/specs/2026-12-09-chefe-final-pendergast/pareceres/r1/sol.texto.md` e `neon.texto.md` (são material de análise; só implemente o que está listado abaixo).

Valores numéricos novos são **valores de teste**; marque-os assim em comentário.

## Arquivos autorizados

- `scripts/enemy/pendergast.gd`
- `scenes/boss/pendergast.tscn`
- `scenes/boss/arena_pendergast.tscn`
- `scripts/projectile/ricochet_ball.gd`
- `scripts/world/run_controller.gd`
- `scripts/ui/hud/run_hud_bridge.gd`
- `scripts/narrative/dialogue_cutscene.gd`
- `scripts/audio/soundtrack.gd`
- `assets/boss/pendergast/audio/` (nova faixa/variante e o script em `audio/source/`)

Preserve mudanças alheias. Há outra sessão trabalhando no sistema de save em paralelo neste mesmo checkout: **não edite** arquivos de save/menu principal nem `scripts/world/main.gd`, `scripts/ui/pause/pause_menu.gd`.

## 0. Pedido do usuário: "tire a label do boss"

Remova o painel próprio de Pendergast (`BossHUD` em `scenes/boss/pendergast.tscn`: `PhaseLabel`, `HintLabel`, `HealthBar`, `HealthText`, o `PanelContainer` e o `CanvasLayer`). Pendergast passa a usar o HUD genérico de chefe, como Supervisor e Regente (nome, vida e o recorte `hud_portrait` já configurado em `_ready()`).
- Em `pendergast.gd`, remova os `@onready` do painel e adapte `_hint()`/`_refresh_hud()`/`_update_default_hint()` para não dependerem dele (pode remover o texto de dica; os avisos visuais — linha da raquete, marcador do ímã, brilho dos refletores — continuam).
- Em `run_hud_bridge.gd`, desfaça o desvio que escondia o painel genérico quando o chefe tinha `BossHUD` (bloco "Bosses with a dedicated phase HUD..."). Confirme que o HUD genérico mostra nome "PENDERGAST", vida atual/máxima e o retrato.
- Em `dialogue_cutscene.gd`, remova o ramo morto `portrait_key == "pendergast_hud"` se nada o usa.

## 1. Geometria da arena giratória (P1)

`scenes/boss/arena_pendergast.tscn` hoje: área jogável x 64..1088, y 64..560 (teto `CeilingBand` até y=64, piso a partir de y=560); pivô `RotatingArena` em (576, 320); paredes internas 32×400 em x=±300; plataforma 420×24 em y=+140; Pendergast em (944, 560) com hitbox aprox. x 878..1010, y 414..554; jogador cápsula raio 14, altura 76, spawn (176, 560).

Defeitos confirmados:
- As paredes internas prendem o jogador no quadrante esquerdo (vãos de 40 px embaixo e 56 px em cima, menores que os 76 px do jogador).
- `InnerWallEast` (x 860..892, y 120..520) fica na frente de Pendergast e bloqueia bola rebatida e rebites devolvidos (o rebite amigável usa máscara 9 = mundo + dano). Na fase 3 isso pode impedir todo o dano.
- A 90°/270° as paredes giradas ficam enterradas no teto (y 4..36) e no piso (y 604..636); refletores das bordas também saem da área útil.
- Refletores dos padrões 0 e 2 nascem dentro das paredes internas.

Refaça a geometria interna para que, **nas quatro orientações** (0/90/180/270):
- Todas as peças giradas fiquem dentro da área útil (pivô centrado na área útil, ~ (576, 312); raio máximo coerente com a semi-altura de 248 px), sem enterrar no piso/teto.
- O jogador consiga circular pela arena (vãos ≥ ~110 px onde ele precisa passar) e nunca fique preso; nada gire para cima do spawn de proteção (176, 560) nem do corpo de Pendergast.
- Nada fique entre a zona do jogador e o núcleo de Pendergast de forma a bloquear sempre a bola/rebite devolvido; mantenha uma linha livre até o núcleo.
- "O que era parede vira chão": pelo menos uma peça vertical em 0° vira superfície horizontal pisável acessível em 90°, e vice-versa.
- Os refletores (filhos de `RotatingArena`) e as três posições de `_reposition_reflectors()` fiquem fora das peças internas e alcançáveis em todos os ângulos.
Mantenha o visual metal/latão atual das peças (ajuste polígonos/linhas ao novo tamanho).

## 2. Refletores sem colisão no início da fase 4 (P1/P2, Sol 1 + Neon 1)

`_set_phase(4)` chama `_set_reflectors_active(true)` (set_deferred) e logo `_begin_arena_rotation()`, que lê `shape.disabled` ainda `true` e o restaura ao fim do giro. Não guarde/restaure o estado dos refletores no `_arena_collision_states` (percorra só `RotatingArenaGeometry` ou filtre o grupo `pendergast_reflector`). Ao fim do giro aplique `_set_reflectors_active(phase == 2 or (phase == 4 and phase_four_mode == PhaseFourMode.REFLECTORS))`.

## 3. Giros por golpe forte na fase 4 (P2, Sol 3 + Neon 5)

Hoje só rebites devolvidos chamam `_register_phase_four_strong_hit()`. Registre o golpe forte em todo dano válido na fase 4 (bola carregada por refletor, núcleo exposto no duelo, rebite devolvido), apenas enquanto Pendergast estiver vivo e fora de giro.

## 4. Ímã com a bola guardada (P2, Sol 4 + Neon 3) e captura de bola em retorno (Sol 13 + Neon 7)

- Se não houver bola em voo quando o aviso do ímã termina, a captura deve ser "lógica": `ball_captured = true`, lançador travado, e `_update_captured_ball()` só encerra antecipadamente se uma bola que foi de fato capturada deixar de existir/estar capturada. Mostre a bola presa no ímã visualmente também nesse caso se for simples (ex.: sprite no marcador do ímã); a devolução segue pelas devoluções certeiras ou pelo tempo máximo. A bola nunca pode ficar perdida.
- `RicochetBall.capture_for_boss()` não deve deixar uma bola com `_is_returning == true` num estado em que `release_from_boss()` não reinicia o retorno: limpe o estado de retorno ao capturar (ou recuse e use a captura lógica), garantindo que, ao soltar, a bola volte ao jogador e o slot do lançador seja liberado.

## 5. Carga do refletor apagada pela rebatida (P2, Sol 5)

Spec: "Só causa dano a bola que tenha tocado num refletor desde o arremesso." Em `_on_ball_parry_succeeded()` não apague a carga nas fases 2/4-REFLECTORS. Limpe a carga no próximo lançamento da bola, ao consumir a carga no dano, ao mudar de fase/modo ou quando a bola voltar ao jogador.

## 6. Duelo: parada perfeita e aviso da fase 4 (P3, Neon 14 + parte de Sol 6)

- `PERFECT_PARRY_RANGE = 300` mede a distância da bola até Pendergast; o jogador rebate do outro lado da arena, então a parada perfeita nunca acontece. Remova a restrição de distância (a janela `PERFECT_PARRY_WINDOW` durante `SWING_WARNING` basta).
- Em `_draw()`, use a linha do duelo (raquete → jogador) também quando `phase == 4 and phase_four_mode == DUEL`, não a mira de disparo.
- A devolução imediata da bola por contato no duelo é a mecânica prevista pela spec; mantenha.

## 7. Durações do atlas (P3, Sol 8)

Em `_build_frames()`, `SpriteFrames.add_frame()` recebe duração relativa; o código passa segundos com a velocidade padrão (5 fps), comprimindo as animações. Use `set_animation_speed(animation, fps)` e converta `durations_ms` em pesos relativos (`ms / 1000 * fps`).

## 8. Música com mudança de intensidade nas últimas fases (P3, spec linha 22)

Gere uma variante mais intensa da faixa (mesmo BPM 146, mesma tonalidade, Ogg Vorbis 48 kHz estéreo, loop sem emenda) a partir de `assets/boss/pendergast/audio/source/pendergast-synth.mjs` (ex.: `pendergast-final.ogg`, com camadas extras de percussão/baixo). Use ffmpeg local para codificar. Troque para ela quando Pendergast entrar na fase 3 ou 4 (escolha uma e documente), via `phase_changed` → contexto musical (ex.: `&"pendergast_climax"` em `soundtrack.gd`), com crossfade coerente com o resto do `Soundtrack`. Ao reiniciar a run/sala volta à faixa normal.

## 9. Derrota: limpeza do chefe (P2, Neon 8 + Neon 12/Sol 12)

- Como o Regente, Pendergast não deve continuar como alvo de HUD durante a cutscene de vitória e o resumo. O timer de limpeza atual é pausável e congela. Faça a limpeza não depender da pausa (ou saia dos grupos `boss_enemy`/`combat_enemy`/`damageable` e se esconda imediatamente ao emitir `defeated`), sem quebrar a conclusão da sala e o fluxo de vitória.
- Giro × derrota/morte/saída da árvore: centralize o cancelamento do giro (invalidar a continuação após cada `await` com `_defeated_emitted`/token, matar tween, `arena_rotating = false`, restaurar colisões). Em `_restore_player_after_rotation()` não teletransporte nem reative física de um jogador morto, e use `set_deferred` para `disabled`. Ignore dano enquanto `arena_rotating`.

## 10. Mensagem da fase 3 com a bola liberada (P3, Neon 4)

Mantenha o núcleo imune à bola na fase 3 / fase 4-ímã (identidade da fase), mas a mensagem "SEM A BOLA" é falsa quando a bola já voltou. Como o painel de dica sai (item 0), basta garantir que nenhum texto falso reste em outro lugar.

## 11. `run_controller.gd`

- **Handoff de pausa (Sol 11 + Neon 6):** `_advance_after_room()` reivindica `_owned_transition_pause = true` mesmo com a árvore pausada por outro dono (ex.: menu de pausa). Reivindique só quando a árvore não estava pausada ou quando a pausa pertence à sala de origem/recompensa que está sendo destruída (transferir essa posse, como já faz). Em `_finish_managed_transition()`, só passe `owned_pause = true` à cutscene e só transfira para `_result_pause_owned`/`_technical_error_pause_owned` se `not _has_other_pause_owner()`. Preserve a correção do handoff da frente boss-d (a chegada à arena final não pode ficar pausada sem dono).
- **Posse da pausa no resumo/game over (Neon 13):** em `_show_run_summary()` e `_show_legacy_game_over_screen()`, alinhe com `_present_technical_error()`: se a árvore não estava pausada, marque a posse e pause; senão marque só se não houver outro dono.
- **Descritor do chefe final (Neon 11 + Sol 15):** guarde o `entry_offset`/`exit_offset` originais em variáveis locais antes de trocar (hoje a segunda linha lê o valor já sobrescrito). Recuse `_next_stage_proposal()` quando `_is_final_boss()` (sem segundo `final_boss`). Escolha a coordenada do chefe final de forma determinística numa célula livre adjacente ao Regente (tente `exit_dir` e depois as outras direções), para o minimapa não sobrepor salas.

## Não fazer

- Não alterar o sinal `bounced` (só Pendergast o consome; sem conectores em `.tscn`).
- Não alterar economia, cartas, recompensas, número de andares, nem os outros chefes.
- Não mexer em save/menu (outra sessão).

Ao terminar, rode apenas a checagem de compilação se quiser confirmar sintaxe (`"/c/Users/danie/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import --quit` é aceitável); a QA é do agente principal. Liste no RISKS os novos valores de teste e as decisões de geometria (coordenadas finais de cada peça e refletor nos 4 ângulos).
