# Frente boss-f — dois defeitos achados na QA de fluxo real

Você é o implementador (gpt-6-luna xhigh). **Não abra revisões, subagentes nem outras sessões.** Não faça commit, push nem troca de branch. Não rode testes. Responda no formato STATUS/SUMMARY/CHANGED_FILES/TESTS/RISKS/NEXT_STEP do `AGENTS.md`.

Arquivo autorizado: `scripts/world/run_controller.gd`. Não edite `main.gd`, `room_run_layout.gd` nem arquivos de save/menu (há outra sessão mexendo em save neste checkout). Preserve o resto.

Contexto: uma QA que joga o caminho real (limpar a sala, escolher a carta, atravessar a porta) passou pela run inteira na seed 4242, mas achou dois defeitos.

## 1. Descritor do chefe final gera layout inválido (seed 90210)

Na seed 90210, ao atravessar a porta do Regente, a sala de Pendergast falha com "ERRO TÉCNICO — RUN PRESERVADA: ... Layout: exit_offset fora do centro lateral canônico" (destino: andar 2, família catwalk). A validação está em `scripts/world/main.gd` (~linha 1231): para direção lateral o offset tem de ser 496; para vertical, 248 ou 904.

Causa, em `_next_stage_proposal()` (ramo `current_floor >= floors_per_run`):
- a sala final recebe `entry_offset = original_exit_offset` e `exit_offset = original_entry_offset` do Regente, mas as direções finais não correspondem a esses offsets;
- quando a célula `boss_coord + boss_exit` está ocupada, o código escolhe outra direção e **reescreve o `exit_dir` do Regente** no descritor, sem mudar o `exit_offset` dele. Só que a sala do Regente já foi montada, e o jogador já atravessou a porta física original.

Correção pedida, seguindo as regras de `RoomRunLayout.build_floor()`:
- A sala final fica sempre do lado da porta real do Regente: `final_boss_exit_side = boss_exit` (o `exit_dir` original do Regente). **Não altere o descritor do Regente.**
- `entry_dir = -boss_exit`. `entry_offset` vale 496 se a entrada for lateral; se for vertical, vale o `exit_offset` original do Regente (o slot por onde o jogador passou).
- Escolha um `exit_dir` terminal para a sala final como a regra do último cômodo de `build_floor`: preferir a horizontal, depois UP e DOWN, sempre diferente da entrada. Use `exit_offset = 496` se lateral. Se for vertical, use 248 ou 904 de forma determinística pela seed. Com DOWN e entrada lateral, use a regra `904 se entrada == LEFT, senão 248`.
- `family`: `roof_four` se `entry_dir == UP or exit_dir == UP`, senão `catwalk` (como `needs_roof` no layout).
- `coord = boss_coord + boss_exit`. Se essa célula já estiver ocupada, mantenha mesmo assim (só o minimapa pode sobrepor). Registre isso num comentário; não troque a direção.
- O resultado tem de passar na validação de `main.gd` para qualquer direção/offset que `build_floor` possa dar ao Regente.

## 2. A sala final abre oferta de carta depois da derrota

Ao derrotar Pendergast, a sala abre a oferta de carta ("ESCOLHA UMA MELHORIA"). Ela fica visível e esmaecida atrás do resumo "RUN CONCLUÍDA". `_prepare_room_candidate()` (~linha 917) sempre chama `configure_run_managed(_run_build, true, ...)`, e isso sobrepõe o `reward_enabled = false` da cena. A spec diz que a vitória vem direto depois de Pendergast. Passe `offer_build_upgrade = false` quando o descritor for `room_kind == &"final_boss"`. A sala precisa continuar concluindo e emitindo a progressão: confira em `main.gd` (somente leitura) que, com `reward_enabled = false`, a derrota do chefe ainda leva ao `run_progression_ready`/`room_cleared` que dispara `run_victory`. Hoje existe `_connect_final_boss_clear_signal()`/`_notify_final_boss_progression_ready()` no `run_controller`. Ajuste só o `run_controller` se for preciso.
