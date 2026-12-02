# UIDE Parkour XR

Proyecto de ejemplo en **Godot 4.7** para la materia *Simulación y Realidad Virtual* (UIDE Loja, oct 2026 – feb 2027).
Un recorrido 3D por un campus UIDE: entras por la portada, recorres el edificio, subes rampas, saltas entre plataformas, te subes a una plataforma móvil, usas un trampolín y llegas a la terraza para "graduarte". Se juega en el computador y en un **Meta Quest** desde el navegador (WebXR).

**Jugar en línea:** https://richardmijo.github.io/uide-parkour-xr/

## Controles

| Computador | Meta Quest |
|---|---|
| Clic para capturar el mouse, Esc para soltarlo | — |
| WASD o flechas: moverse | Stick izquierdo: moverse |
| Mouse: mirar | Mover la cabeza |
| Espacio: saltar | Botón A o gatillo derecho: saltar |
| Shift: correr | Presionar el stick izquierdo: correr |
| V: cambiar entre 3ª y 1ª persona | — |
| R: volver al último punto de control | Botón B o Y: volver al último punto de control |
| N: reiniciar partida completa | Stick derecho: girar de a 30° |

## Qué muestra de Godot

- **Nodos y escenas reutilizables (instancias):** `credito.tscn`, `plataforma_movil.tscn`, `trampolin.tscn`, `punto_control.tscn` y `arbol.tscn` se colocan muchas veces en `main.tscn`.
- **Personaje y cámara:** avatar 3D articulado en `jugador.tscn` con animación procedural, `SpringArm3D` para tercera persona y cambio a primera persona (`V`).
- **CSG:** el edificio es un bloque al que se le restan el interior, la puerta y las ventanas (`Nivel/Edificio`).
- **Física y capas:** `CharacterBody3D` con *coyote time* y *jump buffer*, `AnimatableBody3D` para la plataforma móvil, `Area3D` en capa dedicada para monedas, trampolín, puntos de control y meta.
- **Señales:** las monedas avisan con `recogido`, la meta con `alcanzada`, el jugador avisa saltos/caídas y `main.gd` coordina el HUD y los sonidos.
- **Audio procedural:** `sonidos.gd` sintetiza efectos `AudioStreamWAV` en memoria con audio espacial 3D (`AudioStreamPlayer3D`).
- **Tweens:** la plataforma móvil, el rebote del trampolín y la animación al tomar una moneda.
- **Partículas:** confeti al llegar a la meta (`CPUParticles3D`).
- **@export:** cambia en el Inspector la velocidad, el salto, la fuerza del trampolín o el recorrido de la plataforma.
- **XR:** `XROrigin3D`, `XRCamera3D` y `XRController3D` con manos visibles, reloj en la muñeca y entrada a VR o realidad mixta por WebXR.
- **Rendimiento:** la esquina superior izquierda muestra el tiempo por cuadro (ms) y los fps.

## Estructura

```
escenas/   main.tscn (nivel completo) y las escenas reutilizables
scripts/   un script por escena, comentado en español
docs/      exportación web lista para GitHub Pages (no se edita a mano)
prueba/    pruebas automáticas de recorrido (no se exportan)
```

## Abrir y modificar

1. Abre Godot 4.7 → **Importar** → elige `project.godot`.
2. **F5** ejecuta el juego en el computador. Los botones de VR solo aparecen en la versión web.
3. Para cambiar el nivel, abre `escenas/main.tscn` y mueve rampas o plataformas en la vista 3D (todo lo de `Nivel` tiene colisión).

## Publicar en GitHub Pages

1. En Godot: **Editor → Gestionar plantillas de exportación → Descargar e instalar** (solo la primera vez).
2. **Proyecto → Exportar → Web → Exportar proyecto** con la ruta `docs/index.html`. Ya está configurado sin hilos (*Thread Support* desactivado), como lo necesita GitHub Pages.
3. `git add . && git commit -m "Nueva versión" && git push`
4. En GitHub: **Settings → Pages → Deploy from a branch → main → /docs → Save**.
5. En el Quest, abre la dirección en el navegador y pulsa **ENTRAR A VR** o **REALIDAD MIXTA** (Quest 3).
