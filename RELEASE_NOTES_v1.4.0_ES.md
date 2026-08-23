# Winzard v1.4.0 — *la versión que la comunidad revisó*

**Fecha:** 23 de agosto de 2026 · **Motor:** v7.4 · **41 cambios sobre la v1.3.1**

> 🇬🇧 These notes [in English](RELEASE_NOTES_v1.4.0.md).

---

> ⚠️ **Este paquete se volvió a subir el mismo día de la publicación.**
> Al abrir un manual salía un error rojo de `Split-Path` en la consola, y el botón *"Abrir la carpeta de manuales"* se quedaba sin saber qué carpeta abrir. Lo introdujo el arreglo de las rutas con corchetes de esta misma versión. No afectaba a nada más — ni a la ISO, ni a instalar, ni a los ajustes.
>
> Está corregido, y se mantuvo el mismo número de versión **porque todavía no se lo había descargado nadie**. Si lo cogiste en esa primera hora, descárgalo otra vez: la huella del final de la página es la actual.

## De dónde sale esta versión

El 18 de agosto Winzard se publicó en **r/PowerShell**. La acogida fue dura: varias personas señalaron cosas que aquí no se sabían, y algunas dolían.

Esta versión es lo que salió de ahí. **Ocho de los nueve avisos están implementados**, con nombre y apellidos de quien los dio. Y por el camino apareció otra tanda de fallos que nadie había visto — incluido uno que llevaba toda la vida activo sin que se notara.

No hay funciones nuevas en el sentido habitual. **Es una versión sobre que la ISO deje de decidir por ti**, y sobre que todo lo que ya había funcione de verdad y no mienta.

---

## 💿 La novedad: **la ISO ya no decide por ti**

Hasta ahora, la imagen que fabricaba Winzard **te quitaba todas las decisiones**: creaba una cuenta, le ponía la contraseña que escribiste en el asistente, entraba sola y empezaba a instalar. Cero teclas.

Sonaba impresionante. Pero esa contraseña viajaba **en texto plano dentro de la imagen**: cualquiera que abriera la ISO podía leerla. Y una imagen que te crea una cuenta con una contraseña metida dentro es, con razón, **lo que hace desconfiar de una ISO ajena**.

### Ahora Windows se instala como siempre

Quien use la ISO elige **su** idioma, **su** región, **su** tipo de cuenta y **su** contraseña. Exactamente igual que con una imagen oficial de Microsoft.

**No queda nada tuyo escrito dentro de la imagen.** El asistente ya ni siquiera te pide un nombre de cuenta: no es que el campo esté vacío, es que **ha desaparecido**, porque no hace falta.

### Y lo que ya funcionaba bien, sigue igual

**El bloatware se quita antes de que Windows se instale.** No al arrancar: se elimina de la propia imagen, sin conexión, así que **ni siquiera llega al disco**.

### Al llegar al escritorio, te dice lo que va a hacer

Antes las cosas **empezaban solas**. No veías qué iba a pasar y no podías pararlo. Ahora sale esto:

```
  Winzard va a terminar de preparar este equipo:
     - Aplicaciones (winget)
     - Ajustes / tweaks

  El bloatware ya se quitó durante la instalación.

  Empieza solo en 30 s    ENTER = empezar ya    ESC = ahora no
```

**Con cuenta atrás a propósito:** si te vas, termina solo — que es lo que hace útil a este programa. Pero si estás delante, decides tú.

> Deja de ser *algo que te pasa* y pasa a ser *algo que ves y controlas*. Que es, en el fondo, de lo que va toda esta versión.

### Para quien monte equipos en serie

El modo de cero teclas **sigue existiendo**, pero se activa poniendo `"InstallMode": "Auto"` en el fichero de configuración del kit. Es cosa de técnico, no de asistente: ofrecerlo como una opción más habría convertido una decisión ya tomada en una pregunta, y quien no la leyera se habría llevado justo la que guarda la contraseña dentro.

---

## 🔴 Cosas que decían "todo bien" sin haberlo comprobado

Winzard presume de no dar falsos OK. Estas los daba.

### La comprobación posterior a actualizar **nunca llegó a ejecutarse**

La función que avisa de *"esta aplicación dijo que se actualizó pero sigue igual"* devolvía siempre vacío. Como la guarda exigía dos valores no vacíos, la comprobación **no se ejecutó ni una sola vez** desde que existe.

Salió al comparar dos formas distintas de leer la versión instalada. No lo encontró ninguna auditoría.

