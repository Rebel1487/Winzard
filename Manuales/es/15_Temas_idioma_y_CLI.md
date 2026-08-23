# 15 · Temas, idioma, guías y línea de comandos

## Temas
Tres temas completos: **Oscuro**, **Claro** y **Azul (Chris Titus)**. Se cambian desde el desplegable superior de la barra lateral (o desde el Resumen) y se aplican al reiniciar la app. El ajuste se guarda en `wpi_settings.json`.

## Idioma
Winzard es **bilingüe completo**: español e inglés, a la par en cada texto, tooltip y mensaje. Cambia el idioma en el desplegable de la barra lateral; el ajuste se guarda y la interfaz se recarga en el idioma elegido al relanzar.

## Guías (mini-tutoriales)
El panel **Guías** trae mini-tutoriales paso a paso de apps que lo necesitan (emuladores como RetroArch, PCSX2, RPCS3, Dolphin…): BIOS, cores, mandos. El catálogo señala qué apps tienen guía. Puedes añadir las tuyas con `guias.json`.

## Ajustes que se recuerdan
`wpi_settings.json` (junto al WPI) guarda tema, idioma, tu lista de pausa del Gaming, juegos asociados, silencio de notificaciones y la última selección. Bórralo si quieres empezar de cero.

## Línea de comandos (CLI)
Winzard también funciona sin interfaz, para automatizar:
| Parámetro | Qué hace |
|---|---|
| `-Tweaks` | Aplica tweaks desde consola. |
| `-Debloat` | Ejecuta el debloat desde consola. |
| `-Preset ruta.txt` | Instala una lista de apps (un ID de winget por línea). |
| `-Update all\|recommended` | Actualiza apps desde consola. |
| `-Profile ruta.json` | Aplica un perfil maestro completo (apps+tweaks+debloat+update). |
| `-WhatIf` | **Te enseña el plan y no toca nada.** Es el mecanismo estándar de PowerShell. Empieza siempre por aquí. |
| `-Confirm` | Pregunta antes de cada paso que cambia algo. |
| `-DryRun` | Lo mismo que `-WhatIf`. Se mantiene por compatibilidad con guiones antiguos; en los nuevos usa `-WhatIf`. |
| `-FirstBoot` | Modo primer arranque de un equipo recién instalado: además de lo que le pidas, quita OneDrive, desactiva autoarranques, crea un punto de restauración, escribe un informe y **reinicia** al terminar. Necesita que le des algo que hacer (`-Preset`, `-Tweaks`…): a solas abre la ventana. |
| `-NoReboot` | Evita el reinicio final de `-FirstBoot`. Sin `-FirstBoot` no hace nada. |
| `-BuildIsoKit` | Genera el kit de la ISO sin abrir la ventana. Sale **neutro** (sin tweaks ni debloat) salvo que añadas `-IsoTweaksAll` y/o `-IsoDebloatAll`. |
| `-IsoPath ruta.iso` | La ISO original de Windows que se usa como base. No se modifica. |
| `-IsoOutDir carpeta` | Dónde se deja el kit y la ISO final. Necesita varios GB libres. |
| `-IsoName nombre.iso` | Cómo se llamará la ISO resultante. Por defecto `WPI_Custom.iso`. |
| `-EmitAutounattend` | Regenera el `autounattend.xml` de un kit a partir de su `kit-config.json`. Lo usa el propio motor del kit al construir, para que **editar `kit-config.json` llegue de verdad a la imagen**. Necesita `-IsoKitDir`. |
| `-IsoKitDir carpeta` | La carpeta del kit (la que tiene `kit-config.json`) sobre la que actúa `-EmitAutounattend`. |
| `-IsoLocale xx-XX` | Idioma que llevará la imagen creada con `-BuildIsoKit` (por ejemplo `en-US`). Por defecto `es-ES`. **Sin esto, el kit sin ventana salía siempre en español.** |
| `-ExportCatalog` | Exporta el catálogo de tweaks a `logs\` (Markdown + JSON). Solo lectura. |
| `-SelfTestGui` | Autotest de la interfaz (para verificación). No aplica nada. |

Ejemplo: `powershell -File WPI_Moderno.ps1 -Profile mi_perfil.json -WhatIf`

> **La lista completa, explicada uno a uno y en los dos idiomas**, la tienes en el propio programa:
> `Get-Help .\WPI_Moderno.ps1 -Full`

> ✅ **Los modos especiales ya no se pueden mezclar con los parámetros que aplican cambios.** Si juntas `-SelfTestGui`, `-ExportCatalog`, `-BuildIsoKit` o `-EmitAutounattend` con `-Preset`, `-Tweaks`, `-Debloat`, `-Update` o `-Profile`, el programa **rechaza la orden, no hace nada y sale con error**. Antes se aplicaban los cambios y el modo especial se descartaba en silencio: `-SelfTestGui -Debloat all` quitaba el bloatware de verdad y terminaba diciendo que todo había ido bien. Corregido en la v1.4.0.

> ⚠️ **`-Confirm` no cubre todo lo que cubre `-WhatIf`.** Pregunta por los tweaks, el debloat, las apps y el perfil, pero hay cinco efectos de `-FirstBoot` que hoy **no** pregunta: quitar OneDrive, escrituras en el registro del usuario, el punto de restauración, los accesos directos del Escritorio y una tarea programada. Con `-WhatIf` sí están todos cubiertos.

Detalles finos para automatizar: la consola desatendida **respeta el idioma guardado** en `wpi_settings.json` (mensajes en ES o EN), y al terminar **no se queda esperando un Enter** si la lanzas desde un script (solo pide Enter en consola interactiva).

## Ejemplos prácticos (automatización)
- **"Ver qué haría mi perfil sin tocar nada"**: `powershell -File WPI_Moderno.ps1 -Profile mi_perfil.json -DryRun` → plan completo con el banner MODO DRY-RUN, cero cambios.
- **"Instalar mi lista de apps en un PC nuevo, sin ventanas"**: `powershell -File WPI_Moderno.ps1 -Preset mis_apps.txt -NoReboot` (elevado). Con barra de progreso, anticuelgues y resumen honesto.
- **"Generar el kit de la ISO desde un script"**: `powershell -File WPI_Moderno.ps1 -BuildIsoKit -IsoPath "D:\isos\Win11.iso" -IsoOutDir "D:\salida"` — añade `-IsoTweaksAll -IsoDebloatAll` si quieres el paquete completo.
- **"Actualizar los equipos de casa cada domingo"**: tarea programada que lance `-Update recommended`; la consola respeta tu idioma y no se queda esperando Enter.

## Otras piezas
- **Autoelevación**: Winzard pide permisos de administrador al arrancar (los necesita para aplicar ajustes del sistema); es su mecanismo estándar.
- **Instancia única**: si ya hay un Winzard abierto, el segundo te lo dice y no duplica.
