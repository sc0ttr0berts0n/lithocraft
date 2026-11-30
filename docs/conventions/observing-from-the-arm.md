# Observing from the Arm

How the crew observe the Column (#179): no key, a click on a feature from the Arm, and the Arm rides along with it.

- **Locking on.** Once the mouse is captured, a click (`&"click"`, the binding that captured it) from the Arm runs `ArmRiding.lock_on_under_dot()` (`view/arm_riding.gd`, through `CentreDot`): the feature under the centre dot (`ColumnStrip.feature_under()`, through `Pointing.into_bore()`) becomes `set_observed_feature()`.
  Clicking the one locked releases it, another switches, the bare Column does nothing; Space, W / S and A / D going back to a Station release it too.
  The lock belongs to the Arm: `Arm.follow(z)` rides along with it, told every step from `ArmRiding.ride()`, which calls `features_in_column()` once a frame; the eyes ride `ArmRiding.EYES_BELOW_M` down the Bore from the feature (`locked_z - up * EYES_BELOW_M`, #214), so the Arm's carriage does not hide the Assay's spot.
- **Riding.** Facing the Column (`ArmRiding.facing_column()`: the centre dot on it), held A / D ride the Arm round and W / S along (`Arm.ride()`, `riding()`), W toward the end gravity makes up, keeping its last sense while gravity is square across.
  The eyes stay `Arm.RIDE_END_GAP` from the rail's ends, so about 4.6 to 10.8 m behind the Head is rideable.
  Seated (`Arm.seating()`) the Arm never rides: the Cockpit's W / S / A / D steer (wave 3).
- **Being alongside.** The Habitat calls `set_crew_behind_head(behind_head_at(eye z))` each step; the simulation observes only while the crew is within `_ALONGSIDE_M` of the feature (`observing_alongside()`, `Survey` holds the reach).
  The crew's place defaults to NAN, alongside whatever is locked, so a headless dive keeps observing.
- **The Bore Station.** `_at(bore_station)` is true while `Arm.riding()`, and `arrived()` false; the look does not settle while riding.
  The Bore Station's H is the Drive halt (`halt_drive()`): the throttle to nothing and the Drive's autopilot off, ignored in a Glide.
- **The Analysis Head** (#193, `AnalysisHead`, `view/analysis_head.gd`) rides the Arm's rail 0.3 rad round from the features' face, so it never blocks the crew's sight: a red aiming dot (standing in for the infrared laser), a white-violet spark three times a second while the assay fires (as ChemCam), a short-range light, and a lamp cyan while reading and green once whole.
  `ArmRiding.ride()` works where the lock is once a frame into `locked_z`, and where the spot goes into `spot_z` (up the feature by however much the rail's end keeps the eyes short, set round toward the head by `AnalysisHead.spot_round_m(kind)`); the Habitat steps `AnalysisHead.step()` with `spot_z`, never `locked_z`, after `_arm.step()`.
