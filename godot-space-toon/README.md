# Space Toon: Godot cel rendering test

A Godot 4.7 prototype of two switchable cel looks with an isometric orthographic camera.
The scene is a floating alien planetoid with a habitat dome, a retro rocket and a
hovering robot sidekick.

| Cartoon (bold ink) | 80s anime cel |
|---|---|
| ![cartoon](screenshot_cartoon.png) | ![anime](screenshot_anime.png) |

![anime close-up](screenshot_anime_close.png)

Press **Tab** to switch styles live. A single global shader uniform, `style_anime`,
drives every shader.

### 80s anime cel style
- **Cels vs. background paintings.** Objects built with `Mat.painted = false` (ship,
  crystals, characters) write a stencil bit. The ink pass is drawn twice with stencil
  tests, so only cels get ink lines. Background art (`toon_painted.gdshader`) gets
  soft-edged shading, gouache-like brush variation and slightly muted colour, so the
  cels stand out against it.
- **Cel shading.** Deep blue shadows, a hard lighter band, then a sharp near-white gloss
  shape. Glass and visors (`gloss`) get painted reflection streaks that follow the form.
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

Loop: collect 6 fuel crystals, switch on the beacon, then walk to the rocket to launch.

Headless screenshot: `godot --rendering-driver opengl3 -- --screenshot=out.png [--pos=x,z] [--zoom=16] [--style=anime] [--frames=90]`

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

The whole scene is built in code (`scripts/main.gd`) from primitives through the
`scripts/mat.gd` helpers. To use real models, give their surfaces `Mat.toon(color)` and
they match the rest.

## Tweak knobs

- `ink_post_common`: `line_px` / `anime_line_px`, `silhouette_boost`, `depth_threshold` /
  `normal_threshold`, `ink_color` / `anime_ink`, `grain`, `halation`, `chroma_px`, `weave_px`.
- `toon_common`: `shadow_tone`, `softness`, `highlight` / `highlight_size`, `gloss`, `emission_color`.

Requires Godot 4.5+ for `stencil_mode`; the stencil buffer works in Compatibility.

Rule of thumb: keep props chunkier than about 3× `line_px` on screen, or they turn solid black.
