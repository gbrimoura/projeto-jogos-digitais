# Implementação — 09/12/2026

Delegada ao `gpt-6-luna` com raciocínio xhigh (Codex CLI 0.170.0). Foi pedido `service_tier="fast"`; a CLI aceitou a opção, mas a saída não confirma o nível aplicado. Saída 0, dentro do limite de 30 min. [Briefing](luna-briefing.md) · [saída original](luna.stdout.jsonl).

## Resultado

- Três scripts Lua do Aseprite em `assets/floor2/environment/fundos/source/`, com `.aseprite` e `.png` de 576×324 em `assets/floor2/environment/fundos/`:
  - galeria de transformadores;
  - sala de controle;
  - barramentos e disjuntores.
- `scripts/world/main.gd` escolhe entre os quatro fundos (o atual e os três novos) pela família visual, pela seed preparada da sala e por um sal próprio.
- Arenas fixas e lojas do andar 2 mantêm `subestacao.png`. O andar 1 não muda.
- O Luna conferiu tamanho, alfa e paleta das imagens. O agente principal conferiu as três artes e o diff, que ficou restrito aos arquivos autorizados, e importou os PNGs no Godot 4.7.2: saída 0, compressão sem perda, como o fundo atual.

## Observações

- Nos armários dos barramentos, os símbolos de latão lembram letras. A spec pede fundo sem texto; vale ajustar se incomodar em jogo.
- As variantes novas têm menos detalhe fino que o fundo atual, como os isoladores cerâmicos.
- Sem revisão externa (implementação curta) e sem testes no Godot, conforme o `AGENTS.md`. A leitura em jogo e a distribuição dos fundos pelas salas ainda não foram conferidas.

## Capturas em jogo — 09/12/2026 (pedido do usuário)

Roteiro com janela, `--fixed-fps 60`, nas seeds 4242, 90210 e 777. O roteiro percorre as 26 etapas de cada run e captura todas as salas do andar 2. Resultado: 322/322 verificações. [Roteiro](../qa/qa_fundos_runner.gd.txt) · [log](../qa/qa_capturas.log) · [capturas de exemplo](../qa/capturas/).

- Salas comuns do andar 2 nas três seeds: atual 15 (incluindo as 6 lojas), galeria de transformadores 9, barramentos 8, sala de controle 4. Os quatro fundos aparecem.
- Lojas e arena mantêm `subestacao.png`. O andar 1 não mudou.
- A galeria e a sala de controle ficam legíveis atrás das plataformas e dos inimigos.
- Nos barramentos, os símbolos de latão dos quatro armários parecem letras grandes em escala 2×, contra a regra de não ter texto, e chamam mais atenção que os inimigos.
- Como o sorteio é independente por sala, o mesmo fundo às vezes se repete em salas seguidas (seed 4242: salas 1 e 2; seed 90210: salas 6 e 7, 11 e 12). A spec não pediu para evitar isso.
- Achado fora deste incremento: no HUD, o nome "Sentinela de Relé" é cortado em "SENTINELA DE RE-".

## Correções dos três achados — 09/12/2026 (pedido do usuário)

Delegadas ao `gpt-6-luna` xhigh, com `service_tier="fast"` pedido. Saída 0. [Briefing](correcoes/luna-briefing.md) · [saída original](correcoes/luna.stdout.jsonl).

1. **Barramentos:** os símbolos de latão viraram alavancas pequenas e repetidas, e o miolo dos armários ficou mais escuro. Lua, `.aseprite` e `.png` foram renderizados de novo.
2. **Repetição:** `run_controller.gd::_assign_floor_background_variants` grava `background_variant` em cada descritor do andar 2, nos dois pontos em que o plano é montado.
   - Duas etapas seguidas nunca têm o mesmo fundo. As lojas ficam com 0, e a sala anterior a uma loja evita o 0.
   - `main.gd` usa o índice e mantém o sorteio antigo como fallback.
   - A quantidade de fundos fica em duas constantes, com comentário pedindo que andem juntas.
3. **HUD:** o painel do alvo passou de 144 para 150 px, e a área do nome de 96 para 102 px, cabendo os 17 caracteres. O texto bitmap não mudou.

Verificação: importação com saída 0, compilação 136/136 e capturas com janela nas seeds 4242, 90210 e 777 com 358/358 verificações, incluindo "fundo diferente da etapa anterior" em todas as etapas do andar 2. [Log](../qa/qa_capturas_correcoes.log) · [capturas](../qa/capturas-correcoes/).
