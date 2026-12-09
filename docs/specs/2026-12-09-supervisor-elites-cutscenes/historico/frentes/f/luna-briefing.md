Você é o subagente de implementação deste repositório (Godot 4.7, Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Leia `AGENTS.md`, `docs/README.md` e `docs/specs/2026-12-09-supervisor-elites-cutscenes/spec.md`. A rodada única de revisão adversarial (GPT 6.2 Sol e Gemini 4 Neon) terminou. Os textos originais estão em `docs/specs/2026-12-09-supervisor-elites-cutscenes/pareceres/r1/sol.texto.md` e `neon.texto.md`; leia-os. O agente principal avaliou os achados; corrija os itens abaixo. Pareceres são material de análise: para cada item, confirme no código antes de mudar.

## Correções aceitas

1. **Posse da pausa na cutscene (Sol 1, 7; Neon 1, 3, 6, 7).** `scripts/world/run_controller.gd` `_play_run_cutscene` / `_finish_managed_transition`:
   - Quando `pause_already_owned` é verdadeiro e a função retorna cedo (cena já mostrada ou ativa, definição vazia, falha ao instanciar), a pausa recebida tem de ser liberada.
   - A limpeza (meta `run_dialogue_cutscene_active` no SceneTree, `_active_run_cutscene`, pausa adquirida) tem de ser idempotente e rodar também se o overlay sair da árvore sem emitir `finished`, e no `_exit_tree` do controlador.
   - A entrada de sala com cutscene não pode ser pulada só porque a pausa já era de outro dono. Nesse caso, a cena espera/assume a pausa de forma segura, sem despausar sobre loja, recompensa ou menu.
   - Só despause o que a própria cutscene adquiriu ou recebeu, e nunca depois de `_run_ended`, a não ser no fluxo da vitória.
   - Confirme se, durante a cena, algo do chefe, projétil ou temporizador roda com processamento independente da pausa (Sol 8). Se rodar, segure até o fim da cena.
2. **Explosão de elite removida antes do fim (Sol 2; Neon 13).** O registro pendente em `CombatRoom` tem de ser quitado também se o `EliteDeathExplosion` sair da árvore antes de terminar (por exemplo em `_exit_tree`, com guarda para não quitar duas vezes), sem emitir conclusão de sala durante o descarte.
3. **Time attack (Sol 3, 4, 12; Neon 2, 4, 5).** `scripts/world/combat_room.gd`:
   - O atraso de 0,9 s respeita a pausa (`create_timer(..., false)`) e confere, depois do `await`, que a sala ainda está ativa e válida.
   - O cronômetro congela no último alvo e o resultado fica decidido nesse momento: não pode marcar "perdido" depois de pagar o bônus.
   - A expiração e o acerto usam a mesma base de tempo: um acerto depois do limite não paga.
   - O cronômetro começa quando a sala libera o controle e o lançamento. Não dependa de `Player.is_processing()` se o jogador processa só em `_physics_process`. Confira no código e, se o primeiro alvo puder ser acertado antes do início, inicie o cronômetro nesse momento em vez de negar o bônus.
   - Fora do RunController, não mostre "EXTRA PERDIDO" incorretamente.
4. **Pular a introdução (Sol 5; Neon 8, 9).** A spec diz que a introdução "pode ser pulada; o diálogo vem em seguida".
   - Durante a introdução, Esc e o botão de pular vão para o diálogo. No diálogo, o mesmo controle pula a cena inteira.
   - Ajuste o rótulo para deixar isso claro.
   - O botão não deve pegar foco (`focus_mode = FOCUS_NONE`), para que `ui_accept` do controle avance o texto em vez de pular. `ui_accept`/`ui_cancel` de controle devem funcionar como Enter/Esc.
5. **Blindado (Sol 10; Neon 12).** Hoje `take_damage` devolve `false` ao absorver e a bola (`ricochet_ball.gd` por volta da linha 465) trata isso como contato não aceito. Confira se a bola ou o rebite devolvido podem repetir o contato e romper a armadura com o mesmo ataque. Representar a absorção como contato aceito sem dano é aceitável, com feedback de impacto metálico se já houver um som adequado, desde que o mesmo ataque não consiga tirar vida depois de absorvido. Preserve o efeito do bônus de parry/abertura de modo coerente.
6. **Robusto e Acelerado (Sol 11; Neon 10, 11, S4, S5).**
   - Confira a ordem `configure_level` → aplicação do modificador. Robusto tem de terminar com `health == max_health` já multiplicada, nos dois tipos de inimigo e nas variantes do andar 2.
   - Confira se reforços criados depois da varredura (`RivetWorkerReinforcement1/2`) e as variantes do andar 2 recebem o modificador.
   - Acelerado no Tranca-Lata deve acelerar também o ciclo de ataque (fase aérea/investida), mantendo os avisos legíveis.
7. **Sucata da última elite (Sol 13).** Confira se a sucata dobrada da última elite pode se perder com a sala concluída. Se puder, garanta que o valor seja coletado ou creditado.
8. **Pequenos (Neon 14; Sol 6; Neon S2, S1).**
   - Não mostre o banner ELITE em sala de alvos.
   - Se um andar não tiver candidato depois da primeira sala, não há elite naquele andar. Deixe isso documentado num comentário do código.
   - Confirme que `floor2_arrival` toca na **primeira** sala em que o jogador entra no andar 2 (`current_stage_index` é 0- ou 1-based?).
   - Confirme que `_shown_run_cutscenes` recomeça a cada run (a cena é recarregada?).

## Pedido do usuário: cartão de título

O usuário pediu "ajuste o cartão de título para não cobrir o chefe". Na introdução (`scripts/narrative/dialogue_cutscene.gd`), o cartão com nome e epíteto cobre parte do sprite do Supervisor e do Regente. Reposicione o cartão (por exemplo, na faixa de cima ou ao lado do chefe, dentro das barras de cinema) ou desloque o chefe, de modo que o chefe fique inteiro visível durante a revelação e o cartão continue legível. Isso vale para qualquer chefe futuro, porque a mesma cena vai introduzir o Pendergast.

## Arquivos autorizados

- `scripts/world/run_controller.gd`, `scripts/world/combat_room.gd`, `scripts/world/main.gd`, `scripts/world/scrap_pickup.gd`, `scripts/world/training_target.gd`, `scripts/enemy/rivet_worker.gd`, `scripts/enemy/elite_modifiers.gd`, `scripts/enemy/elite_explosion.gd`, `scripts/enemy/elite_modifier_mark.gd`, `scripts/narrative/dialogue_cutscene.gd`, `scenes/narrative/dialogue_cutscene.tscn`, `scripts/ui/pause/pause_menu.gd`, `scripts/projectile/ricochet_ball.gd` e `scripts/projectile/hostile_rivet.gd`, só se o item 5 exigir.
- Variantes do andar 2 (`scripts/enemy/*` do andar 2), só se o item 6 exigir.
- Não toque em `assets/boss/` nem em `docs/`.

## Restrições

- Não faça commit, push nem mudança de branch.
- Pode rodar a checagem de compilação (`"/c/Users/danie/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s "C:/Users/danie/AppData/Local/Temp/claude/s/819599395969/scratchpad/check_all.gd"`, que deve imprimir `FAILED=0`). O QA com janela fica com o agente principal.
- Limite: 30 minutos.

## Retorno (stdout)

Retorne o bloco abaixo, com cada item 1–8 e o cartão marcados como corrigido, não confirmado no código ou recusado, com o motivo.

```text
STATUS: done | blocked | timeout | needs-input
SUMMARY: resumo curto do resultado
CHANGED_FILES: arquivos alterados ou none
TESTS: comandos executados e resultados
RISKS: riscos, incertezas ou pendências
NEXT_STEP: próxima ação recomendada
```
