# Segundo andar — Subestação de Relés · especificação

9 de dezembro de 2026. Estado: **em implementação**.

## Origem

- Arte, música e demonstrações: pacote da Subestação de Relés (`Documents/Codex/2026-12-06/selenite-tower-artes-segundo-andar`), revisão mais recente em `work/opus-preview/assets/floor2/`. O handoff `outputs/Selenite-Tower-Handoff-Claude.md` registra que a integração jogável e o balanceamento estavam pendentes.
- O GDD jogável cobre somente o primeiro andar. Tema, elenco e regras abaixo são **decisões do usuário em 09/12/2026** ou **propostas desta implementação**, marcadas como tal. Nada aqui vira regra geral do jogo sem nova confirmação.

## Decisões confirmadas pelo usuário (09/12/2026)

| Tema | Decisão |
| --- | --- |
| Estrutura da run | Dois andares com a mesma estrutura: 10 combates, lojas após os combates 3 e 7 e chefe. A vitória da run passa a ser derrotar o chefe do segundo andar. |
| Sentinela de Relé e Arco-Volta | Variantes dos inimigos atuais. A Sentinela usa a IA corpo a corpo do Tranca-Lata. O Arco-Volta usa a IA de tiro do Cospe-Rebite e se apresenta suspenso. |
| Regente de Cobre | Chefe com mecânica própria, proposta nesta spec. |

## Tema do andar (proposta de implementação)

- O descritor de sala ganha `floor`. `Main` aplica o tema do andar 2 quando `floor == 2`: fundo `subestacao.png` (576×324, escala 2×), paredes, teto e superfícies desenhados com `estrutura.png` (grade 7×4: linha 0 borda superior, linhas 1–2 face, linha 3 acabamento inferior; coluna 0 e 6 são tampas, 1–5 miolos).
- Geometria, colisão, famílias de sala, portas e validações de rota permanecem as do andar 1.
- Música: `pulso-dos-reles.ogg` nas salas e lojas do andar 2; `regente-de-cobre.ogg` na arena do Regente. O andar 1 mantém seu roteamento.

## Inimigos comuns do andar 2

Os dois são reskins dos nós autorais da sala (`TrainingTarget` e `RivetWorker`) e dos reforços, aplicados antes de `configure_level`. Escalonamento por nível continua o do jogo (o andar 2 começa no nível 12).

| Inimigo | Base | Mudanças (proposta) |
| --- | --- | --- |
| Sentinela de Relé | Tranca-Lata | Nome, sprite (`idle`, `walk`, `telegraph`→preparação/ativo, `hit_disabled`→impacto/recuperação/desativado; pulos reutilizam `idle`/`walk`), raio do ataque 150 (140 no andar 1). |
| Arco-Volta | Cospe-Rebite | Nome, sprite (`telegraph`→mira/disparo, `hit_disabled`→recuperação), oscilação vertical de 3 px no visual, rebite a 460 px/s (400) e preparação 0,58 s (0,65). O corpo físico continua apoiado na plataforma para reaproveitar a patrulha; o drone é desenhado suspenso pela origem da arte. |

A variante Guarda de Eixo e o objetivo de alvos móveis continuam exclusivos do andar 1.

## Regente de Cobre (proposta de mecânica)

Comutador de quadro de força que se protege com a corrente de três relés da arena.

### Relés

- Três relés fixos na arena: esquerda alta, centro alto e direita alta. São alvos `damageable` sem pertencer a `combat_enemy`.
- Um acerto da bola ou de uma faísca devolvida pela raquete **desarma** o relé.
- Enquanto houver relé energizado, o Regente está **blindado**: a bola ricocheteia sem dano, com o som de escudo.
- Quando os três estão desarmados, o Regente entra em **sobrecarga**: fica parado com a carcaça aberta (`hit_disabled`) por 3,2 s (2,6 s na fase 2). Nesse período aceita dano da bola e de faíscas devolvidas, até 12 pontos por sobrecarga, com intervalo de 0,13 s entre acertos.
- Ao fim da sobrecarga os relés reenergizam após 0,8 s de aviso.
- Fase 2: um relé desarmado se reenergiza sozinho após 7 s se a sobrecarga não começar.

### Ataques (telegrafados)

| Ataque | Fase | Aviso | Efeito |
| --- | --- | --- | --- |
| Arco de comutação | 1 e 2 | 0,9 s (0,7 s na fase 2) de linha fina entre a coroa e o relé energizado mais próximo do jogador; sem relé energizado, a linha mira o jogador | Feixe de 0,3 s com 1 de dano a quem tocar o segmento |
| Garra no chão | 1 e 2 | 0,7 s de pose de preparação e faixa no piso | Duas ondas partem dos pés para os dois lados a 420 px/s, 40 px de altura, 1 de dano; pular evita |
| Faíscas de cobre | 2 | 0,6 s de mira | Três faíscas (rebites hostis) em leque; podem ser rebatidas. Faísca devolvida desarma relé ou fere o Regente em sobrecarga |

- Vida 72; fase 2 a partir de 36 (o acerto que cruza o limiar para em 36 e dispara a transição de 1 s, sem dano durante a transição).
- Movimento: caminha devagar no piso entre x 420 e 732 quando ocioso.
- Sem reforços.
- Derrota: `defeated`, limpeza de faíscas e ondas, `queue_free()` — mesmo contrato do Supervisor para `CombatRoom`, HUD e música.

## Fora do escopo

- Balanceamento por playtest humano, mix final das faixas com os efeitos, retrato definitivo para o HUD (usa recorte do primeiro quadro), detalhes de `detalhes.png` no cenário, consequência narrativa da derrota do Regente.
