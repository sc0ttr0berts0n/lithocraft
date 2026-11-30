# Comms' panels

- **Comms is a pair** (#198): the left panel (`CommsStrips`, `view/comms_strips.gd`) is strips TRANSMISSION (a small ribbon, bar, sent of total, rate), QUEUE, LINK (LIGHT or SOUND, metres to the seal or the rate) and MESSAGES, with RESCUE and STORE while stranded; the right (`CommsDetail`) is the selected strip's close-up.
  "Packet" is avoided: the code and panels say "ribbon" and "piece"; units are metres and m/s.
- TRANSMISSION's close-up: the ribbon, percent, rate, time to go, LINK [B], AUTOPILOT [E]. LINK's: the `TunnelPanel` trend without its header lines (`header := false`), the mode, the rate and why, metres to the seal (`metres_to_seal()`, through `Tunnel.seal_in()`, O(1)). MESSAGES': the selected message whole (font 13 down to 9 to fit), the others one clickable line each, READ [N].
- **The queue** (`upload_queue()`, `SurveyLink._waiting`): QUEUE's close-up lists every record in send order, always the crew's order (#229); the head sends next, a new record joins at the foot; a row is a `PanelButton` `queue_row_<i>`.
  Only two commands change the order: `move_in_queue(from, to)` (Y / H, a drag; onto its own place does nothing) and `sort_upload_queue(rule)` (U, the SORT button), which orders it once, stably, and never again by itself.
  `last_upload_sort()` names the last sort; U cycles from the one after it, so the first press is most valuable first, and SORT names the sort it will do next ("SORT: MOST VALUABLE FIRST [U]"). The TunnelPanel's line is "U sort · last <rule>".
  A transmission set aside keeps what it sent. `aboard()` and `unsold_survey()` keep the recorded order (a sorted copy).
- **A drag** is a press on a row and a release over another: `CommsStation.show()` polls the left button and `Habitat.under_dot()`, finding the row through `station.instrument(under.reading)`; tested through `follow_drag()`.
- Read and unread, the selected strip, record and message are view state in `CommsStation`.
  Comms has no status lines (`status_lines()` and `message_line()` are gone).
- `CommsStrips` is paced and refreshes `CommsDetail`; the `TunnelPanel` inside keeps its own pace. `TunnelPanel.samples` is at least 1 (a zero-sized panel made `column_at()` NaN).
- **No autopilot** (#229): `has_autopilot(STATION_COMMS)` is false, `set_autopilot()` refuses it, and no Comms command disengages anything; the header shows no autopilot box and the pair no AUTOPILOT [E] (`StationScreen.show_autopilot(false)` in `CommsStation.build`, `header_text()` drops the caption). The link sends with nobody at Comms.
- **PAID** (#223): TRANSMISSION's close-up shows "PAID · <record name>" in green for 4 dive-seconds after a record pays; `CommsStation.follow_paid()` sees `paid()` rise as the record going up leaves `transmission()`, with no new event (O(1) a step).
- The "stray band" behind the LINK row's third figure in wave 7's side-by-side was an image viewer's downscaling, not the game (pixel-checked: uniform 0b1013, #223); nothing changed.
