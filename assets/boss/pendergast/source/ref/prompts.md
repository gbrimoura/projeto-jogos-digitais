# Prompts de referência — Pendergast

As imagens foram geradas com GPT Image. São estudos de referência, não assets de jogo: os PNGs finais foram desenhados novamente em grade nativa por `source/draw_pendergast.lua` no Aseprite.

## `pendergast-actions.png`

```text
Use case: stylized-concept
Asset type: visual reference board for an original 2D pixel-art final boss animation atlas
Primary request: Create a visual design board for Pendergast, a dieselpunk chief foreman piloting an armored office machine, carrying an enormous mechanical ping-pong paddle. Distinct silhouette from a boiler-shaped enemy and a copper regent: upright authoritarian foreman head with small peaked service cap, narrow amber visor, broad square riveted desk-machine torso, asymmetrical shoulder stack, short articulated piston arms, heavy tracked/roller-like base, and a large paddle on a hinged mechanical arm.
Scene/backdrop: plain deep navy, clean separated character poses
Style/medium: polished hand-authored pixel-art game sprite concept, crisp square clusters, dark 1-pixel outlines, limited industrial palette of charcoal, blue-gray, muted brass, rust orange, cream highlights and a small cyan core; no soft rendering
Composition/framing: one large three-quarter hero pose plus nine evenly spaced smaller pose studies showing idle, clear paddle windup and swing, stunned with exposed cyan core, deploy reflector, visible magnet pulling ball, firing, bracing against rotation, hurt, and defeat; each pose fully visible with generous gaps, same character proportions and recognizable silhouette; no frame borders
Lighting/mood: top-right warm industrial light, imposing but readable
Constraints: reference only, do not add text, labels, letters, logos, watermark, interface elements, or scene background details; crisp pixel grid, no anti-aliasing, no gradients, no blur.
```

## `arena-topo-torre.png`

The generation used `assets/narrative/run_cutscenes/fundo-topo-torre.png` as Image 1 for the location and `assets/enemy/supervisor/pressure-hall.png` as Image 2 for the game's environment style.

```text
Use case: stylized-concept
Asset type: visual reference board for a 2D pixel-art final boss arena background
Input images: Image 1 is the existing tower-top cutscene backdrop and establishes the location; Image 2 establishes the game's dark, crisp pixel-art environment style
Primary request: Design a playable arena on the very top of a dieselpunk tower at night, visually continuous with Image 1. Keep the central horizontal band calm, dark and uncluttered for a boss fight, with readable silhouettes and clear gameplay contrast.
Scene/backdrop: rooftop machinery deck enclosed by a low iron parapet, narrow tower windows and distant blocky city skyline, sparse lightning rods, brass pipes, cables and warning lamps near the far edges
Style/medium: clean hand-authored pixel art matching a 576x280 game background, crisp square clusters, limited navy, blue-gray, charcoal, brass and muted orange palette
Composition/framing: wide side-view environment, broad empty central lane across the middle 55 percent of the image; heavier machinery and tower architecture confined to the upper and lower margins; solid playable floor across the bottom; no foreground props in the center
Lighting/mood: late-night storm, restrained amber windows and lamps, readable but ominous
Constraints: no text, signs, UI, characters, boss, projectile, ball, logo or watermark; no soft gradients, blur or anti-aliasing; keep silhouette lines crisp.
```


## `pendergast-actions-iteration2.png` — segunda iteração

Referência conceitual GPT Image derivada da prancha original. Foco: rosto humano legível, escala maior, raquete mecânica grande e poses distintas; imagem não foi colada nem redimensionada no asset final.

```text
Create an updated visual reference board for the same original character shown in the supplied image: Pendergast, a dieselpunk chief foreman riding a mobile armored office desk. Keep the same recognizable design language and red ping-pong paddle, but improve face and pose readability for a small game sprite. This is a concept reference only, not production art.

Board layout: a large three-quarter hero pose at left, plus nine separate, evenly spaced full-body pose studies on the right in a clear 3-by-3 grid. Every pose must fit cleanly within its own invisible cell and not overlap another. Character occupies about 75% of each small cell height, with clear silhouette and visible paddle. Plain deep navy background.

Character requirements: an unmistakably human, heavyset middle-aged male foreman emerging from the top of the machine; large square head, short dark hair mostly hidden under a peaked cap with brass badge, broad cheeks, amber protective goggles with visible eyes, thick curled dark moustache, strong square chin, open mouth with teeth for yelling pose. He wears a dark charcoal work suit, cream shirt, red tie, dark gloves. Preserve human facial proportions and show neck/shoulders; no helmet replacing the head and no floating hat. One hand controls a huge red mechanical table-tennis paddle with a brass rim and rivets, attached to a visible articulated brass-and-steel piston arm.

Machine requirements: broad, imposing armored office desk-tank with dark steel and charcoal panels, copper/brass trim and rivets, two readable drawers, clipped cream papers/ledger on the left, brass desk lamp, two short smokestacks behind the head, small bright cyan core hatch in the middle, broad tracked treads at the bottom. Keep the person face above and distinct from the machine front. Strong silhouette, larger than a standard enemy.

Pose studies should show distinct action states in order: (1) idle, stern; (2) swing windup, paddle raised behind head and mouth shouting; (3) swing contact/follow-through, paddle sweeping forward in a big arc; (4) stagger, goggles askew and both core hatch doors open around a bright exposed cyan core; (5) deploy, machine arm raising a rectangular reflector panel; (6) magnet, a clearly visible horseshoe magnet extended on its arm with cyan magnetic waves pulling a small white ball; (7) fire, desk cannon recoiling with orange muzzle flash; (8) rotate brace, both articulated arms planted outward and treads locked; (9) hurt then defeat leaning sequence, electric sparks and final collapsed machine with the man slumped, paddle fallen, two gray smoke puffs. Use expressive readable changes rather than copying the idle pose.

Style: authentic manually clustered 2D pixel-art illustration, crisp square pixel clusters, hard edges, no antialiasing, no blur, no gradients, limited coherent palette sampled from the original game: ink-black outlines, blue-charcoal and steel gray, muted copper/bronze/brass, cream paper, amber goggles, strong red paddle and tie, cyan core. Top-right warm light. No text, labels, UI, watermark, extra characters or background scene.
```