### Se escribía "winget: NO disponible" sin haberlo comprobado

En varios modos, el programa **daba por hecho que winget no estaba** sin haberlo mirado, y lo dejaba escrito en un fichero de diagnóstico. Un falso NO es tan deshonesto como un falso OK.

Ahora distingue tres estados: **no comprobado**, disponible, no disponible.

### El buscador de registros de errores no podía encontrar ninguno

Una variable se llamaba igual que una interna de PowerShell, y un `catch` vacío convertía el fallo en *"no hay registros"*. **No podía devolver un resultado nunca.**

### Una búsqueda con un solo resultado no mostraba nada

PowerShell desenvuelve las colecciones al devolverlas, y con **un único elemento lo hace dos veces**. El resultado llegaba deshecho.

---

## 🟠 Cosas que podían causar un daño real

| Qué pasaba | Ahora |
|---|---|
| **Mezclar un modo de comprobación con uno que cambia el equipo** aplicaba los cambios de verdad y terminaba diciendo *"todo bien"* con código de éxito | Ahora **rechaza la orden, no hace nada y sale con error** |
| **`-Tweaks "a"` aplicaba 86 ajustes de 86** — bastaba que una letra coincidiera | Un trozo de palabra tiene que identificar algo, o no se aplica nada |
| **Se instalaba dos veces la misma aplicación** si estaba repetida en la lista | Cada una se instala una vez, y se avisa de las repetidas |
| **Winzard desaparecía** al cambiar el tema si un parámetro iba vacío: se abría uno nuevo, moría, y el viejo se cerraba igual | Comprueba que el nuevo vive antes de cerrarse |
| **`-BuildIsoKit` podía sobrescribir tu ISO original de Windows** — la ventana lo impedía, el modo sin ventana no | Comprueba las dos rutas y se niega |
| Las rutas con **corchetes** en el nombre decían *"no existe"* sobre archivos que sí estaban — **12 sitios** | Corregidos los 12 |
| La **simulación creaba un punto de restauración de verdad** | Ya no toca nada |
| El aviso de **"tienes que reiniciar" no salía en inglés**: se buscaba una palabra española en un mensaje ya traducido | Se decide por el código de salida |

---

## 🛡️ Seguridad

### Un catálogo ajeno podía alterar la orden de instalación

El identificador de cada programa acaba **dentro de la orden** que se le pasa a winget, entre comillas. **No se validaba en ningún sitio.** Un identificador con una comilla dentro se salía de ellas, y lo que viniera detrás pasaba a ser opciones más.

Traducido: quien controlase el catálogo no solo elegía **qué** se instala — podía cambiar **cómo** se instala.

Ahora se valida el formato en los dos caminos (fichero local y catálogo remoto), y el remoto se **rechaza entero** si alguna entrada es sospechosa.

### Y el aviso dejó de prometer lo que no comprobaba

Antes decía *"Catálogo remoto **VÁLIDO**: N apps"*. Solo se había mirado la forma del fichero.

Ahora dice de quién te vas a fiar, qué se ha comprobado, y **con todas las letras que nadie ha verificado que instalen lo que dicen sus nombres**. Se guarda además una copia del catálogo anterior.

### Dos funciones se llamaban igual

Había dos ventanas de diálogo con el mismo nombre y parámetros incompatibles. PowerShell se queda con la última, así que una parte del programa llamaba a algo que ya no existía — dentro de un `catch` vacío que lo ocultaba.

Hoy no se veía. **El día que se reactivara ese aviso, no habría aparecido nada.**

---

## 🗣️ Lo que pidió la comunidad

Con nombre, porque es de justicia:

| Quién | Qué pidió |
|---|---|
| **BlackV** | Usar `-WhatIf` y `-Confirm`, que es lo estándar de PowerShell, en vez de un modo propio |
| **BlackV** | Usar el módulo oficial de winget en vez de interpretar texto |
| **MonkeyNin** | Aprovechar los registros que winget **ya trae** |
| **MonkeyNin** | Un registro **por aplicación**, para saber cuál falló cuando van varias a la vez |
| **MechaCola** | Soltar la memoria al terminar, no en la pasada siguiente |
| **JSChronicles** | Dejar de encabezar con *"17 fases"*: el número describe una organización de ficheros, no mide nada |
| **Veriosity** | Quitar las siglas — *"estás creando una barrera innecesaria para que se entienda lo que compartes"* |
| **ninmonkey** *(Jake Bolton)* | Dos emojis que **no se ven en Windows 10**, justo el público de este programa. Además envió el primer pull request del proyecto |

