# Space Toon: Godot cartoon rendering test

A Godot 4.7 prototype of a bold, cel-shaded, thick-outlined cartoon look with an
isometric orthographic camera. The scene is a floating alien planetoid with a habitat
dome, a retro rocket and a hovering robot sidekick.

![screenshot](screenshot.png)

## Run

Open `project.godot` in Godot 4.7+ and press F5. It uses the **Compatibility** renderer,
so it runs on weak GPUs and exports to web. The shaders also work under Forward+/Mobile.

| Input | Action |
|---|---|
| WASD / arrows | Move |
| Space | Low-gravity hop |

Loop: collect 6 fuel crystals, switch on the beacon, then walk to the rocket to launch.

Headless screenshot: `godot --rendering-driver opengl3 -- --screenshot=out.png [--pos=x,z] [--frames=90]`

## How the look is built

1. **`shaders/toon.gdshader`**: custom `light()` with one hard lit/shadow split, shadow
   receiving included. Shadows multiply the albedo by a saturated purple tone, never grey.
   There's no ambient light, so flat colours stay exactly as authored. Optional extras: a
   hard painted highlight blob (helmets, glass, the rocket), flat emission (crystals,
   lights) and a third mid band.
2. **`shaders/ink_post.gdshader`**: a fullscreen pass attached to the camera.
   - Rebuilds view-space position from the depth buffer.
   - **Silhouettes**: second derivative of depth, drawn thicker (`silhouette_boost`).
   - **Creases**: normals reconstructed from depth. You get lines on every hard edge with no
     normal buffer and no inverted-hull meshes, so any model you drop in gets inked.
   - Optional hand-drawn line boil (`wobble_px`), off for a clean cartoon look.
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

- `ink_post`: `line_px`, `silhouette_boost`, `depth_threshold` / `normal_threshold`, `ink_color`.
- `toon`: `shadow_tone`, `softness`, `highlight` / `highlight_size`, `emission_color`.

Rule of thumb: keep props chunkier than about 3× `line_px` on screen, or they turn solid black.
