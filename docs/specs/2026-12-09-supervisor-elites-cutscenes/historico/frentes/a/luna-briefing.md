Você é o subagente de implementação deste repositório (Godot 4.7, jogo Selenite Tower). Repositório: `C:\Users\danie\Documents\ChatGPT\TEC - Jogos\projeto-jogos-digitais`.

Antes de tudo, leia `AGENTS.md`, `docs/README.md` e `docs/specs/2026-12-09-supervisor-elites-cutscenes/spec.md` e `plano.md`. Você faz a **frente A**. Outra frente (B) roda ao mesmo tempo em arquivos de código; não toque em nada fora da sua lista.

## Tarefa A1 — retrato de diálogo do Supervisor-Caldeira

- Crie `assets/enemy/supervisor/supervisor-dialogue-portrait.png`, 48×48, alfa 0 ou 255, no mesmo formato e enquadramento de `assets/narrative/iris_workshop/iris-portrait.png` e `assets/narrative/tutorial/faisca-portrait.png` (veja os dois e as fontes em `source/` ao lado deles).
- Identidade: o retrato deve ser fiel ao sprite do chefe em `assets/enemy/supervisor/boiler-frames.png` (atlas 768×192) e ao recorte do HUD `boss-portrait.png`: caldeira suspensa, visor monocular laranja com barras de pressão, chaminé dupla, volante lateral, paleta dos robôs da fábrica. Leia também `docs/specs/2026-11-24-supervisor-caldeira/historico/purgas-e-reforcos.md`.
- Produza com um script Lua do Aseprite em modo batch, guardando a fonte em `assets/enemy/supervisor/source/supervisor-dialogue-portrait.lua` e o `.aseprite` ao lado do PNG:
  `"C:\Program Files (x86)\Steam\steamapps\common\Aseprite\Aseprite.exe" -b --script-param out=<pasta absoluta> --script <script.lua>`
- Confira visualmente em ampliação, ao lado dos retratos de Íris e Faísca (prévias em `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\luna-a\`). Itere até ficar coerente com os dois e reconhecível como o Supervisor.

## Tarefa A2 — música `supervisor.ogg`

- Crie `assets/audio/music/supervisor.ogg`: faixa instrumental original, sintetizada localmente, seguindo o brief do registro (`docs/specs/2026-12-05-audio-runtime/registro.md`): 136 BPM, 4/4, percussão de pistões e aço, baixo saturado, motivo curto, frases de 16 compassos e duas intensidades de arranjo (a segunda metade mais densa). Clima de chefe industrial dieselpunk, coerente com as outras faixas do jogo (ouça as referências por análise: `assets/audio/music/first-floor-loop.ogg`, `assets/floor2/audio/regente-de-cobre.ogg`).
- Ferramentas: não há Python. Use Node.js para sintetizar em WAV (osciladores, envelopes, saturação, ruído filtrado para percussão) e ffmpeg (no PATH, com libvorbis) para codificar. Formato final: Ogg Vorbis, 48 kHz, estéreo, ~192 kb/s, duração de 32 compassos (cerca de 56 s).
- O loop precisa fechar sem emenda audível: o fim leva ao começo no mesmo tempo, sem estalo (cauda tratada, sem fade de silêncio no fim). Nível médio parecido com as faixas do andar 2 (meça com `ffmpeg -af ebur128` ou `volumedetect`) e sem clipping.
- Guarde o gerador em `assets/audio/music/source/supervisor-synth.mjs` e registre como renderizar.
- Não grave no Godot nem mexa em `soundtrack.gd`: o contexto `supervisor` já aponta para esse arquivo.

## Arquivos autorizados

- Criar:
  - `assets/enemy/supervisor/supervisor-dialogue-portrait.png` e `.aseprite`;
  - `assets/enemy/supervisor/source/supervisor-dialogue-portrait.lua`;
  - `assets/audio/music/supervisor.ogg`;
  - `assets/audio/music/source/supervisor-synth.mjs`.
- Usar livremente `C:\Users\danie\AppData\Local\Temp\claude\s\819599395969\scratchpad\luna-a\` para arquivos temporários.
- Mais nada. Não crie arquivos `.import`.

## Restrições

- Não faça commit, push, mudança de branch nem alteração externa.
- Não use serviços externos de geração de música ou imagem.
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
