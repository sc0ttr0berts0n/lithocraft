# Screenshot recipes

- The evidence for a screen is its recipe, a list for the screenshot tool's sheet mode (`running-and-testing.md`, "Ad-hoc checks") kept in `tools/screenshot/recipes/`, one per Station screen and per view a ticket checked by eye:
  `reactor.txt`, `thermal.txt`, `drive.txt` (the Drive's pair, then the flight display, the Cockpit's since #195), `comms.txt`, `bore.txt`, `navigation.txt` (the candidate views before #246) and `navigation-scope.txt` (the one scope, its 3D view and pitch label, #246),
  `stations.txt` (every Station from the Arm's hold), `habitat.txt` (the room, the ring at each end and mid-slide, hull sparks), `column.txt` (features in the Column), `glide.txt` (the Glide in the Bore, the room lit by it, and the tunnel it leaves), `cockpit.txt` (the Cockpit, #180) and `checklist.txt` (the Checklist panel).
  `aft.txt` holds the aft window: the bead in the Crawl and the jet in a Glide (#182).
- `--key "<seconds> <action> [index]"` (#222), repeated, presses a Station's key or a keyless strip or tab command through `Habitat.run_key()` at that dive time (shot, flat and sheet lines alike), filed with the `--do` commands in time order, then order given; the index defaults to 0.
  An action is checked when the arguments are read against every `_key_*` handler (the Habitat, `ROOM_KEY_HANDLERS`, each Station's view), so `shot_recipes_test` fails a renamed one.
  Stage a close-up or tab with `--key "<s> <station>_strip <index>"` or `--key "<s> reactor_tab"`; each recipe's header lists its strip indexes.
- `debug_strand` is refused at the surface: a stranded tile starts `--do "0 start_below 300"`; once locked on, the Arm carries the crew away from the Bore Station, so a locked tile looks from `--look column --turn 70`.
- `--checklist` opens the Checklist panel over any look (the Orders and steps; surface control's messages are on Comms since #191), without reading the orders; the panel is the only overlay the crew uses, so it is the one a shot shows.
- From the repo root, `tools/screenshot/shot.sh --sheet tools/screenshot/recipes/reactor.txt` makes its sheet, `tools/screenshot/out/reactor-sheet.png`.
  Each takes under a minute; the folder is ignored by git and by Godot, and no sheet is ever committed.
- A ticket that changes a screen or a view adds the states it makes to that recipe, or corrects the tiles it changes, and a new screen gets a new recipe.
  The reviewer regenerates the sheet and reads it (`review.md`).
- A tile's name says the state it shows, and a comment line over it says what to look for and how the state is reached.
- Stage a state with crew and Scenario start commands, and check it headless before the sheet is read (`ShotPlan.stage()` on a Habitat, then the simulation's queries): an image read costs far more than a query.
  A `debug_*` command only where the state is otherwise far away, named in the recipe's header.
- A state on the First dive's layout is reached at once with `start_below`: a feature of interest is at the seated crew's eye height with the Head 4.7 m past it.
- A sheet is one texture, so it may be no longer than `ShotSheet.MOST_PX` (16384 px, the largest a desktop GPU takes; about 70 shots at the default size and two columns): `shot.sh` refuses a list past it before taking a shot, and `shot_recipes_test` fails one; split a recipe that grows past it, by screen or view (wave 15 cut `navigation-scope.txt` from `navigation.txt` at 85 shots).
  A sheet past twenty shots gets 15 s more for each before `shot.sh` gives it up (`SHOT_TIMEOUT` overrides).
- `shot_recipes_test.gd` fails a recipe that no longer makes a sheet (a renamed command, Station or Scenario); what a tile shows is the reader's to check.
