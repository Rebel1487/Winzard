<div align="center">

# 🧙 Winzard

### El centro de mando todo-en-uno para post-instalación, mantenimiento y personalización de Windows 10/11

**Instala apps con winget · Optimiza y limpia Windows · Repara el sistema por fases · Crea tu propia ISO personalizada**

[![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6?logo=windows&logoColor=white)](#requisitos)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white)](#requisitos)
[![winget](https://img.shields.io/badge/winget-App%20Installer-2D7D9A)](#-instalar-programas-con-winget)
[![Licencia](https://img.shields.io/badge/Licencia-MIT-green.svg)](LICENSE)
[![Idiomas](https://img.shields.io/badge/Idiomas-ES%20%7C%20EN-orange)](#-dos-idiomas-y-tres-temas)
[![PRs welcome](https://img.shields.io/badge/PRs-bienvenidos-brightgreen.svg)](CONTRIBUTING.md)

**🌐 Idiomas:** **Español (estás aquí)** · [English](README.md)

</div>

> **Creado y mantenido por [Rebel1487](https://github.com/Rebel1487)**
> Proyecto original: <https://github.com/Rebel1487/Winzard> · Primera publicación: julio de 2026
>
> Winzard es software libre. Su uso, copia y modificación están permitidos conforme a la licencia.
> **La atribución al autor original es obligatoria** y no puede eliminarse.
> El nombre "Winzard" es una marca del autor y **no** se concede con la licencia de software — ver [TRADEMARK.md](TRADEMARK.md).

<p align="center">
  <img src="docs/img/wpi-hero.png" alt="Winzard — vista principal" width="860">
</p>

<p align="center">
  <b>🛒 +360 apps</b> &nbsp;·&nbsp; <b>⚙️ 40+ tweaks</b> &nbsp;·&nbsp; <b>🧹 Debloat</b> &nbsp;·&nbsp; <b>🚑 Reparación a fondo</b> &nbsp;·&nbsp; <b>💿 ISO a medida</b> &nbsp;·&nbsp; <b>🌍 ES / EN</b>
</p>

---

> **TL;DR** — Winzard es una sola aplicación con interfaz gráfica que te deja **montar tu Windows ideal** en minutos: instala cientos de programas legales con winget, aplica ajustes de privacidad y rendimiento, quita el bloatware, repara el sistema con una suite profesional autónoma y, lo más potente, **fabrica una ISO de Windows personalizada** con tus apps, tus tweaks y el bloatware ya quitado. Todo en español o inglés, con tres temas visuales.

---

> ### 🆕 Novedades de la 1.4.3 — **el asistente que se bloqueaba a sí mismo**
> Todo el código se auditó bloque por bloque con una segunda IA independiente, con el encargo de **mirar e informar, nada más**. Antes de empezar se tomó una huella SHA-256 de los 269 ficheros y se comparó al terminar: *"no toques nada"* dejó de ser una promesa y pasó a ser un hecho medido. Salió limpia. Informó de 298 hallazgos; **se actuó sobre diecinueve**, el resto se leyó, se valoró y se descartó a propósito.
> - 🔴 **El asistente de ISO no se podía terminar.** El paso de la cuenta vaciaba el nombre a propósito — y la comprobación de ese mismo paso lo rechazaba por vacío. En el modo predeterminado no se llegaba nunca al resumen ni al botón de crear. Sobrevivió a la v1.4.2 porque las ISO se crean con los `.bat`, que no tocan el asistente.
> - 🔴 **Quitar OneDrive podía borrarte los documentos.** `%UserProfile%\OneDrive` es tu carpeta sincronizada, no restos del instalador, y se borraba recursiva. Y bastaba con que un token *contuviera* `onedrive` para dispararlo: hasta `notonedrive` lo hacía.
> - 🔴 **Tres comprobaciones más que no podían fallar.** Una llevaba seis caracteres de control U+0008 donde debía poner ``, así que no casaba con nada; al arreglarla aparecieron cuatro mensajes sin traducir de verdad. Otra dividía un número por sí mismo. A otra la precedencia de operadores le anulaba la condición. Y el propio arnés daba verde a baterías que reventaban a la mitad.
> - 🔴 **Retirado un parche de seguridad silencioso.** Winzard reescribía los accesos directos de Discord para desactivar su aislamiento de proceso — sin documentarlo en ningún sitio — y en el script diferido lo hacía aunque Discord no fuera la aplicación que se estaba instalando.
> - 🟠 Escribir `[` en el buscador lanzaba una excepción; seis sitios de Ajustes refrescaban el contador equivocado; cargar un perfil desmarcaba lo que acababa de marcar; el plan de energía acumulaba duplicados para siempre; el aviso de que la ISO borra el disco salía en castellano incluso en kits ingleses.
> - 🔴 **Una carpeta con `ñ` rompía la creación de la ISO.** `kit-config.json` se escribe en UTF-8 y se leía sin decirlo, así que PowerShell 5.1 usaba la página ANSI y partía cada acento en dos: el motor decía *"No se encuentra la ISO origen"* sobre un fichero que estaba justo ahí. Arreglado aquí y en otras nueve lecturas de JSON.
> - 🔴 **Guardar un perfil de Tweaks no guardaba tu selección** — guardaba lo que el detector decía que ya estaba aplicado, así que un perfil de cosas sin aplicar se cargaba como si estuviera vacío.
> - 🔵 **La versión en pantalla ya coincide con la release.** Ponía `v7.4` mientras GitHub decía `v1.4.2`. Y *"reparación en 17 fases"* — que sonaba inventado — pasa a ser **reparación profunda** allí donde era un argumento de venta.
> - ✅ **58 baterías de prueba** (51 antes), **32 comprobaciones**, 64 ficheros analizados bajo PowerShell 5.1 sin un solo error de sintaxis.
>
> Detalle completo en las [notas de la versión](RELEASE_NOTES_v1.4.3_ES.md).  ·  Anterior: [1.4.2](RELEASE_NOTES_v1.4.2_ES.md)

> ### 🆕 Novedades de la 1.4.2 — **la función que no se había ejecutado nunca**
> La v1.4.0 anunció un aviso de confirmación en el primer arranque — treinta segundos, ENTER para empezar ya, ESC para saltarlo. Está en el README, en las notas de aquella versión y en tres manuales, en los dos idiomas. **No se había mostrado nunca. En ninguna versión. A nadie.** Aquí no hay ninguna función nueva: casi todo lo de abajo estaba escrito, traducido, documentado y publicado — y no llegaba a la pantalla.
> - 🔴 **El traductor no existía mientras corría el primer arranque.** `Tr` estaba definido 4.500 líneas *después* del código que lo llamaba, y PowerShell resuelve las funciones al ejecutar la llamada. Cada ajuste sacaba un bloque rojo de seis líneas en vez de su nombre. En la ventana funcionaba: el fallo vivía solo en el camino que nadie mira.
> - 🔴 **Windows le negaba el primer plano a todo el mundo.** Con el menú Inicio abierto en el primer escritorio, `SetForegroundWindow` devuelve sin error y no hace nada. La consola lo pidió noventa veces en tres minutos y Windows dijo que no, en silencio, las noventa.
> - 🔴 **El comprobador de ISO terminaba sin imprimir su veredicto** — ni *lista para grabar* ni *NO la grabes* — porque un ayudante al que llamaba no existía dentro del guion en el que estaba escrito, y el error se tragaba. Después, el espejo de eso: llamó **defectuosa a una imagen perfecta** porque un punto de montaje corrupto hacía que "no pude mirar dentro" saliera como "falta todo".
> - 🟠 **Castellano llegando todavía a una instalación inglesa** — veintiséis mensajes de consola, el informe exportado, y un `WPI (carpeta).lnk` en el escritorio que ningún barrido de textos podía cazar, porque es un nombre de fichero.
> - 🔴 **Cuatro fallos estaban en las pruebas mismas**, encontrados auditando el banco antes que el producto. Uno toleraba cinco textos sin traducir *por cantidad*. Otro aceptaba el cero como cuenta atrás válida.
> - ✅ **51 baterías de prueba** (antes 43) y **32 comprobaciones del proyecto**, más **cuatro instalaciones completas** leídas línea por línea desde el disco después.
>
> Detalle completo en las [notas de la versión](RELEASE_NOTES_v1.4.2_ES.md).  ·  Anterior: [1.4.1](RELEASE_NOTES_v1.4.1_ES.md)

> ### 🆕 Novedades de la 1.4.1 — **la primera instalación de verdad**
> La v1.4.0 decía sin rodeos lo que *no* estaba probado: instalar de verdad, arrancar una imagen construida. Esa prueba ya se ha hecho — **dos veces, de principio a fin**, en VirtualBox. **Salieron nueve fallos**, todos habiendo sobrevivido a todas las comprobaciones automáticas, porque todos solo existen mientras una máquina está funcionando.
> - 🔴 **Editar `kit-config.json` no llegaba a la imagen construida.** Seis campos vivían solo dentro del fichero de respuesta, que nunca se regeneraba. Medido: con las apps marcadas, la orden del primer arranque salía sin `-Preset` — **no se habría instalado ni una aplicación**. Y las notas de la v1.4.0 le decían al técnico que activara el modo desatendido por ese mismo fichero; **esa instrucción no funcionaba**.
> - 🔴 **Una imagen en inglés corría entera en español.** 62 mensajes de consola nunca entraron en el diccionario, y el idioma se decidía demasiado tarde. 57 traducidos; ahora se decide una sola vez, pegado al traductor.
> - 🟠 **El escritorio quedaba con seis iconos duplicados** — justo después de anunciar *"escritorio limpio"*.
> - 🟠 **Una imagen en inglés llevaba la suite de reparación en español**, elegida por el idioma de quien construye en vez del de la imagen.
> - 🚨 **El consejo de la pantalla negra en las guías estaba al revés.** La máquina colgada tenía dos núcleos al 100%; lo que los distingue son las **escrituras en disco**, no la CPU.
> - ✅ **35 baterías de prueba** (antes 26), y **dos instalaciones completas** donde no había ninguna.
>
> Detalle completo en las [notas de la versión](RELEASE_NOTES_v1.4.1_ES.md).  ·  Anterior: [1.4.0](RELEASE_NOTES_v1.4.0_ES.md)

> ### 🆕 Novedades de la 1.4.0 — la versión que **revisó la comunidad**
> El 18 de agosto Winzard se publicó en r/PowerShell. La acogida fue dura, y **de ahí salieron ocho mejoras reales** que están implementadas y acreditadas con nombre. Al ir a hacerlas apareció otra tanda de fallos que nadie había visto — incluido uno que **no se había ejecutado ni una sola vez** desde que existe.
> - 💿 **La ISO ya no decide por ti.** Windows se instala como siempre: quien la use elige **su** idioma, **su** cuenta y **su** contraseña. **Ya no hay ninguna contraseña metida dentro de la imagen** — que era justo lo que hacía desconfiar de una ISO ajena. El bloatware se sigue quitando **antes** de que Windows se instale.
> - ⏱️ **Al llegar al escritorio, te dice lo que va a hacer** y arranca solo a los 30 segundos. ENTER para empezar ya, ESC para dejarlo. Deja de ser algo que te pasa y pasa a ser algo que ves.
> - 🔴 **La comprobación de "¿se actualizó de verdad?" nunca llegó a ejecutarse.** Devolvía siempre vacío, así que la verificación no corrió ni una vez.
> - 🔴 **`-Tweaks "a"` aplicaba 86 ajustes de 86.** Bastaba que coincidiera una letra.
> - 🔴 **Un catálogo ajeno podía alterar la orden de instalación**, porque los identificadores no se validaban.
> - ✅ **25 baterías de prueba** donde antes no había ninguna, y **30 comprobaciones** automáticas (eran 28).
>
> Detalle completo en las [notas de la versión](RELEASE_NOTES_v1.4.0_ES.md).

> ### 🔎 Novedades de la 1.3.1 — la versión de *resultados honestos*
> Una auditoría externa de la v1.3.0 encontró que Winzard **daba por buenas varias cosas sin haberlas comprobado** — justo lo contrario de lo que este proyecto dice de sí mismo. Todo lo que se pudo reproducir en el código está corregido, y cada arreglo probado contra el fallo concreto. Sin funciones nuevas y sin reescribir nada.
> - 🔴 **Una ISO incompleta podía declararse lista para grabar.** Que faltara el `autounattend.xml` no contaba como fallo grave, así que el veredicto seguía diciendo *"ISO LISTA PARA GRABAR"*; y las cinco copias con `robocopy` ignoraban su resultado, así que una copia fallida pasaba desapercibida. Ahora se comprueban las dos puntas — incluida la copia del verificador que va dentro de cada kit generado.
> - 🔴 **`-DryRun` no era una simulación**: seguía usando la red y refrescando las fuentes de winget. Ahora de verdad no cambia nada.
> - 🔴 **Una errata podía lanzar una reparación real.** `/auto /drry` ignoraba el error en silencio y reparaba de verdad. Ahora un argumento desconocido detiene la suite sin ejecutar nada — y `-Update` ya no convierte una errata en `winget upgrade --all`.
> - 🏷️ **Una ISO destructiva ahora se identifica sola**: `_BORRA-DISCO0` en el nombre y un aviso en la raíz de la imagen. La opción se queda —es lo que permite la instalación de cero teclas—, pero el archivo es honesto sobre lo que es.
> - 🧹 Los temporales ya no se acumulan (había 96) y la autoactualización sin firma queda desactivada.
>
> Detalle completo en las [notas de la versión](RELEASE_NOTES_v1.3.1.md).

> ### 🔐 Anteriormente, en la 1.3.0 — la versión de *mínimo privilegio*
> **Winzard ya no pide permisos de administrador solo para abrirse.** Ahora arranca como **usuario normal**, y solo pide elevación para las operaciones que de verdad la necesitan — diciéndote antes exactamente para qué. Decir que no es una respuesta perfectamente válida: la app sigue funcionando.
> - 🔓 **Puedes recorrer todo el catálogo de apps, buscar, leer los manuales, ver tu hardware y revisar los registros sin conceder ningún permiso.**
> - 🧾 **Cada operación con privilegios se explica** antes de que Windows muestre su aviso. Sin insistir y sin bucles de reintento.
> - 📖 **Modelo de privilegios documentado al detalle** en [SECURITY.md](SECURITY.md) — incluidas todas las tareas programadas que Winzard puede crear y la lista explícita de lo que **nunca** hace (jamás toca tu configuración del Control de cuentas de usuario — los avisos de permisos de Windows, a menudo abreviados como UAC).
> - 🔏 **Integridad reparada**: los manifiestos SHA-256 de las dos Suites de Reparación ya coinciden exactamente con los ficheros distribuidos (en la v1.2.0 había 8 desfasados). Verifica antes de ejecutar.
> - ✅ **El verificador del proyecto pasa al 100 %** (`Verificar_Proyecto.ps1 -ConsoleSmoke`: 38 comprobaciones OK, 0 fallos).
>
> <sub>Anteriormente, en la 1.1.0–1.2.0: cada sección y cada botón ejercitados uno a uno en los dos idiomas, dos veces, en un PC real — más pruebas de fuego en VM donde una ISO personalizada se instaló **100 % desatendida** (ni una sola tecla) y **18/18 apps se instalaron solas** en el primer arranque. Ver el [CHANGELOG](CHANGELOG.md).</sub>

---

## 📑 Tabla de contenidos

- [¿Qué es Winzard?](#-qué-es-winzard)
- [¿Por qué usarlo?](#-por-qué-usarlo)
- [Requisitos](#requisitos)
- [Instalación y primer uso](#-instalación-y-primer-uso)
- [Recorrido por la interfaz (sección a sección)](#-recorrido-por-la-interfaz-sección-a-sección)
- [Instalar programas con winget](#-instalar-programas-con-winget)
- [Botones principales explicados](#-botones-principales-explicados)
- [El creador de ISO personalizada (la joya)](#-el-creador-de-iso-personalizada-la-joya)
- [La Suite de Reparación](#-la-suite-de-reparación)
- [Dos idiomas y tres temas](#-dos-idiomas-y-tres-temas)
- [Verificación y seguridad](#-verificación-y-seguridad)
- [Cómo se hizo Winzard (y quién lo hizo)](#-cómo-se-hizo-winzard-y-quién-lo-hizo)
- [Inspiración y créditos](#-inspiración-y-créditos)
- [Contribuir](#-contribuir)
- [Licencia](#-licencia)

---

## 🎯 ¿Qué es Winzard?

Winzard es un **post-instalador de Windows**: hace todo lo que normalmente harías "a mano" después de instalar Windows, pero de forma **rápida, ordenada y reproducible**.

Imagina que acabas de formatear tu PC. Normalmente tendrías que:

- Buscar e instalar tus 30 programas favoritos uno a uno.
- Tocar decenas de ajustes de privacidad y rendimiento en menús escondidos.
- Desinstalar el bloatware que viene de fábrica.
- Cruzar los dedos para que Windows no se rompa.

Winzard hace **todo eso desde una sola ventana**, y va mucho más allá: puede **reparar** un Windows dañado y puede **crear una ISO de instalación a tu medida** para que el próximo formateo ya venga con todo hecho.

Está construido en **PowerShell + WPF** (la interfaz gráfica nativa de Windows), no necesita instalación: se ejecuta directamente.

---

## 💡 ¿Por qué usarlo?

| | |
|---|---|
| 🛒 **+360 programas** | Catálogo curado y organizado en **22 categorías**, instalables con un clic vía winget. |
| 🔍 **Detección inteligente** | Sabe qué tienes ya instalado, **qué versión** tienes y **cuál es la última disponible**. |
| ⚙️ **40+ tweaks** | Privacidad, rendimiento, explorador, telemetría... explicados y, cuando se puede, **reversibles**. |
| 🧹 **Debloat transparente** | Quita apps preinstaladas y componentes promocionales, dejando registro de todo. |
| 🛠️ **Suite de reparación autónoma** | Bilingüe, autónoma, con filosofía *anti falsos OK*. |
| 💿 **Creador de ISO personalizada** | Tu Windows ideal en un `.iso` listo para grabar en un USB. |
| 🌍 **Bilingüe (ES/EN) + 3 temas** | Español o inglés, con tema Claro, Oscuro o Azul. |
| 🔐 **Mínimo privilegio** | Arranca como **usuario normal**. Solo pide administrador para las operaciones que lo necesitan — y te dice para qué. |
| ✅ **100% legal y transparente** | Nada de pirateo: todo viene de **winget** y de fuentes oficiales. Acciones con logs. |

---

## Requisitos

- **Windows 10 o 11** (x64).
- **PowerShell 5.1 o superior** (viene de serie en Windows).
- **winget / App Installer** (incluido en Windows moderno; si falta, Winzard te avisa).
- **Permisos de administrador** *solo* para las operaciones de sistema: Windows los pedirá en ese momento, no al abrir la app.
- *(Opcional)* **Windows ADK** — el kit de despliegue gratuito de Microsoft, que aporta la herramienta `oscdimg` — únicamente si vas a **crear una ISO personalizada**.

---

## 🚀 Instalación y primer uso

Winzard es *portable*: **no se instala**, se ejecuta.

```text
1. Descarga el ZIP del último release.
2. Extrae el contenido en una carpeta local — por ejemplo  C:\Winzard
3. Ejecuta  Iniciar_WPI.bat
4. Elige idioma y tema, y empieza por la sección que necesites.
```

> 💡 **Consejo:** extrae la carpeta en una ruta **sin tildes ni espacios raros** (`C:\Winzard` es ideal). El creador de ISO trabaja mejor así.

**Sin aviso de permisos al abrir.** Desde la v1.3.0, el lanzador `Iniciar_WPI.bat` configura la codificación UTF-8 y abre la interfaz **como usuario normal**. Puedes recorrer el catálogo, buscar, leer los manuales, ver tu hardware y revisar los registros de inmediato.

Cuando ejecutes algo que sí necesita permisos de administrador —instalar apps, tweaks, debloat, la Suite de Reparación, el creador de ISO— Winzard pide la elevación **en ese momento**, y te dice para qué. Decir que no es perfectamente válido: la app sigue funcionando.

**Sin dar la lata al arrancar.** Winzard no te avisa de nada sobre permisos al abrirse — el título de la ventana simplemente indica si estás como *Usuario normal* o como *Administrador*, y ya está. Si prefieres trabajar elevado toda la sesión, ábrelo con clic derecho → *Ejecutar como administrador*.

> 🌍 **Eliges idioma al abrir.** Una tarjeta rápida de un clic te deja elegir español o inglés cada vez que lo abres, con tu última elección ya destacada. Toda la app —interfaz, manuales y registros— carga en ese idioma.

> ⏳ **La primera vez tarda más en abrir, y es normal.** Bajo la pantalla de carga, Winzard escanea tu PC con winget para detectar qué apps del catálogo ya tienes (por eso luego te las marca en verde con tu versión instalada). En el primer arranque, además, actualiza las fuentes de winget. Dale un momento: la ventana aparece solo cuando todo está de verdad listo, nunca a medio dibujar.

> 🔐 El modelo de privilegios completo, con todas las tareas programadas que Winzard puede crear y todo lo que nunca hace, está documentado en **[SECURITY.md](SECURITY.md)**.

> ℹ️ **Nota:** la app se abre con `Iniciar_WPI.bat` y su ventana muestra **WPI Moderno** — es el nombre del motor interno detrás de **Winzard**.

---

## 🧭 Recorrido por la interfaz (sección a sección)

Al abrir Winzard verás un **menú lateral** con todas las áreas. Esto es lo que hace cada una:

### 🏠 Inicio rápido (modo fácil)
Pantalla de bienvenida pensada para quien quiere ir al grano: accesos directos a las acciones más comunes sin perderse entre opciones avanzadas.

Ahora se abre tras una **pantalla de carga con barra de progreso** (la app aparece lista del tirón, nunca a medio dibujar) y aloja la **botonera de manuales**: cada manual tiene su botón pequeño — más el **Manual completo** destacado — y se abre en una **ventana de lectura premium dentro de Winzard**, con cada botón explicado y ejemplos prácticos. Sin carpetas ni navegador.

### 🔎 Buscar en todo (global)
Un buscador transversal que filtra por **toda** la aplicación: apps, tweaks, secciones... Escribe lo que buscas y ve directo.

### 📦 Todas las apps
El corazón del catálogo: **+360 programas** organizados por categoría. Marca los que quieras, pulsa **INSTALAR** y winget hace el resto. Aquí están los **presets de un clic** (Gaming, Desarrollador, Multimedia, Esencial, Última sesión).

### 🌐 Buscar en winget (todo)
¿No está en el catálogo curado? Busca **cualquier paquete** del repositorio oficial de winget y márcalo para instalar. El universo entero de winget a tu alcance.

### 🧬 Clonar equipo / Snapshot
Exporta **todo lo que tienes instalado** a un archivo y reinstálalo en otro PC. Ideal para clonar tu entorno o migrar a una máquina nueva.

### 🔄 Actualizaciones disponibles
Centraliza `winget upgrade`. Ve **qué programas tienen actualización** (versión actual → versión disponible) y actualízalos desde la propia interfaz, en bloque o uno a uno.

### ⚙️ Tweaks y ajustes
Más de **40 ajustes** de privacidad, rendimiento, explorador, barra de tareas, telemetría y energía. Cada tweak indica su estado (aplicado / no aplicado / recomendado / avanzado) y, cuando procede, se puede **revertir**. Opción de crear **punto de restauración** antes de aplicar.

### 🛡 Windows Update
Gestión de actualizaciones del sistema desde un panel claro.

### 🧹 Quitar bloatware (Appx)
Elimina aplicaciones preinstaladas (Xbox, Copilot, apps promocionales...) tanto para el usuario actual como de la imagen del sistema. Detecta qué sigue instalado y marca en colores el estado.

### 🚑 Reparación
Acceso a reparaciones rápidas, a los **paneles clásicos de Windows** (Panel de control, Servicios, Administrador de dispositivos, gpedit...), a las nuevas **Herramientas rápidas del sistema** (14 reparaciones de un clic — comprobar archivos del sistema, reparar la imagen de Windows, restablecer red, caché de Windows Update, Store, índice de búsqueda, winget, mantenimiento mensual, presets de DNS, silenciar Edge — sobre el motor asíncrono con log completo y Cancelar) y, sobre todo, a la **Suite de Reparación** ([ver abajo](#-la-suite-de-reparación)).

### 🧩 Características de Windows
Activa o desactiva componentes opcionales de Windows (Hyper-V, WSL2, .NET, etc.) con su estado real detectado en vivo.

### 🖥️ Drivers y hardware
Detecta y muestra las specs de tu PC (GPU, CPU, RAM, discos, placa base, BIOS, batería, sensores) y permite **exportar/respaldar drivers** para reinstalarlos tras un formateo.

### 💿 Crear ISO de Windows (avanzado)
El asistente que fabrica tu **ISO personalizada** ([la joya, explicada abajo](#-el-creador-de-iso-personalizada-la-joya)).

### 📊 Resumen del sistema
Vista panorámica: tema actual, apps del catálogo, tweaks aplicados, bloatware presente, disco, RAM, punto de restauración, estado de winget...

### 📚 Guías
Mini-tutoriales integrados (por ejemplo, cómo configurar emuladores) que se muestran en el idioma activo.

### 📋 Visor de logs
Todo lo que hace Winzard queda registrado. Aquí puedes revisar los logs forenses de cada sesión.

---

## 🛒 Instalar programas con winget

Winzard **no aloja ni distribuye software**. Usa **winget** (el gestor de paquetes oficial de Microsoft) para instalar cada programa desde su **fuente oficial**. Esto significa:

- ✅ **100% legal**: nada de cracks ni repositorios turbios.
- ✅ **Siempre actualizado**: winget instala la última versión publicada por el desarrollador.
- ✅ **Seguro y auditable**: cada acción queda en el log.

### Detección automática inteligente

Una de las funciones estrella: Winzard **mira tu PC y entiende qué tienes**.

```text
┌─ Para cada app del catálogo, Winzard sabe:
│
├─ 🟢 ¿La tienes instalada?        → la marca automáticamente
├─ 🔢 ¿Qué versión tienes?         → la versión actual en tu equipo
├─ ⬆️  ¿Hay una versión más nueva?  → la última disponible en winget
└─ 🔁 ¿Quieres actualizar?         → un clic y listo
```

Así nunca instalas algo dos veces, y mantener todo al día es trivial.

### Catálogo organizado por categorías

Más de **360 programas** clasificados para que encuentres lo que buscas al instante:

| Categoría | Ejemplos de lo que encontrarás |
|---|---|
| 💻 **Desarrollo** (80) | Editores, IDEs, lenguajes, control de versiones, contenedores |
| 🔧 **Utilidades** (52) | Compresores, gestores, herramientas del día a día |
| 🎬 **Multimedia** (39) | Reproductores, edición de vídeo/audio/imagen |
| 🎮 **Gaming** (30) | Launchers, herramientas para jugar |
| 🕹️ **Emuladores** (18) | Retro y consolas modernas |
| 🌐 **Red y Remoto** (21) | VPN, acceso remoto, herramientas de red |
| 💬 **Comunicación** (19) | Mensajería, videollamadas |
| 🧱 **Sistema** (15) | Herramientas de sistema |
| 📈 **Productividad** (15) | Notas, gestión, organización |
| 🧭 **Navegadores** (14) | Los navegadores más populares |
| 🎨 **Interfaz** (12) | Personalización del escritorio |
| 💾 **Discos y Backup** (12) | Particiones, copias de seguridad |
| 🔒 **Seguridad** (11) | Antimalware, cifrado |
| 🕵️ **Privacidad** (11) | Herramientas de privacidad |
| 📄 **Oficina** (10) | Suites ofimáticas, PDF |
| ⚡ **Runtimes** (8) | .NET, Visual C++, Java… |
| 🏠 **SelfHosted** (7) | Servicios para auto-alojar |
| 📊 **Monitorización** (6) | Temperaturas, rendimiento |
| ⭐ **Imprescindibles** (6) | Lo básico para cualquier PC |
| 🚀 **Rendimiento** (4) | Optimización |
| ☁️ **Nube y Sync** (4) | Almacenamiento y sincronización |
| 🤖 **IA Local** (2) | Modelos de IA en tu equipo |

### Presets de un clic

¿Prisa? Pulsa un preset y Winzard marca por ti el pack completo:

- 🎮 **Gaming** — lo recomendado para jugar.
- 👨‍💻 **Desarrollador** — herramientas de desarrollo.
- 🎬 **Multimedia** — edición de vídeo, audio e imagen.
- ⭐ **Esencial** — lo básico para cualquier PC.
- 🕘 **Última sesión** — recupera tu última selección.

---

## 🎛️ Botones principales explicados

En la sección de apps tienes una barra de acciones. Esto hace cada botón:

| Botón | Qué hace |
|---|---|
| **INSTALAR** | Instala con winget todas las apps marcadas (puedes marcar varias a la vez). |
| **Actualizar TODO** | Lanza `winget upgrade --all`: pone al día *todos* los programas que winget reconozca. |
| **Validar IDs** | Comprueba que los IDs de winget de las apps seleccionadas son válidos y existen. |
| **Buscar updates** | Busca actualizaciones disponibles para lo que ya tienes instalado. |
| **Desinstalar** | Desinstala del sistema las apps marcadas *(acción irreversible)*. |
| **Descargar .exe/.msi** | Descarga el instalador directamente, sin pasar por winget. |
| **Marcar visibles / Desmarcar** | Selecciona o limpia todo lo que se ve en la lista. |
| **Detectar instaladas** | Escanea tu PC y marca lo que ya tienes del catálogo. |
| **Guardar / Cargar perfil** | Guarda tu selección en un perfil para reutilizarla en otro equipo. |
| **Hilos** | Nº de instalaciones en paralelo (más rápido, más carga). |
| **Ámbito** | Instala para todos los usuarios o solo el tuyo. |
| **Fallback Choco** | Si winget falla con una app, intenta con Chocolatey. |

> 💬 **Tooltips por todas partes:** pasa el cursor sobre cualquier botón, casilla o control y Winzard te explica qué hace, en tu idioma. No hace falta memorizar nada.

---

## 💿 El creador de ISO personalizada (la joya)

Esta es la función que eleva a Winzard por encima de un simple instalador de apps. **¿Y si tu próxima instalación de Windows ya viniera con todo hecho?**

El **Creador de ISO** parte de una **ISO oficial de Windows** (la que descargas de Microsoft) y la transforma en **tu** ISO: misma base legítima, pero con tu software, tus ajustes y tu cuenta ya integrados. Cuando instales Windows con ella, arrancarás directamente en un sistema limpio, optimizado y **listo para usar**.

Y **Windows se instala como siempre**: quien use la ISO elige región, teclado, tipo de cuenta y **su propia contraseña**. No se decide nada por él, y **no hay ninguna contraseña metida dentro de la imagen** — que es justo lo que hace desconfiar de una ISO ajena, y ya no está.

**El bloatware ya no está antes de que Windows se instale**: se quita sin conexión, de la propia imagen, así que ni siquiera llega al disco. Lleva clave genérica de instalación para que no salga la pantalla de clave (Windows se activa después con normalidad).

Y **la primera vez que llegas al escritorio**, Winzard te enseña lo que va a hacer y arranca solo a los 30 segundos — ENTER para empezar ya, ESC para dejarlo para luego. Termina el trabajo sin decidir nada por ti. El **primer arranque es una experiencia premium en cualquier PC**: las apps se instalan una a una con barra de progreso en vivo, tiempo por app y título de ventana vivo; cada instalador se cierra solo para que nunca se apilen ventanas; un **vigilante anticuelgues** corta cualquier instalación clavada; las que caen por un corte de red se **reintentan solas** al volver la conexión; las apps difíciles se difieren al primer inicio de sesión mediante una **tarea programada que corre elevada y luego se borra sola** (documentada al detalle en [SECURITY.md](SECURITY.md)); y terminas con un **informe HTML** en el escritorio, un script de reintento de un clic para lo que fallara y un **punto de restauración "Recién instalado"**.

### La genialidad del proceso

En lugar de instalar Windows y *luego* configurarlo (lo de siempre), Winzard **mete la configuración dentro de la propia imagen de instalación**. El trabajo se hace **una vez** y se reutiliza para siempre.

### Los 8 pasos del asistente

El asistente te guía paso a paso. Esto ocurre en cada uno:

```text
┌───────────────────────────────────────────────────────────────────────┐
│  ASISTENTE CREADOR DE ISO  ·  8 pasos                         │
├───────────────────────────────────────────────────────────────────────┤
│                                                               │
│  1️⃣  Requisitos                                               │
│      Comprueba que eres administrador, que oscdimg            │
│      (Windows ADK) está disponible, que DISM funciona y       │
│      que hay espacio libre suficiente en C:.                  │
│                                                               │
│  2️⃣  Origen y salida                                          │
│      Eliges la ISO oficial de origen, la carpeta de salida,   │
│      el nombre de la ISO final y la carpeta de trabajo.       │
│      Puedes detectar las EDICIONES reales de la ISO           │
│      (Home, Pro…) y elegir personalizar una o todas.          │
│                                                               │
│  3️⃣  Tweaks (privacidad y rendimiento)                        │
│      Marcas qué ajustes quieres que la ISO ya traiga          │
│      aplicados de fábrica.                                    │
│                                                               │
│  4️⃣  Bloatware a quitar                                       │
│      Eliges qué apps preinstaladas se eliminan OFFLINE        │
│      directamente de la imagen (no llegan ni a instalarse).   │
│                                                               │
│  5️⃣  Apps a instalar                                          │
│      Seleccionas qué programas del catálogo se instalarán     │
│      automáticamente en el primer arranque.                   │
│                                                               │
│  6️⃣  Drivers a inyectar                                       │
│      Inyectas los controladores de tu hardware para que       │
│      Windows arranque ya con todo reconocido.                 │
│                                                               │
│  7️⃣  Integrado en la imagen                                   │
│      Los bypass de Windows 11 (TPM/cuenta Microsoft) y el     │
│      idioma preseleccionado. No se pide cuenta ni             │
│      contraseña: la crea quien instale, con la suya.          │
│                                                               │
│  8️⃣  Resumen y confirmación                                   │
│      Revisas todo y generas el KIT. La ISO final se           │
│      reensambla con oscdimg como administrador.               │
│                                                               │
└───────────────────────────────────────────────────────────────────────┘
```

### ¿Qué hace por dentro?

- 🧹 **Debloat offline** sobre la imagen montada (las apps no llegan ni a existir).
- 🔌 **Inyección de drivers** con DISM.
- 🧰 **Integración de Winzard** y de **winget offline** para que el primer arranque instale tus apps.
- 📝 **`autounattend.xml`** generado a medida (idioma y opciones de Windows 11 — sin cuenta ni contraseña).
- 🏗️ **Reensamblado** de la imagen final con `oscdimg`.

### Después de crear la ISO

Winzard incluye `Verificar_ISO.ps1` para **comprobar que tu ISO lo lleva todo** (carpeta WPI, autounattend, ediciones, drivers, winget) antes de grabarla:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Verificar_ISO.ps1 -Iso "C:\ruta\WPI_Custom_ES.iso" -ExpectedLang ES
```

Para grabarla a un USB, Winzard te recomienda **Rufus** (esquema GPT, destino UEFI) y te avisa de un detalle clave: cuando Rufus muestre la ventana de "Experiencia de usuario de Windows", **no marques ninguna casilla**, o sobrescribiría la configuración de Winzard.

> ⚠️ **Nota legal:** Winzard **no incluye ninguna ISO de Windows**. Tú aportas la ISO oficial de Microsoft; Winzard solo la personaliza en tu equipo. La ISO final **no se sube** a ningún repositorio.

---

## 🛠️ La Suite de Reparación

Cuando Windows se porta mal —errores raros, Windows Update atascado, componentes corruptos— la **Suite de Reparación** es tu kit de emergencia. Es una **consola autónoma y bilingüe** que diagnostica y repara el sistema en **reparación profunda ordenadas**, con una filosofía clave: **nada de falsos "OK"**. Si una fase no puede arreglar algo, lo dice claramente.

Vive en dos lanzadores independientes (puedes usarla incluso sin abrir la interfaz gráfica):

```text
Suite_Reparacion_ES\Suite_Reparacion_TodoEnUno.bat      (español)
Suite_Reparacion_EN\Repair_Suite_AllInOne.bat           (inglés)
```

### Modos disponibles

| Modo | Qué hace |
|---|---|
| *(sin argumentos)* | **Menú interactivo**: eliges qué hacer paso a paso. |
| `/triage` | **Diagnostica** y ejecuta solo las fases recomendadas según lo que detecte. |
| `/auto` | **Ejecución desatendida** completa. |
| `/quick` | **Inspección rápida** sin reparación profunda. |
| `/dry` | **Simulación**: muestra qué haría, sin tocar nada. |
| `/fases:05,06,13` (ES) · `/phases:05,06,13` (EN) | Ejecuta **solo** las fases que indiques. |
| `/manual` | Selección **manual** de acciones. |
| `/plan` | Muestra un **plan guiado** antes de ejecutar. |
| `/selftest` | **Auto-test seguro** de la propia suite. |
| `/help` · `/version` | Ayuda y versión (no requieren administrador). |

### Las fases de reparación (00–16)

| Fase | Nombre | Qué hace |
|:---:|---|---|
| **00** | Diagnóstico y triage | SMART de discos, espacio, reinicios pendientes, eventos, red, batería y RAM. |
| **01** | Punto de restauración | Crea restore point y copia de seguridad del registro. |
| **02** | Limpieza inicial | Temporales, papelera y cachés iniciales. |
| **03** | CHKDSK | Escaneo online del disco del sistema. |
| **04** | Optimización de disco | TRIM/defrag según el tipo de unidad (SSD/HDD). |
| **05** | Reparar la imagen de Windows | Repara el almacén de componentes de Windows con `DISM /RestoreHealth`, usando un origen local sin conexión si existe. |
| **06** | Comprobar archivos del sistema | Ejecuta el comprobador de archivos del sistema (`SFC`) y clasifica el resultado leyendo sus archivos de registro en vez de su texto en pantalla, para no depender del idioma (anti falsos OK). |
| **07** | Reparar el inventario del sistema | Verifica y repara el repositorio de Windows que informa de tu hardware y software. |
| **08** | Apps de Store e Inicio | Re-registra Appx y repara el menú Inicio. |
| **09** | Búsqueda y cachés | Índice de búsqueda, iconos, fuentes y spooler. |
| **10** | Certificados y hora | Sincroniza hora y certificados raíz. |
| **11** | Red | Winsock, IP, DNS, proxy, ARP, rutas y hosts. |
| **12** | Directivas GPO | `gpupdate /force`. |
| **13** | Windows Update | Servicios, cachés, qmgr, DLLs, IDs WSUS y detección forzada. |
| **14** | Winget | Repara fuentes y operatividad de winget. |
| **15** | Dispositivos | Detecta dispositivos y drivers con problemas. |
| **16** | Limpieza final e informe | Limpieza final, comprobación de salud e **informe HTML**. |

> 🧠 **Filosofía anti falsos OK:** muchas herramientas dicen "reparado" cuando en realidad no han arreglado nada. La Suite clasifica los resultados de verdad (por ejemplo, leyendo los archivos de registro que deja el comprobador de archivos del sistema, en vez de interpretar sus mensajes en pantalla, para que el veredicto no dependa del idioma del sistema) para darte un veredicto honesto.

---

## 🌍 Dos idiomas y tres temas

Winzard está pensado para todo el mundo:

### 🗣️ Idiomas
- **Español** 🇪🇸
- **English** 🇬🇧

Se cambia desde la cabecera y se aplica al reiniciar la app. **Toda** la interfaz se traduce: menús, descripciones, estados, datos de hardware, diálogos, el creador de ISO, las guías e incluso el **registro en vivo** del motor.

### 🎨 Temas
- 🌙 **Oscuro** (por defecto)
- ☀️ **Claro**
- 🔵 **Azul** — un guiño cariñoso al estilo de **Chris Titus**.

---

## ✅ Verificación y seguridad

Winzard incluye un **verificador integral** que comprueba parseo de PowerShell, sincronización de las suites, hashes de integridad, codificación (sin mojibake ni BOM) y cobertura de traducción (sin texto español filtrado a la versión inglesa):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Verificar_Proyecto.ps1 -ConsoleSmoke
```

### Compromiso de transparencia

- 🚫 **Sin software pirata.** Todo se instala con winget desde manifiestos oficiales.
- 📜 **Logs de todo.** Las acciones relevantes dejan registro.
- 🔐 **Mínimo privilegio.** Winzard arranca como usuario normal y pide administrador **solo** para las operaciones que lo necesitan, explicando para qué. **Nunca** modifica tu configuración de UAC ni usa técnicas de bypass — ver [SECURITY.md](SECURITY.md).
- 🧩 **Sin servicios, sin agentes en segundo plano, sin telemetría.** Cierras Winzard y no queda nada suyo ejecutándose.
- 🔏 **Integridad verificable.** Cada versión publica sus hashes SHA-256 en `HASHES.sha256`.
- 🙈 **Nada privado al repo.** No subas ISOs, logs personales ni informes internos.

---

## 📸 Capturas

<table>
  <tr>
    <td width="50%"><img src="docs/img/wpi-apps.png" alt="Catálogo de apps"><br><sub><b>Catálogo de +360 apps con winget</b></sub></td>
    <td width="50%"><img src="docs/img/wpi-iso.png" alt="Creador de ISO"><br><sub><b>Creador de ISO personalizada (8 pasos)</b></sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/img/wpi-tweaks.png" alt="Tweaks"><br><sub><b>Tweaks de privacidad y rendimiento</b></sub></td>
    <td width="50%"><img src="docs/img/wpi-repair.png" alt="Suite de reparación"><br><sub><b>Suite de Reparación</b></sub></td>
  </tr>
</table>

> 🌍 Winzard es bilingüe: <img src="docs/img/wpi-es.png" alt="Versión en español" width="49%"> <img src="docs/img/wpi-en.png" alt="English version" width="49%">

---

## 💜 Apoya a Winzard

Winzard es **gratis y de código abierto, y lo seguirá siendo** — sin versiones de pago ni funciones bloqueadas. Si te ha ahorrado una tarde de configurar Windows y te apetece devolver algo:

- ⭐ **Dale una estrella al repo** — no cuesta nada y ayuda a que más gente lo encuentre.
- ☕ **[Invítame a un café en Ko-fi](https://ko-fi.com/rebel1487)** — propina puntual en un minuto.
- 💖 **[GitHub Sponsors](https://github.com/sponsors/Rebel1487)** — puntual o mensual, la cantidad que quieras.

Las donaciones son **100 % opcionales** y no desbloquean nada: todo Winzard es gratis para todos, siempre.

---

## 🤖 Cómo se hizo Winzard (y quién lo hizo)

**No soy programador.** Winzard está hecho con ayuda de IA —Fable 5 y Opus 5— a lo largo de aproximadamente un año. Prefiero decirlo aquí claramente antes de que se descubra por otro lado.

Lo que sí puse yo: el problema (perder un día entero configurando Windows después de cada formateo), qué tenía que hacer la herramienta y cómo debía comportarse, qué entraba y qué se quedaba fuera, y las pruebas — en hardware real y en máquinas virtuales, botón a botón, en los dos idiomas, muchas veces. Las campañas de verificación, los bugs encontrados y las decisiones sobre lo que Winzard **no** hace son mías. El código lo escribió la IA.

**Qué significa esto para ti, en la práctica:**

- **Léelo antes de ejecutarlo.** Es PowerShell plano y sin nada compilado precisamente para que puedas. Esa propiedad aquí importa más, no menos.
- **Verifica los hashes** que se publican con cada versión.
- **Pruébalo antes en una máquina virtual** si vas a usar las funciones más potentes. Es el consejo que daría sobre cualquier herramienta que toca tu sistema, y prefiero darlo yo a que me lo tengan que dar.
- **Cuenta lo que encuentres.** Varios fallos reales han salido de gente leyendo este código y avisando: el verificador que aprobaba ISOs incompletas, una simulación que no simulaba, argumentos que ignoraban las erratas. Todos corregidos y acreditados en el [CHANGELOG](CHANGELOG.md). Ese proceso funciona y me gustaría que siguiera.

Si saber esto te hace cambiar de idea sobre usarlo, me parece perfectamente razonable y sin ningún resentimiento.

---

## 🙏 Inspiración y créditos

Winzard nace, **con respeto y admiración**, del ecosistema de herramientas profesionales de post-instalación de Windows. A quien corresponde el mérito, se le da — estos proyectos abrieron el camino, pusieron el listón y demostraron que cuidar Windows puede ser gratis y de código abierto:

- **[WinUtil](https://github.com/ChrisTitusTech/winutil)** de **Chris Titus Tech** — la referencia absoluta del género y la mayor inspiración de Winzard. Su enfoque de "todo en una ventana" (instalaciones, tweaks y arreglos) enseñó lo que podía ser un compañero de Windows. El **tema "Azul" de Winzard es un homenaje visual directo** a él.
- **[Winhance](https://github.com/memstechtips/Winhance)** de **Memory (memstechtips)** — una lección magistral de optimización y debloat de Windows con una interfaz limpia y honesta, y la prueba viva de que un desarrollador en solitario puede sostener una herramienta gratuita y pulida gracias al apoyo de su comunidad.
- **[Sophia Script for Windows](https://github.com/farag2/Sophia-Script-for-Windows)** de **farag2 y Team Sophia** — la biblioteca de tweaks en PowerShell más grande y rigurosa que existe. Su obsesión por la **reversibilidad y la compatibilidad por versión de Windows** marca el estándar al que Winzard aspira en cada tweak.
- **[Win11Debloat](https://github.com/Raphire/Win11Debloat)** de **Raphire** — el patrón oro del debloat ligero y sin humo: simple, transparente, eficaz. Gran influencia en la filosofía de Winzard de "quita solo lo que tú elijas, siempre reinstalable".
- La comunidad de scripts de *debloat*, *tweaks* y automatización de Windows que lleva años compartiendo conocimiento abiertamente.

Winzard es una **base de código independiente, escrita desde cero** — el homenaje de arriba es a sus ideas, estándares y generosidad, no a su código. Sobre esa inspiración, Winzard aporta su **propia visión**: interfaz **bilingüe**, **creador de ISO integrado** con instalación 100 % desatendida, catálogo **curado** de +360 apps, **perfiles** portables, un **Gaming Optimizer honesto** y una **suite de reparación por fases** con filosofía anti falsos OK.

---

## 🤝 Contribuir

¡Las contribuciones son bienvenidas! Consulta **[CONTRIBUTING.md](CONTRIBUTING.md)**. Ideas útiles:

- Nuevas apps para el catálogo (con su ID de winget).
- Mejoras de traducción ES/EN.
- Nuevos tweaks (reversibles y bien documentados).
- Pruebas en máquina virtual.
- Mejoras de documentación.
- Fixes en la Suite de Reparación.

---

## 📄 Licencia

Distribuido bajo licencia **MIT**. Consulta **[LICENSE](LICENSE)**. Eres libre de usar, modificar y compartir el proyecto.

Winzard es **gratis y de código abierto, y va a seguir siéndolo** — sin versiones de pago ni funciones bloqueadas. Dos cosas viajan siempre con el código:

- 📛 **La atribución al autor original es obligatoria** y no puede eliminarse (ver [NOTICE](NOTICE) y [AUTHORS](AUTHORS)).
- 🏷️ **El nombre "Winzard" y su logotipo son marcas** del autor. La licencia de software cubre el *código*, nunca el *nombre* — los forks deben usar otro nombre. Ver **[TRADEMARK.md](TRADEMARK.md)**.

Winzard no incluye código de terceros ni tiene dependencias; los proyectos que lo inspiraron están acreditados en **[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)**.

---

<div align="center">

**Si Winzard te ahorra tiempo, regálale una ⭐ — ayuda a que más gente lo encuentre.**

Hecho con ❤️ para la comunidad de Windows.

</div>
