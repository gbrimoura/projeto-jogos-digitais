# Áudio de runtime — inventário e diagnóstico estático

## Estado

Esta rodada adiciona áudio original sintetizado localmente e roteamento de trilha para os contextos existentes. Nenhuma cena, mecânica de combate, duração de aviso ou volume/mudo do jogo foi removido. Os seis SFX de `assets/audio/sfx/combat/` e os avisos já ligados ao Cospe-Rebite, Guarda e Supervisor-Caldeira foram preservados.

## Roteamento de música

| Contexto | Faixa opcional | Ganho do player |
| --- | --- | ---: |
| Menu principal | `main-menu.ogg` | −16 dB |
| Cutscene inicial de Íris e pátio | `iris-yard.ogg` | −18 dB |
| Exploração e combate do primeiro andar | `first-floor.ogg` | −23 dB |
| Supervisor-Caldeira | `supervisor.ogg` | −26 dB |

A cutscene inicial usa a música do pátio, para não entrar na trilha de combate antes da chegada ao elevador. Exploração e combate do andar 1 compartilham uma única faixa. A sala do Supervisor conserva sua trilha no resumo da run. Cenas diretas de combate identificam a presença do chefe sem depender de uma troca da cena raiz. Mudanças de faixa fazem crossfade de 1,1 s em amplitude linear. Contextos que resolvem para o mesmo arquivo não reiniciam a reprodução, e um retorno durante a transição reaproveita o player que ainda está tocando. Streams Ogg são colocados em loop numa cópia do recurso. Todas as faixas continuam no Master e respeitam o controle de volume e mudo do PauseMenu.

O ganho da música fica mais baixo no andar e no chefe para manter os avisos de ataque legíveis. O loop provisório recebe +4 dB em relação aos ganhos da tabela, compensando o nível médio de −17,9 dBFS medido no seu arquivo. Os ganhos do provisório ficam em −12, −14, −19 e −22 dB. Avisos existentes não foram alterados. Uma faixa opcional ausente ou inválida usa o loop provisório. Se o próprio provisório estiver indisponível, a reprodução atual é mantida, quando houver. O carregamento usa o recurso importado quando disponível e leitura direta do Ogg como fallback, mantendo a inicialização tolerante à importação pendente.

## Inventário de efeitos

Os 24 arquivos novos em `assets/audio/sfx/feedback/` são one-shots originais, sintetizados localmente como WAV mono PCM16 a 44,1 kHz. O roteador `GameAudio` os envia ao Master, aplica cooldowns por evento e limita a camada nova a quatro vozes posicionais e três de interface. Avisos de prioridade mais alta podem substituir o efeito mais antigo entre os de menor prioridade quando o limite é atingido. Efeitos posicionais são inseridos no escopo da sala via `CombatFeedback.resolve_scope`. As vozes posicionais são removidas quando a sala sai da árvore. Oito vozes de `CombatFeedback` não foram alteradas.

| Evento / arquivo | Gatilho | Camada |
| --- | --- | --- |
| `footstep.wav`, `jump.wav`, `land.wav`, `dash.wav` | Passos cadenciados no chão, salto aceito, aterrissagem após o tracking inicial e dash aceito | Movimento posicional |
| `racket-swing.wav` | Fim de uma janela de raquete aceita sem rebatida bem-sucedida | Raquete posicional. O impacto de rebatida bem-sucedida usa o SFX existente |
| `player-hurt.wav`, `player-defeat.wav` | Dano aceito não fatal ou fatal | Dano posicional. Derrota não posicional para continuar no overlay pausado |
| `enemy-fire.wav`, `enemy-melee.wav` | Disparo hostil de rebite e início da janela ativa do ataque corpo a corpo | Ataques posicionais, abaixo do nível dos avisos |
| `purge-release.wav`, `boss-phase.wav` | Descarga efetiva da purga e entrada na segunda fase do chefe | Combate posicional |
| `scrap-pickup.wav` | Sucata registrada com sucesso | Coleta posicional |
| `door-open.wav`, `elevator-board.wav` | Travessia aceita da saída da sala. No elevador, a porta fecha e o motor inicia a viagem | Interface persistente durante transição/pausa |
| `room-clear.wav`, `run-complete.wav` | Sala concluída e resumo de uma vitória legítima da run | Interface persistente durante a pausa |
| `reward-choice.wav`, `choice.wav` | Escolha de upgrade ou recompensa e resposta selecionada na cutscene | Escolha de recompensa ou diálogo |
| `purchase.wav`, `ui-error.wav` | Compra ou renovação aceita ou recusada | Loja temporária e oficina permanente |
| `dialogue-tick.wav` | Nova fala em cutscene ou no tutorial. Saudação ao abrir a loja ou a oficina da Íris | Diálogo não posicional |
| `menu-move.wav`, `menu-confirm.wav`, `menu-back.wav` | Mudança de foco, botão confirmado, retorno/cancelamento | Menus, opções e overlays |

