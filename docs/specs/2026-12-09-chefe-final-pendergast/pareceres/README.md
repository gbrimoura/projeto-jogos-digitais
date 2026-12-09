# Pareceres

## r1 — revisão adversarial única (09/12/2026)

Snapshot inline (`r1/entrada.txt`, 94,7 KB): `alteracoes.diff` (scripts, cenas e `run_root.tscn` desde 191bed0), `novos_arquivos.txt` (`pendergast.gd`, `pendergast.tscn`, `arena_pendergast.tscn`) e `contexto.txt` (spec, `pendergast.json`, resumo da QA), com os hashes em `r1/sha256.txt`. Preflight feito uma vez: os dois identificadores apareceram em `codex debug models` e `agy models`.

| Revisor | Ferramenta | Modelo | Esforço | Status | Saída |
|---|---|---|---|---|---|
| Sol | codex-cli 0.170.0, `exec -s read-only --ephemeral`, cwd vazio | `gpt-6.2-sol` | high | exit 0, 15 achados (8 confirmados, 7 suspeitas) | `r1/sol.stdout`, `r1/sol.texto.md` |
| Neon | agy 1.5.27, `--mode plan --sandbox`, ferramentas negadas | `gemini-4-neon-high` | High (no identificador) | exit 0, SUCCESS, 19 achados (14 confirmados, 5 suspeitas) | `r1/neon.stdout`, `r1/neon.texto.md` |

Os dois revisores ecoaram os três hashes do snapshot.

## Avaliação do agente principal

Cada achado foi conferido no código antes de ser aceito. Aceitos e enviados ao `gpt-6-luna` em uma única frente (`historico/frentes/boss-e/`):

- **Geometria da arena giratória (P1).** Confirmado nas coordenadas da cena: os vãos de 40 e 56 px em volta de `InnerWallWest` são menores que a cápsula do jogador (76 px), prendendo-o no quadrante esquerdo; `InnerWallEast` fica na frente de Pendergast e intercepta o rebite devolvido (máscara 9 inclui o mundo), o que pode zerar o dano da fase 3; a 90°/270° as paredes giradas ficam dentro do teto e do piso. Sol 2; Neon 2, S16, S18.2.
- **Refletores sem colisão no início da fase 4.** `set_deferred` seguido da leitura síncrona em `_begin_arena_rotation()`. Sol 1; Neon 1.
- **Giros por golpe forte só por rebites.** Sol 3; Neon 5.
- **Ímã com a bola guardada e captura de bola em retorno.** Sol 4, 13; Neon 3, 7.
- **Carga do refletor apagada pela rebatida**, contra a spec ("desde o arremesso"). Sol 5.
- **Parada perfeita impossível** (`PERFECT_PARRY_RANGE` medido até o chefe) e linha de aviso errada no duelo da fase 4. Neon 14; parte de Sol 6.
- **Durações do atlas** passadas em segundos a `add_frame()`. Sol 8.
- **Música sem mudança de intensidade nas últimas fases**, exigida pela spec. Sol 7; Neon 10.
- **Chefe derrotado continua vivo durante a vitória** (timer de limpeza pausável) e giro × derrota/morte/saída da árvore. Neon 8, 12; Sol 12.
- **Handoff de pausa** sem checar outros donos e **ordem de posse** no resumo/game over. Sol 11; Neon 6, 13.
- **Descritor do chefe final**: `entry_offset` lido depois de sobrescrito, proposta duplicada estando no chefe final e coordenada sem checar ocupação. Neon 11, S18.1; Sol 15.
- **Mensagem falsa "SEM A BOLA"** depois da devolução. Neon 4 (o núcleo continua imune à bola na fase 3, por identidade da fase).

No mesmo envio entrou o pedido do usuário "tire a label do boss": o painel próprio (`BossHUD`) sai e Pendergast usa o HUD genérico de chefe, com o recorte `pendergast-hud.png`. Isso também resolve Neon 9 (recorte nunca exibido) e Neon S17 (supressão do painel genérico).

Não acionados:
- Sol 6 (devolução sem aviso): a devolução imediata por contato é a mecânica da fase 1 descrita na spec; só a linha do duelo da fase 4 foi aceita.
- Sol 10 (derrota consumindo a única chance de avançar): a QA já cobre a derrota por vida até `run_victory`; sem evidência no código.
- Sol 14 / Neon S15 (aridade de `bounced`): nenhum outro conector em `.gd` ou `.tscn`; só Pendergast consome o sinal.
- Neon S19 (reinício durante a cutscene de vitória; música da arena aberta isolada): fora do fluxo de jogo.
