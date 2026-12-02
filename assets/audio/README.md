# Efeitos sonoros · Selenite Tower

## Sons do combate

Os seis arquivos de `sfx/combat/` são sons originais, sintetizados para este recorte. Todos são WAV mono, PCM de 16 bits a 44,1 kHz. Toques eletrônicos curtos confirmam ações e ressonâncias metálicas distinguem colisões. Os avisos de ataque existentes do Cospe-Rebite e do Supervisor-Caldeira continuam nas respectivas cenas.

| Arquivo | Evento | Leitura |
| --- | --- | --- |
| `ball-launch.wav` | Lançamento aceito da bola | Pulso curto ascendente |
| `wall-ricochet.wav` | Ricochete da bola no cenário | Toque metálico seco |
| `racket-parry.wav` | Rebatida bem-sucedida | Estalo agudo com subida curta |
| `shield-block.wav` | Escudo do Guarda absorve o dano frontal | Batida grave com ressonância metálica |
| `target-hit.wav` | Acerto aceito no alvo do pátio ou da sala especial | Dois pulsos claros |
| `enemy-hit.wav` | Impacto que causa dano num inimigo | Estalo com queda de tom |

A reprodução é posicional. O volume e o mudo gerais do jogo continuam no barramento Master.

## Bibliotecas gratuitas

- Kenney Impact Sounds tem impactos e ruídos físicos em CC0. É a referência mais direta para metal, chapas, pancadas secas e ricochetes. [Impact Sounds](https://kenney.nl/assets/impact-sounds)
- Kenney Sci-fi Sounds tem efeitos de motor e máquina em CC0. Combina com a cabine do elevador, dispositivos de fábrica e sinais do HUD. [Sci-fi Sounds](https://kenney.nl/assets/sci-fi-sounds)
- Jsfxr é um gerador aberto de efeitos curtos de videogame. Combina com confirmações, bipes e camadas eletrônicas como as usadas nesta rodada. Bfxr também exporta WAV. [Jsfxr](https://github.com/chr15m/jsfxr) · [Bfxr](https://www.bfxr.net/)

## Skills de áudio encontradas

- `free-audio` busca gravações licenciadas no Openverse, permite filtrar por CC0 e prepara créditos. É adequada para buscar ruído de oficina e foley com autoria conhecida. [Free Audio](https://github.com/MichaelBarney/agent-skills/tree/main/skills/free-audio)
- `audio-design` descreve organização de barramentos, volumes e variações para jogos. É uma referência para uma etapa de mixagem mais ampla. [Audio Design](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/main/skills/disciplines/audio-design)