**`-DryRun` sigue funcionando**, marcado como obsoleto: hay guiones y tareas programadas que lo usan.

### Lo que **no** se ha hecho, y por qué

**zeroOn3** propuso llevar el grueso a PowerShell 7 dejando en 5.1 solo lo imprescindible. Es una buena idea y **está pendiente**: depende de partir el programa en módulos, que es un cambio mayor y no toca todavía.

---

## 🔧 Documentación

- **Fuera las siglas** de los manuales, `SECURITY.md`, `docs/` y el registro de cambios. Donde hacen falta, se explican la primera vez
- **`Get-Help` describe los 16 parámetros**, en los dos idiomas. Antes no describía ninguno
- **15 enlaces rotos** en el índice de los manuales, en los dos idiomas
- Corregidas las referencias al nombre viejo del proyecto, que aparecía **20 veces**

---

## ✅ Cómo se ha comprobado todo esto

Es la parte de la que más orgulloso estoy, y la que más falta hacía.

| | v1.3.1 | v1.4.0 |
|---|---|---|
| **Comprobaciones automáticas** | 28 | **31** |
| **Baterías de prueba** | *no existían* | **27** |

Las pruebas **no tocan el sistema**: no ejecutan winget, no instalan nada, no tocan el registro. Extraen la función real del programa y la prueban aparte. Se ejecutan con una orden.

### Y las comprobaciones nuevas se ganaron el sueldo

- La de los textos de confirmación **encontró nueve avisos que llevaban desde el principio solo en español**, mientras el verificador decía *"28 de 28 correctas"*
- La del fichero de hashes **cazó que el manifiesto llevaba 29 cambios desactualizado** — `SECURITY.md` le dice a la gente que verifique contra él, así que habría parecido que la descarga estaba manipulada
- Y al preparar el paquete apareció el mismo fallo **una capa más abajo**: el manifiesto ya corregido solo cuadraba en el ordenador donde se escribió. Cualquier otra persona — clonando el repositorio o descomprimiendo el zip — obtenía una huella distinta del mismo fichero, porque git convierte los finales de línea al entregarlo. **Le habría fallado al 100% de quien verificara.** Se vio clonando el proyecto a otra carpeta; el verificador seguía diciendo 30/30 porque comparaba el fichero consigo mismo. Hay una comprobación nueva que lo caza

> Las dos son el mismo aprendizaje: **el número medía al verificador, no al producto.**

---

## ⚠️ Lo que sigue sin estar probado

Se dice claro, porque callarlo sería justo el falso OK que esta versión viene a corregir:

- Instalar programas **de verdad**, de principio a fin
- Construir una imagen de Windows y **arrancarla**
- Los códigos de reinicio contra un instalador real
- La ventana **vista en inglés**

**Todo eso necesita un ordenador de pruebas dedicado.** Lo que está verificado, lo está en aislamiento: la lógica, no el efecto final sobre un Windows real.

---

## 📥 Verificar la descarga

```powershell
Get-FileHash .\WPI_Moderno.ps1 -Algorithm SHA256
```

Compara con `HASHES.sha256`. **Este fichero se regenera ahora automáticamente** y hay dos comprobaciones que fallan si miente: una si se queda viejo, y otra si los bytes del fichero no son los que se entregan — precisamente porque en esta versión se descubrieron los dos casos.

Y para comprobar el paquete entero antes de descomprimirlo:

```powershell
Get-FileHash .\Winzard_v1.4.0.zip -Algorithm SHA256
```

La huella del paquete está **al final de esta misma página de la versión**, no dentro de `HASHES.sha256`.

> Y no es un descuido: `HASHES.sha256` **viaja dentro del zip**, así que no puede describir al paquete que lo contiene. Cualquier valor que se escribiera ahí cambiaría el zip y dejaría de valer en el mismo instante. Por eso ese fichero solo lista lo que sí se puede verificar una vez descomprimido.

---

## Gracias

A **BlackV, MonkeyNin, MechaCola, JSChronicles, Veriosity y zeroOn3**, de r/PowerShell.

Y a **ninmonkey (Jake Bolton)**, que además de criticar se descargó el proyecto, mandó un arreglo y avisó de un fallo que solo se ve abriéndolo en un Windows 10.

> El hilo fue duro. **Salieron nueve mejoras reales de él**, y tres fallos más aparecieron al ir a implementarlas. Esta versión no existiría sin esa crítica.
