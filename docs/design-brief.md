# Design Brief — "Oni Rush" (working title)

Original 3D side-scrolling beat-'em-up for Godot 4.8 (web + desktop), Japanese-fantasy arcade style. Characters modeled in Blender, exported as GLB. All names, designs, levels and music are original; the visual language draws on public Japanese folklore (oni, haori, hachimaki, kanabo), not on any existing game.

## Pitch
A young martial artist fights through demon-infested villages, temples and mountain passes to seal a gate that is pouring oni into the human world. Lane-based 2.5D movement in a 3D world, chunky stylized characters, bold saturated colors, thick outlines.

## Visual direction
- **Stylized, not realistic**: big heads, large anime eyes on heroes, exaggerated hands/feet, strong silhouettes readable from the side.
- **Palette**: heroes = indigo/white with vermilion + gold accents. Oni = saturated reds/blues/greens with ivory horns and white manes.
- **Shapes**: layered armor plates, spikes and horns for enemies; flowing headband/sash tails for heroes (animate later).
- Flat/3-band toon shading, inverted-hull outline (later), ≈6–7k tris per character at this stage.
- Camera: side-on, slight downward tilt, locks at fight zones.

## Hero #1 — Asahi (built)
Young martial artist. Spiky black hair with ponytail, red hachimaki headband, indigo haori with white trim and gold crest, red obi sash, layered vermilion shoulder armor (sode), steel tekko knuckle guards, wide hakama, geta sandals, wooden bokken on his back. Style: fast fists and kicks; 3-hit combo (jab, jab, launcher).

## Enemy #1 — Oni Grunt (built)
Big red oni brawler. Two ivory horns, tusks, yellow slit-pupil eyes, white mane, bead necklace, spiked shoulders, gold cuffs, tiger-stripe loincloth with rope belt, spiked kanabo club. Slow, heavy, hits hard. Variants later by recolor: blue oni (faster), green oni (ranged throw).

## Later (not started — only after hero #1 + enemy #1 are approved)
- More heroes (ideas): a kunoichi-style speedster, a sumo-style heavy, a shrine-maiden ranged/support.
- More enemies (ideas): karakasa (umbrella yokai) hopper, kappa grappler, tengu flyer, oni chieftain boss.
- Stages (ideas): Burning Village, Bamboo Forest, Lantern Temple, Demon Gate.

## Core mechanics (genre-standard)
- Lane movement (X + Z), jump, attack, grab, special (costs a sliver of health).
- 3-hit ground combo, jump attack, dash attack, throw.
- Hit-stop, knockback, juggle limit, invulnerable wake-up.
- Enemy aggro slots (max 2–3 attackers at once).
- Screen locks until wave cleared; "GO →" prompt.
- Pickups: food, coins, throwable props.

## Tech plan / milestones
| # | Deliverable | Status |
|---|---|---|
| M1 | Hero greybox: lane move, jump, 3-hit combo, hit-stop, punching bag | Done |
| M2a | Asahi + Oni Grunt modeled in Blender, exported GLB, shown in Godot | Done |
| M2b | Rig + animations for Asahi (idle, walk, punch×3, jump, hurt) | Next |
| M3 | Oni Grunt rig + animations + simple AI (approach, attack, hurt, KO) | AI done (4 enemy kinds, unrigged, ADR 009); rigs + animations still open |
| M4 | Outline shader, polish, first stage slice | Stage slice done (Lantern Street, `docs/features/lantern-street.md`); outline shader + polish open; awaits human art and play-test approval |
| M5 | More heroes / enemies / stages, co-op, web release | |

## Open decisions
- Final title and logo style.
- Camera: strict side view vs slight 3/4.
- Outline method (inverted hull vs post-process) for the web build.
- Reduce triangle count (currently ≈7k each) if web performance needs it.
