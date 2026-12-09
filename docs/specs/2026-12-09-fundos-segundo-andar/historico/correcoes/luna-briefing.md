Você é o subagente de implementação deste repositório (Godot 4.7, jogo Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Antes de tudo, leia `AGENTS.md`, `docs/README.md` e `docs/specs/2026-12-09-fundos-segundo-andar/` (`spec.md`, `plano.md` e `historico/README.md`, que tem as capturas e os achados). Leia também `docs/specs/2026-12-09-segundo-andar/spec.md` para o contexto do andar 2.

## Tarefa: três correções pedidas pelo usuário

### 1. Símbolos do fundo "barramentos e disjuntores"

Em `assets/floor2/environment/fundos/source/subestacao-barramentos-disjuntores.lua`, os quatro armários têm símbolos grandes de latão no centro ("I", "ㄱ", "T", "ㄱ" invertido). Em escala 2× eles parecem letras, o que contraria a regra da spec de fundo sem texto, e chamam mais atenção que os inimigos.

- Substitua por detalhes de disjuntor que não leiam como glifos. Exemplos: alavancas ou manoplas iguais e repetidas, fileiras discretas de lâmpadas ou visores, grades de ventilação.
- Reduza o contraste e o brilho do miolo dos armários, para o centro da tela ficar mais calmo, como pede a spec.
- Mantenha a composição, a paleta e a coesão com os outros três fundos.
- Renderize de novo com o Aseprite em modo batch, na mesma pasta de saída (`assets/floor2/environment/fundos/`), substituindo o `.aseprite` e o `.png`:
  `"C:\Program Files (x86)\Steam\steamapps\common\Aseprite\Aseprite.exe" -b --script-param out=<pasta absoluta de saída> --script <script.lua>`
- Confira o PNG visualmente: 576×324, alfa só 255. A prévia ampliada pode ficar em `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\luna-correcoes\`. Itere até não restar nada com cara de letra.

### 2. Fundo repetido em salas seguidas

Hoje `scripts/world/main.gd::_resolve_substation_background()` sorteia o fundo por sala, de forma independente. Nas capturas, o mesmo fundo apareceu em duas salas seguidas do andar 2. As lojas do andar 2 usam sempre o fundo atual (índice 0, `subestacao.png`), e isso também conta como repetição quando a sala vizinha usa o fundo atual.

- Quem conhece a sequência das salas é o `scripts/world/run_controller.gd`. O plano de um andar é montado em `_prepare_current_floor_plan()` (primeiro andar da run) e em `_next_stage_proposal()` (andares seguintes), e as lojas entram por `_insert_shop_descriptors`.
- Atribua no descritor de cada sala do andar 2 um índice de fundo, por exemplo `descriptor["background_variant"]`, determinístico pela seed da run e pelo andar. Regras:
  - duas etapas seguidas nunca têm o mesmo fundo, contando as lojas com o índice 0;
  - as lojas ficam com 0;
  - o chefe não entra na conta (a arena tem fundo próprio).
- `main.gd` usa esse índice quando ele existe e é válido; sem ele, mantém o sorteio atual como fallback (salas avulsas, editor).
- O validador de descritores (`_managed_descriptor_error`) aceita chaves extras. Confirme isso e não quebre a validação.
- Andar 1 e arenas não mudam. Mantenha o número de fundos num lugar só, ou deixe claro como os dois lados ficam em acordo.

### 3. Nome cortado no HUD

O painel do alvo (`scenes/ui/hud/target_panel.tscn`, `scripts/ui/hud/target_panel.gd`) desenha o nome em `NameText` (`scripts/ui/hud/bitmap_text.gd`). A área comporta 16 caracteres; "SENTINELA DE RELÉ" tem 17 e aparece como "SENTINELA DE RE-".

- Faça o nome completo caber sem mudar o nome oficial do inimigo.
- Sem quebrar o retrato, o nível, a vida e a barra do painel, e sem afetar os outros painéis que usam `bitmap_text.gd`.
- Escolha a solução mais simples e coerente com o pixel art do HUD: por exemplo, ampliar a área do nome se houver espaço livre no painel, ou um ajuste local no painel do alvo.
- Explique a escolha no retorno.

## Arquivos autorizados

- Editar:
  - `assets/floor2/environment/fundos/source/subestacao-barramentos-disjuntores.lua`;
  - `assets/floor2/environment/fundos/subestacao-barramentos-disjuntores.aseprite` e `.png` (só pela renderização);
  - `scripts/world/main.gd`;
  - `scripts/world/run_controller.gd`;
  - `scenes/ui/hud/target_panel.tscn`;
  - `scripts/ui/hud/target_panel.gd`.
- Editar `scripts/ui/hud/bitmap_text.gd` só se for indispensável e sem mudar o comportamento dos outros usos.
- Mais nada. Não crie nem edite arquivos `.import`.

## Restrições

- Não faça commit, push, mudança de branch nem alteração externa.
- Não rode Godot nem testes. O agente principal vai importar e rodar as capturas. O Aseprite só deve ser usado para renderizar.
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
