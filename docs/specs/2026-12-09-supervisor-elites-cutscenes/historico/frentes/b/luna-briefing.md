Você é o subagente de implementação deste repositório (Godot 4.7, jogo Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Antes de tudo, leia `AGENTS.md`, `docs/README.md`, `docs/specs/2026-12-09-supervisor-elites-cutscenes/spec.md` e `plano.md`, e as specs `docs/specs/2026-12-09-segundo-andar/spec.md` e `docs/specs/2026-12-09-fundos-segundo-andar/spec.md` para o contexto recente. Você faz a **frente B** (seções 2 e 3 da spec). Outra frente (A) cria assets ao mesmo tempo em `assets/enemy/supervisor/` e `assets/audio/music/`; não toque nessas pastas.

## Tarefa B1 — salas de elite

Decisões do usuário: uma sala comum por andar vira elite; cada inimigo de elite recebe um modificador sorteado pela seed (Blindado, Acelerado, Explosivo, Robusto); inimigos de elite derrubam o dobro de sucata; a carta da sala é a normal.

- Plano da run (`scripts/world/run_controller.gd`): o plano de cada andar é montado em `_prepare_current_floor_plan()` (primeiro andar) e `_next_stage_proposal()` (andares seguintes). Já existe um padrão de atribuição por descritor (`_assign_first_floor_encounter_profiles`, `_assign_floor_background_variants`). Marque uma sala de combate por andar com algo como `descriptor["elite"] = true` e os modificadores por inimigo, determinísticos por seed e andar. Exclua loja, chefe, a sala com `room_objective` de alvos e a primeira sala do andar. O validador de descritores aceita chaves extras; confirme.
- Sala (`scripts/world/main.gd`): ao configurar a sala gerenciada, aplique os modificadores aos inimigos da sala e aos reforços (veja como `Floor2Variants.apply_to_room` e `apply_arco_volta` são chamados, e respeite a ordem em relação a `_configure_managed_enemy_levels`, para que Robusto multiplique a vida já escalada pelo nível). Um aviso na entrada identifica a sala como ELITE (reaproveite o estilo de texto/banner que a sala já usa, como o contador de alvos em `combat_room.gd`).
- Modificadores (valores de teste, concentrados num lugar só, por exemplo `scripts/enemy/elite_modifiers.gd`):
  - Blindado: uma armadura absorve o primeiro acerto (sem dano) com feedback claro (o som de escudo `shield-block` já existe); depois dano normal.
  - Acelerado: cerca de 30% mais rápido no movimento e na cadência, sem encurtar os avisos de ataque abaixo de um mínimo legível.
  - Explosivo: ao morrer, aviso curto e onda pequena que machuca o jogador se ele estiver no raio; respeite as regras de dano e invulnerabilidade do jogador.
  - Robusto: +50% de vida.
  - Cada inimigo de elite mostra uma marca visual legível do seu modificador (contorno ou ícone em pixel art coerente, sem texto grande) e o HUD do alvo pode mostrar o nome com prefixo/sufixo curto se couber.
- Sucata: inimigos de elite derrubam o dobro (veja `_on_enemy_defeated` e `_spawn_enemy_scrap` em `main.gd` e `scripts/world/scrap_pickup.gd`). Itens como `bolsa_magnetica` continuam funcionando.
- Vale para Tranca-Lata, Cospe-Rebite, a Guarda e as variantes do andar 2 (Sentinela de Relé, Arco-Volta). Chefes nunca recebem modificadores.

## Tarefa B2 — time attack na sala dos alvos

Decisão do usuário: bônus por tempo. Um cronômetro aparece; acertar todos os alvos dentro do limite dá sucata extra; se o tempo acabar, a sala termina normalmente, sem bônus.

- A sala dos alvos é criada por `room_objective = &"moving_targets"` (`run_controller.gd`, ~linha 216) e configurada em `main.gd::_configure_target_objective()`; a contagem fica em `scripts/world/combat_room.gd` (`ClearMode.TARGETS`).
- Mostre um cronômetro legível, no estilo pixel do HUD/contador já existente, que começa quando a sala começa (quando o jogador ganha controle). Ao acertar o último alvo no limite, dê o bônus pela via oficial (`register_temporary_scrap` no run controller ou pickups de sucata) com feedback (texto curto e o som de sala concluída já existente). Se o tempo acabar, mostre que o bônus foi perdido e mantenha a sala até os alvos acabarem.
- Limite e bônus como valores de teste num lugar só (sugestão: 20 s e 4 de sucata; ajuste conforme a distância e a velocidade dos alvos que você encontrar, e explique).
- O cronômetro para em pausa, em transição de sala e no menu.

## Arquivos autorizados

- Editar: `scripts/world/run_controller.gd`, `scripts/world/main.gd`, `scripts/world/combat_room.gd`, `scripts/world/training_target.gd`, `scripts/enemy/*.gd`, os scripts dos inimigos comuns que você precisar (`scripts/**/rivet_worker.gd`, `shaft_guard` etc.), `scripts/world/scrap_pickup.gd`, `scripts/ui/hud/run_hud_bridge.gd`.
- Criar: novos scripts em `scripts/enemy/` ou `scripts/world/` e pequenos assets de marca de elite em `assets/enemy/elite/` (Aseprite em modo batch, com fonte `.lua` em `assets/enemy/elite/source/`).
- Não edite cenas de chefes, `soundtrack.gd`, assets de outras pastas, nem arquivos `.import`.

## Restrições

- Não faça commit, push, mudança de branch nem alteração externa.
- Não rode Godot nem testes. O agente principal importa e valida depois.
- Preserve mudanças alheias na árvore de trabalho.
- Limite de tempo: 30 minutos.

## Retorno (stdout)

```text
STATUS: done | blocked | timeout | needs-input
SUMMARY: resumo curto do resultado
CHANGED_FILES: arquivos alterados ou none
TESTS: comandos executados e resultados
RISKS: riscos, incertezas ou pendências
NEXT_STEP: próxima ação recomendada
```
