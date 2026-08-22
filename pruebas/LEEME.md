# Pruebas de Winzard

## Ejecutarlas

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\Ejecutar_Pruebas.ps1
```

Sale con **0** si todo pasa y con **1** si algo falla, así que sirve para integración continua.

Para una sola: `-Filtro duplicados`

---

## Son seguras en cualquier equipo

**Ninguna prueba ejecuta winget, instala nada, toca el registro ni carga la aplicación entera.** Extraen la función real del fichero y la prueban en aislamiento.

Las de `t_argumentos.ps1` sí lanzan procesos hijo de verdad, pero son inofensivos: un guion temporal que solo imprime lo que ha recibido.

---

## Por qué existen, además del verificador

Son dos cosas distintas y hacen falta las dos:

| | Qué hace |
|---|---|
| `Verificar_Proyecto.ps1` | Mira el proyecto **sin ejecutarlo**: codificación, sumas de verificación, traducciones, sintaxis |
| `pruebas\Ejecutar_Pruebas.ps1` | **Ejecuta** las funciones y comprueba que hacen lo que dicen |

El verificador llegó a decir **"28 de 28 correctos"** mientras nueve avisos de la aplicación estaban solo en español: esas cadenas quedaban fuera de lo que sabía mirar.

> **El número medía al verificador, no al producto.** Estas pruebas existen para cubrir ese hueco.

---

## Qué protege cada una

| Prueba | Qué defiende |
|---|---|
| `t_buscar_log` | El buscador de registros de winget. **Estuvo roto de forma incondicional**: no podía devolver una ruta nunca, porque la variable se llamaba `$matches` (automática de PowerShell) y un `catch {}` vacío ocultaba la excepción |
| `t_duplicados` | Que un identificador repetido **no se instale dos veces**. Incluye el caso "sin duplicados no cambia nada", que es el que descarta regresiones |
| `t_reinicio` | Que el aviso de reinicio se decida **por código y no por texto traducido**. Antes buscaba la palabra española `reinici` y en inglés no salía nunca |
| `t_argumentos` | Que al relanzarse no se pierdan parámetros. Incluye el caso que **mataba al proceso hijo** y hacía desaparecer el programa |
| `t_estado_winget` | Que no se escriba **"winget: NO disponible" sin haberlo comprobado** en un fichero de diagnóstico |
| `t_enlaces_readme` | Enlaces internos rotos y emojis que no se ven en Windows 10 |
| `t_cero_actualizaciones` | Que "no hay actualizaciones" se decida **por estructura de la salida de winget y no por frases en inglés o español**: en un Windows en alemán o francés el criterio antiguo informaba "error de consulta" en un equipo sano |
| `t_consentimiento` | Que **no se toque nada antes de pedir permiso**: el orden real de las llamadas se comprueba sobre el código, no sobre la intención |
| `t_carpeta_registros` | Que la carpeta de registros se cree en modo normal y **NO se cree en simulación ni con `-WhatIf`** |
| `t_version_instalada` | Que al leer la versión instalada **el identificador empareje en su columna** y no en cualquier palabra de la fila. Antes, con un identificador incompleto, devolvía el propio identificador como si fuera un número de versión |
| `t_barrera_worker` | Que la barrera del worker **cuadre contador y lista de fallos** (antes decía "Fallidas: 1" con la viñeta vacía) y que sigan en pie las puertas que la hacen inalcanzable |
| `t_simulacion_primer_arranque` | Que el modo simulación **no toque el sistema** en la fase final del primer arranque. Ahí `Checkpoint-Computer` creaba un punto de restauración de verdad (ese comando **no** admite `-WhatIf`) y el informe se escribía con una API de .NET, que `-WhatIf` no puede frenar |
| `t_i18n_huecos` | Las tres formas de fuga de idioma que el verificador **no puede ver**: rótulos que viajan como argumento, ayudas buscadas por el texto ya traducido, y títulos de ventana |
| `t_rutas_literales` | Que una ruta con **corchetes en el nombre** (`C:\apps[old]\preset.txt`, `Drivers [Realtek]`) no haga que el programa diga *"no existe"* sobre un archivo que sí está. PowerShell trata `[ ]` como comodines, y sin `-LiteralPath` el diagnóstico era engañoso |
| `t_salidas_parseador` | Que **ninguna salida del parseador de tablas pierda la coma** del `return`. Sin ella PowerShell desenvuelve la colección, y con **una sola fila** el llamador recibe las celdas sueltas como cadenas en vez de una fila. Ese fallo ya se produjo **dos veces** aquí. Cubre las 5 salidas tempranas una a una, y además comprueba por qué el **segundo** parseador (`Get-WingetListRows`) no necesita la coma |
| `t_ayuda_cli` | Que **ningún parámetro quede a oscuras**: los 16 declarados tienen su explicación en la ayuda incorporada (`Get-Help`), en los dos idiomas, y aparecen en el manual de cada idioma. Antes la cabecera describía 6 y `Get-Help` no describía nada. También vigila que no se pierdan los dos avisos de lo que hoy puede estropear un equipo |
| `t_seleccion_cli` | Que un trozo de palabra en `-Tweaks` / `-Debloat` **identifique algo** en vez de barrer el catálogo. Antes `-Tweaks "a"` aplicaba **86 de 86** ajustes, lo mismo que `-Tweaks all`. Comprueba las dos barreras por separado, que el uso normal sigue funcionando, y que `preset_tweaks.txt` completo (el del primer arranque de una ISO) sigue casando por nombre exacto y en el orden del catálogo |

---

## Añadir una prueba nueva

1. Crea `t_loquesea.ps1` en esta carpeta *(el lanzador coge todos los `t_*.ps1`)*
2. Empieza con:
   ```powershell
   . (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')
   . ([scriptblock]::Create((Get-CodigoFunciones 'MiFuncion')))
   ```
3. Un `Probar 'qué comprueba' <esperado> <obtenido>` por caso
4. Termina con `exit (Resumen 'Título')`

### Dos reglas aprendidas a base de fallar

**Extrae la función real, no la copies.** Copiarla a mano al banco de pruebas dio resultados **falsos tres veces en un solo día**: la copia se quedaba vieja o mal transcrita y las pruebas medían otra cosa. `Get-CodigoFunciones` usa el árbol sintáctico, no expresiones regulares — un intento con una expresión regular cortó una función por la mitad, en su función anidada, y devolvió media.

**Cero casos es un fallo, no un éxito.** Si una prueba revienta antes de comprobar nada, *"0 de 0 correctos"* se leería como que todo va bien. `Resumen` devuelve error en ese caso.

---

## Y prueba que tu prueba funciona

No basta con que pase. **Rompe algo a propósito y comprueba que lo caza.** Eso se hizo con todas las de esta carpeta y con el check nuevo del verificador — y de hecho una de ellas encontró un fallo que se había escapado.
