# Diálogos e cobertura de efeitos sonoros

Risco médio pela mudança de foco e de entrada na cutscene. Implementação por GPT-6 Luna xhigh. A interface não expôs seletor confirmável de Fast.

## Diálogos

A abertura perdeu o botão de avanço habitual e a linha de teclas. O próprio balão recebe clique. Espaço, Enter e `ui_accept` avançam falas prontas. As duas escolhas mantêm clique, 1/2 e foco. Escape, `ui_cancel` e o botão externo pulam a abertura. Na falha ao abrir o pátio, `Tentar de novo` é exibido com foco. [Ordem de entrada e foco no Godot](https://docs.godotengine.org/en/stable/tutorials/inputs/inputevent.html)

O cartão de Faísca passou de 108 para 84 px de altura mínima e continua crescendo conforme a fala. Os comandos do exercício e as indicações de F para pular ou fechar agora aparecem dentro da fala correspondente, sem a fileira de ícones nem o rodapé repetido.

## Auditoria estática de áudio

- A bola tem efeitos para lançamento aceito, ricochete de cenário, rebatida bem-sucedida, bloqueio do Guarda e acertos aceitos em alvos ou inimigos.
- Cospe-Rebite e Guarda usam a advertência do script base de rebites. O Supervisor-Caldeira usa a amostra de pressão, com tons diferentes no preparo de rajada, na advertência de purga e na troca de fase. A descarga da purga e o disparo dos rebites não disparam efeitos dedicados.
- Ainda faltam efeitos dedicados para dano, morte e locomoção do jogador, coleta de sucata, conclusão de sala e recompensa, elevador e porta, compras, confirmação de opções e abertura ou avanço de falas. A rebatida sem colisão também não dispara o efeito de parry.
- O checkout contém sete WAVs de execução e um aviso sintetizado pelo Cospe-Rebite. As ações pesquisadas foram conferidas nos scripts; o volume, a reprodução e a mixagem em jogo não foram avaliados.

## Revisões

Preflight confirmou Gemini 4 Neon High no Antigravity e Claude 2.1.319 autenticado. As revisões usam os perfis isolados, por stdin, sem leitura do checkout. Muse Spark 1.3 Contributor xhigh figurou no catálogo, mas respondeu 403 de assinatura OpenCode Go inativa na chamada sintética. Gemini 3.8 Flash High não constou no catálogo. Cursor Grok e Cursor Opus ficaram pendentes por erro de autenticação da listagem. Hydrogen High foi excluído conforme o pedido.

Na [primeira rodada](v1/sha256.txt), Neon e Opus apontaram o ciclo de foco entre pular e retentar no erro, a possibilidade de navegar em respostas enquanto a abertura saía e a falta de um comando de pular no controle durante fala normal. Opus também apontou a perda da dica opcional de F. As correções desativam escolhas até a transição terminar, conectam pular e retentar na falha, aceitam `ui_cancel` e mantêm as dicas de F dentro das duas falas relevantes.

Na [rodada final](v2/sha256.txt), Gemini 4 Neon High e Claude Opus 5.5 High confirmaram os ajustes sobre os mesmos hashes, sem novo achado acionável. A inspeção do código completo confirmou que o clique chama `_advance_dialogue`, que retenta a abertura do pátio quando `_lobby_load_failed` está ativo. A busca fora dos documentos e arquivos locais da engine não encontrou referências executáveis aos nós retirados. `git diff --check` passou com o aviso de fim de linha preexistente no tutorial.

A inspeção foi estática. Godot, parser do Godot e testes ficaram pendentes. A branch permaneceu em main.
