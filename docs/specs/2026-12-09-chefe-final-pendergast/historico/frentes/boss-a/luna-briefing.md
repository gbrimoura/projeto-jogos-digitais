Você é o subagente de implementação deste repositório (Godot 4.7, jogo Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Leia `AGENTS.md` (inclusive o procedimento de animações), `docs/README.md` e `docs/specs/2026-12-09-chefe-final-pendergast/spec.md` e `plano.md`. Você faz a **frente A (arte e música)** do chefe final Pendergast. Há outro trabalho em andamento em scripts e cenas; não toque em nada fora da sua lista.

## Procedimento obrigatório (pedido do usuário)

"Desenhe com o gptimage de referência e desenhe com o aseprite":
1. Gere primeiro pranchas de referência com a ferramenta de geração de imagem (GPT Image / `image_generation`). Salve as imagens geradas em `assets/boss/pendergast/source/ref/` e anote os prompts em `source/ref/prompts.md`.
2. Depois, desenhe os assets finais no Aseprite em modo batch, com scripts Lua, sobre a grade de pixels, reproduzindo a referência mas alinhando proporções, escala, paleta, contorno e acabamento aos sprites atuais do jogo. A referência não é asset pronto e não pode ser copiada/redimensionada para o jogo.
   `"C:\Program Files (x86)\Steam\steamapps\common\Aseprite\Aseprite.exe" -b --script-param out=<pasta absoluta> --script <script.lua>`
3. Confira em ampliação ao lado dos chefes atuais e itere. Prévias em `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\boss-a\`.

Referências do estilo atual: Supervisor (`assets/enemy/supervisor/boiler-frames.png`, fonte `source/draw_supervisor.lua`, retratos `boss-portrait.png` 32×28 e `supervisor-dialogue-portrait.png` 48×48), Regente (`assets/floor2/sprites/regente-de-cobre.png` 384×384 e como `scripts/enemy/regente_cobre.gd` recorta quadros e o retrato do HUD), Íris, Faísca e Pecúnia em `assets/narrative/`. Fundos: `assets/enemy/supervisor/pressure-hall.png`, `assets/floor2/environment/subestacao.png`, `assets/narrative/run_cutscenes/fundo-topo-torre.png`.

## Entregas

1. **Pendergast — atlas** `assets/boss/pendergast/pendergast.png` + `.aseprite` + `pendergast.json` (metadados: tamanho do quadro, lista de animações com quadros e fps sugeridos). Capataz-mor dieselpunk pilotando uma máquina de escritório blindada, com uma raquete mecânica gigante; silhueta distinta do Supervisor e do Regente; escala de chefe parecida com a deles na tela. Animações mínimas: `idle`, `swing` (rebatida com a raquete, com preparação legível), `stagger` (atordoado, núcleo exposto e destacado), `deploy` (instala refletores), `magnet` (puxa a bola, com o ímã visível), `fire` (dispara projéteis), `rotate_brace` (segura-se durante o giro da arena), `hurt`, `defeat`.
2. **Retratos:** `pendergast-portrait.png` 48×48 (diálogo, no formato dos outros) e `pendergast-hud.png` 32×28 (HUD, no formato do `boss-portrait.png`).
3. **Peças da arena** em `assets/boss/pendergast/arena/`: refletor (estados ativo/inativo e brilho de acerto), núcleo blindado e exposto se não estiverem no atlas, marcador de aviso do ímã, projétil do Pendergast, e um fundo `arena-topo-torre.png` 576×280 (mesmo formato do `pressure-hall.png`) do topo da torre, coerente com `fundo-topo-torre.png`, com faixa central calma para a luta e nada de texto.
4. **Música** `assets/boss/pendergast/audio/pendergast.ogg`: original, sintetizada em Node.js e codificada com ffmpeg/libvorbis (não há Python): Ogg Vorbis 48 kHz estéreo ~192 kb/s, 140–150 BPM, 4/4, mais intensa que `assets/audio/music/supervisor.ogg` e `assets/floor2/audio/regente-de-cobre.ogg` (use `assets/audio/music/source/supervisor-synth.mjs` como ponto de partida técnico), motivo próprio, 32 compassos com a segunda metade mais densa, loop sem emenda audível, nível médio parecido com as outras faixas e sem clipping. Fonte em `assets/boss/pendergast/audio/source/pendergast-synth.mjs`.

## Arquivos autorizados

- Criar somente dentro de `assets/boss/pendergast/` (com `source/`, `source/ref/`, `arena/`, `audio/`).
- Usar livremente `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\boss-a\`.
- Não crie arquivos `.import`, não edite scripts ou cenas.

## Restrições

- Não faça commit, push, mudança de branch nem alteração externa além da geração de imagem de referência.
- Não rode Godot nem testes do jogo.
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
