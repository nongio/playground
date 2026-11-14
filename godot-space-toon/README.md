# Space Toon: Godot cel rendering test

A Godot 4.7 prototype of two switchable cel looks with an isometric orthographic camera.
The scene is a floating alien planetoid with a habitat dome, a retro rocket and a
hovering robot sidekick.

| Cartoon (bold ink) | 80s anime cel |
|---|---|
| ![cartoon](screenshot_cartoon.png) | ![anime](screenshot_anime.png) |

![anime close-up](screenshot_anime_close.png)

### Hangar level (press 2)

| 80s anime cel | Cartoon |
|---|---|
| ![hangar anime](screenshot_hangar_anime.png) | ![hangar cartoon](screenshot_hangar_cartoon.png) |

![hangar close-up](screenshot_hangar_close.png)

A station hangar with painted walls, a floor with markings, and a toothed bay-door ring
open to space. Two 80s-anime-style starfighters (lined, glossy cels) are parked inside
with crew.

The fighters come from `scripts/starfighter.gd`, built from procedural meshes:
- a hull lofted through superellipse cross-sections with Catmull-Rom smoothing
- tapered, swept prisms for the wings, fins and stabilisers
- a bubble canopy on a rear hinge
- a black intake slot with a pale lip, orange cheek cannon pods and rows of blade
  fins on the spine and belly
- wingtip rails and chunky landing gear

**VRoid-style faces and hair.** Faces aren't geometry. The toon shader paints them onto
the head (`face` uniforms in `toon_common.gdshaderinc`), so they stay crisp at any zoom.
Each eye has a gradient iris with a pupil and two highlights, a thick upper lash line
that flicks into a wing, and a lower lash. There are also tapered brows (with a tilt for
fierce or gentle), a nose tick, a mouth (can open), blush, and blinking via `eye_open`.
Hair is made of smooth, tapered, slightly flat bezier strands (`Character.strand_mesh`)
over a cap. Open `dev_lineup.tscn` for a close-up line-up.

![faces](screenshot_faces.png)

### Using VRoid Studio characters (recommended for final art)

Procedural characters have a quality ceiling. For proper anime characters, author them in
**VRoid Studio** (free) and export a `.vrm`. A VRM is a glTF binary, so the game loads it
with Godot's **built-in** glTF loader. No add-on is needed.

```gdscript
var hero := VrmCharacter.new()
hero.vrm_path = "res://characters/my_hero.vrm"
hero.height = 3.1
hero.idle = Character.Idle.FIGHT
player.body = hero        # or add_child(hero) for an NPC
```

`scripts/vrm_character.gd` takes care of the rest:
- reads the VRM humanoid bone map (VRM 0.x and 1.0)
- swaps every material for the cel/ink toon shader while keeping the model's textures
  (the toon shader gained `albedo_tex` and an `alpha_cut` cut-out)
- detects which way the model faces, measures its real height, and rotates the T-pose
  arms down
- drives the skeleton with the same procedural walk, idle stances, punch and kick as the
  built-in crew

`dev_lineup.tscn` shows a VRM next to the procedural crew.

![vrm](screenshot_vrm.png)

*Test model:* `characters/test/Godette_vrm_v4.vrm` (CC-BY 3.0, see `characters/test/LICENSE.txt`)
is only a stand-in until the game's own VRoid characters are exported.

The crew uses `scripts/character.gd`: 80s-anime humans at about seven heads tall, built
from lofted parts on a joint rig (hips, knees, shoulders, elbows, head).
- **Options:** height, bulk, female proportions, four hair styles (wild, long, spiky,
  flat-top) made of tapered clumps, and a padded vest or long coat with quilted pads, a
  laced front and a high two-tone collar.
- **Details:** gloves, boots, a simple face with blinking eyes, plus a walk cycle and idle
  breathing.
- **Cast:** Kai (player), Ren (pilot), Chief Okada and Pip (kid mechanic).

![crew](screenshot_crew.png)

The two-tone livery (white belly with a wavy split, plus a chevron band) is painted
in the toon shader from mesh-local position, using `paint2`, `paint2_below` and
`chevron`. Colours are exported, so a new paint job is just a few assignments. Talk to Chief Okada, then walk to the blue fighter's side: its canopy swings
open and you climb in. The planet outside lines up with the door from every camera
position because it sits further along the ortho view direction.

