# Histórico — Limpar save

## Implementação (09/12/2026)

- Executor: GPT-6 Luna, `model_reasoning_effort="xhigh"`, `service_tier="fast"`, via `codex exec --json`. Briefing em `luna-briefing.md`, saída original em `luna.stdout.jsonl`, `luna.stderr.txt` vazio e `luna.exit.txt` com `exit=0`. Luna informou `STATUS: done`.
- Arquivos: `scripts/progression/workshop_save.gd` (`clear_save_files()`), `scripts/progression/save_reset.gd` (novo, `reset_to_first_launch()`), `scripts/ui/main_menu.gd` (botão, confirmação, layout de cinco botões), `scripts/ui/pause/pause_menu.gd` (só o placeholder em `_build_settings()`) e `scripts/world/iris_workshop.gd` (fala de save ilegível).
- O agente principal conferiu o diff: as mudanças da frente Pendergast em `pause_menu.gd`, nas linhas 131 e 437–438, ficaram intactas.

## Defeito do save encontrado

- Se `iris_workshop.cfg` estiver danificado e não houver `.bak` legível, `read_state()` fica inválido para sempre. Compras e créditos falham, e as marcas pendentes nunca são gravadas. Agora há saída explícita: LIMPAR SAVE no menu principal, que Íris indica nesse caso. Não há auto-reset silencioso.

## Verificação

Compilação headless com o Godot 4.7.2 console, pedida pela sessão que originou a frente. Não é teste funcional:

- `--check-only` nos cinco scripts: `workshop_save.gd` e `save_reset.gd` passaram. Os outros três falharam só por `GameAudio` (autoload), que não é registrado em `--check-only`; esses scripts já usavam `GameAudio`;
- script de carga com autoloads ativos: os cinco scripts carregam e podem ser instanciados (`exit=0`);
- cena principal com `--headless --quit`: sem erro de script. No encerramento, o Godot avisa "4 ObjectDB instances leaked" e "1 resources still in use", sem relação com o save.

O fluxo de apagar e jogar de novo não foi exercitado em runtime. Sem revisão externa, por ser uma implementação curta, e sem commit.

## QA em runtime (09/12/2026, pedida pelo usuário antes do commit)

Godot 4.7.2 com janela (`--fixed-fps 60 --audio-driver Dummy`), pelo menu real e com teclado. Runner em `qa/qa_save_runner.gd.txt`, log em `qa/qa_limpar_save.log`, capturas em `qa/`. O save do usuário foi copiado antes e restaurado depois (hashes iguais).

- Resultado: 32/32, sem defeitos; nenhuma correção foi necessária.
- Cenário: save semeado com 57 marcas, N1/N2, `.bak`, `.tmp`, um `iris_workshop-danificado-*.cfg`, marcas pendentes e as metas de abertura e tutorial ligadas.
- Conferido: posição e navegação em ciclo do botão; lista acima da linha de status; Enter abre a confirmação com foco em VOLTAR; Esc e VOLTAR não apagam nada; seta para cima e Enter em APAGAR SAVE apagam os quatro arquivos; `selenite_settings.cfg` com o mesmo MD5; metas e marcas pendentes zeradas; mensagem de sucesso e foco em JOGAR; JOGAR toca a abertura, pular leva ao pátio, o tutorial da Faísca recomeça e a oficina mostra 0 marcas sem recriar o save; save ilegível sem `.bak` faz Íris indicar LIMPAR SAVE, e o reset destrava o crédito de marcas.
- Compilação: 146/146. Regressão da run completa (QA de fluxo real, seed 4242): 192/192 (`qa/regressao_fluxo_seed4242.log`).
- Não exercitado: falha real de remoção de arquivo (mensagem "Não foi possível apagar o save.").
