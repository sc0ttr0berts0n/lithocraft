# Wave 13, as built

Wave 13 (30 November 2026) built one ticket of spec #238 (Navigation rethought, design 41): #240 (a Glide plot is never pending).
Vocabulary follows `GLOSSARY.md`; the conventions are in `screen-drive.md`, `screen-navigation-pair.md` and `key-map.md`.

## A Glide plot is never pending (#240)

- **`plot_glide()` acts at once, autopilot on or off.** The pending set holds a Course only and EXEC commits only a Course: a Glide does not happen the moment EXEC is pressed, so it needs none (the developer, design 41).
- Gone: `has_pending_glide()`, `pending_glide()`, `dialled_glide()`, the `glide_pending` event, the dashed amber pending Glide on the scope, PEND on Navigation's GLIDE PLOT, the "PENDING ... EXEC" legend on the Drive's GLIDE close-up and "Glide plot" in the pending caption. EXEC's captions read "autopilot holds · Course changes wait for EXEC".
- The Drive's Glide reading is unchanged: the plotted length, or why it cannot start (`StationView.glide_refusal_words()`); trimming those words is #244's.
- Decided by the implementer, small and easy to change: a Glide plotted while a Course pends lies along the live Course, and EXEC-ing the new Course gives that Glide up, as a new Course always has (tested).
- The Glide drill's `plot_glide` Checklist step no longer asks for EXEC.
- Real basis: a flight management computer's EXEC confirms a route change before it flies; a Glide is started by hand when the crew chooses, so a second confirmation adds nothing.

## The integrator's seams

- One clean merge. Done here: EXEC's two key-map lines (Navigation and the Drive) and the key map's table, the glossary's Pending set, `screen-drive.md`'s pending set, `screen-navigation-pair.md`'s EXEC, and the recipe "GLIDE PLOT, pending" in `navigation.txt` renamed "GLIDE PLOT, under the autopilot" (it no longer stages a pending state).
- The whole suite (1495 tests), the lint and the docs check passed after the merge; the cost budget: COST OK.

## For the developer

- Nothing new: the ticket was the developer's own ruling.

## Notes for later tickets

- The recipe "GLIDE PLOT, under the autopilot" and the same staging at `--look Drive` have not been looked at: a looker should see a solid cyan plot, no dashes, no PEND.
