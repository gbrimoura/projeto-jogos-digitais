# Histórico

Pedido e decisões do usuário em 09/12/2026 estão na spec.

## Revisão e correções (frente F)

Revisão Sol/Neon r1 avaliada em `pareceres/README.md`. Correções aplicadas pelo `gpt-6-luna` (`frentes/f/`), junto com o pedido do usuário "ajuste o cartão de título para não cobrir o chefe": o cartão foi para o alto à esquerda.

Semântica alterada: o Blindado agora conta o primeiro acerto como contato aceito, sem dano, para a bola não repetir o contato. O cronômetro do time attack usa um `Timer` de física que respeita a pausa.

QA pós-revisão, com o runner atualizado para essas duas semânticas: importação exit 0, compilação 142/142 e QA com janela com 381 verificações e 0 falhas. Registro em `qa/pos-revisao/qa.log`, com 46 capturas.
