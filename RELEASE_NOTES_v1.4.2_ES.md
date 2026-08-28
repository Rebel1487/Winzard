# Winzard v1.4.2 — *la función que no se había ejecutado nunca*

**Fecha:** 28 de agosto de 2026 · **Motor:** v7.4 · **24 arreglos sobre la v1.4.1**

> 🇬🇧 These notes [in English](RELEASE_NOTES_v1.4.2.md).

---

## De dónde sale esta versión

La v1.4.0 anunció un aviso de confirmación en el primer arranque: treinta segundos, ENTER para empezar ya, ESC para saltarlo. Está en el README, en las notas de aquella versión y en tres manuales, en los dos idiomas.

**No se había mostrado nunca. En ninguna versión. A nadie.**

Aquí no hay ninguna función nueva. Casi todo lo de abajo estaba escrito, traducido, documentado y publicado — y no llegaba a la pantalla. Salió instalando Winzard de verdad, cuatro veces, en máquinas virtuales limpias, en cada idioma, y leyendo línea por línea todo lo que escribió.

---

## 🔴 El primer arranque

**El traductor no existía mientras corría el primer arranque.** Cada ajuste que se aplicaba sacaba un bloque rojo de seis líneas — `Tr : The term 'Tr' is not recognized as the name of a cmdlet` — y el nombre del ajuste no salía. `Tr` estaba definido **4.500 líneas después** del bloque que lo llamaba, y en PowerShell una función tiene que existir **cuando se ejecuta la llamada**, no antes en el fichero. En la ventana funcionaba, porque allí se pasa por la definición antes de que nadie pulse nada. El fallo vivía solo en el camino que nadie mira.

**El menú Inicio tapaba la consola, y Windows le negaba el primer plano a todo el mundo.** Al llegar al Escritorio por primera vez, Windows deja el menú Inicio abierto encima de todo. Mientras está abierto, `SetForegroundWindow` devuelve sin error y no hace nada. La consola pidió el primer plano cada dos segundos durante tres minutos — noventa veces — y Windows dijo que no, en silencio, las noventa. Arreglado con `AttachThreadInput` y una pulsación de ESC, mandada **solo** durante la espera inicial, antes de instalar nada: en los cambios de fase no se manda ninguna tecla, porque para entonces hay instaladores abiertos y un ESC suelto podría cancelar uno.

**La cuenta atrás espera a estar delante de verdad** antes de empezar a contar, con un **tope de 180 segundos**. El caso principal es dejar un PC instalándose e irse; esperar para siempre a alguien que no está sería peor que el fallo que se arregla. Donde no hay consola — una tarea programada, una sesión sin escritorio — no espera nada.

**La consola no decía quién era hasta que casi había terminado.** La barra de título ponía `Administrator:` y nada más mientras ya estaba pintando el panel entero: el título solo se ponía al **final** del bucle de instalación. Justo al revés de lo que hace falta. Quien acaba de instalar su Windows llega al Escritorio, se encuentra una consola sola trabajando en su equipo, y lo primero que mira para decidir si fiarse es el título. Los minutos en que más importa eran precisamente los minutos en que no lo tenía.

---

## 🔴 La creación y la comprobación de ISO

**El comprobador terminaba sin decir si la imagen servía.** Los dos guiones que Winzard **escribe** — el motor que construye la imagen y el que la comprueba — llamaban a `L2`, un ayudante que solo existe en el guion principal y que nunca llega dentro de ellos. Con `SilentlyContinue`, el error se tragaba y **la línea simplemente no se imprimía**. Se perdían seis líneas, y dos eran los carteles del veredicto: ni el verde *ISO lista para grabar*, ni —el grave— el rojo *NO la grabes hasta arreglar esto*. Una imagen defectuosa acababa su comprobación sin decir nada. Y en el motor se perdía la **última línea**: `ISO creada: <ruta>`, después de veinticinco minutos de trabajo.

**La construcción podía morir por un paso que había ido bien.** El motor corre con `$ErrorActionPreference = 'Stop'` y regeneraba el `autounattend.xml` con `2>&1` sobre un PowerShell hijo. En la versión 5.1 esa redirección convierte lo que el programa escribe en stderr en errores de PowerShell, y con `Stop` el primero aborta todo. Comprobado: un hijo que escribe un aviso en stderr y **sale con código 0** tumbaba la construcción entera a los veinte minutos, sin llegar nunca a la comprobación del código de salida escrita tres líneas más abajo justo para decidir eso.

**El veredicto podía salir verde sin haber mirado dentro.** Todas las comprobaciones de contenido viven dentro de un bucle sobre las ediciones de la imagen. Si no se podía leer ninguna, el bucle no corría, no se ejecutaba ni una comprobación, y el veredicto salía verde sobre una imagen que nadie había abierto. Ahora hay dos cerrojos: es obligatorio poder leer una edición, y tiene que haberse ejecutado un mínimo de comprobaciones.

**Y después apareció el espejo de ese mismo fallo.** Comprobando la ISO inglesa recién construida, el veredicto salió **rojo**: *FALTA `C:\WPI\WPI_Moderno.ps1`: no se aplicaría nada* — 5/8, no la grabes. La imagen estaba perfecta; montada a mano, todo estaba dentro. La carpeta donde el comprobador monta la edición había quedado en **estado de montaje corrupto** de una ejecución anterior que se cortó. Windows lo deja así: la carpeta parece vacía y `Get-WindowsImage -Mounted` no la lista, pero DISM se niega a montar ahí. La llamada al montaje no comprobaba nada, así que el fallo era invisible y las comprobaciones de debajo miraban una carpeta vacía.

