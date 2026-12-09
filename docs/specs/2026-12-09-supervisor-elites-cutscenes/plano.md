# Plano

Classificação: implementação longa. Toda implementação vai para o subagente `gpt-6-luna`, raciocínio `xhigh`, com `service_tier="fast"` pedido. Ao final, uma rodada de revisão adversarial somente leitura com GPT 6.2 Sol (`high`) e `gemini-4-neon-high`.

## Frentes

- **A — Supervisor:** retrato de diálogo 48×48 (Aseprite em modo batch) e `supervisor.ogg` (síntese em Node.js mais ffmpeg/libvorbis). Só assets e fontes; nenhum script do jogo. Roda em paralelo com B, porque os arquivos não se cruzam.
- **B — Elites e time attack:** plano da run, `main.gd`, inimigos, `combat_room.gd` e HUD da sala.
- **C — Cutscenes:** depois de A (usa o retrato) e de B (mexe em `run_controller.gd` e `main.gd`). Cena de diálogo reutilizável, quatro gatilhos, Faísca e Ampère em cena.

## Validação

Conforme o AGENTS.md, testes e execução do jogo só acontecem se o usuário pedir. Nesta rodada:

1. Importação no Godot dos assets novos, para gerar os `.import` (passo de build, não teste).
2. Revisão adversarial estática Sol/Neon e avaliação dos achados.
3. Pedido pelo usuário em 09/12/2026 ("depois rode as capturas e faça as validações"): compilação de todos os scripts e roteiro de QA com janela em seeds fixas (sala de elite por andar, modificadores, cronômetro e bônus, as quatro cutscenes uma vez cada, combate parado durante a cena) e capturas.

## Registro

As saídas originais dos subagentes e revisores ficam em `historico/` e `pareceres/`.
