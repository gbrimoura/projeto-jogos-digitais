# Validação do segundo andar — 09/12/2026

Godot 4.7.2 (console). Evidências em [qa/](../qa/).

## O que foi integrado

- Run com 2 andares (`run_root.tscn`: `floors_per_run = 2`, `floor_boss_room_scenes` = Supervisor, Regente). Cada andar: 10 combates, lojas após os combates 3 e 7, chefe. A vitória da run fica no chefe do andar 2.
- Tema por andar pelo campo `floor` do descritor: fundo `subestacao.png`, paredes, teto e superfícies com `estrutura.png`, trilhas `pulso-dos-reles` (salas) e `regente-de-cobre` (arena).
- Variantes Sentinela de Relé e Arco-Volta aplicadas antes de `configure_level` nas salas do andar 2 e nos reforços. Retratos no HUD por `hud_portrait`.
- Regente de Cobre, três relés e `arena_regente.tscn`. A arena também funciona aberta sozinha (`floor_theme_override = 2`).

## Verificações

| Verificação | Resultado |
|---|---|
| Importação no editor (`--import`, modo de recuperação) | Saída 0. Aviso de UID duplicado entre `scenes/main.tscn` e uma cópia em `baseline/`, que já existia |
| Compilação de todos os `.gd`/`.tscn` ([script](../qa/check_all.gd.txt), [log](../qa/compilacao.log)) | 136/136 |
| QA sem janela, seeds 4242 e 90210 ([script](../qa/qa_floor2_runner.gd.txt), [log](../qa/qa_headless.log)) | 290/290 |
| QA com janela e capturas, seed 4242 ([log](../qa/qa_janela_capturas.log), [capturas](../qa/capturas/)) | 185/185 |

O roteiro de QA percorre as 26 etapas da run emitindo `run_progression_ready` em cada sala. Ele confere:

- tema, superfícies e música por sala;
- variantes em todos os inimigos base do andar 2 e nenhuma no andar 1;
- arena e música de cada chefe, e que só o Regente encerra a run;
- nível 22 do Regente.

Depois disso, o duelo controlado verifica:

- escudo e fonte de dano;
- desarme por bola e por faísca devolvida;
- duração da sobrecarga (3,2 s e 2,6 s) e o teto de 12;
- fase 2 travada em 36, transição imune e rearme automático em 7,0 s;
- derrota, relés desligados, sala concluída e saldo dos sinais de sobrecarga;
- ocorrência dos três ataques;
- geometria do feixe.

## Limites

- O roteiro avança as salas por sinal, sem jogar os combates. A tela de vitória e a de derrota não foram acionadas, porque gravariam recompensa no save do usuário.
- Na captura com janela, a bola real do jogador desarmou um relé sozinha. É jogo válido; no duelo a bola real fica congelada para o roteiro controlar os desarmes.
- Equilíbrio, mix de áudio e leitura em jogo real seguem pendentes.
- Três problemas já existiam em HEAD (f79a983) e continuam:
  - aviso de vazamento ao fechar as arenas abertas sozinhas;
  - erro de layout autoral ao abrir `scenes/main.tscn` sozinha;
  - `supervisor.ogg` ausente, de modo que o Supervisor toca o loop do andar 1.