> Allí el veredicto podía salir **verde sin haber mirado dentro**. Aquí salía **rojo sin haber conseguido mirar dentro**. El segundo es menos peligroso —nadie graba una imagen mala— pero hace tirar una imagen buena de 8 GB y repetir veinticinco minutos de trabajo, y enseña a desconfiar del comprobador, que es lo contrario de para lo que existe.

---

## 🟠 El idioma

**La tabla de traducciones no distinguía mayúsculas.** Era una tabla normal de PowerShell, y esas no distinguen mayúsculas: `['APARIENCIA']` y `['Apariencia']` eran la misma clave, y la segunda borraba a la primera sin decir nada. Tres cabeceras que en castellano van en mayúsculas salían en minúsculas en inglés.

**Veintiséis mensajes en castellano llegando a una consola inglesa**, en dos rondas. Los últimos dieciséis solo aparecieron al ampliar el barrido a las **terminaciones verbales** castellanas — *-ando, -iendo, -ado, -ción* —, que cubren familias enteras en vez de las palabras que alguien se acordó de apuntar. Entre ellos, el informe de diagnóstico exportado, en castellano de arriba abajo.

**Nombres de fichero en castellano dentro de una instalación inglesa.** El informe se llamaba `Informe_Primer_Arranque.html`, en una carpeta llamada `Informes`; ahora `First_Boot_Report.html` en `Reports`. Y en el Escritorio, junto a `Winzard.lnk`, estaba **`WPI (carpeta).lnk`** — que ningún barrido de textos podía cazar, porque es un nombre de fichero, no un mensaje. Los dos globos de ayuda de los atajos estaban igual.

**`(Tr 'Idioma')` no tenía clave en el diccionario**, así que la ficha resumen de creación de ISO mostraba la fila "Idioma" en la ventana inglesa. Cuando falta la clave, el traductor devuelve el original sin quejarse: no hay error, solo la palabra en castellano en pantalla.

**Veintinueve mensajes sacaban la marca de estado dos veces** — `[OK  ] [OK] OneDrive desinstalado.` — porque el mensaje repetía la marca que el ayudante ya añade.

---

## 🟠 Lo demás

**Winzard perdía sus ajustes si su carpeta tenía corchetes en el nombre.** En una carpeta como `D:\Programas [portátiles]\Winzard`, `Test-Path` trata los corchetes como comodín y devuelve falso para un fichero que existe, sin dar ningún error. Elegías idioma, parecía guardado, y al siguiente arranque volvía a preguntártelo. Cada vez. Igual con el tema, la posición de la ventana y la última selección. Y la carpeta de registros no se creaba nunca.

**La suite de reparación podía perder todo su diagnóstico en silencio.** Sus funciones de estado manejaban `estado.json` con un `catch` vacío. Si el fichero se corrompía —un corte de luz a mitad de una fase, que es exactamente cuando se usa esta herramienta— la suite seguía con el estado en blanco y el informe final decía *no se han encontrado problemas* en una máquina que acababa de fallar de mala manera.

---

## 🔴 Cuatro fallos estaban en las pruebas, no en el producto

Se auditaron las 43 baterías **antes** que el producto, con el argumento de que un instrumento de medida hueco convierte cualquier verde en mentira.

- **Un cupo de cinco mensajes sin traducir.** La comprobación toleraba cinco mensajes castellanos **por cantidad**, no por nombre: un fondo de maniobra donde cabía cualquier mensaje nuevo. Y su filtro de "esto parece una ruta" aceptaba **cualquier frase castellana sin acentos**, que es como se escriben en este proyecto.
- **La cuenta atrás podía valer cero.** La comprobación exigía `= \d+`, y el cero es un dígito. Poner 0 desactiva la espera del todo, y las 43 baterías seguían en verde.
- **Dos baterías probaban una copia a mano del producto**, con un comentario pidiendo a quien cambiara una que se acordara de cambiar la otra.
- **Un documento público recién creado era invisible** para el comprobador de enlaces hasta después de publicarlo, porque la lista salía de `git ls-files`, que solo ve lo que ya está bajo control de versiones.

Hoy el banco son **51 baterías** y el verificador **32 comprobaciones**. Cada arreglo de esta versión tiene una que falla si se quita el arreglo.

---

## Una nota honesta sobre el método

El primer barrido de castellano suelto en la instalación inglesa **dio cero, y estaba mal.** Comparaba con una lista de palabras castellanas escrita de memoria, y `Sistema` y `Fecha` estaban en la línea 13 del volcado de consola, fuera de esa lista.

Se sustituyó por un barrido que no puede inventarse nada: coge el **lado castellano de cada par de traducción del propio código** y lo busca tal cual en la salida inglesa. 521 textos en un sentido, 1.228 en el otro. Eso fue lo que encontró los tres últimos. La instalación inglesa final volvió con **cero**.

Si una comprobación te da un número, pregunta qué era capaz de mirar.

---

## Comprobado

Cuatro instalaciones completas en máquinas virtuales limpias —dos españolas, dos inglesas—, construidas, arrancadas, instaladas y leídas línea por línea desde el disco después. Última prueba inglesa: 4 de 4 aplicaciones instaladas, 0 fallidas, cero fugas de castellano, cero errores.

- **51 / 51** baterías de prueba
- **32 / 32** comprobaciones del proyecto
- Comprobador de ISO: **8 / 8**, veredicto verde

**Changelog completo:** [CHANGELOG.md](CHANGELOG.md)
