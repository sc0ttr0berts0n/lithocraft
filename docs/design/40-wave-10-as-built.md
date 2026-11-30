# Wave 10, as built

Wave 10 (30 November 2026) built the three tickets from the developer's play test of that day (design 39): #230 (a settings menu in the dive), #229 (Comms without an autopilot) and #231 (the Arm reaches whatever the crew can see).
Vocabulary follows `GLOSSARY.md`; the conventions are in `view.md`, `key-map.md`, `screen-comms.md`, `stations-and-autopilots.md` and `observing-from-the-arm.md`.

## A settings menu in the dive (#230)

- **Esc opens it anywhere** (`settings_menu`, replacing `release_mouse`): the dive pauses, the mouse is let go, and the Habitat hears no other key while it shows; Esc again or RESUME closes it and captures the mouse; "Back to the start menu" leaves the dive.
- **The whole tree pauses** (decided by the orchestrator): sounds and the centre dot stop with the dive, so nothing moves behind the menu.
- **The sensitivity range is x0.1 to x5 on a ratio slider** (decided by the orchestrator), step 0.01, from x0.2 to x2: mice run from about 400 to over 3200 counts an inch, and a ratio slider gives each doubling the same travel.
  It applies to the crew member live and is kept by `PlayerSettings`, as the start menu's was; both menus build the same row.
- The Cockpit's F alone leaves the seat now; Esc is the settings menu there too.
- Real basis: none needed; a pause menu stops the game's clock, not the dive's physics.

## Comms without an autopilot (#229)

- **Comms has no autopilot**: `has_autopilot()` is false for it alone, `set_autopilot()` refuses it, its commands disengage nothing, and its header and pair show no autopilot box or AUTOPILOT [E]. The link sends with nobody at Comms.
- **The queue is always the crew's order**: the head sends, a new record joins at the foot, and only moving a record or sorting changes it.
- **A sort orders the queue once**, stably, and never again by itself (`sort_upload_queue()` replaces `set_upload_priority()`; `last_upload_sort()` replaces `upload_priority()`; the crew-order rule is gone).
- **U sorts, renamed `sort_queue`** (decided by the orchestrator); each press does the sort after the last one, so the first is most valuable first, and the SORT button names the sort it will do next ("SORT: MOST VALUABLE FIRST [U]").
- A transmission set aside keeps what it sent; the records aboard and the unsold survey keep their recorded order.
- Real basis: a ground station's operator sets the downlink's order by hand (design 39).

## The Arm reaches whatever the crew can see (#231)

- **The crew's body** (`CrewBody`, `sim/crew_body.gd`): the eyes 1.65 m above the feet, the top of the head 0.15 m above the eyes, a hand's reach 0.7 m from them.
- **Alongside is the body's span**: from the feet to over the head, laid along the Bore by gravity's up, and never less than an arm's reach either side of the eyes, so gravity lying across the Bore still covers something. The old 1.0 m about the eyes (`_ALONGSIDE_M`) is gone.
- **The Arm rides the rail's whole run**, held from each end only by as much of the body as hangs that way, so the reach covers the Column from about 0.2 m above the Head-end cap to the Tail-end cap; the 4.6 to 10.8 m window of #179 (design 29) is overtaken.
  When gravity swings, the eyes ease back into the run at the rail's pace.
- **Out of reach turns the ring amber**: a view rule, comparing the Column's slide (speed times the time rate) with the Arm's chase at its run speed to its furthest reach; at x1 the Arm is never outrun, so it shows mostly at raised rates and for slivers the reach cannot cover.
- The Arm's eyes still ride 0.3 m down the Bore from a locked feature (#214), unchanged.
- Real basis: a geologist logs core within reach of their own body, crouching or reaching up, and moves along the core box to it.

## The integrator's seams

- The three merges were clean.
- **One body**: #231's feet below the eyes (1.35 m) was taken from the Habitat's eye height, but `CrewMember.EYE` is measured from the body's centre, which stands `CrewMember.BODY` (0.3 m) off the floor, so the Habitat's eyes are 1.65 m above the feet.
  `CrewBody.FEET_BELOW_EYES_M` is now 1.65 m and `CrewMember.EYE` reads it, less `BODY`: the camera does not move, and diving the crew observe 0.3 m further toward the Head (about 2.35 m along the Bore in all, from 2.05 m). The reach at the room's ends is unchanged, since the run is held short by the same body.
- `has_autopilot()` is a new query with an argument, so the cost probe times it with a Station (`CostProbe.argued()`); the cost budget after the merge: COST OK.
- The Habitat's smoke check prints "Unicode parsing error" lines; see "Notes for later tickets".

## For the developer

- Is an arm's reach either side of the eyes (about 0.55 m over the head when diving) the right reading of "about up to your head"?
- Decided for you, small and easy to change: the menu pauses everything, sounds included; the slider runs x0.1 to x5; Comms' U is "sort the queue once" and its first press sorts most valuable first.

## Notes for later tickets

- No recipe stages the out-of-reach amber ring (tested in `lock_on_test.gd`); the feet and head pictures #231 named start at 126.4 m and 135.2 m below, chosen for 1.35 m feet, and may need the looker's shift.
- The Habitat's smoke check prints about two dozen "Unicode parsing error ... (7ffffb)" lines; they print on wave 9's `7cbb0c2` too, so they are older than this wave, and the smoke check passes over them.
- No recipe shows the settings menu: a shot with `--key "5 settings_menu"` stages it but draws no overlay, so the menu is not in the picture.