O evento de foco do viewport cobre os menus de cena e o menu de pausa. O som de navegação exige uma ação de direção ou Tab, tem intervalo mínimo de 90 ms e é silenciado por 160 ms após confirmações e aberturas de interface. A voz de menu é curta e limitada por cooldown. O som da raquete sem acerto é verificado após o fim da janela de física e só toca se `register_parry_success` não tiver ocorrido. O impacto bem-sucedido permanece no `CombatFeedback` existente.

Os novos WAVs ainda não têm arquivos `.import` porque o editor não foi aberto nesta rodada. Até a importação, o roteador tenta `AudioStreamWAV.load_from_file(path)` quando o recurso importado não está disponível, conforme a [API estável do Godot](https://docs.godotengine.org/en/stable/classes/class_audiostreamwav.html). Aviso de efeito ausente é emitido no máximo uma vez por caminho.

## Diagnóstico do relato de silêncio

O diagnóstico anterior registrou volume salvo em 100%, mudo desativado e saída multimídia padrão do Windows em 78% durante a inspeção. Os seis WAVs de combate tinham dados de áudio não nulos e eram enviados ao Master. Esses fatos não identificaram uma causa para o silêncio total relatado.

Nesta rodada, a leitura estática encontrou 24 WAVs PCM16 mono com amostras não nulas. Os picos medidos variam de −12,7 a −2,5 dBFS. Também foi confirmado o encadeamento dos novos eventos ao Master, com SFX posicionais limitados e avisos existentes intactos. Isso verifica arquivos e wiring no código, mas não comprova o som no dispositivo ou no jogo em execução. Godot, importação, testes e reprodução em jogo ficaram pendentes por instrução explícita.

## Faixas no Suno

Em 06/12/2026, a sessão do Chrome abriu a conta autenticada. O painel mostrou o plano **Free** e sete downloads de teste restantes. O Suno autoriza uso pessoal e não comercial das faixas desse plano. Os sete downloads são de teste e não se renovam mensalmente. [Termos do Suno](https://suno.com/terms) · [Downloads de teste](https://help.suno.com/en/articles/13926401)

As quatro solicitações foram acionadas com v6-mini. O formulário continuou processando e a biblioteca, atualizada em outra aba, não mostrou resultados novos. A tentativa de menu usou os formulários avançado e simples. Nenhum áudio foi baixado ou incorporado nesta rodada. O loop original continua como fallback. A abertura usa o mesmo contexto musical do pátio, e exploração e combate usam o mesmo contexto do andar.

| Contexto | Arquivo previsto | Arranjo solicitado |
| --- | --- | --- |
| Menu | `main-menu.ogg` | 72 BPM. Piano FM desafinado, latão abafado e ruído de máquina discreto. |
| Pátio e abertura | `iris-yard.ogg` | 86 BPM. Teclas sincopadas, baixo pizzicato e percussão leve de oficina. |
| Andar 1 | `first-floor.ogg` | 108 BPM. Ostinato FM, percussão de aço e pulso estável entre exploração e combate. |
| Supervisor-Caldeira | `supervisor.ogg` | 136 BPM. Percussão de pistões, baixo saturado e duas intensidades de arranjo. |

Os quatro briefs pedem instrumentais em 4/4, motivos curtos e frases repetidas de 16 compassos. Os andamentos são pedidos de composição. Os pontos de edição do loop dependem da confirmação no áudio renderizado.
