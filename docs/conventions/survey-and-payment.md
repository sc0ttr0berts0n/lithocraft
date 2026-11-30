# The survey and payment

**Survey quality.**
`_recording_quality()` is the one hook: today the shutter term (Quiet Ship) times `Heat.unheated_share()` (heat into the Column).
A new effect multiplies in another term there.
Survey stretches and feature recording both read it, so nothing else changes.

**Payment.**
A stretch pays `SurveyStretch.value()` once all of it is up the link.
Death's breakdown is the `&"hull_failed"` event: `rebuy` is the cost, `rebuy_charged` what was taken (0 until a balance exists; charging it is a later ticket).
Surfacing, being brought home through the open tunnel and a rescue all end in `_come_home(arrival, rescue_seconds)`: it raises the arrival event (`&"surfaced"`, `&"brought_home"` or `&"rescued"`), sells what is aboard through `_sell_aboard()`, bills the dive's wear through `_pay_for_repairs(rescue_seconds)` (a `Repairs`, whose `total()` is the one sum of the bill),
then raises `&"paid"`, which carries the arrival event as `arrival` so the view heads the breakdown from it alone.
The bill is the hull's (`Stranding.hull_repair(vessel_wear())`) and the Head's (`Stranding.head_repair(head_wear())`), each in proportion to wear, never running hours, and a rescue's in proportion to how long it took (`Stranding.rescue_cost()`).
`&"paid"` carries `hull_repair`, `head_repair` and `rescue`, and `amount` is net of them, but never below 0: `_pay_for_repairs()` charges no more than the dive earned (`SurveyLink`'s `_paid - _paid_before_dive`), and the rest of the bill is `Repairs.covered`, carried as `covered` and shown as its own breakdown line ("on us"), so `amount = by_link + carried_home - repairs + covered`;
`by_link` (counted as the link pays, `SurveyLink._paid_by_link`, never a difference) `+ carried_home` (and the `by_medium` total) is the pay before repairs.
A new cost of a dive that reaches the surface goes in `Repairs` and `_pay_for_repairs()` and becomes another field and breakdown line.
Every assay that ends becomes a `SurveyStretch.feature_record()` on the link queue (quality its sureness, worth times sureness), not an entry in `survey()`; see "The Assay" below.
For "aboard" counts use `unsold_survey()` / `unsold_value()`, not `survey().size()` minus uploads: `uploaded_survey()` spans every dive.
Heat and shuttering's cost is `pristine_value() - value()`.

**The link's rate.**
`link_capacity()` is the one reckoning: open, the glass rate times `link_light_share()` (a Glide's rough walls scatter the light, `glide.md`); sealed, sound through the Medium.
A new effect on the light multiplies into `link_light_share()`; Comms' `TunnelPanel.link_line()` says the rate and why, and `link_mode()` is `LINK_LIGHT` or `LINK_SOUND`.

**New minerals.**
Add the mineral to `ColumnLook.MINERAL_COLOURS` (its look in the Bore) and to `SurveyStretch._MINERAL_WORTH` (its worth; defaults to 1).

**Targets.**
A target the Head cuts into becomes a feature of its own kind (`ColumnFeature.target` its label) and is recorded and sent up as any feature; its record (`SurveyStretch.target`) is paid as its own line, `&"paid"`'s `targets` and `target_worth`, never among `features` (`targets.md`).

**New features of interest.**
Add the kind's maker to `ColumnFeature` (kind, size, worth), place it in a layout with `with_features()`, and give it a look in `FeatureLook.LOOKS` (see `view.md`).

**The transmission** (#178).
Each survey record goes up the link as one transmission (`SurveyLink.transmission()`, `transmission_sent()`), paid only once all of it is up.
Anything that ends the light up the tunnel must call `_link.lose_transmission()` (today `_update_tunnel()` and `_seal_all()`); stopping the link (`set_uploading(false)`) is a cut too, losing what was sent of the record, which stays aboard.
A priority change or a new record sets the one in flight aside keeping its progress (a hold).
The step syncs the pause from `transmission_paused()` (`_link.set_paused()`), and `link_rate()` reads the same, so it is 0 while paused; the pause is Comms shed by Quiet Ship (`power-and-heat.md`).
Comms' `TunnelPanel` (#191) draws the transmission line (cyan while held) and `seal_warning()`'s "Last chance for a fast transmission"; `TunnelPanel` derives its graph's top from `HEADER_ROWS`, so the graph starts below its last line, a short panel draws everything smaller (`drawn_zoom()`, #201), and `header_lines()` shrinks each line to fit (`fitting_points()`).
The porosity trend's across axis is metres behind the Head, as its comment says (#201).

**The Assay** (#193).
Locking on is an Assay: `ColumnFeature.recorded` is its sureness, and `DiveSimulation.assay()` returns an `Assay` snapshot (`sim/assay.gd`): sureness, element lines (`ColumnFeature.elements()`, real weight fractions rounded, each share times sureness), whether the spot is firing, seconds left until the Tail.
An assay ends read in full, out through the Tail with what was read (`Survey.assays_out_through_tail()`, in a Glide too), or sold as read at the surface (`_sell_aboard()`); each raises `&"assay_ended"` `{id, kind, sureness, complete, worth}`.
`_end_assay()` is the one place an ended assay becomes a record: anything new that ends the Column in the Bore must call `_end_assays_at_tail()` or `_survey.end_open_assays()`.
`Survey._open_assays` keeps the per-step cost to the open assays; `survey_value()` counts a feature only once its assay ends.
Letting go keeps the reading, and locking on again goes on from it; a target is identified only when read in full, but a part read still pays on the targets line.
