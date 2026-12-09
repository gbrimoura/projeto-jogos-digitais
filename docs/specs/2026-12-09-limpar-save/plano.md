# Plano — Limpar save e começar do zero (09/12/2026)

Pedido do usuário: "arrume o sistema de save, para poder limpar save e começar do zero".

## Mapa do que persiste hoje

| Dado | Onde | Persistência |
|---|---|---|
| Marcas e melhorias da oficina de Íris (`marks`, `health`, `scrap`) | `user://iris_workshop.cfg`, mais `.tmp`, `.bak` e arquivos `iris_workshop-danificado-*.cfg` | disco (`scripts/progression/workshop_save.gd`) |
| Marcas pendentes da run | meta `iris_workshop_pending_marks` no `SceneTree` | memória da sessão |
| Abertura vista | meta `intro_completed_this_session` no `SceneTree` | memória da sessão |
| Tutorial do pátio feito/pulado | meta `lobby_tutorial_completed_this_session` no `SceneTree` | memória da sessão |
| Snapshot de transição de sala | `RoomTransition._pending_snapshot` (static) | memória da sessão |
| Ajustes de tela e áudio | `user://selenite_settings.cfg` (`pause_menu.gd`) | disco, **fora do save** |

Não há outro arquivo de progresso, histórico ou estatística. As escolhas da abertura não são gravadas.

## Decisão

- "Limpar save" apaga só a progressão. Os ajustes de tela e áudio ficam. É o que já dizem o comentário de `workshop_save.gd` e a spec do menu de pausa (`2026-11-08-menu-pausa/spec.md`).
- O comando fica no menu principal, com confirmação. Fora da run não há tentativa ativa para perder.
- O botão desabilitado "LIMPAR SAVE — INDISPONÍVEL" nas configurações passa a ser uma linha que indica o menu principal. Só essas três linhas de `pause_menu.gd` mudam, sem tocar nas mudanças não commitadas da frente do Pendergast.

## Frente

Implementação curta, sem revisão externa (AGENTS.md). Um subagente GPT-6 Luna xhigh implementa. Depois, compilação headless. Sem testes adicionais, sem commit.
