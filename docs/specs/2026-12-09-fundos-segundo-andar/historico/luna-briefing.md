Você é o subagente de implementação deste repositório (Godot 4.7, jogo Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Antes de tudo, leia `AGENTS.md`, `docs/README.md` e a spec desta tarefa: `docs/specs/2026-12-09-fundos-segundo-andar/spec.md` (e `plano.md`). Siga a spec.

## Tarefa

Crie três fundos novos para as salas comuns do segundo andar (Subestação de Relés) e integre a escolha de um fundo por sala.

### 1. Artes (Aseprite Lua)

- Referência obrigatória de estilo e de técnica: `C:\Users\danie\Documents\Codex\2026-12-06\selenite-tower-artes-segundo-andar\work\opus-draw\subestacao-opus.lua`. Esse script gerou o fundo atual, `assets/floor2/environment/subestacao.png`.
  - Reaproveite as mesmas funções `R`/`O`/`B`, as camadas nomeadas, a paleta, a grade de painéis de aço e a faixa do piso a partir de y=216.
  - O objetivo é que os quatro fundos pareçam do mesmo andar e variem só nas peças de cenário.
- Também vale olhar `subestacao.png` e `assets/floor2/environment/detalhes.png`, um atlas de ferragens elétricas, para coerência de formas e cores.
- Temas, um por script, conforme a spec:
  1. `galeria-transformadores`;
  2. `sala-controle`;
  3. `barramentos-disjuntores`.
- Cada script deve ser autocontido: sem leitura de arquivos e sem chamadas externas. Ele usa `app.params.out` como pasta de saída e salva `subestacao-<tema>.aseprite` (camadas editáveis) e `subestacao-<tema>.png`.
- Requisitos:
  - exatamente 576×324, opaco, alfa só 255;
  - vista lateral fixa;
  - centro e terço inferior escuros e calmos, para o robô claro se destacar;
  - os 40 px de baixo quietos;
  - sem texto;
  - latão e lâmpadas com moderação;
  - três planos de profundidade legíveis;
  - silhuetas grandes e intencionais, com composição diferente da atual.
- Coloque os scripts em `assets/floor2/environment/fundos/source/` e as saídas em `assets/floor2/environment/fundos/`.
- Renderize com o Aseprite em modo batch:
  `"C:\Program Files (x86)\Steam\steamapps\common\Aseprite\Aseprite.exe" -b --script-param out=<pasta absoluta de saída> --script <script.lua>`
- Confira cada PNG visualmente: abra a imagem; uma prévia ampliada pode ficar fora do repositório, em `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\luna-fundos\`. Confira também tamanho e alfa. Itere até a arte ficar coesa com o fundo atual. A arte é o principal desta tarefa.

### 2. Integração no runtime

- Hoje `scripts/world/main.gd` → `_apply_floor_theme()` chama `apply_floor_texture(SUBSTATION_BACKGROUND)` no `SandboxVisual/FactoryFloorBackground` quando a sala é do andar 2.
- Faça a sala comum do andar 2 escolher entre os quatro fundos: o atual mais os três novos.
  - A escolha é determinística e usa a família visual (`get_room_visual_family()`) e a seed preparada (`get_prepared_room_layout_seed()`), no espírito de `scripts/world/factory_floor1_background.gd::_resolve_variants`.
  - Use um sal próprio para não correlacionar com outras escolhas.
- Arenas fixas (`fixed_boss_arena`) e o andar 1 não mudam. A arena do Regente mantém `subestacao.png`.
- Mantenha as mudanças pequenas e no estilo do arquivo. Preserve o resto do comportamento.

## Arquivos autorizados

- Criar: arquivos em `assets/floor2/environment/fundos/` e `assets/floor2/environment/fundos/source/`.
- Editar: `scripts/world/main.gd`.
- Mais nada no repositório. Não crie arquivos `.import`: o agente principal fará a importação no Godot.

## Restrições

- Não faça commit, push, mudança de branch nem alteração externa.
- Não rode Godot nem testes. O Aseprite só deve ser usado para renderizar as artes.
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
