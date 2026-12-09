# Supervisor completo, salas de elite, time attack e cutscenes

Pedido do usuário em 09/12/2026: criar o retrato e a música do Supervisor que faltam, adicionar cutscenes e diálogos nos momentos importantes, criar salas com elites (inimigos com modificadores) e transformar a sala de acertar alvos num time attack.

## Decisões do usuário (09/12/2026)

- Elites: uma sala comum por andar vira sala de elite. Os inimigos de elite derrubam o dobro de sucata; a carta da sala é a normal.
- Modificadores: Blindado, Acelerado, Explosivo e Robusto. Cada inimigo de elite recebe um, sorteado pela seed.
- Time attack: bônus por tempo. Um cronômetro aparece; acertar todos os alvos dentro do limite dá sucata extra. Se o tempo acabar, a sala termina normalmente, sem bônus.
- Cutscenes: antes do Supervisor, na chegada ao andar 2, antes do Regente e na vitória da run.
- "Coloque o robozinho nas cutscenes": Faísca, o robozinho do tutorial, acompanha as cenas e comenta. Ampère aparece em cena em todas elas.

## 1. Retrato e música do Supervisor

- O Supervisor ganha um retrato de diálogo de 48×48, no formato dos retratos de Íris e Faísca, para as cutscenes. O retrato do HUD (32×28) continua.
- `assets/audio/music/supervisor.ogg` é uma faixa original sintetizada localmente, seguindo o registro de áudio: 136 BPM, 4/4, percussão de pistões, baixo saturado, duas intensidades e loop sem emenda audível. O formato segue as faixas do andar 2 (Ogg Vorbis, 48 kHz, estéreo). O roteamento atual (`soundtrack.gd`, contexto `supervisor`, −26 dB) passa a encontrar o arquivo.

## 2. Salas de elite

- Em cada andar, o plano da run escolhe uma sala de combate comum de forma determinística pela seed. A escolha exclui loja, chefe, sala de alvos e a primeira sala do andar.
- Um aviso na entrada identifica a sala como ELITE, e cada inimigo de elite tem uma marca visual legível do seu modificador.
- Modificadores, com valores de teste:
  - **Blindado:** uma armadura absorve o primeiro acerto; depois o inimigo leva dano normal.
  - **Acelerado:** move e ataca cerca de 30% mais rápido, sem encurtar os avisos abaixo do mínimo legível.
  - **Explosivo:** ao morrer, solta uma onda curta com aviso que machuca o jogador.
  - **Robusto:** tem 50% a mais de vida.
- Cada inimigo de elite derruba o dobro de sucata.
- Vale para os inimigos dos dois andares, incluindo as variantes do andar 2 e os reforços. Chefes não recebem modificadores.

## 3. Time attack na sala dos alvos

- A sala dos alvos mantém a frequência atual e ganha um cronômetro visível que começa quando a sala começa.
- Acertar todos os alvos dentro do limite dá um bônus de sucata. Se o tempo acabar, o cronômetro mostra que o bônus foi perdido e a sala continua até os alvos serem acertados, terminando normalmente.
- Limite e bônus são valores de teste, ajustáveis num lugar só.

## 4. Cutscenes e diálogos

- As quatro cenas usam o padrão da abertura: retrato do falante, fala digitada com `dialogue-tick`, avanço manual e botão de pular. Ampère e Faísca aparecem em todas.
  1. **Antes do Supervisor:** na entrada da arena, o Supervisor se apresenta como capataz de Pendergast. Ampère responde e Faísca comenta.
  2. **Chegada ao andar 2:** na primeira sala do andar 2, Íris fala pelo rádio sobre a Subestação de Relés. Faísca reage.
  3. **Antes do Regente:** na entrada da arena, o Regente de Cobre se apresenta, e Íris ou Faísca dá a dica dos relés.
  4. **Vitória da run:** um fecho curto antes do resumo. Ampère se aproxima do prefeito Pecúnia e fica um gancho para os andares seguintes.
- Durante a cena, o combate fica parado: chefe, inimigos, projéteis e controles do jogador. A luta começa depois da cena.
- Cada cena aparece uma vez por run. Pular encerra a cena sem efeito na luta.
- As falas são curtas e coerentes com a abertura (Ampère é o carteiro; o pacote vai para o prefeito Pecúnia no alto da torre; Pendergast comanda os capangas).

## Fora do escopo

- Novas recompensas além das decididas, mudanças de raridade, economia da loja ou quantidade de salas.
- Mudanças nas mecânicas dos chefes, além de pausar a luta durante a cutscene.
- As outras faixas ausentes do registro de áudio (`main-menu.ogg`, `iris-yard.ogg`, `first-floor.ogg`).

## 5. Fundos de cutscene e introdução dos chefes (pedido do usuário, 09/12/2026)

Pedido: "gere um fundo para as cutscenes e por fim, faça uma cutscene de introdução dos bosses".

- As cutscenes ganham fundos próprios em pixel art 576×324, um por lugar: salão da caldeira (Supervisor), Subestação de Relés (chegada ao andar 2 e Regente) e topo da torre (vitória com o prefeito). Eles substituem o fundo provisório e o escurecimento da sala.
- Antes do diálogo do Supervisor e do Regente, uma introdução cinematográfica curta (cerca de 2,5 s): faixas de cinema, o chefe revelado com animação, um som de impacto e um cartão com nome e epíteto. Pode ser pulada; o diálogo vem em seguida. Continua valendo uma vez por run, com o combate parado.
