# The developer's play test of 30 November 2026

The developer played the dev build after wave 9 (`7cbb0c2`) and sent notes in chat.
Vocabulary follows `GLOSSARY.md`.

## Decided

- **Comms has no autopilot** (the developer's call: "comms should not have an auto pilot").
  The queue never reorders itself: it is the crew's order, and a new record joins at its foot.
  Its switch, call and lamp for the autopilot go; the link keeps sending while nobody is at Comms, as it does now.
  The sort rules (oldest first, newest first, most valuable first) become one-off sorts the crew asks for: the queue is sorted once and then holds that order.
  Real basis: a ground station's operator sets the downlink's order by hand; a planned pass sends what was queued, in the order queued.
  Ticket: "Comms without an autopilot".
- **A settings menu in the dive** (the developer's idea): Esc opens it and pauses the dive, with the mouse's sensitivity applied as it moves and kept between runs.
  The kept setting already exists (#173, on the start menu); what was missing is changing it mid-dive.
  Ticket: "A settings menu in the dive".
- **The Arm reaches whatever the crew can see** (the developer's idea, after a feature was lost).
  The Arm's observing window was held to about 4.6 to 10.8 m behind the Head (#179), which no one could tell by looking, and the developer lost a sample to it.
  Now any feature the crew can see in the Column from the Arm can be locked on to, the Arm rides to it along the whole of the Column in the room, and the crew observes it while it is anywhere from about their feet to about the top of their head, not only level with their eyes.
  Real basis: a geologist logs core within reach of their own body, crouching or reaching up, and moves along the core box to it; the limit is the body's span and the box's length, not a marked window.
  Ticket: "The Arm reaches whatever the crew can see".

## Waiting on the developer

- The EXEC step on Navigation's pending set (#195): the developer will speak to Navigation's panel directly.
- How pulses work and how many there are: the developer has thoughts to bring.

## Housekeeping

- `wip/demo` and the downloaded export templates were deleted at the developer's word.
