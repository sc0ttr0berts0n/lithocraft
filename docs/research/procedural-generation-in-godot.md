# Procedural generation in Godot 4: oceans, gas-giant clouds, plasma and rock

Research for issue #258, 1 December 2026.
The question: what the Lithocraft's views can generate rather than model, at what frame-time cost, and what fits a game seen only through the Bore's glass, the end-cap windows and instruments.

## Where the project stands

`project.godot` sets no `rendering_method`, so the game runs Godot's default desktop renderer, Forward+, which every technique below needs.
The view already generates its looks: `BoreMelt` (`view/bore_melt.gd`) and `AftWindow` (`view/aft_window.gd`) carry inline value-noise and fBM in their shaders, and `ColumnLook` (`view/column_look.gd`) colours the Column from the Medium's composition and porosity, so no Medium needs art.
The cost budget (`docs/conventions/cost-budget.md`) runs headless and says "nothing reaches a GPU", so it cannot see any of the costs below.

## The techniques Godot 4 offers

- **Material shaders with noise.** A spatial shader's fragment function can compute fBM, domain warping and flow per pixel with no textures; domain warping, f(p + fbm(p + fbm(p))), gives marble and fluid-looking swirls (Quilez, [Domain warping](https://iquilezles.org/articles/warp/)).
- **Baked noise textures.** `FastNoiseLite` offers Simplex, Perlin, Value, Cellular, fractal FBM, Ridged and Ping Pong, and domain warp ([FastNoiseLite](https://docs.godotengine.org/en/stable/classes/class_fastnoiselite.html)).
  `NoiseTexture3D` generates on threads and can be seamless, at a longer build time ([NoiseTexture3D](https://docs.godotengine.org/en/stable/classes/class_noisetexture3d.html)); one tileable 3D noise read replaces several octaves of math.
- **Compute shaders.** `RenderingDevice` compute runs only on Forward+ or Mobile, and support is poor on mobile drivers ([Using compute shaders](https://docs.godotengine.org/en/stable/tutorials/shaders/compute_shaders.html)).
  The official demo writes a heightmap in a compute shader each frame and hands it to a material through `Texture2DRD`, as rain ripples on water ([compute/texture demo](https://github.com/godotengine/godot-demo-projects/tree/master/compute/texture), MIT).
  That is the pattern for any field that evolves: a wave spectrum, a 2D fluid for storms, a cooling melt.
- **Volumetric fog and FogVolumes.** Forward+ only; a `FogMaterial` or custom `fog` shader sets density, albedo and emission in a box, ellipsoid, cone or cylinder, and negative density subtracts ([Volumetric fog](https://docs.godotengine.org/en/stable/tutorials/3d/volumetric_fog.html)).
  It is a 64×64×64 froxel buffer by default, "efficient even on integrated GPUs", with many volumes sharing one buffer; larger or more complex fog shaders cost more, with no figures given ([Fog volumes arrive in Godot 4](https://godotengine.org/article/fog-volumes-arrive-in-godot-4)).
  It has a finite range and coarse cells far away, so it suits a room-sized glow, not a planet's clouds.
- **Sky shaders.** A sky shader runs on every sky pixel, and using `TIME` re-renders the radiance cubemap every frame; half- and quarter-resolution passes exist for expensive clouds ([Sky shaders](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/sky_shader.html)).
- **GPU particles** for sparks, spray and dust; the ocean project below uses `GPUParticles3D` for sea spray.

## Frame-time cost

No source found gives measured milliseconds for any of these in Godot; the docs speak only of what is cheap and what is dear.
The rules that do hold: per-pixel cost scales with the pixels covered, overlapping transparency is the dearest case, and several texture reads in one fragment are expensive ([GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html)).
Windows help here: what the crew sees outside is a bounded patch of screen, never a whole sky, and a view behind glass can render into a `SubViewport` at a lower resolution, as the Column strip already does.
So cost must be measured: `RenderingServer.viewport_set_measure_render_time()` then `viewport_get_measured_render_time_gpu()` returns the last frame's GPU milliseconds ([RenderingServer](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html)); a windowed run, not the headless cost budget, can log it per staged screenshot recipe.
Shader compilation is a separate hitch: Forward+ uses ubershaders since 4.4 so gameplay does not freeze, and 4.5's shader baker precompiles at export to shorten first load ([Reducing stutter from pipeline compilations](https://docs.godotengine.org/en/4.5/tutorials/performance/pipeline_compilations.html), [Godot 4.5](https://godotengine.org/releases/4.5/)).

## Each subject

### Ocean water and its depths

The open-sea surface is a solved problem: GodotOceanWaves runs Tessendorf's FFT method in Godot compute shaders, with a TMA spectrum, several cascades, foam from the displacement's Jacobian and `GPUParticles3D` spray ([2Retr0/GodotOceanWaves](https://github.com/2Retr0/GodotOceanWaves), MIT); its README gives no frame times, and notes that updating one cascade per frame cut stutter.
The Lithocraft sees water from inside, through glass, so the surface matters less than the depths.
Underwater the look is absorption and scattering: a fog that darkens and turns blue-green with distance and depth, which a `FogVolume` or plain environment fog round the windows gives cheaply, plus suspended particles drifting past the glass.
Compute-driven ripples (the official demo) suit a surface seen close, as the Column's face meeting water would be.

### Gas-giant cloud bands and storms

No open-source 3D Godot gas giant with storms was found; what exists is 2D pixel planets ([Deep-Fold/PixelPlanets](https://github.com/Deep-Fold/PixelPlanets), MIT) and shaders on Godot Shaders of mixed licences.
The technique needs no library: bands are noise stretched along latitude, each band's noise offset by its own speed so neighbours shear, and domain warping makes the swirls between them; a storm is a local rotation of the coordinates before sampling.
For a single storm that must evolve and be steered, a 2D fluid on a compute texture (the `Texture2DRD` pattern) advects dye through a velocity field, at a fixed cost per texel.
Seen from inside the clouds, fully volumetric clouds exist: SunshineClouds2 is a compositor effect with a compute shader, Godot 4.4+, resolution scaling for cost, no published frame times ([Bonkahe/SunshineClouds2](https://github.com/Bonkahe/SunshineClouds2), MIT).
Through a window, a flat band shader on a sphere or a sky-dome patch, lit by the Sun, is likely enough until a dive enters the clouds.

### Plasma and magma that glow and flow

The game already holds the right approach: colour from a hot body's temperature and brightness by its fourth power (`BoreMelt.colour()` and `radiance()`), with flowing noise for motion, emissive above 1 so only it blooms (`docs/conventions/glide-look.md`).
Flow without integration is scrolled or flow-mapped noise; flow that responds (a melt pooling, a spiral bead cooling) is a compute texture holding temperature, read by the material.
The plasma's edge glow is an emissive, additive shell or a `FogVolume` with emission (clamped 0 to 4 per the fog article) inside the front window's chamber, cheap because the chamber is small; edge bursts are `GPUParticles3D`.

### Rock textures for the Column

`ColumnLook` already generates rock from composition; the next steps are cellular noise for grains, ridged noise for veins and layering, and triplanar mapping so a texture does not stretch on the Column's curve (`StandardMaterial3D`'s `uv1_triplanar` or the same in a shader, [BaseMaterial3D](https://docs.godotengine.org/en/stable/classes/class_basematerial3d.html)).
Baking each Medium's look once into a tileable `NoiseTexture2D`/`3D` or an `ImageTexture` at load turns many octaves into one texture read per pixel.

### Comet surfaces

A comet is the same Column at different numbers: very dark dust (a comet nucleus reflects only a few percent of light), bright ice where it is cut fresh, and many voids, so it is `ColumnLook` with high porosity and a dark palette.
Outgassing where the Head's heat meets ice is `GPUParticles3D` or a thin `FogVolume` at the face, seen through the front window.
A comet's outer shape, if ever seen, is a sphere displaced by noise in a vertex shader; editable voxel terrain exists in [Zylann/godot_voxel](https://github.com/Zylann/godot_voxel) (MIT, a C++ module needing a custom engine build), which is more than a window needs.

## What fits a game seen through windows and instruments

The window is a frame of fixed size with the camera close behind it, so every look outside is a bounded, cheap patch, and a `SubViewport` per window caps its resolution.
Instruments read the simulation, not the picture, so a look need only agree with the numbers the simulation gives (temperature, depth, velocity), as `BoreMelt` already does; tests read the view's numbers, never pixels.
Prefer shader math or a baked noise texture first, a compute texture only where a field must evolve, and volumetrics only inside small spaces.

## Recommended starting points

1. **Noise-and-flow material shaders**, extending what `BoreMelt` and `ColumnLook` already do, with baked `NoiseTexture3D` to cut cost: covers rock, comets, magma, plasma glow and gas-giant bands.
2. **The compute-texture pattern** from the official demo (`RenderingDevice` plus `Texture2DRD`, MIT), for fields that evolve: an ocean surface (with GodotOceanWaves as the reference), a storm's fluid, the Tail's cooling bead.
3. **FogVolumes with emission** for glowing gas in small spaces: the plasma chamber behind the front window and the murk of deep water round the hull.

**The pick: 1.** It is already the project's way, it runs on any renderer, it costs one pass over a window-sized patch, and every subject in the question has a credible look from it; add 2 and 3 only where a measured GPU time says 1 cannot reach the look.
Before any of them, add a windowed GPU-time measure (`viewport_get_measured_render_time_gpu`) to the screenshot recipes, since the headless cost budget cannot see shader cost.
