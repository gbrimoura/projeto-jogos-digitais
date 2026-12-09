# Revisão adversarial do segundo andar

Implementação longa: uma rodada de revisão, somente leitura, com os dois revisores do `AGENTS.md`. Os dois receberam o mesmo snapshot, por stdin, sem ferramentas de leitura, escrita ou comando. O agente principal (Claude Code, Opus 5.5) avaliou os achados e aplicou as correções, sem nova rodada.

## Preflight (09/12/2026)

- **Gemini 4 Neon High:** `agy models` lista `gemini-4-neon-high`. A execução usou `--mode plan --sandbox`, o agente `selenite-static-review` (só a ferramenta `finish`) e permissões negadas para leitura, escrita, comando, MCP e URL. O evento `init` confirmou o modelo `gemini-4-neon-high` com `permission_mode` estrito.
- **GPT 6.2 Sol High:** Codex CLI 0.170.0. O catálogo lista `gpt-6.2-sol`. A execução usou `codex exec -m gpt-6.2-sol -c model_reasoning_effort="high" -s read-only --ephemeral --ignore-user-config --ignore-rules` numa pasta vazia. O JSON de saída não informa modelo nem esforço de forma independente; os dois foram selecionados pela CLI.
- O mesmo catálogo do Codex lista `gpt-6-luna`. A implementação não foi delegada a ele (ver [plano](../plano.md)).

## Rodada R1

Os dois revisores devolveram os quatro hashes do snapshot ([sha256.txt](r1/sha256.txt)). Tempos: Neon 381 s, saída 0; Sol dentro do limite de 600 s, saída 0.

- Entrada: [instruções](r1/instrucoes.txt), [entrada completa](r1/entrada.txt), [diff](r1/alteracoes.diff), [arena](r1/arena_regente_vs_supervisor.diff), [novos arquivos](r1/novos_arquivos.txt), [contexto](r1/contexto.txt).
- Saídas originais: [Neon (stream-json)](r1/neon.stdout), [Sol (JSON)](r1/sol.stdout). Textos extraídos: [Neon](r1/neon.texto.md), [Sol](r1/sol.texto.md).

## Avaliação dos achados

| Achado | Revisor | Decisão |
|---|---|---|
| Na transição de fase, os relés energizavam aos 0,8 s e a transição durava 1 s; desarmes nesse intervalo eram ignorados e, com os três, o chefe ficava blindado para sempre | Neon P1, Sol P2 | **Confirmado e corrigido.** O aviso de rearme cobre toda a transição e, ao sair dela, o Regente reconcilia relés já desarmados (sobrecarga ou rearme automático). Regressão coberta no QA. |
| O feixe escolhia o relé pela distância do jogador ao segmento, não ao relé | Sol P2 | **Confirmado e corrigido:** distância do jogador à posição do relé, como na spec. |
| O teste do feixe ampliava o retângulo do jogador nos dois eixos e amostrava pontos | Sol P2 | **Confirmado e corrigido:** teste contínuo por eixos separadores contra a faixa desenhada, de pontas retas. Casos de borda no QA. |
| O rearme automático levava 7,6 s | Sol P2, Neon P3 | **Confirmado e corrigido:** o aviso de 0,6 s ocupa o fim dos 7 s. QA mede desligado aos 6,9 s e energizado aos 7,0 s. |
| A sobrecarga aceitava menos de três relés; a arena sem relés deixava o chefe invulnerável | Sol P2 | **Corrigido de forma defensiva.** Relé removido não conta como desarmado; contagem diferente de três gera `push_error`. Sem nenhum relé, o chefe perde a blindagem para não travar a run. Na arena autoral, os três relés existem e não são removidos. |
| A hitbox da onda (18 px) era mais larga que o desenho | Sol P3 | **Corrigido:** meia-largura 14 px, desenho na mesma faixa. |
| Som de acerto duplicado ao desarmar relé | Neon P3 | **Confirmado e corrigido:** o relé não toca som próprio; a bola e a faísca já tocam o som de acerto aceito. |
| Acabamento de plataformas com mais de 24 px recortado pelo topo da linha 3 | Neon P3 | **Corrigido** (alinhado à base, como nos blocos). As plataformas atuais têm 24 px e não chegam a esse caminho. |
| `overload_ended` não era emitido na derrota | Neon P3 | **Corrigido;** QA confere o saldo dos sinais. |
| Recuperação pós-sobrecarga ignorava a fase 2; acertos após o teto eram silenciosos | Neon P3 | **Corrigidos:** recuperação de 0,5 s na fase 2; acerto recusado pelo teto toca o som de escudo. |
| Três sons de disparo no mesmo quadro das faíscas | Neon P3 | Mantido. O Supervisor dispara rebites da mesma forma; o limite de vozes do `CombatFeedback` segue valendo. Fica para o mix de áudio. |
| Derrota do Regente sem encaminhamento até a vitória | Sol (suspeita P1) | **Não confirmado.** O QA mostra `CombatRoom.room_is_cleared` após `defeated` e `_is_final_boss()` verdadeiro na arena do Regente; o Supervisor não encerra a run. A tela de vitória não foi acionada no QA para não gravar recompensa no save do usuário. |
| Chefe e relés podem bloquear o jogador | Sol P2, Neon (suspeita) | **Confirmado em parte.** A máscara do jogador (9) inclui a camada 8, como em todos os inimigos. Os relés precisam da camada 8 porque a faísca devolvida usa a máscara 9. Ficam no alto, perto das paredes; ao desligar, saem do grupo `damageable` e desativam a colisão. O Regente segue sólido como os demais inimigos e não avança sobre o jogador no piso. |
| Conteúdo exclusivo do andar 1 (Guarda de Eixo, alvos móveis) num descritor do andar 2 | Sol P2, Neon P3 (suspeitas) | **Não alcançável:** `_assign_first_floor_encounter_profiles` retorna cedo fora do andar 1; nenhuma sala do andar 2 nas duas seeds trouxe essas chaves. |
| Paredes e teto do andar 2 sem redesenho; fundo com escala herdada | Neon (suspeitas) | **Não confirmados:** as capturas mostram paredes, teto e fundo da Subestação nas salas comuns e na arena. |
| `HoverBob` em conflito com animação do `BodySprite`; fonte no grupo `player` que não seja faísca | Neon (suspeitas) | **Não confirmados:** `rivet_worker.gd` não move o `BodySprite`, e nenhum script do jogador chama `take_damage(..., self)`. |
| Vazamentos reportados no fim do QA | Neon (suspeita P3) | **Preexistente, não atribuído a esta mudança.** As arenas abertas sozinhas também avisam ObjectDB/recursos no encerramento, e a arena do Supervisor faz o mesmo numa cópia de HEAD (f79a983). A origem não foi investigada com `--verbose`. |

Depois das correções: compilação 136/136, QA sem janela 290/290 e QA com janela 185/185 ([histórico](../historico/README.md)).