Press **Tab** to switch styles live. A single global shader uniform, `style_anime`,
drives every shader.

### 80s anime cel style
- **Cels vs. background paintings.** Objects built with `Mat.painted = false` (ship,
  crystals, characters) write a stencil bit. The ink pass is drawn twice with stencil
  tests, so only cels get ink lines. Background art (`toon_painted.gdshader`) gets
  soft-edged shading, gouache-like brush variation and slightly muted colour, so the
  cels stand out against it.
- **Cel shading.** Shadows keep the hue: each colour gets a darker, *more saturated* shadow
  (blue hull to deep blue, white to cool lavender), computed from `ALBEDO` in `light()`.
  Then a hard lighter band, a sharp near-white gloss shape, and a hard pale rim along lit
  silhouette edges. Glass and visors (`gloss`) get painted reflection streaks that follow the form.
- **Coloured ink.** Lines are a dark, tinted version of the colour underneath, not pure black.
- **Film.** Halation glow on bright areas, slight chromatic misregistration, gate weave,
  24 fps grain, rare dust specks, a faded grade with navy-lifted blacks and a stronger vignette.

## Run

Open `project.godot` in Godot 4.7+ and press F5. It uses the **Compatibility** renderer,
so it runs on weak GPUs and exports to web. The shaders also work under Forward+/Mobile.

| Input | Action |
|---|---|
| WASD / arrows | Move |
| Space | Low-gravity hop |
| Mouse wheel | Zoom |
| Tab | Switch style (cartoon / 80s anime) |
| 1 / 2 | Planetoid / hangar level |

Loop: collect 6 fuel crystals, switch on the beacon, then walk to the rocket to launch.

Headless screenshot: `godot --rendering-driver opengl3 [res://hangar.tscn] -- --screenshot=out.png [--pos=x,z] [--zoom=16] [--style=anime] [--frames=90] [--talked] [--walk]`

## How the look is built

1. **`shaders/toon.gdshader` / `toon_painted.gdshader`** (shared code in `toon_common.gdshaderinc`): custom `light()` with one hard lit/shadow split, shadow
   receiving included. Shadows multiply the albedo by a saturated purple tone, never grey.
   There's no ambient light, so flat colours stay exactly as authored. Optional extras: a
   hard painted highlight blob (helmets, glass, the rocket), flat emission (crystals,
   lights) and a third mid band.
2. **`shaders/ink_post_*.gdshader`** (shared code in `ink_post_common.gdshaderinc`): a
   fullscreen pass attached to the camera, drawn once for cel pixels and once for
   background pixels.
   - Rebuilds view-space position from the depth buffer.
   - **Silhouettes**: second derivative of depth, drawn thicker (`silhouette_boost`).
   - **Creases**: normals reconstructed from depth. You get lines on every hard edge with no
     normal buffer and no inverted-hull meshes, so any model you drop in gets inked.
3. **`shaders/starfield.gdshader`**: a backdrop quad pinned to the camera, with posterised
   nebula blobs and twinkling stars that drift slightly as the camera moves. The ringed
   planet and moon are real lit meshes parented to the camera, so they get the same cel
   shading and ink.
4. **Camera**: true isometric angle (yaw 45°, pitch 35.264°), orthographic, with an
   orthogonal shadow map.

Shared setup lives in `scripts/toon_scene.gd`: camera, backdrop, ink pass, style and
scene keys, zoom and screenshot args. Each level extends it: `main.gd` (planetoid) and
`hangar.gd`. Levels are built in code from primitives through the
`scripts/mat.gd` helpers. To use real models, give their surfaces `Mat.toon(color)` and
they match the rest.

## Tweak knobs

- `ink_post_common`: `line_px` / `anime_line_px`, `silhouette_boost`, `depth_threshold` /
  `normal_threshold`, `ink_color` / `anime_ink`, `grain`, `halation`, `chroma_px`, `weave_px`.
- `toon_common`: `shadow_tone`, `softness`, `highlight` / `highlight_size`, `gloss`, `emission_color`.

Requires Godot 4.5+ for `stencil_mode`; the stencil buffer works in Compatibility.

Rule of thumb: keep props chunkier than about 3× `line_px` on screen, or they turn solid black.
