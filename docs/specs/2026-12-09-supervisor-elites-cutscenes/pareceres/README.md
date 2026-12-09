# Pareceres

## r1 — revisão adversarial única (09/12/2026)

Snapshot inline (`r1/entrada.txt`): `alteracoes.diff`, `novos_arquivos.txt` e `contexto.txt`, com os hashes em `r1/sha256.txt`. Preflight: os dois identificadores apareceram nas listas de modelos (`codex debug models`, `agy models`).

| Revisor | Ferramenta | Modelo | Esforço | Status | Saída |
|---|---|---|---|---|---|
| Sol | codex-cli 0.170.0, `exec -s read-only --ephemeral`, cwd vazio | `gpt-6.2-sol` | high | exit 0, 14 achados (6 confirmados, 8 suspeitas) | `r1/sol.stdout`, `r1/sol.texto.md` |
| Neon | agy 1.5.27, `--mode plan --sandbox`, ferramentas negadas | `gemini-4-neon-high` | High (no identificador) | exit 0, SUCCESS, 361 s, 16 achados e 9 suspeitas | `r1/neon.stdout`, `r1/neon.texto.md` |

Os dois revisores ecoaram os três hashes do snapshot.

## Avaliação do agente principal

Aceitos e enviados ao `gpt-6-luna` (`historico/frentes/f/`), cada um confirmado no código antes da correção:
- Posse da pausa na cutscene: retorno cedo com a pausa recebida, overlay removido sem `finished`, meta presa no SceneTree e entrada pulada quando outro dono segura a pausa. Sol 1, 7, 8; Neon 1, 3, 6, 7.
- Explosão de elite removida antes do fim prende a conclusão da sala. Sol 2; Neon 13.
- Time attack: atraso de 0,9 s ignorava a pausa; cronômetro rodando depois do último alvo; mesma base de tempo para acerto e expiração; condição de início. Sol 3, 4, 12; Neon 2, 4, 5.
- Pular a introdução pulava também o diálogo, ao contrário da spec; foco do botão com controle. Sol 5; Neon 8, 9.
- Blindado devolvendo `false` à bola. Confirmado: `ricochet_ball.gd` trata `false` como contato não aceito. Sol 10; Neon 12.
- Robusto, Acelerado e reforços: conferir a ordem de inicialização e a cadência de ataque. Sol 11; Neon 10, 11.
- Sucata dobrada da última elite. Sol 13.
- Banner ELITE em sala de alvos; andar sem candidato; índice de `floor2_arrival`; reinício do registro de cutscenes. Neon 14, S1, S2; Sol 6.

No mesmo envio entrou o pedido do usuário "ajuste o cartão de título para não cobrir o chefe".

Não acionados: Neon 15–16 e S9, Sol 14 (áudio e assets). O QA com janela já confirmou o mapeamento de som, os fundos, o retrato e `supervisor.ogg`.
