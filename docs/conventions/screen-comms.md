# Comms' panels

- **Comms is a pair** (#198): the left panel (`CommsStrips`, `view/comms_strips.gd`) is strips TRANSMISSION (a small ribbon, bar, sent of total, rate), QUEUE, LINK (LIGHT or SOUND, metres to the seal or the rate) and MESSAGES, with RESCUE and STORE while stranded; the right (`CommsDetail`) is the selected strip's close-up.
  "Packet" is avoided: the code and panels say "ribbon" and "piece"; units are metres and m/s.
- TRANSMISSION's close-up: the ribbon, percent, rate, time to go, LINK [B], AUTOPILOT [E]. LINK's: the `TunnelPanel` trend without its header lines (`header := false`), the mode, the rate and why, metres to the seal (`metres_to_seal()`, through `Tunnel.seal_in()`, O(1)). MESSAGES': the selected message whole (font 13 down to 9 to fit), the others one clickable line each, READ [N].
- **The queue** (`upload_queue()`, sorted per call, `SurveyLink.queue()`): QUEUE's close-up lists every record in send order; a row is a `PanelButton` `queue_row_<i>`; Y / H move the selected record (`move_in_queue(from, to)`, which disengages Comms' autopilot), U cycles the three priorities.
  Moving a record makes the queue the crew's order (`UPLOAD_CREW_ORDER`, `SurveyLink.CREW_ORDER`); new records join at the foot; moving onto its own place does nothing.
- **A drag** is a press on a row and a release over another: `CommsStation.show()` polls the left button and `Habitat.under_dot()`, finding the row through `station.instrument(under.reading)`; tested through `follow_drag()`.
- Read and unread, the selected strip, record and message are view state in `CommsStation`.
  Comms has no status lines (`status_lines()` and `message_line()` are gone).
- `CommsStrips` is paced and refreshes `CommsDetail`; the `TunnelPanel` inside keeps its own pace. `TunnelPanel.samples` is at least 1 (a zero-sized panel made `column_at()` NaN).
- Comms' autopilot still has no rule (the developer's question).
- **PAID** (#223): TRANSMISSION's close-up shows "PAID · <record name>" in green for 4 dive-seconds after a record pays; `CommsStation.follow_paid()` sees `paid()` rise as the record going up leaves `transmission()`, with no new event (O(1) a step).
- The "stray band" behind the LINK row's third figure in wave 7's side-by-side was an image viewer's downscaling, not the game (pixel-checked: uniform 0b1013, #223); nothing changed.
