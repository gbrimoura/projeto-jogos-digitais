Você é o subagente de implementação deste repositório (Godot 4.7, jogo Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Leia `AGENTS.md`, `docs/specs/2026-12-09-chefe-final-pendergast/spec.md` e `plano.md`. Esta é a **segunda iteração da arte do Pendergast** (frente A). A primeira iteração está em `assets/boss/pendergast/` (fonte `source/draw_pendergast.lua`) e a referência GPT Image em `source/ref/pendergast-actions.png`. As prévias que o agente principal avaliou estão em `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\boss-a2\` (`bosses-comparison-3x.png`, `pendergast-atlas-3x.png`).

## Avaliação do agente principal (o que precisa mudar)

O desenho não acompanha a referência e não se sustenta como chefe final:
1. **Escala:** o quadro de 80×64 deixa Pendergast bem menor que o Regente e o Supervisor na comparação. Ele é o chefe final e deve ser o maior dos três na tela. Aumente o quadro (por exemplo 128×112 ou 144×120) e redesenhe na nova escala.
2. **Pendergast não lê como pessoa:** hoje é só um quepe com uma barra laranja. A referência mostra um homem corpulento com quepe de capataz, óculos âmbar, bigode grosso, queixo marcado, terno e gravata vermelha, saindo da escrivaninha-tanque. Rosto, bigode e expressão precisam ser legíveis em 1× (ele grita no `swing`, se assusta no `stagger`, desmaia no `defeat`).
3. **A raquete é minúscula:** é o símbolo da luta (duelo de rebatida). Na referência ela é enorme, vermelha, com aro de latão e braço mecânico articulado. Faça-a grande e legível, coerente com a raquete vermelha do protagonista.
4. **Máquina:** escrivaninha blindada com gavetas, papéis presos, lâmpada de latão, chaminés, escotilha ciano (o núcleo) e esteiras, como na referência, na paleta dos chefes atuais (metal escuro, cobre/latão, âmbar, ciano).
5. **Animação:** os quadros quase não variam. Cada animação precisa de poses claras: `swing` com preparação, contato e acompanhamento do braço; `stagger` com o núcleo exposto e brilhando; `deploy` mostrando o refletor saindo; `magnet` com o ímã em ferradura e ondas; `fire` com o canhão da escrivaninha e recuo; `rotate_brace` agarrado com as esteiras travadas; `hurt` com tremor e faíscas; `defeat` com o desmonte e fumaça.

## Procedimento

- Use a referência GPT Image existente. Se precisar de mais detalhe (rosto, poses), gere uma nova prancha de referência com a ferramenta de geração de imagem e salve-a em `source/ref/` com o prompt em `prompts.md`.
- Desenhe no Aseprite em modo batch, com Lua, sobre a grade de pixels; a referência não pode ser redimensionada nem colada.
  `"C:\Program Files (x86)\Steam\steamapps\common\Aseprite\Aseprite.exe" -b --script-param out=<pasta absoluta> --script <script.lua>`
- Atualize `pendergast.png`, `.aseprite`, `pendergast.json` (novo tamanho de quadro), o retrato 48×48 e o recorte 32×28 do HUD, para mostrarem o rosto legível.
- Confira lado a lado com o Supervisor e o Regente em ampliação, gere de novo `bosses-comparison-3x.png` e uma prancha do atlas em `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\boss-a2\`, e itere até corrigir os cinco pontos.
- Ajuste as peças da arena só se a nova escala exigir (refletor, núcleo, projétil). Não mexa na música nem no fundo da arena.

## Arquivos autorizados

- Somente dentro de `assets/boss/pendergast/`. Não crie arquivos `.import` e não edite scripts ou cenas.

## Restrições

- Não faça commit, push, mudança de branch nem alteração externa além da geração de imagem.
- Não rode Godot nem testes.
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
