# Revisão dos encontros do primeiro andar

O incremento é de risco médio porque altera como o encontro é configurado, como a bola entrega um impacto e como a sala decide a conclusão. A implementação foi delegada a GPT-6 Luna com esforço xhigh. A interface confirmou a seleção do modelo e do esforço na chamada e não expôs um seletor separado de Fast.

## Preflight

| Revisão | Resultado |
| --- | --- |
| Muse Spark 1.3 Contributor, xhigh | OpenCode 1.17.13 listou o identificador e o credenciamento OpenCode Go. A configuração efetiva desativou as ferramentas do agente plan. O provedor respondeu HTTP 403 a um prompt sintético, informando que a conta precisa de assinatura OpenCode Go ativa. O snapshot ficou fora do serviço. |
| Gemini 4 Hydrogen (High) | Antigravity 1.5.21 confirmou o identificador exato. Verificação de entrega por stdin em eventos JSON, com política estrita, negação explícita e perfil local de ferramentas restritas. |
| Gemini 4 Neon (High) | Modelo solicitado como apoio. Antigravity 1.5.21 confirmou o identificador exato e repetiu a checagem com o mesmo perfil restrito. |
| Claude Opus 5.5, high | Modelo solicitado como apoio. Claude Code 2.1.319 com autenticação ativa. A inicialização registrou modelo exato, modo plan e listas vazias de ferramentas e MCP. O ensaio sintético atingiu seu prazo com saída parcial após a inicialização. |
| Gemini 3.8 Flash (High) | Modelo adicional do AGENTS.md do repositório. O catálogo Antigravity não oferece o identificador exigido. |
| Cursor Grok 4.7 XHigh Fast e Cursor Opus 5.5 High | A listagem Cursor Agent retornou erro de autenticação. Os dois identificadores adicionais do repositório ficaram sem confirmação. |

