# DynRes2D — dynamic resolution + spatial upscaling for Godot 4 (v0.1.0)

Modular dynamic-resolution and FSR-style **spatial** upscaling package
for Godot 4 2D games and interfaces. The world renders at a lower
resolution and a shader reconstructs it at display resolution with a
clamped Lanczos-style kernel plus adaptive sharpening. This is not AMD
FSR or DLSS: there is no temporal reconstruction and no ML.

Every module can be enabled/disabled independently. One governor owns
all global-state changes (render scale, MSAA), original values are
restored when a module is disabled, and unsupported modules disable
themselves with a warning instead of failing.

Autor: **Kike Fuentes Álvarez** · Licencia: **MIT** (ver `LICENSE`) ·
Probado en **Godot 4.7** (Compatibility/OpenGL ES 3.0) · Versión **0.1.0**

## Módulos

| Módulo | Qué hace | Por defecto en presets |
|---|---|---|
| `dynamic_resolution` | Resolución dinámica automática (FPS objetivo, cooldown, histéresis) | Activado en `tv_low`/`pc_balanced` |
| `upscaler` | Pase espacial: bilineal / bicúbico Lanczos con clamp / bicúbico + realce adaptativo / nearest | Activado |
| `msaa_governor` | Liga el MSAA del viewport a la escala | Activado en `tv_low`; inerte en Compatibility/OpenGL3 (sin soporte de MSAA 2D ahí) |
| `post_fx_gates` | Muestra/oculta pases registrados según la escala | Desactivado |
| `hud_protection` | HUD a resolución nativa | Stub no disponible (la separación la da la arquitectura SubViewport) |
| `temporal_static` | Acumulación temporal para zonas estáticas | Stub experimental desactivado |
| `telemetry` | Overlay de fps/ms/escala | Activado |

Proveedores de escala: `SUBVIEWPORT` (camino real de reconstrucción:
el mundo vive en un `SubViewport` a baja resolución y el shader lo
reconstruye a resolución de pantalla), `WINDOW` (`content_scale_factor`;
pase de realce sobre la imagen ya escalada por el motor) y
`HOST_CALLBACK` (solo propone escalas; el juego las aplica con su
propio sistema de calidad — modo de integración sin conflictos).

## Instalación

1. Copia la carpeta `addons/dynres2d/` en la carpeta `addons/` de tu
   proyecto Godot 4 (o descomprime `dynres2d-v0.1.0.zip` en la raíz
   del proyecto).
2. Añade un nodo `DynResRoot` a tu escena y configúralo desde GDScript.
   No requiere activar ningún plugin de editor.

## Ejemplo mínimo

```gdscript
var root := DynResRoot.new()
var cfg := DynResConfig.tv_low()
cfg.provider = DynResConfig.Provider.SUBVIEWPORT
root.config = cfg
add_child(root)

# Con el proveedor SubViewport, tu mundo va dentro de este viewport:
var world_viewport := root.get_world_viewport()
world_viewport.add_child(mi_mundo)

root.set_manual_scale(0.7)
root.set_module_enabled("upscaler", true)
(root.get_module("upscaler") as DynResSpatialUpscaler).set_kernel(2)
```

Presets disponibles: `DynResConfig.tv_low()`, `DynResConfig.pc_balanced()`
y `DynResConfig.pixel_art()`.

## Limitaciones honestas

- La resolución dinámica solo acelera escenas limitadas por fill-rate
  (GPU); no reduce llamadas de dibujo ni coste de CPU.
- El shader de escalado trabaja a la resolución de salida: a 4K su
  coste puede comerse parte del ahorro en GPUs débiles.
- A escala 1,0 el kernel solo realza; no inventa detalle por encima
  del nativo.
- `hud_protection` y `temporal_static` son stubs no disponibles en
  esta versión; el gobernador MSAA es inerte en Compatibility/OpenGL3.
- Probado únicamente en Godot 4.7 (Compatibility) en el banco de
  pruebas `fsr2d-demo/` y en una comparativa temporal sobre Pulso Neón.
