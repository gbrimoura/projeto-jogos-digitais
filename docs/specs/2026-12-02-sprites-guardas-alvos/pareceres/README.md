# Sprites e rótulos pixelados do pátio e dos encontros

Risco médio pelo uso de novas animações em estados de jogo e pela integração de uma fonte compartilhada com rótulos existentes. Arte desenhada e exportada pelo Aseprite em camadas editáveis. Integração por GPT-6 Luna xhigh. A interface confirma modelo e esforço solicitados e não expõe seleção separada de Fast.

## Arte

- Guarda de Eixo e Guarda de Carga usam uma carcaça própria de cobre e aço azul. O corpo tem cinco poses de 64×64. A placa separada tem três estados de 24×32 para guarda, carga e bloqueio.
- O alvo fixo tem disco esmaltado sobre mola. As cinco células de 48×48 incluem três quadros de impacto e um estado desativado.
- O alvo móvel mantém sua leitura ciano, com lente e garras industriais. As cinco células de 32×32 incluem três quadros de impacto e uma carcaça apagada para indicar que o alvo foi resolvido.
- Os cels dos PNGs foram inspecionados em ampliação nearest. Os arquivos Aseprite mantêm camadas e tags de animação para edição. A prévia animada é uma demonstração de arte e roda fora do jogo.

## Preflight dos pareceres

- Gemini 4 Neon (High) confirmado no Antigravity 1.5.21. Execução em diretório separado com leitura, escrita, shell e MCP negados. O perfil restrito passou pelo ensaio sintético de stdin e oferecia somente conclusão e controle interno de tarefa.
- Claude Opus 5.5, high, confirmado via Claude Code 2.1.319. Modo plan restrito, MCP vazio e ferramentas vazias confirmados na inicialização. Processo sintético saiu com código 0.
- Muse Spark 1.3 Contributor, xhigh, listado no OpenCode 1.17.13. O provedor devolveu 403 por assinatura OpenCode Go inativa antes de receber qualquer alteração do checkout.
- O catálogo do Antigravity não listou Gemini 3.8 Flash (High). O Cursor Agent respondeu erro de autenticação na listagem, inclusive para a verificação dos identificadores exigidos de Grok 4.7 e Opus. Esses pareceres do repositório ficaram pendentes.
- A rodada segue a orientação mais recente de excluir o Hydrogen High.

## Integração e conferência estática

- As cenas usam os SpriteFrames locais e filtro nearest. O Guarda usa `idle`, `walk`, `aim`, `fire` e `recovery`, os mesmos nomes e loops do Cospe-Rebite. O filho herdado `BodySprite` ocupa o primeiro índice de `Visuals` na cena-base. A guarda conserva o lado, a duração e a condição de bloqueio. A área opaca da placa em escala 2× vai de x=2 a x=44 para a direita e de y=-58 a y=0, sem render abaixo da sola.
- O alvo no pátio reinicia o hit em impactos sucessivos. No acerto letal, o colisor sai imediatamente pelos mesmos meios já usados. O sprite toca a quebra e some até o rearme de 0,65 s. O alvo móvel registra um único acerto no mesmo momento de antes. Durante os três quadros de hit, só o sprite pode processar na pausa que acompanha a escolha de recompensa. O corpo e a contagem preservam seu processamento original. [Sinais e reinício de AnimatedSprite2D](https://docs.godotengine.org/en/stable/classes/class_animatedsprite2d.html)
- A conversão usa a mesma fonte bitmap do HUD no aviso de interação com Íris, nos rótulos curtos e controles do tutorial, nos títulos e estados curtos da oficina e nos nomes dos novos alvos e do Guarda. O escopo preserva a tipografia de texto corrido, dos detalhes longos e dos botões. O conector em seta continua com a fonte de interface por cobertura de glifos.
- O tamanho segue texto, métricas, escala inteira e margem de contorno. O nome do Guarda alterna para seu texto legado se o atlas bitmap falhar. [Cache de tamanho mínimo de Control](https://docs.godotengine.org/en/stable/classes/class_control.html#class-control-method-update-minimum-size)

## Rodadas

### R1

Gemini 4 Neon High e Opus 5.5 High entregaram saídas sobre o mesmo diff. Os pontos de largura dependente do texto, margem de outline, fallback do Guarda, espaçamento dos rótulos e processamento do hit sob pausa levaram ao ajuste focal de R2.

A placa ocupa uma área opaca menor que sua célula por causa das margens transparentes. A hipótese de a placa invadir o piso foi descartada pela inspeção da imagem na posição e escala de integração. A leitura de `RivetWorker` confirmou os nomes de animação e os estados já usados pelo Guarda. A variante Carga tem placa ativa somente em WINDUP, e a colocação em escala inteira conserva a leitura da pose.

### R2

Neon e Opus receberam o mesmo diff e contexto de R2, reproduziram os identificadores e terminaram com código 0. Ambos reportaram ausência de achados reproduzíveis nas áreas revistas. O identificador efetivo de Opus aparece no campo `modelUsage`. O esforço high foi solicitado e o resultado não o confirma em campo independente.

A lacuna de glifos levantada pelo Opus foi conferida na fonte real. O atlas inclui Í, Ç, demais acentos e sinais usados pelos rótulos convertidos. A normalização existente põe o texto em maiúsculas, com avanço de 6 px por caractere na escala nativa. Os 7 caracteres de ALVO 01 ocupam 84 px na escala 2× e 86 px com contorno, dentro dos 88 px do retângulo simétrico.

## Estado da entrega

O manifesto final cobre 21 arquivos, incluindo as quatro pranchas de runtime e as quatro fontes Aseprite. A revisão estática comparou ainda 244 arquivos de cenas, scripts e recursos por hash fora do escopo. O `git diff --check` passou nos caminhos tocados, com um aviso de normalização de fim de linha. A base permanece na `main` em `aba6d5b`.

Godot, importação e testes não foram executados. A inspeção visual cobriu as pranchas, e a aparência das cenas em execução permanece sem verificação. A revisão obrigatória continua incompleta por indisponibilidade do Muse e dos revisores adicionais do repositório. Entradas e saídas originais com hashes em [R1](v1/sha256.txt) e [R2](v2/sha256.txt).
