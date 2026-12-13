# DynRes2D — Resolución dinámica y escalado espacial para Godot 4

![Godot 4](https://img.shields.io/badge/Godot-4.x-478CBF)
![Version](https://img.shields.io/badge/version-0.1.0-00cfff)
![License: MIT](https://img.shields.io/badge/license-MIT-green)
![GDScript](https://img.shields.io/badge/GDScript-API-478CBF)

> **Modular dynamic resolution and FSR-style spatial upscaling for Godot 4 2D games.**

[English version](README.en.md)

<p align="center">
  <img src="docs/assets/cover-630x500.png" width="630" alt="DynRes2D: marcos neón cian, rosa y ámbar sobre fondo oscuro">
</p>

**DynRes2D** es un paquete modular para Godot 4 que renderiza la escena a
menor resolución y la reconstruye al mostrarla con un shader espacial tipo
FSR (sin IA ni reconstrucción temporal). Cada módulo —resolución dinámica,
upscaler, gobernador MSAA, telemetría…— se puede activar o desactivar por
separado, y un único gobernador arbitra todos los cambios de estado global
para no pelearse con el código del juego anfitrión.

> 📄 **Página del proyecto:** <https://mrborcho.github.io/dynres2d/>

Autor: **Kike Fuentes Álvarez** · Licencia: **MIT** (ver [`LICENSE`](LICENSE)) ·
Probado en **Godot 4.7** (Compatibility/OpenGL ES 3.0) · Versión **0.1.0**

## Instalación

1. Copia la carpeta `addons/dynres2d/` en la carpeta `addons/` de tu
   proyecto Godot 4 (o descomprime `dynres2d-v0.1.0.zip` en la raíz del proyecto).
2. Añade un nodo `DynResRoot` a tu escena y configúralo desde GDScript.
   No requiere activar ningún plugin de editor.

## Ejemplo mínimo

```gdscript
var root := DynResRoot.new()
var cfg := DynResConfig.tv_low()
cfg.provider = DynResConfig.Provider.SUBVIEWPORT
root.config = cfg
add_child(root)

# Con el proveedor SUBVIEWPORT, tu mundo va dentro de este viewport:
var world_viewport := root.get_world_viewport()
world_viewport.add_child(mi_mundo)

root.set_manual_scale(0.7)
root.set_module_enabled("upscaler", true)
(root.get_module("upscaler") as DynResSpatialUpscaler).set_kernel(2)
```

Presets: `DynResConfig.tv_low()`, `DynResConfig.pc_balanced()` y
`DynResConfig.pixel_art()`.

## Proveedores y módulos

| Proveedor | Qué hace |
|---|---|
| `SUBVIEWPORT` | El mundo renderiza dentro de un `SubViewport` a baja resolución; el upscaler lo reconstruye a pantalla completa. Es la ruta de reconstrucción verdadera y la que usa la demo. |
| `WINDOW` | Ajusta `content_scale_factor`; el upscaler actúa como pase de realce sobre la imagen ya escalada por el motor. |
| `HOST_CALLBACK` | Solo propone escalas; el juego las aplica con su propio sistema de calidad (integración sin conflictos). |

| Módulo | Estado |
|---|---|
| `dynamic_resolution` | Gobernador automático de escala (FPS objetivo, cooldown, histéresis). |
| `upscaler` | Pase espacial: bilineal / bicúbico Lanczos con clamp / bicúbico + realce adaptativo / nearest. |
| `msaa_governor` | Liga el MSAA del viewport a la escala; inerte en Compatibility/OpenGL3 (sin MSAA 2D ahí). |
| `post_fx_gates` | Muestra/oculta pases registrados según la escala. |
| `telemetry` | Overlay de fps, ms, escala y estado. |
| `hud_protection` / `temporal_static` | Stubs no disponibles en esta versión (ver limitaciones). |

## Relación con SSAS-2D: cómo se complementan y dónde están los límites

DynRes2D no sustituye a **SSAS-2D** (el otro plugin creado por Kike Fuentes Álvarez:
perfiles de suavizado, AA analítico SDF y neón en píxeles reales); opera en
otra capa del pipeline y no depende de él por código:

```text
Mundo con materiales SSAS-2D (SDF/neón, en píxeles internos)
  → SubViewport a baja resolución (DynRes2D)
  → Upscaler espacial a resolución de pantalla (DynRes2D)
  → [opcional] un único pase final de suavizado/realce
  → Pantalla
```

- **SSAS-2D trabaja en el contenido:** rectángulos SDF con AA y contornos
  neón calculados en píxeles reales, más su política de MSAA por perfil.
- **DynRes2D trabaja en el frame:** a qué resolución se renderiza el mundo
  y cómo se reconstruye al mostrarlo.
- **Un solo dueño por cosa:** la escala la gobierna DynRes2D (o el host vía
  `HOST_CALLBACK`); el MSAA lo gobierna un solo sistema —en Pulso Neón es
  SSAS-2D a través de su calidad adaptativa, así que el gobernador MSAA de
  DynRes2D va desactivado—; y de los dos pases de realce a pantalla completa
  (el SSAS de SSAS-2D y el kernel de DynRes2D) solo uno debe ir al final de
  la cadena, porque juntos suman coste y doble realce con anillos.
- **Orden correcto si se combinan:** primero reconstruir (DynRes2D) y solo
  después, si hay presupuesto, un pase final ligero. El pase SSAS dentro de
  un mundo a baja resolución suaviza antes de escalar: desperdicia trabajo.
- **Tamaños en píxeles internos:** el neón de SSAS-2D usa `size_px`; dentro
  de un `SubViewport` escalado debe calcularse con la resolución interna,
  o el trazo se multiplicará al escalar a pantalla.
- **Presupuesto compartido (propuesta de tiers combinados, no aplicada):**
  Q0 nativo con pase SSAS y DynRes2D en 1,0 sin upscaler; Q1 con DynRes2D a
  0,85 y pase SSAS apagado; Q2 con DynRes2D a 0,70 y kernel barato; Q3 a
  0,55 sin pases caros. En Compatibility/OpenGL3 el MSAA 2D no está
  soportado en ninguno de los dos plugins, y ninguno de los dos ofrece
  reconstrucción temporal: esa sigue siendo la frontera de ambos.

## Capturas y demo en movimiento

<p align="center">
  <img src="docs/assets/demo-en-movimiento.gif" width="640" alt="Demo de DynRes2D en movimiento a escala 0,55 con el upscaler activado">
</p>

Grabación real de la demo a escala 0,55 (mundo en el SubViewport, interfaz
nativa fuera). Alternancia sin/con upscaler:

<p align="center">
  <img src="docs/assets/demo-toggle.gif" width="640" alt="La misma demo alternando sin y con upscaler a escala 0,55">
</p>

Detalle ampliado, comparador arrastrable y todas las capturas en la
[página del proyecto](https://mrborcho.github.io/dynres2d/).

## Prueba rápida en Pulso Neón

Se aplicó DynRes2D a una **copia temporal** de Pulso Neón (el juego original
no se ha modificado) en igualdad de píxeles internos, a 720p, 1080p y 4K:

<p align="center">
  <img src="docs/assets/contacto-pulso-fsr2d.png" width="980" alt="Comparativa en Pulso Neón: original Q2, DynRes2D a escala 0,70 y original Q0 nativo">
</p>

- A igual escala interna (0,70), DynRes2D deja fichas, iconos y textos del
  HUD más definidos que el escalado del motor, acercándose al Q0 nativo.
- El gradiente medio del recorte de fichas sube ≈14% frente al Q2 original
  en 1080p y en 4K, incluso por encima del nativo (el realce añade contraste).
- No iguala a Q0: el nativo suma además pase SSAS, MSAA y el brillo de
  cuadrados cargados propios de ese tier.
- El rendimiento en hardware real quedó sin medir en esta prueba; a 4K el
  shader trabaja sobre 8,3 Mpx y su coste puede comerse el ahorro en TVs flojas.

Detalle, capturas completas 1080p/4K y lectura completa en la
[página del proyecto](https://mrborcho.github.io/dynres2d/#pulso-hi).

## Limitaciones honestas

- No es AMD FSR ni DLSS: escalado **espacial** únicamente; sin IA, sin
  historia temporal y sin vectores de movimiento.
- La resolución dinámica solo acelera escenas limitadas por fill-rate
  (GPU); no reduce llamadas de dibujo ni coste de CPU.
- El shader trabaja a la resolución de salida: a 4K su coste puede
  comerse parte del ahorro en GPUs débiles.
- A escala 1,0 el kernel solo realza; no inventa detalle por encima del nativo.
- `hud_protection` y `temporal_static` son stubs no disponibles; el
  gobernador MSAA es inerte en Compatibility/OpenGL3.
- Probado en Godot 4.7 (Compatibility) en el banco de pruebas del plugin
  y en la comparativa temporal sobre Pulso Neón.

## Estructura del repositorio

```text
addons/dynres2d/         El plugin: core, módulos, proveedores, shaders, README y LICENSE
docs/                    Página GitHub Pages (index.html + assets con capturas/GIF)
icon.png                 Icono del addon (Asset Library)
.gitattributes           El ZIP de la Asset Library solo incluye addons/
CITATION.cff             Metadatos para citar el software desde GitHub
dynres2d-v0.1.0.zip      Paquete listo para descomprimir en un proyecto (también en Releases)
README.en.md             Versión completa en inglés de este README
```

## Licencia

MIT — úsalo, modifícalo y distribúyelo, conservando el aviso de copyright y
licencia. Copyright © 2026 Kike Fuentes Álvarez. Ver [`LICENSE`](LICENSE).

## Créditos

Creado por **Kike Fuentes Álvarez**.
