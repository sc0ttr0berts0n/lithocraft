# Making 3D assets with AI and Blender for Godot

Research for issue #259, as of 1 December 2026.
This field moves monthly, so every price and licence below carries the date it was checked; check again before paying for anything.

## The question

What can a graphic designer working with agents make for a Godot 4.7 game today, at what quality, under what licence, and at what cost?
And which route should the first Blender trial take, making one real piece: a Station, the Arm, or the Head's window?

## 1. Blender by hand

Blender is free and GPL-licensed, and the GPL covers the program, not what you make with it, so models made in Blender are wholly yours ([blender.org/about/license](https://www.blender.org/about/license/), which refused automated fetch on 1 Dec 2026; long-standing Blender policy).
The current release is Blender 5.1, out 17 March 2026, with 5.2 and 5.3 scheduled for July and November 2026 ([osarch.org, 17 Mar 2026](https://osarch.org/2026/03/17/blender-5-1-released/); [devtalk.blender.org, 23 Mar 2026](https://devtalk.blender.org/t/23-march-2026/44624)).
Quality is whatever you put in: for hard-surface machinery like the Lithocraft's, clean low-poly modelling from primitives, bevels and booleans is learnable in days and reads well in a game.
Because a human makes every choice, the result is copyrightable, which matters below.

## 2. Agent-driven Blender (MCP servers)

**Official: Blender Lab's MCP server.**
Blender's own developers publish an MCP server under Blender Lab, at projects.blender.org/lab/blender_mcp, GPL-3.0-or-later, free ([repo readme and LICENSE](https://projects.blender.org/lab/blender_mcp), checked 1 Dec 2026).
It reached v1.0.0 on 27 April 2026 and v1.0.3 on 11 September 2026 (repo releases API, checked 1 Dec 2026).
Its add-on needs Blender 5.1 or newer (`blender_version_min = "5.1.0"` in the add-on manifest).
It is deliberately small: the agent runs Blender Python (`execute_blender_code`), reads the scene and the API docs and manual, and takes screenshots and viewport renders to see what it made (`readme_tools.rst`).
It is listed as a verified connector in Claude, made by Blender Lab, added April 2026 ([claude.com/connectors/blender](https://claude.com/connectors/blender), checked 1 Dec 2026).
In practice the agent builds and edits geometry by script, names and parents objects, sets up materials and exports, and can look at a render to check its work; the designer art-directs and fixes by hand.
Quality is that of procedural modelling from primitives: good for mechanical, symmetric, measured shapes such as a rail, a chain-arm or a console; weak for sculpted or organic forms.

**Community: mcp-for-blender (formerly blender-mcp), by Siddharth Ahuja.**
GPL-3.0, renamed from ahujasid/blender-mcp on 16 September 2026 ([README](https://raw.githubusercontent.com/ahujasid/mcp-for-blender/HEAD/README.md), checked 1 Dec 2026).
It does more than the official one: it pulls Poly Haven, Sketchfab and Poly Pizza assets, and calls Meshy, Tripo, Hyper3D Rodin and Hunyuan3D to generate models straight into the scene, with a paid premium tier for keyless generation.
It collects telemetry by default, with a tool to turn it off.
Each generated model carries that generator's licence, not the add-on's.

## 3. Text-to-3D and image-to-3D

**What to expect.**
Raw output is a dense, triangulated mesh (often hundreds of thousands of polygons) with baked-in texture, shaped for looking right rather than for a game engine, and it needs retopology and fresh UVs before it is game-ready ([Meshy tutorial](https://www.meshy.ai/tutorials/generate-game-ready-3d-models); [Tripo practitioner guide](https://www.tripo3d.ai/blog/explore/triangles-versus-quads-in-ai-generated-models), both vendor sources, checked 1 Dec 2026).
The strongest uses today are concept exploration, greyboxing, static background props and stylised prototypes ([wavect.io, 2026](https://wavect.io/blog/ai-3d-model-generators-game-development-2026/)).
For crisp, measured hard-surface parts it does worse than a few hours of hand modelling, and it cannot know the Lithocraft's real dimensions or how the Arm moves.

**Meshy** (hosted).
Free: 100 credits a month, 10 downloads, output licensed CC BY 4.0, so commercial use is allowed only with credit to Meshy.
Pro: $20 a month monthly or $12 a month yearly, 1,000 credits, output private and owned by you ([meshy.ai/pricing](https://www.meshy.ai/pricing), checked 1 Dec 2026, during a Black Friday discount).

**Tripo** (hosted).
Free-tier outputs fall under Tripo's terms with Tripo keeping rights, and Tripo says to upgrade for commercial use; paid plans (about $20 a month) give private models you may use commercially ([Tripo help](https://www.tripo3d.ai/help/privacy-policy/how-to-use-tripo-models-commercially), search excerpt 1 Dec 2026; pricing page refused automated fetch).
Third-party pages contradict each other on the free licence, so treat free Tripo output as not usable in the game.

**Hyper3D Rodin** (hosted).
Paid plans run from roughly $24-30 a month (Creator) to $120 (Business), and the clearest commercial licence is on Business; third-party sources disagree on the lower tiers ([hyper3d.ai/pricing](https://hyper3d.ai/pricing), via search 1 Dec 2026).

**Tencent Hunyuan3D** (open weights).
Its community licence does not apply in the European Union, the United Kingdom or South Korea, so anyone there has no licence to use it at all ([licence on Hugging Face](https://huggingface.co/tencent/Hunyuan3D-2/blob/main/LICENSE), checked 1 Dec 2026).

**Microsoft TRELLIS.2** (open weights).
Image-to-3D with PBR materials, MIT-licensed code and model, free, but it needs an NVIDIA GPU with at least 24 GB of memory ([README](https://raw.githubusercontent.com/microsoft/TRELLIS.2/main/README.md), checked 1 Dec 2026).

## 4. Textures

**CC0 libraries, no AI.**
Poly Haven (about 2,400 HDRIs, textures and models) and ambientCG publish everything as CC0: free, commercial, no credit needed ([polyhaven.com/license](https://polyhaven.com/license); [ambientcg.com/license](https://ambientcg.com/license), checked 1 Dec 2026).
Brushed metal, painted steel, rubber and grime, which the Lithocraft needs, are all there at photographic quality.

**AI texturing.**
Meshy and Tripo texture a mesh from a prompt or image under the same licence terms as their models above.
StableGen is a free GPL-3.0 Blender add-on that projects locally generated images onto a mesh through a ComfyUI backend; it needs Blender 4.2-4.5 or 5.1+ and a capable local GPU ([README](https://raw.githubusercontent.com/sakalond/StableGen/main/README.md), checked 1 Dec 2026); the licence of its output depends on the image model you load.
Adobe Substance 3D (Painter, Designer, Sampler) is the industry standard for hand texturing, by subscription, with prices last changed 25 March 2025 ([Adobe FAQ](https://helpx.adobe.com/substance-3d/pricing-change.html)); it is more than this trial needs.

## 5. Blender into Godot

Godot recommends glTF 2.0 (`.glb` or `.gltf`) above every other format ([Godot docs, available formats](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html), checked 1 Dec 2026).
Godot can also import a `.blend` file dropped into the project directly: it calls Blender's own glTF exporter behind the scenes, so saving in Blender updates the game.
That needs Blender installed (3.5+ recommended, an official blender.org build rather than a Flatpak or distribution package) and its path set in Editor Settings under Filesystem > Import > Blender if not found; every machine that opens the project needs Blender, and it does not work in the Android or web editors (same page).
Name suffixes set in Blender become Godot nodes on import, such as `-col` for a collision shape or `-noimp` to skip an object ([Godot docs, node type customisation](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/node_type_customization.html)).
FBX imports through the built-in ufbx; OBJ works but drops PBR materials and skeletons.
Keep one Blender unit to one metre and export with +Y up (Blender's glTF exporter does this by default), so the model arrives at the simulation's scale.

## 6. Licence and copyright, across all routes

Purely AI-generated material is not copyrightable in the United States: prompts alone are not authorship, but human selection, arrangement or modification of the output can be ([US Copyright Office, Part 2 report, 29 Jan 2025](https://copyright.gov/newsnet/2025/1060.html)).
So a raw Meshy model is one others could freely copy, while a model you substantially rework in Blender is yours.
Steam requires a public disclosure for generative-AI content that players see or hear; AI tools used behind the scenes, such as an agent driving Blender, need none ([VGC, 19 Jan 2026](https://www.videogameschronicle.com/news/valve-has-significantly-rewritten-steams-rules-for-how-developers-much-disclose-ai-use); check the Steamworks content survey itself before release).
Under ADR 0001's spirit, shapes should be physically plausible and to scale, which favours modelling over generation.

## 7. Recommended routes

**Route A, the pick: Blender plus the official Blender Lab MCP, textured from Poly Haven, imported as `.blend`.**
Free, every output yours and copyrightable, no AI disclosure needed, and the agent can do the fiddly scripting while the designer judges the look.
Install Blender 5.1+, add the Blender connector in Claude and the Blender Lab add-on, model the piece with the agent from primitives at real scale, apply CC0 materials, save the `.blend` into the Godot project and let Godot import it.

**Route B: Route A, with a Meshy Pro draft as reference.**
For a piece whose form is hard to imagine, generate a concept model ($20 for one month, cancel after), use it only as a reference or blockout, and rebuild it cleanly in Blender; the rebuilt piece is yours and needs no disclosure if the AI mesh does not ship.

**Route C: fully local open weights (TRELLIS.2 and StableGen).**
Only worth it on a machine with a 24 GB NVIDIA GPU; free and MIT-licensed, but setup is heavy and the meshes need the same cleanup as Meshy's.

**Pick: Route A, making a Station first.**
A Station is a static, hard-surface piece on the Habitat's ring with no moving parts, so the trial tests the whole path (modelling, materials, scale, `.blend` import, collision suffixes) without rigging.
The Arm follows naturally once that path works, since it adds jointed parts and animation; the Head's window is mostly a shader question rather than a modelling one.
