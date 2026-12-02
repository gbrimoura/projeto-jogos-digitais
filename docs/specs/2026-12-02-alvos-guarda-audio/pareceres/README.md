# Alvos, Guardas e efeitos sonoros de combate

Risco médio pela integração do áudio com o ciclo de vida das salas, além da alteração de dificuldade. Integração por GPT-6 Luna xhigh. A seleção de Fast permaneceu indisponível.

## Entrega

- Os dois alvos receberam carcaça marfim e visores industriais, com âmbar no pátio e ciano na sala especial. O impacto usa três quadros nas duas pranchas. As grades de 48×48 e 32×32 e o estado resolvido foram conferidos contra os recursos de animação.
- Os perfis têm um piso de 5 de vida. O Guarda de Eixo usa velocidade de rebite de pelo menos 440 e intervalo base de até 2,45 s. O Guarda de Carga usa 520 e intervalo de até 2,35 s, com preparo de pelo menos 0,82 s. São parâmetros de balanceamento desta rodada.
- Seis WAVs originais cobrem lançamento, ricochete, rebatida, bloqueio, acerto no alvo e dano ao inimigo. O catálogo em [assets/audio](../../../../assets/audio/README.md) descreve arquivos, referências CC0 e skills de áudio encontradas. Volume geral e mudo passam pelo barramento Master.

## Preflight

- Antigravity CLI confirmou o identificador `gemini-4-neon-high`. O perfil isolado oferece conclusão e controle interno, com leitura, escrita, shell, rede e MCP negados pela configuração. A inicialização registrou Neon e permissão strict.
- Claude Code 2.1.319 autenticado. Parâmetros `claude-opus-5-5`, high, plan restrito, configuração MCP vazia e ferramentas vazias. O campo `modelUsage` registra o modelo efetivo. O esforço foi fixado na chamada.
- Muse Spark 1.3 Contributor xhigh confirmou catálogo e recebimento de entrada sintética pelo OpenCode. O provedor respondeu 403 por assinatura OpenCode Go inativa. Nenhum delta foi enviado.
- Gemini 3.8 Flash High ficou pendente por ausência no catálogo do Antigravity. Cursor Grok 4.7 XHigh Fast e Opus High pelo Cursor ficaram pendentes por falha na autenticação da listagem de modelos. Hydrogen High foi excluído conforme a orientação explícita do usuário.

## Primeira rodada

Neon e Opus apontaram a associação dos players ao contêiner externo da run, a validade insuficiente do emissor e a sobreposição de ricochetes. Opus apontou também efeitos da ordem de configuração da variante. A menção a uma gravação de plano apareceu como texto no stdout restrito do Opus. O caminho indicado não existia e não houve execução de ferramenta. O modelo, os hashes e os pareceres constam das saídas originais. [Hashes da rodada](v1/sha256.txt)

O áudio passou a ser filho da sala que originou o evento. Cada sala limita vozes e consolida ricochetes de fontes diferentes em uma janela de 50 ms. Eventos de parede cedem espaço às confirmações de ação. O acerto final pode terminar durante a escolha da recompensa, por até a duração de seu WAV. Os nós deixam a árvore junto com a sala. A variante passou a derivar os atributos dos valores exportados iniciais antes do escalonamento. O parecer sobre um piso adicional para o intervalo não se aplica ao temporizador de recuperação, que funciona separadamente do cooldown e do preparo. [AudioStreamPlayer2D](https://docs.godotengine.org/en/stable/classes/class_audiostreamplayer2d.html)

## Segunda rodada

Neon e Opus identificaram um bloco sem recuo no resolvedor de escopo e a falta do som específico de alvo quando um rebite rebatido causa dano aceito. O recuo foi corrigido e conferido contando as tabulações. A bola e o rebite passaram a selecionar o som do alvo pelo mesmo método após a confirmação de dano. O alvo móvel mantém sua condição de aceitar somente a bola primária. [Hashes da rodada](v2/sha256.txt)

## Terceira rodada

Gemini 4 Neon High e Claude Opus 5.5 High confirmaram as duas correções sobre os mesmos hashes, sem novo achado concreto. Os três pontos fora do diff anotados pelo Opus foram conferidos no código original completo. Ambos os projéteis declaram o nó atingido antes do cálculo de dano. O acerto da bola retorna antes do som se o dano for rejeitado. O alvo móvel entra em `room_objective_target` em `_ready` e preserva a exigência da bola primária. [Hashes da rodada](v3/sha256.txt)

## Verificação

A checagem abrangeu o diff, o manifesto SHA-256, a preservação de 252 arquivos preexistentes de scripts, cenas e recursos fora do escopo, os atlas com nearest e os cabeçalhos dos WAVs mono PCM de 16 bits a 44,1 kHz. A base permanece na main em `aba6d5b`. Godot, importação, parser e testes ficaram pendentes. A revisão global continua com as lacunas de Muse e dos revisores adicionais indicadas no preflight.
