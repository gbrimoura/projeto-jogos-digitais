Você é o subagente de implementação deste repositório (Godot 4.7, Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Leia `AGENTS.md`, `docs/README.md`, `docs/specs/2026-12-09-chefe-final-pendergast/spec.md` e `plano.md`. Você faz a **frente B do chefe final Pendergast**: arena, fluxo da run, cutscene, música, HUD e as **fases 1 e 2**. A frente C (fases 3 e 4) vem depois, sobre o seu trabalho, então deixe a máquina de fases pronta para receber mais duas fases com ganchos claros.

## Assets prontos (frente A, não redesenhe)

`assets/boss/pendergast/`:
- `pendergast.png` com `pendergast.json`: quadros de 144×120 e animações `idle`, `swing`, `stagger`, `deploy`, `magnet`, `fire`, `rotate_brace`, `hurt`, `defeat`, com quadros e durações;
- `pendergast-portrait.png` (48×48, diálogo) e `pendergast-hud.png` (32×28);
- `arena/`: `arena-topo-torre.png` 576×280, `reflector.png`, `core-armored.png`, `core-exposed.png`, `magnet-warning.png`, `pendergast-projectile.png`; veja os `.aseprite` para estados e quadros;
- `audio/pendergast.ogg`.

Os `.import` já foram gerados.

## Referências no código

- Chefes atuais: `scripts/enemy/regente_cobre.gd`, `scenes/boss/regente_cobre.tscn`, `scenes/boss/arena_regente.tscn`, `scripts/enemy/supervisor_caldeira.gd`. Siga os mesmos padrões de grupo `boss_enemy`, HUD, dano, avisos, morte e conclusão da sala.
- Fluxo: `scripts/world/run_controller.gd` (`floors_per_run`, `floor_boss_room_scenes`, `_boss_room_scene_for_floor`, `_is_final_boss`, a vitória e `_play_run_cutscene`/`_cutscene_id_for_room`), além da cena-raiz da run que exporta `floor_boss_room_scenes`.
- Cutscenes: `scripts/narrative/run_cutscenes.gd` e `scripts/narrative/dialogue_cutscene.gd`, incluindo a introdução cinematográfica e o cartão de título no alto à esquerda.
- Música: `scripts/audio/soundtrack.gd`.
- Bola: `scripts/projectile/ricochet_ball.gd` (sinais `bounced`, `finished`, `take_direct_projectile_impact`, `is_primary_projectile`). Rebatida do jogador: `scripts/player/racket_controller.gd`. Projéteis rebatíveis: `scripts/projectile/hostile_rivet.gd`.

## O que implementar

1. **Fluxo da run.** Depois do Regente, a run segue para a arena final no topo da torre. Escolha a forma mais limpa e explique-a, por exemplo uma etapa extra "chefe final" depois da sala do chefe do andar 2. A carta/recompensa normal do Regente continua. O Regente deixa de encerrar a run; a vitória (cutscene `run_victory` e depois o resumo) só vem depois de Pendergast. O HUD e o minimapa mostram a etapa de forma coerente. A derrota segue o fluxo atual. Pendergast nunca recebe elite.
2. **Cutscene `pendergast_intro`.** Introdução cinematográfica com o cartão "PENDERGAST / CHEFE DOS CAPANGAS", sem cobrir o chefe, e um diálogo curto de 4 a 7 falas com Pendergast, Ampère, Faísca e Íris pelo rádio, no tom das cenas atuais. Uma vez por run, com o combate parado, no mesmo fluxo de pausa das outras. Fundo: `assets/narrative/run_cutscenes/fundo-topo-torre.png` ou a arena.
3. **Música.** Contexto `pendergast` em `soundtrack.gd`, com volume calibrado como os outros, tocando na arena final.
4. **Pendergast (cena e script novos, `scenes/boss/pendergast.tscn`, `scripts/enemy/pendergast.gd`, arena `scenes/boss/arena_pendergast.tscn`).** Animações do atlas por quadros e durações do JSON, retrato do HUD, barra de vida, grupo `boss_enemy`, avisos legíveis antes de todo ataque e transições de fase com aviso visual e sonoro, sem dano injusto. Vida, tempos e velocidades são valores de teste, marcados como tal em constantes.
5. **Fase 1, duelo de rebatida.** Pendergast devolve a bola com a raquete (animação `swing` com preparação legível) em direção ao jogador. Cada rebatida certa do jogador acelera a bola. Ao passar do limite dele, ou com rebatida perfeita, ele erra, entra em `stagger` e expõe o núcleo, que leva dano. Se o jogador errar, a bola o atinge ou segue o fluxo normal de retorno, sem travar a luta. A bola nunca fica perdida nem presa num loop infinito.
6. **Fase 2, espelhos e refletores.** Ele instala refletores (`deploy`) na arena e o núcleo fica blindado contra acertos diretos. Só causa dano a bola que tenha tocado num refletor desde o último lançamento ou rebatida. Dê leitura visual clara (o refletor brilha e a bola fica "carregada"). Com o tempo, ele reposiciona os refletores. Entre os ataques, dispara projéteis rebatíveis (`fire`).
7. Ganchos para as fases 3 e 4 (roubo da bola e arena que gira). Por enquanto, depois da fase 2 a luta pode seguir para a derrota do chefe ou repetir as fases, mas deixe a troca de fase centralizada.

## Arquivos autorizados

- Criar: `scenes/boss/pendergast.tscn`, `scenes/boss/arena_pendergast.tscn`, `scripts/enemy/pendergast.gd` e scripts auxiliares em `scripts/enemy/pendergast/`.
- Editar: `scripts/world/run_controller.gd`, a cena-raiz da run que lista `floor_boss_room_scenes` (se precisar), `scripts/narrative/run_cutscenes.gd`, `scripts/narrative/dialogue_cutscene.gd` (só se precisar para o retrato ou o fundo), `scripts/audio/soundtrack.gd`, `scripts/world/main.gd` e `scripts/world/combat_room.gd` (só ganchos necessários), HUD de chefe se precisar e `scripts/projectile/ricochet_ball.gd` (só ganchos mínimos, por exemplo sinal ou meta de refletor, sem mudar o comportamento normal).
- Não toque em `assets/boss/` (exceto se faltar um `.import`), `docs/` nem nos chefes atuais, além de o Regente deixar de ser final.

## Restrições

- Não faça commit, push nem mudança de branch.
- Rode a compilação: `"/c/Users/danie/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s "C:/Users/danie/AppData/Local/Temp/claude/s/819599395969/scratchpad/check_all.gd"` deve dar `FAILED=0`. Se criar recurso novo, rode antes a importação (`--headless --editor --recovery-mode --import --quit --path .`). O QA com janela fica com o agente principal.
- Limite: 30 minutos.

## Retorno (stdout)

Descreva também como o QA pode alcançar a arena final e forçar cada fase: nomes de métodos, metas ou variáveis.

```text
STATUS: done | blocked | timeout | needs-input
SUMMARY: resumo curto do resultado
CHANGED_FILES: arquivos alterados ou none
TESTS: comandos executados e resultados
RISKS: riscos, incertezas ou pendências
NEXT_STEP: próxima ação recomendada
```
