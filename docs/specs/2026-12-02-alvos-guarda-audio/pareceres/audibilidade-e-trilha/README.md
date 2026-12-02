# Audibilidade, trilha e visual dos alvos

Risco médio pela integração do áudio na inicialização e pela leitura visual dos objetivos. Implementação GPT-6 Luna xhigh. A interface não ofereceu um seletor confirmável de Fast.

## Diagnóstico

- O save local registrou volume do jogo em 100% e mudo desativado. A saída multimídia padrão do Windows registrou 78% e mudo desativado durante a inspeção. Os seis WAVs carregam dados de áudio em níveis não nulos e os eventos do combate estão ligados ao Master. A causa de um silêncio total em jogo não foi confirmada.
- O projeto não tinha trilha ligada ao fluxo de jogo. A tentativa de acesso ao Suno abriu a página de login. O loop provisório é uma composição original de 38,4 s, renderizada para Vorbis estéreo a 44,1 kHz, sem material de terceiros.
- O boneco do pátio ocultava o próprio sprite após a quebra e antes do reset de 0,65 s. O alvo móvel apresentava arte de 32×32 e colisor de raio 14. As regiões dos atlas têm pixels opacos. O Tranca-Lata tem SpriteFrames e idle válidos, sem causa estática estabelecida de invisibilidade.

## Ajustes

A trilha inicia no menu, em Master a −12 dB, e permanece contínua entre cenas e na pausa. O volume e o mudo gerais continuam sendo aplicados pelo PauseMenu. A tentativa de carregar o Ogg é protegida para manter a inicialização se ele não estiver disponível. Os seis efeitos posicionais têm maior alcance e menor atenuação e panorâmica. O alcance de colisão, a seleção de eventos e a polifonia foram mantidos.

O boneco conserva o quadro quebrado durante a espera. O alvo móvel recebe um contorno ciano no raio existente. O contorno se apaga ao registrar acerto e a animação de reação continua. Não houve alteração à condição de acerto ou à contagem da sala.

## Revisões

Preflight confirmou Gemini 4 Neon High e Claude Code 2.1.319 com `claude-opus-5-5` autenticado. A revisão usou perfis de ferramentas restritos e entradas por stdin. O Muse Spark 1.3 xhigh retornou 403 para chamada sintética, pois o OpenCode Go exige assinatura ativa. Gemini 3.8 Flash High ficou ausente no catálogo. Grok e Opus via Cursor ficaram pendentes por erro de autenticação na listagem. Hydrogen High foi excluído pelo pedido do usuário.

Na [R1](v1/sha256.txt), revisores apontaram a dependência de importação do Ogg e pediram que a investigação de SFX entrasse no material de revisão. A [R2](v2/sha256.txt) acrescentou os dados estáticos do áudio, protegeu a inicialização e melhorou a projeção espacial. Neon apontou que o Ogg bruto poderia ser carregado mesmo antes de o editor completar a importação. A resposta R2 de Opus abreviou os identificadores e não confirma o hash completo dessa rodada. A leitura local confirmou que o efeito recebe posição após entrar na árvore, antes de iniciar a reprodução, e que o rearme do boneco já usa `show()`.

Na [R3](v3/sha256.txt), Neon e Claude Opus 5.5 High confirmaram os três hashes completos e o fallback de Ogg sem novo achado acionável. A carga por arquivo bruto é a segunda tentativa depois de consultar o recurso importado. [AudioStreamOggVorbis no Godot](https://docs.godotengine.org/en/stable/classes/class_audiostreamoggvorbis.html)

`git diff --check` foi conferido para os arquivos rastreados. O Vorbis foi inspecionado fora da engine. Godot, parser do Godot e testes em jogo ficaram pendentes. Sem commit ou push nesta rodada.
