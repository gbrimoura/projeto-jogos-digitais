# Chefe final: Pendergast

Pedido do usuário em 09/12/2026: "gere o boss final, tem que ser uma luta legal e revolucionária".

## Decisões do usuário (09/12/2026)

- O chefe final é **Pendergast**, o chefe dos capangas citado na abertura e nas cutscenes.
- A luta fica no **topo da torre, depois do Regente**. A run passa a terminar nela; o Regente deixa de encerrar a run.
- A luta usa as **quatro mecânicas**, uma por fase: duelo de rebatida, espelhos e refletores, o chefe rouba a bola e a arena que gira.

## Fluxo da run

- Depois da arena do Regente (com a carta normal da sala), a run segue para a arena do topo da torre. O HUD mostra a etapa como chefe final.
- A cutscene de vitória com o prefeito Pecúnia passa a vir depois de Pendergast, e o resumo de vitória só depois dela.
- Nova cutscene antes da luta, no padrão das cutscenes de chefe: introdução cinematográfica com o cartão "PENDERGAST / CHEFE DOS CAPANGAS", sem cobrir o chefe, e depois um diálogo curto com Ampère, Faísca e Íris pelo rádio. O combate fica parado durante a cena, uma vez por run.
- A morte do jogador na arena segue o fluxo de derrota atual.

## Pendergast e a arena

- Identidade: capataz-mor dieselpunk que pilota uma máquina de escritório blindada no alto da torre, com uma raquete mecânica gigante. Paleta coerente com os chefes atuais, silhueta distinta do Supervisor e do Regente.
- Arte: atlas de animação do chefe, retrato 48×48 para diálogo e recorte para o HUD, arena própria do topo da torre (coerente com o fundo de cutscene `fundo-topo-torre.png`) e marcações claras das fases.
- Música própria: faixa original sintetizada localmente (Ogg Vorbis 48 kHz estéreo), mais intensa que as dos outros chefes, com loop sem emenda e mudança de intensidade nas últimas fases.

## Fases (valores de vida, tempos e velocidades são de teste)

1. **Duelo de rebatida.** Pendergast devolve a bola com a raquete. Cada rebatida certa do jogador acelera a bola. Quando a velocidade passa do limite dele, ou quando o jogador rebate no tempo perfeito, ele erra, atordoa e expõe o núcleo. Se o jogador errar, a bola o atinge ou volta ao normal, sem travar a luta.
2. **Espelhos e refletores.** Ele instala refletores na arena e blinda o núcleo contra acertos diretos. Só causa dano a bola que tenha tocado num refletor desde o arremesso. Os refletores têm leitura visual clara; com o tempo ele os reposiciona.
3. **O chefe rouba a bola.** Ele captura a bola com um ímã (aviso antes). Sem a bola, o jogador luta só com a raquete, devolvendo os projéteis dele. Depois de um número de devoluções certeiras, ou de um tempo máximo, a bola volta ao jogador. A bola nunca fica perdida.
4. **A arena gira.** Entre o começo da fase e golpes fortes, a arena interna gira 90°: o que era parede vira chão e os ângulos de ricochete mudam. O jogador fica protegido durante o giro (sem dano e sem cair fora da arena) e continua de pé com a gravidade para baixo. Nesta fase, as mecânicas anteriores voltam em versão curta.

- Transições entre fases com aviso visual e sonoro, sem dano injusto. Aviso legível antes de todo ataque.
- A luta não pode travar: sempre existe um jeito de causar dano em cada fase, a bola sempre volta, e o chefe derrotado conclui a sala.
- Pendergast nunca recebe modificador de elite.

## Fora do escopo

- Mudar as regras de recompensa, a economia, as cartas ou o número de andares.
- Mudar os chefes atuais além de o Regente deixar de ser o final.
