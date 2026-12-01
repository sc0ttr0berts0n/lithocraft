# The Reactor's screen

- The Reactor's screen (`PlasmaDisplay`, `view/plasma_display.gd`, a Control in the body) is the Shift dial as two lanes, ACTIVE over STANDBY, each read left to right as a sum: its names, its Wobble and Counter-wave drawn together, then its Residual alone against the Band.
  Every line carries its name in its colour: WOBBLE white (STANDBY's is WOBBLE GUESS), COUNTER-WAVE cyan, RESIDUAL bold (white inside the Band, amber outside), BAND a green strip; the lane the controls tune is cyan and marked TUNING.
  The Band drawn is the Band that wears the Head: `band_edges()` is `band()` at the Residual's own scale (`value_y()`), and the waves are the simulation's, so the line leaves the drawn Band exactly when `out_of_band()` (`plasma_display_test.gd`); the dashed lines are `band_widest()`.
  Each lane's verdict is in words (`verdict()`).
  STANDBY's is a prediction (#174): its guess is drawn as faint lines, a fuzzy trace as wide as the spread (`guess_trace()`), sharing the guess's phase, and its predicted Residual as a fan against the Band (`residual_fan()`), amber where a line leaves it; `residual_points(CHANNEL_STANDBY)` is empty.
  Its words are "PREDICTED n% IN" (`predicted_text(odds)`), "GUESS SURE", "GUESS UNSURE" or "NO SCAN AHEAD" (`sure_text(frequency, sure)`); `verdict(residual, band, sure, predicted)` names no Band on STANDBY's lane until the guess is sure (#244: no "PULSE TO FIRM THE GUESS"; verdicts "IN BAND", "NO WOBBLE", "NO SCAN").
  STANDBY's lane has no plus-or-minus, no Hz or amplitude for the guess, and no "IN BAND IF THE SCAN IS RIGHT"; test against `residual_fan()` and `guess_trace()`.
  Under the lanes: the Boundary countdown on a track toward NOW, giving way to "BOUNDARY CROSSED" and the swap's key while `settling_in()`; the Band beside its widest; the Head's wear.
  It keeps no state but its pace (`ScreenPace`); its writing is `Label`s, never drawn strings, tested not to overlap, and its waves run on the dive's clock.
  Its six waves come from one `waves(channel, span, steps)` call a lane, which looks the Wobble and the guess up once; never draw them from `wobble_wave()` point by point, which cost the quiet frame half its time (#96).

**The countdown track** (#170) is logarithmic toward NOW: `track_place()` (`TRACK_NEAR_S`, `TRACK_MARKS_S`), 10 s at the middle.
**The shift lights** (#184, `ShiftLights`) take the track's place for about the last 5 s on a fresh Head (#241): filling white from the outside in from 20 confinement times (`ShiftLights.LEAD`) before the window, the first pair at `LEAD`, all green inside the confinement time either side, an amber flash for a miss; a worn Head's come later and stay green for less; `on_time_span()` is gone.

**The pair** (#184, variant A, Two lanes; `station-screens.md`, "A pair of panels"): the left panel (624x480 px) is `PlasmaDisplay` with its controls TUNING [C], FREQ [Left]/[Right], AMP [Down]/[Up] (#194, `PanelButton.for_arrow(direction, action, index)`, since JetBrains Mono has no arrow glyphs), SHIFT [R]; STANDBY shows faint candidate Wobbles under its Counter-wave and "PREDICTED n% IN >".
STANDBY's lane holds the transducer's heat bar (amber mark at `transducer_mark()`, Navigation's percent and words: TRANSDUCER COOL, TRANSDUCER HOT: ECHOES BLUR, TRANSDUCER HOT: COOLING) with PULSE [P] beside it, the spot shot (#194).
The left panel has two tabs, SHIFT DIAL and POWER, view state `PlasmaDisplay.tab` turned by U or a click (`ReactorStation._key_reactor_tab`); POWER holds the power lines (`PlasmaDisplay.show_power()`) and each Station's request and draw as a bar. `ReactorDetail.show_power()`, `power_texts()`, its SPOT SHOT button and `POWER_LINES_MOST` are gone.
On the store an EMERGENCY STORE strip sits under PLASMA LOST and the right panel shows the store close up whatever the tab: what is left, how long it lasts, the relight mark, and REACTOR / THERMAL / COMMS draws from `store_draw(station)` (0 unless stranded with energy; Thermal's holds self-destruct's dump), store figures as % of the store, draws as % of full output.
The right (496x480 px, `ReactorDetail`) otherwise follows the selected lane (design 26): STANDBY's fan with the odds large, the verdict and how sure; ACTIVE's Residual's size; the Band and Head wear bars, RELIGHT [I] and AUTOPILOT [E].
`PlasmaDisplay` fetches `waves()` once per refresh (`traced()`) and refreshes `ReactorDetail`; clicking a lane's names picks it.
A held FREQ or AMP control repeats like its held key (`HoldRepeat`, `CentreDot.repeat_held()`, handed `Habitat.REPEATING`).
The lanes plot `PlasmaDisplay.SPAN_S` (2.5 s, about three cycles of a Wobble near 1.2 Hz, as the prototype); a many-line spread is drawn at `PlasmaDisplay.spread_alpha(n)`, and STANDBY's candidates are `WobbleGuess.drawn()`, a 5x5 grid.
SHIFT is amber only while a crossing wants it, AUTOPILOT green while on, RELIGHT amber while the plasma is lost; before the guess is sure the right plot labels the Band's edges.
Tests strand through `DiveTestKit.lose_plasma()`, never `debug_strand`.

**The spot shot's section** (#221, `SpotShotSection`, `view/spot_shot_section.gd`) is a child Control (clipped) under STANDBY's fan on `ReactorDetail`, which shrinks the fan to about 122 px while STANDBY is selected.
It is an upright side view: across runs level toward the crossing (the compass heading when level is undefined), up is up, one scale, angles true, as Navigation's PLAN and SECTION; a straight-down dive draws the path down.
It shows the Head, the projected path, the Boundary with its doubt (a faint band of `doubt_metres()` each side, the stretch where the crossing may lie brighter), the shot's cone at its width and Navigation's Beam dashed; under it a title, the heat bar and "n% · firms ×n.nn", and the left lane's heat figure carries the firms figure too.
"firms ×n" is how clearly the shot's echo off the crossing would be heard now over how clearly a cool transducer would hear it over the same noise (1.00 cool).
It fetches `spot_shot_section()` (a few milliseconds) only when stale (`_stale()`: the scan changed, the crossing moved half a metre, the stretch shown ran past what was fetched, or a dive-second passed), which brought the Reactor's frames back under the cost budget in wave 8, and fills with `draw_primitive` trapezoids, never `draw_colored_polygon` (its triangulation failed on slivers).
It fetches nothing before its first layout: with no area a section fetched is NAN, and `_stale()` never sees it go stale.
No last-shot line: the simulation keeps no last shot.
