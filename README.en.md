# DynRes2D — Dynamic resolution and spatial upscaling for Godot 4

![Godot 4](https://img.shields.io/badge/Godot-4.x-478CBF)
![Version](https://img.shields.io/badge/version-0.1.0-00cfff)
![License: MIT](https://img.shields.io/badge/license-MIT-green)
![GDScript](https://img.shields.io/badge/GDScript-API-478CBF)

> **Modular dynamic resolution and FSR-style spatial upscaling for Godot 4 2D games.**

[Versión en español](README.md)

<p align="center">
  <img src="docs/assets/cover-630x500.png" width="630" alt="DynRes2D: cyan, pink and amber neon frames on a dark background">
</p>

**DynRes2D** is a modular package for Godot 4 that renders the scene at a
lower resolution and reconstructs it for display with an FSR-style spatial
shader (no AI, no temporal reconstruction). Every module —dynamic
resolution, upscaler, MSAA governor, telemetry…— can be enabled or disabled
independently, and a single governor arbitrates all global-state changes so
the plugin never fights the host game's code.

> 📄 **Project page:** <https://mrborcho.github.io/dynres2d/>

Author: **Kike Fuentes Álvarez** · License: **MIT** (see [`LICENSE`](LICENSE)) ·
Tested on **Godot 4.7** (Compatibility/OpenGL ES 3.0) · Version **0.1.0**

## Installation

1. Copy the `addons/dynres2d/` folder into the `addons/` folder of your
   Godot 4 project (or unzip `dynres2d-v0.1.0.zip` into your project root).
2. Add a `DynResRoot` node to your scene and configure it from GDScript.
   No editor plugin activation is required.

## Minimal example

```gdscript
var root := DynResRoot.new()
var cfg := DynResConfig.tv_low()
cfg.provider = DynResConfig.Provider.SUBVIEWPORT
root.config = cfg
add_child(root)

# With the SUBVIEWPORT provider, your world goes inside this viewport:
var world_viewport := root.get_world_viewport()
world_viewport.add_child(my_world)

root.set_manual_scale(0.7)
root.set_module_enabled("upscaler", true)
(root.get_module("upscaler") as DynResSpatialUpscaler).set_kernel(2)
```

Presets: `DynResConfig.tv_low()`, `DynResConfig.pc_balanced()`, and
`DynResConfig.pixel_art()`.

## Providers and modules

| Provider | What it does |
|---|---|
| `SUBVIEWPORT` | The world renders inside a low-resolution `SubViewport`; the upscaler reconstructs it fullscreen. The true reconstruction path, used by the demo. |
| `WINDOW` | Sets `content_scale_factor`; the upscaler acts as a sharpening pass over the engine-upscaled image. |
| `HOST_CALLBACK` | Only proposes scales; the game applies them with its own quality system (the zero-conflict integration mode). |

| Module | Status |
|---|---|
| `dynamic_resolution` | Automatic scale governor (target FPS, cooldown, hysteresis). |
| `upscaler` | Spatial pass: bilinear / clamped Lanczos bicubic / bicubic + adaptive sharpening / nearest. |
| `msaa_governor` | Ties viewport MSAA to the scale; inert on Compatibility/OpenGL3 (no 2D MSAA there). |
| `post_fx_gates` | Shows/hides registered passes by scale tier. |
| `telemetry` | FPS / frame-ms / scale overlay. |
| `hud_protection` / `temporal_static` | Unavailable stubs in this version (see limitations). |

## Relationship with SSAS-2D: how they complement each other and where the limits are

DynRes2D does not replace **SSAS-2D** (the other plugin created by Kike Fuentes Álvarez:
smoothing profiles, analytic SDF anti-aliasing, and real-pixel neon); it
operates at a different layer of the pipeline and has no code dependency on it:

```text
World with SSAS-2D materials (SDF/neon, in internal pixels)
  → low-resolution SubViewport (DynRes2D)
  → spatial upscaler at display resolution (DynRes2D)
  → [optional] a single final smoothing/sharpening pass
  → Screen
```

- **SSAS-2D works on the content:** SDF rectangles with AA and neon
  outlines computed in real pixels, plus its per-profile MSAA policy.
- **DynRes2D works on the frame:** at what resolution the world renders
  and how it is reconstructed for display.
- **One owner per concern:** DynRes2D (or the host via `HOST_CALLBACK`)
  owns the scale; a single system owns MSAA — in Pulso Neón that is
  SSAS-2D through its adaptive quality, so DynRes2D's MSAA governor stays
  off — and of the two fullscreen sharpening passes (SSAS-2D's SSAS pass
  and DynRes2D's kernel) only one should run at the end of the chain,
  because together they add cost and double sharpening with ringing.
- **Correct combined order:** reconstruct first (DynRes2D), then, budget
  permitting, one light final pass. The SSAS pass inside a low-resolution
  world smooths before scaling: wasted work.
- **Internal-pixel sizes:** SSAS-2D neon uses `size_px`; inside a scaled
  `SubViewport` it must be computed with the internal resolution, or the
  stroke will multiply when upscaled to the screen.
- **Shared budget (proposed combined tiers, not applied):** native Q0 with
  the SSAS pass and DynRes2D at 1.0 with no upscaler; Q1 with DynRes2D at
  0.85 and the SSAS pass off; Q2 with DynRes2D at 0.70 and a cheap kernel;
  Q3 at 0.55 with no expensive passes. On Compatibility/OpenGL3, 2D MSAA is
  unsupported in both plugins, and neither offers temporal reconstruction:
  that remains both of their frontier.

## Screenshots and motion demo

<p align="center">
  <img src="docs/assets/demo-en-movimiento.gif" width="640" alt="DynRes2D demo in motion at scale 0.55 with the upscaler enabled">
</p>

Real recording of the demo at scale 0.55 (world in the SubViewport,
native-resolution UI outside). Toggling without/with the upscaler:

<p align="center">
  <img src="docs/assets/demo-toggle.gif" width="640" alt="The same demo alternating without and with the upscaler at scale 0.55">
</p>

Enlarged detail, a draggable comparator, and every capture on the
[project page](https://mrborcho.github.io/dynres2d/).

## Quick test in Pulso Neón

DynRes2D was applied to a **temporary copy** of Pulso Neón (the original
game was not modified) at equal internal pixel counts, at 720p, 1080p, and 4K:

<p align="center">
  <img src="docs/assets/contacto-pulso-fsr2d.png" width="980" alt="Comparison in Pulso Neón: original Q2, DynRes2D at scale 0.70 and original native Q0">
</p>

- At the same internal scale (0.70), DynRes2D leaves tiles, icons, and HUD
  text more defined than the engine's scaling, approaching native Q0.
- The tile-crop gradient rises ≈14% versus the original Q2 at both 1080p
  and 4K, even above native (the sharpening adds local contrast).
- It does not match Q0: native also enables the SSAS pass, MSAA, and the
  charged-square glow of that tier.
- Real-hardware performance was not measured in this test; at 4K the shader
  works on 8.3 Mpx and its cost may eat the savings on weak TVs.

Full captures at 1080p/4K and the full analysis on the
[project page](https://mrborcho.github.io/dynres2d/#pulso-hi).

## Honest limitations

- This is not AMD FSR or DLSS: **spatial** upscaling only — no AI, no
  temporal history, no motion vectors.
- Dynamic resolution only speeds up fill-rate (GPU) bound scenes; it does
  not reduce draw calls or CPU cost.
- The shader works at output resolution: at 4K its cost may eat part of
  the savings on weak GPUs.
- At scale 1.0 the kernel only sharpens; it invents no detail above native.
- `hud_protection` and `temporal_static` are unavailable stubs; the MSAA
  governor is inert on Compatibility/OpenGL3.
- Tested on Godot 4.7 (Compatibility) in the plugin test bench and in the
  temporary Pulso Neón comparison.

## Repository structure

```text
addons/dynres2d/         The plugin: core, modules, providers, shaders, README and LICENSE
docs/                    GitHub Pages site (index.html + assets with captures/GIFs)
icon.png                 Addon icon (Asset Library)
.gitattributes           The Asset Library ZIP only includes addons/
CITATION.cff             Metadata for citing this software from GitHub
dynres2d-v0.1.0.zip      Ready-to-unzip package (also in Releases)
README.md                Spanish version of this README
```

## License

MIT — use, modify, and distribute it, keeping the copyright and license
notice. Copyright © 2026 Kike Fuentes Álvarez. See [`LICENSE`](LICENSE).

## Credits

Created by **Kike Fuentes Álvarez**.
