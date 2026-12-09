# Segundo andar — plano

9 de dezembro de 2026. Especificação em [spec.md](spec.md).

## Passos

1. Copiar `assets/floor2/` da demonstração `work/opus-preview` (revisão Opus do fundo) para o projeto.
2. Tema do andar: `floor` no descritor (`run_controller.gd`), tema em `main.gd`, suporte de atlas da subestação em `factory_surface_visual.gd` e no fundo (`factory_floor1_background.gd`).
3. Variantes: `scripts/enemy/floor2_variants.gd` com SpriteFrames remapeados em `resources/enemy/` e reforços do andar 2.
4. Regente de Cobre: `scripts/enemy/regente_cobre.gd`, `scripts/enemy/substation_relay.gd`, cenas em `scenes/boss/`.
5. Run: `floors_per_run = 2`, cena de chefe por andar, música por andar, retratos no HUD.
6. Validação: importação, compilação de todos os scripts, cenas sem janela, roteiro de QA com seeds atravessando o andar 2 até o Regente e duelo controlado contra o Regente.
7. Revisão adversarial única de GPT 6.2 Sol High e Gemini 4 Neon High (implementação longa, `AGENTS.md`).

## Limitações registradas

- A implementação foi feita diretamente pelo Claude Code (Opus 5.5), sem delegar ao `gpt-6-luna` xhigh exigido pelo `AGENTS.md`. O registro anterior dizia que o modelo não estava disponível; o preflight da revisão mostrou que o catálogo do Codex CLI 0.170.0 lista `gpt-6-luna`. É um desvio do procedimento, não uma indisponibilidade.
- Passo 3 divergiu do plano: os SpriteFrames das variantes são montados em código (`floor2_variants.gd`) a partir dos atlas, em vez de arquivos `.tres` em `resources/enemy/`.
