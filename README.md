# Sprout

Plataformas 3D de alta velocidad protagonizado por **Sprout**, una rana aviadora. Hecho en **Godot 4.7** por **Froghop Games**.

## Descargar y jugar

Descarga `Sprout.exe` desde la sección [Releases](../../releases) y ejecútalo: es un único archivo portable para Windows de 64 bits, no necesita instalación. Las partidas y ajustes se guardan en `%APPDATA%\Godot\app_userdata\Sprout`.

## Contenido

- **Pradera Brote**: zona principal de unos 2,7 km con atajos, muros para correr, paredes de escalada, flores de jalón, hongos resorte, aceleradores, troncos rodantes, zarzas y balsas móviles. 17 puntos de control.
- **Tutorial**: zona de práctica de las habilidades.

## Controles

| Acción | Teclado y ratón | Mando |
|---|---|---|
| Moverse | WASD / flechas | Stick izquierdo |
| Saltar | Espacio | A |
| Pisotón | C / Ctrl | B |
| Lengua (jalón) | E / clic derecho | X |
| Pausa | Esc / P | Start |

## Abrir el proyecto

1. Instala [Godot 4.7.2](https://godotengine.org/download) (versión estándar, no .NET).
2. Abre `project.godot` desde el gestor de proyectos.
3. La escena principal es `splash.tscn`; el nivel está en `niveles/pradera/pradera.tscn`.

`herramientas/generar_pradera.gd` regenera la pradera de forma procedural. Se ejecuta sin `--headless` (necesita el renderizador) y no se incluye en la exportación.

## Exportar

El preset **Windows Desktop** de `export_presets.cfg` genera `../Sprout_Portable/Sprout.exe` con el PCK incrustado. Requiere las plantillas de exportación de Godot 4.7.2.

---

© 2026 Froghop Games. Todos los derechos reservados.