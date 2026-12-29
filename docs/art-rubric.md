# Art rubric (asset-evaluator)

Scored from the contact sheet (`build/evidence/<run>/contact_<id>.png`) and the preview renders.
Source of truth for the look: `docs/design-brief.md` → "Visual direction" and the character entry.
Each criterion is 0–2 points. Total /10. **PASS ≥ 7 and no criterion at 0.** Art milestones also need human approval.

| # | Criterion | 0 | 1 | 2 |
|---|---|---|---|---|
| 1 | **Silhouette** (side view is the gameplay view) | unreadable blob, or reads as a different character type | readable but parts merge (arms into torso, weapon lost) | instantly readable in black fill; weapon, head shape and stance distinct |
| 2 | **Proportions & style** | realistic or inconsistent | stylized but uneven (head/hands/feet sizes off model) | big head, chunky hands and feet, matches the brief's chibi-arcade style |
| 3 | **Palette** | off-brief colours, or values too close to read | on-brief hues but weak value contrast | brief palette (hero indigo/white + vermilion/gold; oni saturated + ivory) with clear value groups |
| 4 | **Brief fidelity** | key items missing | most items present, some wrong | every listed item present (e.g. Asahi: hachimaki, haori, sode, tekko, hakama, geta, bokken) |
| 5 | **Technical cleanliness** | holes, z-fighting, inverted or flipped faces, floating parts | minor intersections visible in a preview | clean from all views; parts attach believably |

Rules
- Report each criterion with its score **and the evidence** (which image, where).
- Defects must be actionable: "left sode floats 3 cm above shoulder in asahi_side.png", not "armor looks off".
- Never pass an asset whose gate (`--tier asset`) failed; this rubric only adds judgement on top.
- Originality: reject anything that copies an existing game's character design (see the brief).
