Você é o subagente de implementação deste repositório (Godot 4.7, jogo Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Leia `AGENTS.md`, `docs/README.md` e `docs/specs/2026-12-09-supervisor-elites-cutscenes/spec.md` (seções 4 e 5) e `plano.md`. As frentes A–D já estão na árvore de trabalho sem commit; preserve-as. A frente D acabou de mexer em `scripts/narrative/dialogue_cutscene.gd` (fundo escurecido da sala, Íris por rádio, Pecúnia em pixel art etc.); leia o estado atual antes de editar.

## Pedido do usuário

"Gere um fundo para as cutscenes e, por fim, faça uma cutscene de introdução dos bosses."

## Tarefa E1 — fundos das cutscenes

- Crie três fundos em pixel art de 576×324 (alfa 255), um por lugar, para substituir o escurecimento da sala que a frente D colocou atrás das cutscenes:
  1. `assets/narrative/run_cutscenes/fundo-caldeira.png`: salão da caldeira do Supervisor, coerente com a arena (`assets/enemy/supervisor/pressure-hall.png`, fonte `assets/enemy/supervisor/source/draw_pressure_hall.lua`): metal escuro, cobre, âmbar, vapor, manômetros.
  2. `assets/narrative/run_cutscenes/fundo-subestacao.png`: Subestação de Relés, coerente com `assets/floor2/environment/subestacao.png` e os fundos em `assets/floor2/environment/fundos/` (fonte de exemplo `subestacao-opus.lua` em `C:\Users\danie\Documents\Codex\2026-12-06\selenite-tower-artes-segundo-andar\work\opus-draw\`): isoladores, barramentos, luz ciano/âmbar. Serve à chegada ao andar 2 e ao Regente.
  3. `assets/narrative/run_cutscenes/fundo-topo-torre.png`: topo da torre, gabinete do prefeito Pecúnia, com janela panorâmica para a cidade dieselpunk ao entardecer.
- Composição para palco: chão legível na faixa onde os atores ficam (veja a linha de chão/posições em `dialogue_cutscene.gd`), parte de baixo mais calma atrás do painel de diálogo, nada de texto ou letras no cenário, e contraste moderado para os atores e o retrato se destacarem.
- Produza com scripts Lua do Aseprite em modo batch, fontes em `assets/narrative/run_cutscenes/source/`:
  `"C:\Program Files (x86)\Steam\steamapps\common\Aseprite\Aseprite.exe" -b --script-param out=<pasta absoluta> --script <script.lua>`
- Confira em ampliação e itere (prévias em `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\luna-e\`).
- No `dialogue_cutscene.gd`/`run_cutscenes.gd`, cada cutscene escolhe o seu fundo (supervisor_intro → caldeira; floor2_arrival e regente_intro → subestação; run_victory → topo da torre), desenhado em escala inteira para cobrir a tela, no lugar do escurecimento da sala. Mantenha legíveis o painel, os atores, o rádio da Íris e o botão PULAR.

## Tarefa E2 — introdução cinematográfica dos chefes

- Antes do diálogo de `supervisor_intro` e `regente_intro`, toque uma introdução curta (cerca de 2,5 s) dentro do mesmo overlay e sobre o fundo do lugar:
  - faixas de cinema entrando por cima e por baixo;
  - o chefe revelado de forma dramática (por exemplo, entrando de fora da tela, descendo ou acendendo), com animação do próprio atlas: Supervisor em `assets/enemy/supervisor/boiler-frames.png` (veja como `scenes/boss/supervisor_caldeira.tscn`/`scripts/enemy/supervisor_caldeira.gd` recortam os quadros), Regente em `assets/floor2/sprites/regente-de-cobre.png` (veja `scripts/enemy/regente_cobre.gd`);
  - um tremor leve de tela e o som `boss-phase` (ou outro sting existente via `GameAudio`/`CombatFeedback`) no impacto;
  - um cartão de título em pixel art com nome e epíteto: "SUPERVISOR-CALDEIRA" / "CAPATAZ DA CALDEIRA" e "REGENTE DE COBRE" / "SENHOR DOS RELÉS", aparecendo e saindo com animação;
  - depois, transição suave para o diálogo (o chefe pode ficar no palco à direita).
- PULAR/Esc durante a introdução pula a cutscene inteira (introdução e diálogo), como o botão já faz; clique/E/Espaço/Enter durante a introdução avança direto para o diálogo.
- Tudo com o jogo pausado (tweens com `TWEEN_PAUSE_PROCESS` e processamento `ALWAYS`), uma vez por run, sem tocar na lógica dos chefes.
- Mantenha a API usada pelo run controller e pelo QA: `configure(cutscene_id, definition)`, sinal `finished`, `_advance_dialogue()`, `_lines`, `_line_index`, `_cutscene_id`. Exponha também um estado legível da introdução (por exemplo `is_intro_playing()`).

## Arquivos autorizados

- Editar: `scripts/narrative/dialogue_cutscene.gd`, `scenes/narrative/dialogue_cutscene.tscn`, `scripts/narrative/run_cutscenes.gd`.
- Criar: assets e fontes em `assets/narrative/run_cutscenes/` (e `source/`).
- Mais nada. Não crie nem edite arquivos `.import`.

## Restrições

- Não faça commit, push, mudança de branch nem alteração externa.
- Não rode Godot nem testes; o agente principal valida com capturas depois.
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
