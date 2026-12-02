# Correção de TARGET_RADIUS na entrada da run

A troca do desenho vetorial dos alvos por sprites removeu TARGET_RADIUS do script. Main ainda acessa a constante pelo preload de moving_target.gd para calcular os limites das trilhas. O elevador carrega a run, que carrega a cena comum e Main. Assim, a compilação de Main falha durante a transição, inclusive numa sala comum.

Risco baixo. O implementador GPT-6 Luna xhigh restaurou uma única constante no arquivo original, com 14.0, igual ao colisor da cena. A interface não expõe seleção separada de Fast. A leitura confirmou o acesso a TARGET_RADIUS em Main e o colisor com o mesmo valor. A duplicação já fazia parte do contrato anterior e foi mantida no escopo desta correção.

Neon 4 High e Claude Opus 5.5 High confirmaram o tratamento do erro reportado por leitura, sobre o mesmo contexto congelado. As duas saídas terminaram com código 0. O campo modelUsage identifica Opus 5.5. O esforço high foi solicitado. OpenCode Go respondeu 403 por assinatura inativa antes do envio do diff a Muse. A listagem Cursor falhou na autenticação e o catálogo do Antigravity não listou Gemini 3.8 Flash High. A revisão obrigatória segue incompleta por essas indisponibilidades.

[Hashes do snapshot](sha256.txt). Godot e testes não foram executados. A base continua na main em aba6d5b.
