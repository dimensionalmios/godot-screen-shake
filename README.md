# Screen Shake (free) - Godot 4

![Screen Shake demo](media/promo.gif)

Screen shake for Godot 4 with nine kinds of motion: one node, one line to call it.
Made by Dimension Almios, MIT licence.

- **Every hit is readable**: each call starts with a clear jolt (a spring impulse),
  then shakes with smooth noise that fades out. Light hits stay light but visible,
  big ones stack up.
- **Nine kinds of motion**: all around, left and right, up and down, along a
  direction, twist, recoil, zoom punch, a steady rumble and a slow nausea sway, plus
  ready-made presets.
- **Keeps your camera working**: it only adds and removes its own offset, rotation and
  zoom, so a camera that follows the player keeps its own settings.
- **Slow motion and freeze frames do not slow it**, and it stays in step when you
  record with Movie Maker.
- **Camera2D and Camera3D**.
- **Accessibility**: one `intensity` value (0 turns shaking off) for your options menu.

## Install
Copy the `addons/almios_screen_shake` folder into your project. No plugin to enable:
the `ScreenShake` node appears in the Add Node dialog.

## Use
Add a **ScreenShake** node as a child of your Camera2D (or Camera3D), then:
```gdscript
var s = $Camera2D/ScreenShake
s.shake(0.3)                        # a light hit, all around (0 to 1, calls add up)
s.shake_horizontal(0.6)             # left and right only
s.shake_vertical(0.6)               # up and down only
s.shake_along(0.6, hit_direction)   # mostly along a blow or a blast
s.shake_rotation(0.7)               # a twist, no sliding (Camera2D: ignore_rotation off)
s.kick(Vector2.DOWN, 0.7)           # a recoil that springs back with a bounce
s.zoom_punch(0.6)                   # a quick zoom in and back (negative: out)
s.rumble(0.4, 2.0)                  # a steady rumble for 2 s (-1: until stop_rumble())
s.sway(0.8, 4.0)                    # slow nausea, dizziness, a ship (-1: until stop_sway())
s.preset("explosion")               # ready-made combinations, see below
s.stop()                            # everything stops at once
```

## Presets
`preset(name, scale := 1.0, direction := Vector2.ZERO)`:

| Name | What it does |
|---|---|
| `light_hit` | A small all-around jolt. |
| `heavy_hit` | A strong shake with a small zoom in. |
| `explosion` | A strong shake, a twist, a zoom out and a short rumble. |
| `gunshot` | A recoil against `direction`, shaking along it. |
| `landing` | A drop that bounces back, up and down. |
| `earthquake` | Three seconds of rumble with a sideways shake. |
| `engine` | A light rumble until `stop_rumble()`. |
| `dizzy` | Four seconds of sway. |
| `seasick` | A strong sway until `stop_sway()`. |
| `impact_zoom` | A zoom punch with a shake. |

The shake keeps going while the game is paused (so it plays during a hitstop): set the
node's Process Mode to Pausable if your pause menu should stop it.

## Settings
| Setting | Default | What it does |
|---|---|---|
| `intensity` | 1.0 | Scales every motion. 0 turns shaking off (accessibility option). |
| `max_offset` | (30, 26) | Offset at full strength for a Camera2D, in pixels. |
| `max_offset_3d` | (0.3, 0.26) | Offset at full strength for a Camera3D, in metres. |
| `max_roll` | 0.03 | Rotation that comes with the other shakes, in radians. |
| `max_twist` | 0.1 | Rotation of `shake_rotation()` at full strength, in radians. |
| `frequency` | 22 | How fast the camera moves while shaking. |
| `decay` | 1.2 | Strength lost per second (a full shake lasts about 0.8 s). |
| `response` | 1.3 | 1 linear, 2 squared: how much softer small hits are than big ones. |
| `jolt` | 1.7 | Size of the first jolt of each hit (0 = noise only). |
| `spring_stiffness`, `spring_damping` | 320, 13 | How the jolts, recoils and zooms spring back. |

`is_shaking()` tells whether anything still moves the camera. The older `trauma`
property still works (setting it shakes both axes).

Keep your interface on a **CanvasLayer**: the camera moves the world, the interface
stays still.

## Demo
Open this folder as a project in Godot 4.3 or later and press F5. Each kind of shake has
its own key, and the exact call is shown on screen. P plays them all in turn.

## Want more?
This shake is one piece of the **Game Feel Kit**: hitstop, camera kick, slow motion,
hit flash, squash and stretch, sparks, impact frames and damage numbers, all in one
line (`Juice.hit(enemy, dir, "heavy")`).
https://dimensionalmios.itch.io/almios-game-feel-kit

All 15 paid Godot 4 packs (Game Feel Kit included) in one purchase, for 29.99 USD
instead of 112.85 at their regular prices: https://dimensionalmios.itch.io/almios-complete-collection

More free and paid effects for Godot 4: https://dimensionalmios.itch.io

How-to guides (screen shake from scratch, hitstop, squash and stretch, damage numbers,
dash afterimages, a Verlet rope) and the documentation of every pack:
https://dimensionalmios.github.io

## Compatibility
Godot 4.3 and newer (tested on 4.3 and 4.7). Forward+, Mobile and Compatibility
renderers, desktop and web.

## Demo and more
The `demo` folder of this repository is a playable scene (open `project.godot`). It also runs in the browser on the [itch.io page](https://dimensionalmios.itch.io/almios-free-screen-shake), along with the other Dimension Almios packs for Godot 4.