No Antigravity, a negação de leitura, escrita e terminal foi observada diretamente no ensaio sintético padrão. O perfil selecionado para revisão declara apenas a ferramenta de conclusão, desativa personalizações e MCP herdados e mantém as negações. Os dois ensaios com o perfil confirmaram a seleção do agente e não produziram leitura nem gravação ou comando. A lista anunciada na inicialização inclui nomes do registro geral do CLI. As verificações do perfil observaram apenas as capacidades internas de relatório e conclusão. O CLI foi iniciado em diretório de trabalho separado, fora do checkout. [Permissões do Antigravity](https://antigravity.google/docs/cli-permissions) · [Perfis e lista de ferramentas](https://antigravity.google/docs/subagents?tab=cli) · [Entrada por stdin](https://antigravity.google/docs/cli/headless/)

## Implementação

- O Guarda de Eixo substitui o atirador autoral da 9ª posição. O escudo bloqueia a bola à frente, trava a orientação durante o preparo do disparo e dá um sinal de impacto. A recuperação abre uma janela frontal. A bola lançada acima ou pelas costas pode contornar a placa, inclusive depois de ricochete ou rebatida com a raquete.
- O primeiro andar tem 25% de chance de sortear uma sala especial. O sorteio usa um RNG local derivado da seed da run. Quando acontece, escolhe com chances iguais entre alvos na 5ª posição ou Guarda de Carga na 8ª. Cada run comporta no máximo uma especial nesse recorte. O Guarda comum aparece independentemente do sorteio.
- Três alvos móveis ocupam faixas separadas ao nível do piso. Apenas o impacto direto da bola primária, inclusive após ricochete ou rebatida, pontua. O contato é registrado uma vez por alvo. O HUD mostra o requisito e o progresso.
- Na sala especial de combate, o Guarda de Carga reforça o ritmo do atirador. A placa laranja aparece somente durante o preparo, na direção travada do disparo. A sala termina com a derrota de todos os inimigos.
- O recorte reaproveita a oferta atual de melhoria e mantém dez posições, lojas após a 3ª e 7ª e o Supervisor-Caldeira no fim. Os números, a frequência e a recompensa fazem parte do recorte de protótipo.

## Conferência estática

- Os descritores conservam `room_kind` e a mesma topologia. O plano e as seeds continuam sendo reutilizados na recuperação de uma transição. Os alvos só substituem os inimigos após todas as faixas e os objetos da sala passarem pela preparação. Se a preparação do alvo falhar, permanece um combate.
- Os centros dos alvos ficam em y=494 e os corpos ocupam y=480 a y=508. A geração gerenciada termina o apoio mais baixo até y=464 e mantém o piso em y=560 antes da conclusão. Os deslocamentos horizontais evitam os spawns válidos. A origem de tiro em pé fica em y=522, a 28 px do centro, com folga em relação aos raios combinados de 22 px da bola e do alvo.
- O último acerto dispara o mesmo evento de conclusão que a última derrota, pela condição própria da sala. A ordem segue conclusão, escolha da melhoria e abertura da saída. A trava física existente vale para a lateral e os portais de teto e piso. A recuperação de HP e o rearme da porta continuam no fluxo existente.
- O escudo usa a direção da bola antes da reflexão. Impactos sólidos consomem ricochete pelo contrato já usado pela bola. A proteção é aplicada somente a impactos diretos, de modo que calor, Forja e rebites devolvidos seguem o dano herdado. A placa desenhada sinaliza a guarda sobre o colisor existente.
- A desativação do colisor de um alvo é deferida. O estado de acerto e a contagem se atualizam imediatamente e protegem a pontuação de repetição. Os alvos ocupam faixas separadas e afastadas das paredes. A colisão pode persistir até o processamento deferido do quadro, apesar de a pontuação já estar fechada naquele alvo.
- Os onze arquivos preexistentes selecionados para conferência mantiveram seus hashes. A inspeção não passou pelo Godot, importação, testes ou playtest. O fluxo em execução e o balanceamento continuam sem validação prática.

## Rodadas e decisões

### R1

O Gemini 4 Hydrogen (High) deixou parecer parcial. O processo foi encerrado ao identificar mudanças necessárias no snapshot. A leitura confirmou a sobreposição entre a origem de lançamento no piso e os alvos iniciais, além da dificuldade de contornar um escudo comum permanentemente fechado à frente. R2 elevou os alvos, abriu a janela de recuperação do Guarda comum e travou o lado da guarda das duas variantes durante o preparo. O cabeçalho da cena do alvo passou a contar seus dois recursos mais a própria cena. [Formato TSCN no Godot](https://docs.godotengine.org/en/4.5/engine_details/file_formats/tscn.html)

### R2

Hydrogen, Neon e Opus confirmaram os identificadores do diff e do contexto. Os três apontaram que a instrução permanecia após 3/3. A reavaliação também levou a distinguir o contato com a face frontal da chegada oblíqua no topo e a registrar a seed se a preparação dos alvos optar por combate padrão.

- A rota de fallback é intencional. O gerador gerenciado mantém os apoios acima dos trilhos. A conversão protege o avanço caso uma cena ou trilho falhe na preparação.
- A cena atual sobrescreve posição e caminho da patrulha do Cospe-Rebite, ambos transferidos ao Guarda. O recurso-base é o mesmo e a cena não conecta sinais nessa instância.
- A máscara da bola é 41, incluindo a camada 32 dos alvos. A bola em retorno sai antes da lógica de colisão. O método de dano direto tem um único ponto de chamada e preserva a chamada anterior para entidades que não expõem o novo método.
- O HUD Caldeira oculta os labels legados quando ativo e os restaura no modo legado. A contagem da sala especial usa o rodapé de status do HUD Caldeira. A presença dos rótulos no modo legado não cria duplicação durante o funcionamento normal do HUD Caldeira.
- O Guarda de Carga é a variante introduzida no primeiro recorte. O Guarda comum entra em posição fixa, independentemente do sorteio. A sala de alvos substitui o combate e seus destrutíveis, o que pode afetar a sucata antes da segunda loja. A economia depende de playtest e balanceamento.

### R3

- **Gemini 4 Hydrogen (High)** confirmou a normal e a direção de entrada usadas pela guarda, o filtro de impactos, a contagem separada e o texto de conclusão.
- **Gemini 4 Neon (High)** confirmou a leitura da guarda e o texto concluído. A observação sobre travessão vale para a fonte bitmap. O texto bitmap usa ponto. Os travessões mencionados no parecer pertencem à Label legada, que usa a fonte padrão do Godot.
- **Claude Opus 5.5, high** confirmou as assinaturas, o fallback e a mensagem de objetivo concluído. O modelo efetivo apareceu em `modelUsage`. O esforço high foi solicitado, sem campo independente de confirmação. A resposta abreviou os identificadores e informou que não os recalculou. A conferência local comprovou os hashes e a identidade da entrada enviada.
- O Opus apontou possível ocultação de mensagens de recompensa e saída, mas o próprio controlador só coloca no rodapé mensagens de erro, falha ou tentativa. A recompensa usa uma oferta dedicada, e a saída tem sinal próprio. Os rótulos legados e o HUD Caldeira continuam se alternando. O resumo da run toma a tela na derrota em uma camada acima dos rótulos legados.

## Estado

O diff de R3 e seus nove arquivos foram verificados por SHA-256. `git diff --check` e a leitura de espaços finais passaram. Hydrogen, Neon e Opus entregaram resultados e saíram com código 0 na rodada final. Muse, Gemini 3.8 Flash e os dois revisores adicionais do Cursor seguem pendentes pelos motivos do preflight. A revisão obrigatória permanece incompleta.

As saídas originais e os prompts estão junto aos manifestos de [R1](r1/sha256.txt), [R2](r2/sha256.txt) e [R3](r3/sha256.txt). O trabalho permanece no checkout local em `main` com base `aba6d5b`.
