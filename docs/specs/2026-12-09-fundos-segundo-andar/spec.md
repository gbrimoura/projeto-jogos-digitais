# Fundos variados do segundo andar — spec

9 de dezembro de 2026. Pedido do usuário: "crie diferentes fundos no segundo andar". Hoje todas as salas comuns da Subestação usam o mesmo `subestacao.png`.

## Escopo

- Três fundos novos para as salas comuns do andar 2, além do atual (`subestacao.png`), que continua como uma das opções.
- A arena do Regente mantém o fundo atual.
- Cada fundo sai de um script Lua autocontido do Aseprite, no padrão de `subestacao-opus.lua`, que gerou o fundo atual: arquivo `.aseprite` com camadas e `.png` de 576×324, desenhado no jogo em escala 2×.

## Identidade visual comum

Igual ao fundo atual:

- paleta grafite azulado, aço frio e latão envelhecido;
- painéis de aço em grade de 64 px com fileiras deslocadas;
- faixa do piso a partir de y=216;
- bordas nítidas e alfa só 0 ou 255.

O centro e o terço inferior ficam escuros e calmos, para o robô e os inimigos se destacarem. Os 40 px de baixo ficam quietos. Sem texto.

## Temas propostos

O tema de cada variante é proposta deste incremento, não regra do GDD.

1. **Galeria de transformadores:** dois transformadores baixos, bandejas de cabos e conduítes de cobre.
2. **Sala de controle:** consoles com mostradores e um quadro sinótico com poucas lâmpadas.
3. **Barramentos e disjuntores:** fileira de armários de disjuntor e barramentos de cobre no alto.

## Seleção por sala

- Determinística por sala: a mesma seed de layout gera sempre o mesmo fundo.
- Usa a família visual e a seed de layout da sala, como `factory_floor1_background.gd` faz no andar 1.
- As salas do andar 1, as lojas do andar 1 e as arenas não mudam.

## Fora do escopo

Módulos móveis por cima do fundo, animação, novas trilhas e mudanças nas superfícies jogáveis.
