# Noodle Yard: Godot stylized rendering test

A small Godot 4.7 prototype of a flat, hand-drawn, ink-outlined isometric look:
a backyard diorama on a block in pool-tile water, with a player who has a stretchy
noodle arm.

![screenshot](screenshot.png)

## Run

Open `project.godot` in Godot 4.7 (or later) and press F5. It uses the **Compatibility**
renderer, so it runs on weak GPUs and exports to web. The shaders also work under
Forward+/Mobile.

| Input | Action |
|---|---|
| WASD / arrows | Move |
| Space | Hop |
| Mouse | Aim |
| Hold LMB | Reach with the noodle arm |

Tasks: pop the balloons, knock over the bin, ring the doorbell.

Headless screenshot: `godot --rendering-driver opengl3 -- --screenshot=out.png --aim=x,y,z`

## How the look is built

1. **`shaders/toon.gdshader`**: custom `light()` with a hard lit/shadow split (shadow
   receiving included) and a soft mid band, so round shapes still read as volumes.
   Shadows multiply the albedo by a cool purple tone instead of darkening it to grey.
   There's no ambient or specular light, so flat colours stay exactly as authored. Optional
   world-space stripes give the mowed lawn and weatherboards.
2. **`shaders/ink_post.gdshader`**: a fullscreen quad attached to the camera.
   - Rebuilds view-space position from the depth buffer.
   - **Silhouettes**: second derivative of depth. It is zero on every plane, so the ground
     never shows false lines, even at a grazing ortho angle.
   - **Creases**: normals reconstructed from depth and compared with their neighbours, so
     box edges get lines with no normal buffer and no inverted-hull meshes.
   - **Line boil**: edge sampling is jittered by noise that changes 5 times a second, like
     redrawn animation frames.
   - Paper grain, fibres and a soft vignette on top.
3. **`shaders/water.gdshader`**: unshaded water with a wobbling tile grid and glints.
   Both are animated in steps for the same hand-animated feel.
4. **Orthographic camera** at roughly 38° pitch / 38° yaw with an orthogonal shadow map.
5. **`scripts/noodle_arm.gd`**: a cubic bezier from shoulder to hand, rebuilt every
   frame as a tube mesh with parallel-transport frames. The post pass outlines it with no
   extra work.

Everything is built in code in `scripts/main.gd`, using primitives through `scripts/mat.gd`.
To use real models, give them `Mat.toon(color)` materials and they pick up the same look.

## Tweak knobs

- `ink_post`: `line_px` (thickness), `depth_threshold` / `normal_threshold` (how many
  lines), `wobble_px` / `boil_fps` (how hand-drawn it feels), `grain`.
- `toon`: `shadow_tone`, `mid_tone`, `mid_threshold`, `softness`.
