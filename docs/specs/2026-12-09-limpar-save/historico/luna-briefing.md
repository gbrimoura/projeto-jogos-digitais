# Briefing — GPT-6 Luna xhigh — Limpar save

Você é o subagente de implementação. Trabalhe só nos arquivos autorizados abaixo. Não abra revisões, não crie subagentes, não rode testes nem o Godot, não faça commit, push ou troca de branch. Outra sessão está editando este mesmo checkout (frente do chefe Pendergast); preserve todas as mudanças não commitadas que já existem.

Leia primeiro: `AGENTS.md`, `docs/specs/2026-12-09-limpar-save/plano.md` e `docs/specs/2026-12-09-limpar-save/spec.md`. A spec é o contrato.

## Arquivos autorizados

- `scripts/progression/workshop_save.gd`: adicionar uma função estática que apaga os arquivos do save na ordem da spec (`.bak`, `.cfg`, `.tmp`, `iris_workshop-danificado-*.cfg`), confere que nenhum sobrou e retorna `bool`. Não mude o formato do arquivo, os preços nem a lógica de escrita existente.
- `scripts/progression/save_reset.gd` (novo, `extends RefCounted`): `static func reset_to_first_launch(tree: SceneTree) -> bool`. Chama a função acima; só em caso de sucesso remove as metas `iris_workshop_pending_marks` (use `WorkshopSave.PENDING_MARKS`), `intro_completed_this_session` e `lobby_tutorial_completed_this_session` e chama `RoomTransition.clear_pending_snapshot()` (`res://scripts/world/room_transition.gd`). Use `preload` com caminho, como no resto do projeto; não crie `class_name` novo.
- `scripts/ui/main_menu.gd`:
  - botão `LIMPAR SAVE` entre CONFIGURAÇÕES e SAIR, com o ciclo de foco atualizado;
  - prompt de confirmação no padrão de `_exit_prompt`, com texto quebrado em linhas dentro da largura de 200 px. Botões `APAGAR SAVE` (não primário) e `VOLTAR` (primário, `&"menu_back"`, foco inicial). Esc/`ui_cancel` fecha o prompt;
  - mensagens de sucesso e falha em `_status`, como na spec;
  - a lista agora tem cinco botões. Ajuste altura, separação ou posição para que tudo caiba entre o título (que termina em y 142) e a linha de status, sem sobreposição, no design de 576×324. O texto bitmap de cada botão precisa continuar centralizado de forma coerente: `glyphs.position.y` hoje é 7 para altura 30.
- `scripts/ui/pause/pause_menu.gd`: em `_build_settings()`, troque **apenas** as três linhas do placeholder (`var future_save := _button(... "LIMPAR SAVE — INDISPONÍVEL" ...)`, `future_save.disabled = true` e o `_label(... "Progresso permanente ainda não disponível." ...)`) por um único `_label` que indique o comando LIMPAR SAVE do menu principal. Não toque em nenhuma outra linha desse arquivo. Ele tem mudanças não commitadas de outra frente, nas linhas 131 e 437–438, que devem continuar iguais.
- `scripts/world/iris_workshop.gd`: em `_opening_dialogue`, quando o save é inválido, a fala de Íris acrescenta que dá para recomeçar com LIMPAR SAVE no menu principal. Mantenha o tom e o tamanho próximos dos atuais.

Não altere `lobby.gd`, `intro_cutscene.gd`, `run_controller.gd`, `run_hud_bridge.gd`, `scripts/enemy/*`, `scripts/projectile/*`, `scenes/*` nem `project.godot`.

## Cuidados

- GDScript do Godot 4.7: tipagem explícita onde houver inferência de `Variant` (o projeto trata avisos como erro em alguns casos). Por exemplo, `var x: int = ...` ao ler de `Dictionary`.
- `DirAccess.remove` e `DirAccess.open("user://")` podem falhar: trate o retorno.
- Liste `user://` com `DirAccess.get_files()` para achar os arquivos `iris_workshop-danificado-*.cfg`.
- Se encontrar outro defeito real no sistema de save, corrija só se estiver dentro destes arquivos e for pequeno. Registre o defeito em RISKS.

Ao terminar, responda no stdout no formato do AGENTS.md (STATUS, SUMMARY, CHANGED_FILES, TESTS, RISKS, NEXT_STEP).
