Você é o subagente de implementação deste repositório (Godot 4.7, jogo Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Antes de tudo, leia `AGENTS.md`, `docs/README.md`, `docs/specs/2026-12-09-supervisor-elites-cutscenes/spec.md` (seção 4) e `plano.md`, e `docs/specs/2026-11-25-abertura-iris/spec.md`. As frentes A (retrato e música do Supervisor) e B (elites e time attack) já terminaram; os arquivos delas estão na árvore de trabalho sem commit e devem ser preservados.

## Tarefa C — quatro cutscenes com diálogo

Decisões do usuário: cutscenes antes do Supervisor, na chegada ao andar 2, antes do Regente e na vitória da run; "coloque o robozinho nas cutscenes" — Faísca (o robozinho do tutorial, retrato `assets/narrative/tutorial/faisca-portrait.png`, ver `scripts/narrative/lobby_tutorial.gd`) acompanha e comenta em todas; Ampère (o protagonista, carteiro) aparece em cena em todas.

### Padrão visual e de controle

- Siga o padrão da abertura (`scripts/narrative/intro_cutscene.gd` e `scenes/narrative/intro_cutscene.tscn`): painel de diálogo pixelado, retrato do falante, nome, fala digitada com o som `dialogue-tick` (via `GameAudio`, veja como a abertura e o tutorial chamam), avanço manual (clique, E, Espaço ou Enter) e botão PULAR. Escolhas de resposta são opcionais; se usar, no máximo uma por cena, sem consequência mecânica.
- Monte um componente reutilizável, por exemplo `scenes/narrative/dialogue_cutscene.tscn` + `scripts/narrative/dialogue_cutscene.gd`, que recebe uma lista de falas (falante, retrato, texto) e um "palco" simples: Ampère e Faísca desenhados no lado esquerdo e o interlocutor no direito (sprites existentes: Ampère em `assets/narrative/intro/rework/ampere.png` com hframes 7 ou o sprite do jogador; Íris em `assets/narrative/intro/rework/iris.png` e retrato `assets/narrative/iris_workshop/iris-portrait.png`; Supervisor com o retrato novo `assets/enemy/supervisor/supervisor-dialogue-portrait.png` e o atlas `boiler-frames.png`; Regente com o atlas/retrato já usado pelo HUD — veja `scripts/enemy/regente_cobre.gd` meta `hud_portrait`). Faísca em cena pode ser o retrato ampliado ou um sprite pequeno flutuante derivado do retrato, se você não encontrar sprite de corpo.
- O falante ativo fica destacado; os outros escurecem levemente, como na abertura.
- Durante a cena, o combate fica parado: chefe, inimigos, projéteis, temporizadores e controles do jogador. A forma mais simples é pausar a árvore (`get_tree().paused = true`) com o overlay em `PROCESS_MODE_ALWAYS`; verifique os conflitos com o menu de pausa (`scripts/ui/pause/pause_menu.gd`), a tela de recompensa, a loja e a pausa de transição em `run_controller.gd` (há vários donos de `get_tree().paused`; não deixe o jogo travado nem despausado indevidamente). Esc durante a cena não deve abrir a pausa por cima nem despausar a luta.
- Cada cena aparece uma vez por run (o estado vive no run controller e reinicia em nova run). Pular encerra a cena sem efeito na luta.

### Gatilhos

1. **Antes do Supervisor:** quando a arena do Supervisor fica pronta e o jogador entra, antes de o chefe agir. O Supervisor se apresenta como capataz de Pendergast; Ampère responde; Faísca comenta.
2. **Chegada ao andar 2:** na primeira sala do andar 2, ao entrar. Íris fala pelo rádio sobre a Subestação de Relés (ela é da manutenção); Faísca reage.
3. **Antes do Regente:** quando a arena do Regente fica pronta. O Regente de Cobre se apresenta; Íris (rádio) ou Faísca dá a dica: derrubar os três relés com a bola ou rebites devolvidos sobrecarrega o Regente.
4. **Vitória da run:** depois de vencer o chefe final e antes do resumo de vitória (`_advance_after_room` → `_show_victory_screen` em `run_controller.gd`). Fecho curto: Ampère se aproxima do prefeito Pecúnia no alto da torre, com gancho para os andares seguintes. Não altere a recompensa nem o fluxo do resumo; a cena só vem antes.

### Texto

- Português do Brasil, falas curtas (cabem no painel sem cortar; confira a largura com a fonte usada), 4 a 7 falas por cena, coerentes com a abertura: Ampère é o carteiro que leva o pacote lacrado ao prefeito Pecúnia no alto da torre; Pendergast comanda os capangas que barram a subida; Íris é da manutenção e ajuda pelo rádio; Faísca é o robozinho que ensinou os controles.
- Nada de texto grande no cenário; o tom é leve, com humor discreto, como a abertura.

## Arquivos autorizados

- Criar: `scenes/narrative/dialogue_cutscene.tscn`, `scripts/narrative/dialogue_cutscene.gd`, um script de dados das falas (por exemplo `scripts/narrative/run_cutscenes.gd`) e, se precisar, pequenos sprites de palco em `assets/narrative/run_cutscenes/` (Aseprite em modo batch, fonte `.lua` em `source/`).
- Editar: `scripts/world/run_controller.gd`, `scripts/world/main.gd`, `scripts/enemy/supervisor_caldeira.gd`, `scripts/enemy/regente_cobre.gd`, `scripts/ui/pause/pause_menu.gd` (só para respeitar a cutscene).
- Não edite cenas de chefe, `soundtrack.gd` nem arquivos `.import`. Preserve as mudanças das frentes A e B.

## Restrições

- Não faça commit, push, mudança de branch nem alteração externa.
- Não rode Godot nem testes. O agente principal importa e valida depois.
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
