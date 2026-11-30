# Observing from the Arm

How the crew observe the Column (#179): no key, a click on a feature from the Arm, and the Arm rides along with it.

- **Locking on.** Once the mouse is captured, a click (`&"click"`, the binding that captured it) from the Arm runs `ArmRiding.lock_on_under_dot()` (`view/arm_riding.gd`, through `CentreDot`): the feature under the centre dot (`ColumnStrip.feature_under()`, through `Pointing.into_bore()`) becomes `set_observed_feature()`.
  Clicking the one locked releases it, another switches, the bare Column does nothing; Space, W / S and A / D going back to a Station release it too.
  The lock belongs to the Arm: `Arm.follow(z)` rides along with it, told every step from `ArmRiding.ride()`, which calls `features_in_column()` once a frame; the eyes ride `ArmRiding.EYES_BELOW_M` down the Bore from the feature (`locked_z - up * EYES_BELOW_M`, #214), so the Arm's carriage does not hide the Assay's spot.
- **Riding.** Facing the Column (`ArmRiding.facing_column()`: the centre dot on it), held A / D ride the Arm round and W / S along (`Arm.ride()`, `riding()`), W toward the end gravity makes up, keeping its last sense while gravity is square across.
  The eyes ride the rail's whole run, held from each end only by as much of the body as hangs that way along the Bore (`Arm.eyes_run()`, `CrewBody.extent()`, #231), so the body stays in the room; `Arm.furthest_reach()` then covers the Column from about 0.2 m above the Head-end cap to the Tail-end cap.
  When gravity swings, the eyes ease back into the run at the rail's pace.
  Seated (`Arm.seating()`) the Arm never rides: the Cockpit's W / S / A / D steer (wave 3).
- **Being alongside** (#231). The Habitat calls `set_crew_behind_head(behind_head_at(eye z))` each step; the simulation observes only while the feature lies within `CrewBody.reach(up_along)` of the eyes: the body from feet to over the head laid along the Bore by gravity's up, never less than an arm's reach either side of the eyes.
  `observing_alongside()`, `Survey.observe()` and `alongside()` take `up_along`, the simulation's `_up_along_bore()`, shudder left out.
  Along the Bore, + is toward the Tail (+z in the Habitat); `up_along` is gravity's up share that way, +1 diving straight down. The Arm stores it from `ride()` each frame (`Arm.reach()`, `furthest_reach()`).
  `CrewBody` (`sim/crew_body.gd`) is the one body: the view's `CrewMember.EYE` is its `FEET_BELOW_EYES_M` less `CrewMember.BODY`.
- **Out of reach** (#231): `ArmRiding.out_of_reach` turns the locked feature's ring amber (`StationTheme.CAUTION_COLOUR`) when the Column will carry it out of the room before the Arm, chasing at `Arm.RUN_SPEED` to `furthest_reach()`, can get it (the Column sliding at speed times the time rate); a view rule, so at x1 it shows mostly for slivers the reach cannot cover.
  The crew's place defaults to NAN, alongside whatever is locked, so a headless dive keeps observing.
- **The Bore Station.** `_at(bore_station)` is true while `Arm.riding()`, and `arrived()` false; the look does not settle while riding.
  The Bore Station's H is the Drive halt (`halt_drive()`): the throttle to nothing and the Drive's autopilot off, ignored in a Glide.
- **The Analysis Head** (#193, `AnalysisHead`, `view/analysis_head.gd`) rides the Arm's rail 0.3 rad round from the features' face, so it never blocks the crew's sight: a red aiming dot (standing in for the infrared laser), a white-violet spark three times a second while the assay fires (as ChemCam), a short-range light, and a lamp cyan while reading and green once whole.
  `ArmRiding.ride()` works where the lock is once a frame into `locked_z`, and where the spot goes into `spot_z` (up the feature by however much the rail's end keeps the eyes short, set round toward the head by `AnalysisHead.spot_round_m(kind)`); the Habitat steps `AnalysisHead.step()` with `spot_z`, never `locked_z`, after `_arm.step()`.
