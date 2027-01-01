# Performance, physics and the Compatibility renderer

The reasoning and examples behind §8, §9 and §10 of the checklist. Based on Godot's general, CPU and GPU optimisation pages and the renderers comparison, and the optimization guidance of the community skills. Budgets marked "rule of thumb" come from those skills, not from the engine.

## Measure first

- Slowness comes in three kinds: every frame is slow (low fps), some frames spike (stutter), or non-play work is slow (loading). Find out which before changing code.
- Measure on a real phone and in the web build, not only on the development machine.
- Tools: Debugger → Profiler (start, play the case, stop; sort by Self time), Debugger → Monitors (FPS, process and physics time, draw calls, video memory, object and node counts, active physics bodies), `Performance.get_monitor()` at runtime, and `Time.get_ticks_usec()` around a piece of code averaged over many runs.
- A frame lasts as long as the slower of CPU and GPU. At 60 fps the budget is 16.6 ms; at 30 fps, 33.3 ms.
- Fill-rate check: with V-Sync off, compare fps in a large and a tiny window. A big gain means the GPU is drawing too many pixels (transparency, overdraw, heavy shaders).
- Fix the biggest cost first, measure again, and keep the change only if it helped.

## CPU and GDScript

- Nothing allocates in `_process`, `_physics_process` or input handlers: no new arrays or dictionaries, no string building (`print`, `%`, `str()`), no `new()` or `instantiate()`. Keep buffers as members and reuse them.
- Cache what you look up: nodes in `@onready`, groups in a list kept up to date, resources in `const` preloads.
- `StringName` literals (`&"aim"`) for names compared often (actions, groups, animations), kept in constants.
- Typed code runs faster: typed variables, `Array[T]`, packed arrays.
- Move work that doesn't change out of loops, and out of the frame: precompute at load or when inputs change (a dirty flag).
- Every node costs something each frame it processes: stop processing idle nodes (`set_process(false)`), and prefer fewer nodes doing more.
- For infrequent work, a `Timer`, not a counter in `_process`.
- Threads only for heavy, independent work (loading), never to fix ordinary slowness.

## Physics

- Gameplay in `_physics_process` (fixed tick, 60 per second by default). Keep the default; lowering it makes movement jittery and input laggy. Physics interpolation is on, so the ball moves smoothly when frames and steps don't line up, and the frame rate is capped at 60, or at a steady 30 where a platform can't hold it (ARC-01).
- The ball is a `RigidBody3D` moved by the engine, Jolt (ARC-08). `Ball` adds rolling resistance, the rest rule and the impact signals in `_integrate_forces()`. Jolt's defaults are sized for human-scale things, so the project settings shrink its penetration slop, speculative contact distance and bounce threshold and raise its maximum angular velocity for a 21 mm ball.
- Nothing else moves the ball: `Ball.place_at()` for the tee and resets (it also calls `reset_physics_interpolation()`, so the ball doesn't smear from its old position), `Ball.shoot()` for a shot.
- The ball is small and fast: `continuous_cd` is on, so it never passes through a wall.
- Shape cost, cheapest first: sphere, capsule and box, convex polygon, concave (trimesh). Trimesh only on static bodies.
- Name collision layers in Project Settings → Layer Names → 3D Physics, and keep masks to what each body must touch.
- Holed and lost come from sensors, never from a check every frame: the cup's sensor and the level's out-of-bounds sensor report the ball, and the pure `LevelGameState` turns those reports into a status, covered by tests (ARC-05, ARC-10, ARC-14). Anything else that needs detecting uses `Area3D` signals (`body_entered`, `body_exited`) too, instead of checking distances every frame.
- Bodies that can rest keep `can_sleep` on, so the engine stops simulating them.
- The ball's tuning (radius, mass, grip, gravity, rolling, bounce, rest rule) in `BallConfig`; `Ball` applies it to its body and physics material, so nothing is set by hand on either.
- Randomness through a seeded `RandomNumberGenerator`, so a test gives the same result twice. A replay does not rest on it: it moves the ball along recorded places (GDD 3 RULE-09).

## GPU and phones

Phones have tile-based GPUs, little bandwidth and limited battery. The game should run well on a modest phone and look good on a better one.

- **Draw calls:** each mesh and material is roughly one. Keep them low (rule of thumb: about 500 per frame on phones). Share materials, use texture atlases, merge static meshes (`TileHoleBuilder` makes one mesh per surface type, ARC-05), and use `MultiMeshInstance3D` for many copies of one prop. Godot doesn't merge static 3D meshes for you.
- **Transparency:** sorted back to front and drawn over what's behind, so it costs fill rate. Keep transparent areas small and few layers deep; opaque geometry is often cheaper.
- **Shaders:** as simple as the look allows; few texture reads per pixel.
- **Shadows:** expensive. Small shadow maps, and shadows only on the lights and objects where they read.
- **Geometry:** avoid many tiny triangles packed into a small area of the screen; use visibility ranges (`visibility_range_begin`/`end`) or LODs for distant detail.
- **Textures:** VRAM compressed with mipmaps for 3D (on by default), sized for a phone screen; the project imports ETC2/ASTC (`rendering/textures/vram_compression/import_etc2_astc`). Pixel-art textures stay uncompressed. Many Android devices don't support compressed textures with transparency.
- **Culling:** `VisibleOnScreenNotifier3D` (`screen_entered`/`screen_exited`) to pause work that's off screen.

## Memory and loading

- Resources are cached and shared; `duplicate()` when one needs its own copy.
- Watch video memory and object counts in Monitors across hole changes: steady growth means something isn't freed.
- Pool objects that come and go often (particles, impact records, sound players): create them once, hide and stop them on release, reuse them.
- Load a course or biome during a transition, in the background (`ResourceLoader.load_threaded_request()`), never on a frame of play.
- Long music streams; short sounds load into memory.

## Compatibility renderer

The Compatibility renderer (OpenGL) is the only one on the web and the one with the widest phone support, so the whole game targets it. It renders in one forward pass; each light with shadows adds a pass.

| Area | Available | Not available |
|---|---|---|
| Lights | 8 omni and 8 spot lights per mesh, 8 directional; shadows | light projectors, contact shadows, soft shadows (PCSS) for omni and spot |
| Global illumination | reflection probes (2 per mesh), baked lightmaps (baked on a modern-GPU machine) | VoxelGI, SDFGI, SSIL |
| Environment | depth and height fog, tonemapping, glow, SSAO, adjustments, a custom full-screen post-process | volumetric fog, screen-space reflections |
| Anti-aliasing | MSAA 3D, supersampling | TAA, FXAA, SMAA, FSR |
| Materials and shaders | screen and depth textures (costly on phones), decals | subsurface scattering, compute shaders |
| Other | | particle trails, SDF particle collisions, depth-of-field blur, HDR output, variable rate shading |

Colour is 8 bits per channel, so smooth gradients (a sky) can band; plan the palette and textures for it.
