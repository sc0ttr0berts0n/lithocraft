# The Bore Station's panels

- **The Bore Station is a pair** (#199): the left panel (`BorePanel`) is strips COLUMN (Head to Tail, rock, features, the Arm's lock, marks A and B), ASSAY (a small element-line trace, the sureness bar, time to the Tail) and CHAMBERS (greyed, NOT FITTED); a click selects (`bore_strip`).
  The right (`BoreDetail`): COLUMN is an overview over a 5 m zoom following the Assay's spot, the lock in words, MARK A [Q] / MARK B [R] and CORE SAMPLE PLAN NOT FITTED; ASSAY the element lines large, sureness, time to the Tail, the strongest shares and the survey value; DRIVE HALT [H] and AUTOPILOT [E] under every close-up.
- `BorePanel` is paced and refreshes `BoreDetail`; `BorePanel.draw_column()` and `draw_spectrum()` are shared by both; `SurveyPanel` lives only on the F3 overlay, which `screen_pace_test.gd` skips.
- Readings: `pick_column`, `pick_assay`, `pick_chambers`, `column_overview`, `element_lines`, `mark_column_<i>`, `mark_0` / `mark_1`, `drive_halt`, `autopilot_bore`.
- **The marks** are the panels' own state (`BoreMarks`, `view/bore_marks.gd`) until coring exists: each a distance along the path, dropped once past the Tail, B within a third of the vessel's length of A. A click on the zoom is one of 50 unframed `PanelButton`s, 0.1 m each (`{mark_column, i}`), only in Q / R's click mode.
- The spot is `ArmRiding.spot_z` through `behind_head_at`, else the locked feature's middle (`BorePanel.spot_of()`).
- **Riding the Arm**, `BoreStation.show()` holds the pair beside the crew, turned 1.3 rad to their right and 0.2 m further off, aimed from the line between the eyes and the Bore's axis (`GimballedStation.hold()`, `station-screens.md`); its desk and bob travel with it, the empty yoke and strut stay at the ring place.
- Caution lamps: ARM LOCKED (`observed_feature()` set), NEAR THE TAIL (the locked feature in the last `CautionLamps.NEAR_TAIL_SHARE` of the Bore, the prototype's 5 m of 30), LOW POWER.
- **The zoom's rock names** (#223): each rock run is named in the widest part of it no feature covers, drawn after the features; `BorePanel.rock_runs()` and `rock_names()` feed it, `BoreDetail.zoom_rock_names()` is the zoom's list.
