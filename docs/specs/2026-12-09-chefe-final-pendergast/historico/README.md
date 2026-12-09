# Histórico

Pedido e decisões do usuário em 09/12/2026 estão na spec. Pedidos posteriores do usuário, no mesmo dia: "mostre as capturas das fases do chefe final quando terminar, desenhe com o gptimage de referência e desenha com o aseprite de ref" e, depois da revisão, "tire a label do boss".

## Frentes de implementação (`frentes/`)

Todas com `gpt-6-luna`, raciocínio `xhigh`, `service_tier="fast"` (a interface não confirma o Fast). Cada pasta guarda o briefing, o stdout JSONL e o código de saída.

| Frente | Escopo | Saída |
|---|---|---|
| boss-a | Arte: prancha de referência GPT Image e desenho no Aseprite (atlas, retrato 48×48, recorte do HUD, arena, refletor, núcleo, ímã, projétil) | exit 0 |
| boss-a2 | Segunda iteração da arte: Pendergast maior e legível como pessoa | exit 0 |
| boss-b | Script, cenas, integração na run, cutscene e música | exit 124 (timeout de 30 min; a frente abriu um revisor próprio) |
| boss-b2 | Continuação da boss-b, com "sem revisões nem subagentes" no briefing | exit 0 |
| boss-c | Ajustes de integração e visuais | exit 0 |
| boss-d | 7 defeitos da primeira QA, entre eles a arena final pausada sem dono (handoff de pausa geral), vitória sem chegar e HUD duplicado | exit 0 |
| boss-e | Achados aceitos da revisão r1 e remoção do painel próprio do chefe (pedido do usuário) | exit 0 |
| boss-f | Dois defeitos achados na QA de fluxo real (pergunta do usuário: "todas as cutscenes e transições estão corretas?"): o descritor da sala final gerava layout inválido em algumas seeds (seed 90210: "ERRO TÉCNICO — exit_offset fora do centro lateral canônico") e podia trocar a saída do Regente depois de montada; e a sala final abria oferta de carta depois da derrota, visível atrás do resumo | exit 0 |
| boss-e2 | Dois defeitos achados na QA da boss-e: comentários `#` na `.tscn` sumiam com as paredes internas; o handoff de pausa mais restrito voltou a deixar a arena final pausada sem dono | exit 0 |

## QA

- `qa/`: primeira QA com janela (45/45 depois da boss-d) e regressão da rodada anterior (381/381), com capturas.
- `qa/pos-revisao/`: depois das frentes boss-e e boss-e2. Compilação 146/146. QA do chefe 64/64 (`qa.log`), com verificações novas: painel removido e HUD genérico mirando Pendergast, peças internas dentro da área útil nos quatro ângulos, linha livre até o núcleo (sem contar refletores, de alturas alcançáveis), refletores com colisão depois do giro inicial, captura lógica com a bola na mão, troca para a variante intensa da música na fase 3 e chefe fora do HUD durante a vitória. Regressão da rodada anterior 381/381 (`regressao_rodada_anterior.log`). O runner está em `qa_boss_runner.gd.txt`.
- `qa/fluxo-real/` (depois do commit 9dbbb2a): QA que joga o caminho real em cada sala (derrota dos inimigos, carta escolhida, travessia física da porta, todas as cutscenes da run e o resumo de vitória). Antes da boss-f: 191/191 na seed 4242 e erro técnico na entrada da arena final na seed 90210 (`antes_erro_seed90210.png`). Depois da boss-f: 192/192 nas seeds 4242, 90210, 777, 2024 e 31337, sem fallback de porta; chefe 64/64; regressão 381/381. O resumo gravaria a oficina, por isso o save do usuário foi copiado antes e restaurado depois de cada execução (hashes iguais).
- A QA não exercita, com jogo real, a parada perfeita nem os giros por golpe forte: foram conferidos só no código.

## Valores de teste

Vida 72; limiares 36/24/12; velocidade de atordoamento 930; ímã 7 s, com recaptura em 7,5 s; 3 devoluções na fase 3; giro de 0,95 s; geometria interna (paredes 8×144 a ±130 px do pivô (576, 312); plataforma 160×20) e posições dos refletores; mix da variante `pendergast-final.ogg`.
