# Plano

Implementação longa. Toda implementação vai para o `gpt-6-luna`, raciocínio `xhigh`, com `service_tier="fast"` pedido. Ao final, uma rodada única de revisão adversarial somente leitura com GPT 6.2 Sol `high` e `gemini-4-neon-high`.

Começa depois do commit da rodada "Supervisor, elites, time attack e cutscenes".

## Frentes

- **A — Arte e música:** atlas do Pendergast, retrato, recorte do HUD, arena do topo da torre e `pendergast.ogg`. Só assets e fontes. Procedimento pedido pelo usuário em 09/12/2026 ("desenhe com o gptimage de referência e desenhe com o aseprite"), alinhado ao procedimento de animação do AGENTS.md: primeiro uma prancha de referência com GPT Image (ferramenta `image_generation` do Codex, ativa no preflight), salva em `source/ref/`; depois o desenho final no Aseprite em modo batch sobre a grade de pixels, alinhando proporções, paleta e escala aos sprites atuais. A referência não é asset pronto. Música por síntese em Node.js mais ffmpeg.
- **B — Arena, fluxo e fases 1–2:** cena da arena, fluxo da run (o Regente deixa de ser final, a vitória vem depois de Pendergast), cutscene e introdução, roteamento da música, HUD e as fases de rebatida e refletores. Depende de A.
- **C — Fases 3–4:** roubo da bola, arena que gira e a versão curta das mecânicas na fase 4. Depende de B.

## Validação

Por pedido anterior do usuário ("rode as capturas e faça as validações"):
- importação no Godot e compilação;
- QA com janela: fluxo da run até a arena final, as quatro fases com transições, a bola sempre recuperável, a rotação sem prender o jogador, derrota do chefe concluindo a sala, cutscenes em ordem e capturas de cada fase;
- capturas de cada uma das quatro fases enviadas ao usuário (pedido de 09/12/2026);
- revisão Sol/Neon.
