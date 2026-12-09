Você é o subagente de implementação deste repositório (Godot 4.7, jogo Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Leia `AGENTS.md`, `docs/README.md` e `docs/specs/2026-12-09-supervisor-elites-cutscenes/spec.md` e `plano.md`. As frentes A (retrato e música do Supervisor), B (elites e time attack) e C (cutscenes) já estão na árvore de trabalho, sem commit. O agente principal rodou o jogo com janela e encontrou os defeitos abaixo. Capturas de referência (1920×1080) em `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\luna-d\`: veja-as antes de começar.

## Correções (frente D)

1. **Banner ELITE sobre o painel do alvo** (`s90210_elite_F1_S10.png`): o texto ELITE da entrada aparece no topo central, em cima do nome do inimigo no painel do HUD. Mostre o aviso numa área livre (por exemplo, no centro da área de jogo, um pouco acima do meio, aparecendo e sumindo), sem cobrir nenhum painel do HUD em nenhum momento.
2. **Cronômetro do time attack sobre o painel ANDAR/SALA** (`alvos-bonus_cronometro.png`): o rótulo "TEMPO 18.7s – EXTRA 4" e o "EXTRA PERDIDO" ficam por cima do painel do canto superior direito. Coloque o cronômetro num lugar livre e legível (o painel do alvo no topo central fica vazio nesta sala, porque não há inimigos; confira as posições reais dos painéis em `scenes/ui/hud/` e `scripts/ui/hud/hud_root.gd`), sem sobrepor nenhum painel. O rótulo de bônus ganho também precisa ficar visível depois que a tela de recompensa fecha, ou ser mostrado antes dela.
3. **Prefeito Pecúnia não é pixel art** (`cut_run_victory_b.png`): no palco ele é desenhado com polígonos lisos e o retrato é um esboço. Crie um sprite de corpo e um retrato 48×48 em pixel art, coerentes com Íris (`assets/narrative/intro/rework/iris.png`, `assets/narrative/iris_workshop/iris-portrait.png`) em escala, paleta e acabamento: prefeito de uma torre industrial dieselpunk, terno vinho, colete, gravata âmbar, cartola ou faixa de prefeito. Use Aseprite em modo batch, com a fonte `.lua` em `assets/narrative/run_cutscenes/source/` e as saídas em `assets/narrative/run_cutscenes/`:
   `"C:\Program Files (x86)\Steam\steamapps\common\Aseprite\Aseprite.exe" -b --script-param out=<pasta absoluta> --script <script.lua>`
   Troque o desenho em código (`_pecunia_portrait_texture` e o ator de palco) por esses assets.
4. **Fundo da cutscene parece placeholder e esconde a arena** (todas as capturas de cutscene): os blocos escuros soltos atrás dos atores parecem provisórios. Em vez disso, mostre a sala real congelada por trás com um escurecimento forte (como uma cortina translúcida), mantendo os atores e o painel legíveis. Retire os blocos.
5. **Íris aparece de corpo inteiro na sala, mas fala pelo rádio** (`s4242_cut_floor2_arrival_a.png`): represente-a por rádio, por exemplo uma pequena tela/transmissor com o retrato dela e chiado visual, em vez do corpo no palco. Na cena do Regente, quando ela fala pelo rádio, use a mesma representação; o Regente continua no palco.
6. **Regente cortado embaixo** (`s4242_cut_regente_intro_b.png`): alinhe o sprite do Regente à linha do chão do palco, sem corte.
7. **Fala da chegada ao andar 2**: "Desarme os três; o elevador volta a responder" fala dos relés, que só existem na arena do Regente, no fim do andar. Reescreva a fala para ficar coerente, por exemplo dizendo que o Regente de Cobre comanda os relés no alto da subestação. Mantenha falas curtas que caibam no painel.
8. **Aviso do Explosivo curto demais**: `EXPLOSIVE_WARNING_SECONDS = 0.24` não dá tempo de reagir. Alinhe com os avisos existentes do jogo (veja as janelas de aviso do Tranca-Lata e do Cospe-Rebite); algo entre 0,45 e 0,6 s, com aviso visual claro do raio.
9. **Sucata da elite e a Bolsa Magnética**: os drops de inimigos comuns não recebem o bônus da Bolsa Magnética (`register_temporary_scrap(amount, not _enemy_drop)`), mas os de elite recebem (`apply_magnetic_bonus = true`). Para "o dobro de sucata" ser o dobro do normal, os drops de elite devem seguir a mesma regra dos comuns (sem o bônus). Simplifique o que ficar sem uso.

## Arquivos autorizados

- Editar: `scripts/narrative/dialogue_cutscene.gd`, `scenes/narrative/dialogue_cutscene.tscn`, `scripts/narrative/run_cutscenes.gd`, `scripts/world/combat_room.gd`, `scripts/world/main.gd`, `scripts/world/scrap_pickup.gd`, `scripts/enemy/elite_modifiers.gd`, `scripts/enemy/elite_explosion.gd`.
- Criar: assets e fontes em `assets/narrative/run_cutscenes/` (e `source/`).
- Mais nada. Não crie nem edite arquivos `.import`.

## Restrições

- Não faça commit, push, mudança de branch nem alteração externa.
- Não rode Godot nem testes; o agente principal valida com capturas depois.
- Preserve o resto do trabalho das frentes A, B e C.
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
