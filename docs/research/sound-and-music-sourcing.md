# Sound and music sourcing

Research for issue #260, "Sound and music packs an agent can search and shortlist", dated 1 December 2026.
Question: where Lithocraft's sound effects and music can come from, licensed for a free, demo or Steam Early Access release; which sources an agent can search; and how an agent shortlists at most three candidates per need, with a pick.
Not legal advice: every licence below was read from its owner's page on the date given, and each should be re-read the day a sound ships.

## The answer in brief

Three sources cover almost every need, and an agent can drive two of them without the developer.
Freesound is the one large library with a real search API, licence filtering, preview files and a similarity search, so it is the agent's first stop.
ElevenLabs' sound-effects and music APIs generate a candidate to order when no library sound fits, with a commercial licence from the $6-a-month Starter plan.
The Sonniss GDC bundles and Kenney's packs are free, attribution-free downloads to pull once into a local, licence-clean pool that the agent then searches by file name and metadata.
Everything else (Soundly, Splice-type subscriptions, itch.io packs, Suno) is either not searchable by an agent or adds licence juggling the developer said he does not want.

## Sources

### Freesound (free; CC0, CC BY, CC BY-NC)

Freesound sounds carry one of three licences: CC0, CC BY (credit the creator) and CC BY-NC (no commercial use), with the retired Sampling+ still on a few old sounds ([Freesound FAQ](https://freesound.org/help/faq/), read 1 Dec 2026).
CC BY-NC cannot go in a paid game, so the agent filters it out; CC0 needs nothing; CC BY needs a credits line.
The API's text search is `GET /apiv2/search/` with `query`, `sort`, `page_size` up to 150, `fields`, and a Solr-style `filter` on fields that include `license`, `duration` and `tag` ([Freesound API resources](https://freesound.org/docs/api/resources_apiv2.html), read 1 Dec 2026).
The licence filter's values are "Creative Commons 0", "Attribution" and "Attribution NonCommercial" (same page).
Each result can carry a `previews` object with HQ and LQ MP3 and Ogg files, which an agent fetches to audition (same page).
The original file comes from `/apiv2/sounds/<id>/download/`, which needs OAuth2; most other resources take a plain API key ([Freesound authentication](https://freesound.org/docs/api/authentication.html), read 1 Dec 2026).
Similarity search takes `similar_to` (a sound id or vector) in a `laion_clap` or `freesound_classic` space, or `GET /apiv2/sounds/<id>/similar/`, so one good find can lead to its neighbours (resources page).
Rate limits are per user, with burst and daily quotas reported at `/apiv2/usage/`; the docs do not give the numbers (resources page).

### Sonniss GDC Game Audio Bundles (free, royalty-free)

Sonniss gives away a bundle every GDC; the 2026 one is reported as more than 347 WAV files, 7.47 GB ([Bedroom Producers Blog](https://bedroomproducersblog.com/2026/03/16/sonniss-gdc-2026-bundle/), 16 Mar 2026; secondary).
Its licence allows personal and commercial projects, explicitly including games, with no attribution; it forbids redistributing the sounds as sound effects and using them to train AI ([Sonniss GDC bundle licence](https://sonniss.com/gdc-bundle-license/), read 1 Dec 2026).
There is no API: an agent searches the downloaded files by name, folder (vendor and library names) and embedded metadata.
The bundles are recorded by professional libraries, so they are the best free source for industrial material: metal stress, machinery, rumbles and engines.

### Kenney (free, CC0)

Kenney's assets are CC0, usable in commercial projects, with attribution not required ([Kenney support](https://kenney.nl/support), read 1 Dec 2026).
The audio packs are small and lean to UI and interface sounds, which suits the Stations' clicks, dials and call tones better than the vessel's big sounds.
There is no API; the packs are downloaded once and searched locally.

### ElevenLabs (paid generator; sound effects and music)

`POST /v1/sound-generation` turns a text prompt into a sound effect from 0.5 to 30 s, with `loop: true` for a seamless loop and `prompt_influence` from 0 to 1 ([ElevenLabs sound effects API](https://elevenlabs.io/docs/api-reference/text-to-sound-effects/convert), read 1 Dec 2026).
WAV at 44.1 kHz needs the Pro tier; lower tiers get MP3 or lower-rate PCM (same page).
`POST /v1/music` composes music from a prompt or a sectioned composition plan, 3 s to 10 min, with `force_instrumental` ([ElevenLabs music API](https://elevenlabs.io/docs/api-reference/music/compose), read 1 Dec 2026).
The pricing page lists "Commercial License" and "Music commercial use" from the Starter plan up, $6 a month or $60 a year; the free plan does not list them ([ElevenLabs pricing](https://elevenlabs.io/pricing), read 1 Dec 2026).
A generator suits the sounds no recordist has made: a Head's plasma hum and a melt jet's roar are fiction, and a prompt can ask for them directly.

### Not recommended as defaults

Soundly: its Pro and Free libraries are cleared for commercial use including games, and projects made while subscribed stay cleared after cancelling, but it is a desktop app with no public search API, and its Freesound add-on mixes licences ([Soundly FAQ](https://getsoundly.com/faq/can-i-use-the-sounds-in-a-video-game/), read 1 Dec 2026).
Splice and similar subscriptions sell music-production samples, browsed in their own apps; nothing an agent can query was found.
itch.io's API serves the developer's own account, not the catalogue; browse pages offer RSS by appending `.xml`, and each pack has its own licence text to read ([itch.io API overview](https://itch.io/docs/api/overview), read 1 Dec 2026).
Pixabay's audio is free with no attribution under its content licence, but its API covers only images and videos ([Pixabay licence summary](https://pixabay.com/service/license-summary/); [Pixabay API docs](https://pixabay.com/api/docs/), both read 1 Dec 2026).
Suno's free-plan songs are for personal, non-commercial use only; paid plans assign output to the user, but remixes cannot be used commercially (Suno terms revised 10 Aug 2026, effective 3 Sep 2026: [Suno terms](https://suno.com/terms), read 1 Dec 2026).

## AI-generated sound on Steam

Valve rewrote its AI disclosure in January 2026: content players see or hear, made with AI before release, must be disclosed on the store page, while behind-the-scenes tools need not be ([PC Gamer](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/), Jan 2026; secondary, Steamworks' own text not read).
So any shipped ElevenLabs sound or track means ticking Steam's pre-generated AI content box, which some players weigh against a game.
Recorded sounds layered or processed by the developer carry no such flag; this is a reason to prefer library sounds and generate only what libraries lack.

## How an agent auditions and shortlists

The agent works from a needs list: one line per sound, with its name, length, whether it loops, and a few words of what it should feel like (for example "hull groan: 2-5 s, one-shot, a steel ring under pressure, slow and low").
For each need it gathers candidates from three places in order: the local Sonniss and Kenney pool by file name; Freesound filtered to `license:"Creative Commons 0"` (then "Attribution" if CC0 is thin) and a duration range; and, if fewer than three good ones remain, ElevenLabs with a prompt drawn from the need.
It fetches each candidate's preview and measures it with a tool such as ffmpeg: duration, loudness, spectral centre and, for a loop, the seam between end and start.
It drops clips with speech, music beds, clipping, obvious noise floors or a licence outside CC0, CC BY, Sonniss or Kenney.
It keeps at most three, each with its source, licence, credit line if any, preview link and one sentence on why, and names one as the pick.
The shortlist lands as a short page where the developer plays the three and answers with a number, or "none".
Only the picked sound is then downloaded in its original quality (Freesound by OAuth2, which the developer authorises once) and imported into Godot, with its licence and credit written to a sources file in the repo.

For Lithocraft's examples, the likely sources are:
a hull groan from Sonniss's metal-stress recordings or Freesound CC0 "metal creak", "ship hull stress";
a plasma hum from an ElevenLabs loop, since no real recording exists, checked against Freesound "transformer hum", "electrical hum" CC0 as a recorded alternative;
a melt Glide's roar from Freesound or Sonniss "rocket engine", "jet blast", "blowtorch roar", layered by the developer if one clip is thin, with ElevenLabs as the third candidate.

## Recommended workflow

1. Once: download the latest Sonniss GDC bundle and Kenney's audio packs into a local folder outside the repo, and keep its index (file name, length, source, licence) in the repo.
2. Once: the developer makes a Freesound API key and authorises OAuth2 for downloads; an ElevenLabs Starter subscription is bought only when the first need has no library match.
3. Per need: the agent writes the need line, gathers candidates in the order above, auditions previews, and publishes at most three with a pick.
4. The developer answers with a number; the agent downloads, imports, and records licence and credit in the sources file.
5. Before release: the agent generates the credits list from the sources file and lists any AI-generated sounds for Steam's disclosure.
Music follows the same loop, with ElevenLabs' instrumental compose as the main source, since the free libraries hold little scored music; a hired composer stays the developer's call for a paid release.
