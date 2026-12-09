# Spec — Limpar save e começar do zero

## Comportamento

1. O menu principal ganha o botão **LIMPAR SAVE**, entre CONFIGURAÇÕES e SAIR. A navegação vertical por teclado/controle continua em ciclo.
2. O botão abre uma confirmação no lugar da lista, como a de SAIR. O texto avisa que as marcas e as melhorias da oficina serão apagadas, que os ajustes de tela e áudio ficam e que não dá para desfazer. Os botões são **APAGAR SAVE** e **VOLTAR**. O foco inicial é VOLTAR, e Esc/`ui_cancel` também volta.
3. Ao confirmar, o reset faz, nesta ordem:
   - apaga `iris_workshop.bak`, depois `iris_workshop.cfg`, depois `iris_workshop.tmp` e os `iris_workshop-danificado-*.cfg` em `user://`. Se uma remoção falhar no meio, o arquivo principal sobra íntegro ou já não existe; não sobra um backup antigo como única fonte;
   - confere que nenhum desses arquivos ficou. Se algum ficou, retorna falha;
   - só depois de apagar tudo, remove do `SceneTree` as metas `iris_workshop_pending_marks`, `intro_completed_this_session` e `lobby_tutorial_completed_this_session`, e limpa o snapshot de `RoomTransition`.
4. Se der certo, o menu volta com a mensagem "Save apagado. JOGAR começa do zero." e o foco em JOGAR. Se falhar: "Não foi possível apagar o save." O estado em memória fica como estava.
5. Depois do reset, JOGAR toca a abertura de novo, o pátio refaz o tutorial e a oficina mostra 0 marcas e N0/N0. Como numa instalação nova, `read_state()` sem arquivos retorna o estado inicial válido.
6. `user://selenite_settings.cfg` nunca é tocado.

## Correções do sistema de save

- Hoje um `iris_workshop.cfg` danificado sem `.bak` válido trava o save: `read_state()` retorna inválido para sempre, compras e créditos falham e as marcas pendentes nunca entram. O reset é a saída explícita. A oficina, quando o save está inválido, deve dizer que dá para limpar o save no menu principal. Não há auto-reset silencioso.

## Restrições

- As constantes das metas de sessão ficam em um só lugar, no módulo de reset. `main_menu.gd`, `lobby.gd` e `intro_cutscene.gd` não são alterados além do necessário.
- A lista do menu principal (576×324 de design) cabe abaixo do título (y 142) sem cobrir a linha de status.
- `run_controller.gd`, `run_hud_bridge.gd`, `scripts/enemy/*`, `scripts/projectile/*` e `scenes/boss/*` não são tocados. Em `pause_menu.gd`, só o placeholder de save muda.
