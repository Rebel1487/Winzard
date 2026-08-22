# =====================================================================
# El parseador de tablas: TODAS sus salidas devuelven una coleccion
# ---------------------------------------------------------------------
# QUE PROTEGE ESTA PRUEBA
#
# En PowerShell, devolver una coleccion con 'return $lista' la DESENVUELVE.
# Para devolverla entera hay que escribir 'return ,$lista'. Esa coma no es
# un adorno: es la diferencia entre devolver una tabla y devolver sus
# celdas sueltas.
#
# En este proyecto esa coma que falta ya ha provocado DOS fallos reales.
# El ultimo, en el propio Parse-WingetTable: con una sola fila de datos
# PowerShell desenvolvia dos veces y el llamador recibia cadenas donde
# esperaba filas. Medido:
#
#     sin coma, 1 fila -> 2 elementos, el primero una CADENA
#     con coma, 1 fila -> 1 elemento,  el primero una FILA
#
# Se arreglo la salida buena y quedaron CINCO salidas tempranas sin la
# coma. Eran inocuas -- en esas rutas la lista siempre esta vacia -- pero
# eran inocuas por casualidad, no por diseno, y dentro de la MISMA
# funcion habia una salida vacia escrita con coma y cinco sin ella.
#
# La prueba tiene dos mitades:
#
#   A) GUARDIAN por arbol sintactico: ninguna salida de coleccion puede
#      perder la coma. Si manana se anade una salida temprana nueva y se
#      olvida, esto lo canta antes de que llegue a fallar.
#
#   B) COMPORTAMIENTO: se recorre CADA UNA de las cinco rutas tempranas
#      con una entrada que la provoque, y se comprueba que devuelven una
#      coleccion de verdad y no $null. Y se comprueba que los dos
#      patrones que usan los llamadores reales siguen dando lo mismo que
#      antes: esa es la prueba de que no hay regresion.
#
# No se ejecuta winget: las tablas son texto fabricado aqui.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Salidas del parseador de tablas de winget ===' -ForegroundColor Cyan

$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($script:FicheroWpi, [ref]$null, [ref]$errs)
if ($errs -and $errs.Count -gt 0) { throw "El fichero tiene $($errs.Count) error(es) de sintaxis" }

# =====================================================================
#  A) GUARDIAN: ninguna salida de coleccion sin la coma
# =====================================================================
$fn = @($ast.FindAll({
    param($n)
    $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
    $n.Name -eq 'Parse-WingetTable'
}, $true)) | Select-Object -First 1
Probar 'se localiza el parseador' 'True' ([string][bool]$fn)

$sinComa = New-Object System.Collections.ArrayList
$conComa = 0
$booleanos = 0
foreach ($r in @($fn.FindAll({
    param($n) $n -is [System.Management.Automation.Language.ReturnStatementAst]
}, $true))) {
    $txt = $r.Extent.Text.Trim()
    # Los booleanos son de Is-Sep, la funcion anidada que decide si una linea es
    # el separador de la tabla. Devuelven $true/$false y NO deben llevar coma:
    # exigirsela seria un falso positivo.
    if ($txt -match '^return\s+\$(true|false)\b') { $booleanos++; continue }
    if ($txt -match '^return\s*,') { $conComa++; continue }
    [void]$sinComa.Add(('L{0}: {1}' -f $r.Extent.StartLineNumber, $txt))
}
Write-Host ('         (salidas de coleccion: {0}; booleanos de Is-Sep: {1})' -f $conComa, $booleanos) -ForegroundColor DarkGray
# Sin este ancla, si el arbol no encontrara ninguna salida la comprobacion de
# abajo daria 0 sin haber mirado nada: el falso OK de siempre.
Probar 'se han inspeccionado salidas de verdad' 'True' ([string]($conComa -ge 7))
Probar 'los booleanos de Is-Sep siguen ahi'     '3'    ([string]$booleanos)
Probar 'salidas de coleccion SIN la coma'       '0'    $sinComa.Count
foreach ($s in $sinComa) { Write-Host ('         ' + $s) -ForegroundColor Yellow }

# =====================================================================
#  B) COMPORTAMIENTO: las cinco rutas tempranas, una a una
# =====================================================================
. ([scriptblock]::Create((Get-CodigoFunciones 'Parse-WingetTable')))

# Cada entrada esta fabricada para caer por una puerta DISTINTA. Si dos cayeran
# por la misma, una de las cinco se quedaria sin probar sin que se notara.
$sep = '-' * 20
$rutas = @(
    @{ Puerta = 'entrada vacia';                   Raw = '' }
    @{ Puerta = 'sin linea separadora';            Raw = ("Nombre  Id`nalgo  otro") }
    @{ Puerta = 'nada antes del separador';        Raw = ("`n" + $sep) }
    @{ Puerta = 'la cabecera es un error';         Raw = ("Error: no se pudo consultar`n" + $sep + "`nfila  x") }
    @{ Puerta = 'cabecera de una sola columna';    Raw = ("Nombre`n" + $sep + "`nfila") }
)

foreach ($r in $rutas) {
    $res = Parse-WingetTable $r.Raw
    # LO QUE CAMBIA CON LA COMA: sin ella esto era $null.
    Probar ('{0}: NO devuelve nulo' -f $r.Puerta) 'False' ([string]($null -eq $res))
    # Y sigue siendo una coleccion vacia, que es la respuesta correcta.
    Probar ('{0}: 0 filas' -f $r.Puerta)          '0'     ([string]@($res).Count)
}

# --- Los DOS patrones que usan los llamadores reales, sin regresion ---
# Seis de los siete sitios que llaman al parseador hacen foreach; el septimo
# hace @($filas).Count. Los dos tienen que seguir dando lo mismo que antes del
# cambio, o habriamos arreglado la coma rompiendo a los llamadores.
foreach ($r in $rutas) {
    $n = 0
    foreach ($fila in (Parse-WingetTable $r.Raw)) { $n++ }
    Probar ('{0}: el foreach del llamador itera 0 veces' -f $r.Puerta) '0' ([string]$n)
}

# =====================================================================
#  C) La salida BUENA sigue funcionando (la que ya se arreglo)
# =====================================================================
# Es el caso que de verdad fallaba, y el que no se puede romper al tocar el
# resto: una tabla con UNA sola fila.
$unaFila = "Nombre                Id            Version`n" + ('-' * 45) + "`nGit                   Git.Git       2.51.0"
$res = Parse-WingetTable $unaFila
Probar 'tabla de UNA fila: 1 fila'           '1' ([string]@($res).Count)
# Y el primer elemento tiene que ser una FILA, no una cadena. Este es
# literalmente el sintoma del fallo que se arreglo.
$primero = @($res)[0]
Probar 'tabla de UNA fila: el primero NO es una cadena' 'False' ([string]($primero -is [string]))
Probar 'tabla de UNA fila: tiene 3 celdas'   '3' ([string]@($primero).Count)
Probar 'tabla de UNA fila: la celda del id'  'Git.Git' ([string]@($primero)[1])

# Dos filas, para comprobar que no se ha roto el caso que nunca fallaba.
#
# OJO, ERROR QUE YA SE COMETIO EN ESTA PRUEBA: hay que ASIGNAR el resultado antes
# de contarlo. Contarlo en linea -- @(Parse-WingetTable $x).Count -- cuenta el
# ENVOLTORIO y da 1 siempre, porque con la coma la funcion devuelve la lista como
# UN objeto. La primera version de esta prueba lo contaba en linea y daba 1 donde
# debia dar 2. La prueba de 'cero actualizaciones' ya dejo escrita esta trampa en
# un comentario; la volvi a pisar igual.
$dosFilas = $unaFila + "`nCurl                  cURL.cURL     8.11.0"
$resDos = Parse-WingetTable $dosFilas
Probar 'tabla de DOS filas: 2 filas' '2' ([string]@($resDos).Count)
$nDos = 0; foreach ($f in $resDos) { $nDos++ }
Probar 'tabla de DOS filas: el foreach itera 2 veces' '2' ([string]$nDos)

# Tabla bien formada con CERO filas de datos
$cero = "Nombre                Id            Version`n" + ('-' * 45)
$res = Parse-WingetTable $cero
Probar 'tabla valida sin filas: NO devuelve nulo' 'False' ([string]($null -eq $res))
Probar 'tabla valida sin filas: 0 filas'          '0'     ([string]@($res).Count)

# Y la salida que corta al encontrar un error DENTRO de la tabla: ya llevaba
# coma, y tiene que seguir llevandola.
$conError = "Nombre                Id            Version`n" + ('-' * 45) + "`nGit                   Git.Git       2.51.0`nError: se perdio la conexion"
$res = Parse-WingetTable $conError
Probar 'error a mitad de tabla: NO devuelve nulo' 'False' ([string]($null -eq $res))
Probar 'error a mitad de tabla: descarta todo'    '0'     ([string]@($res).Count)

# =====================================================================
#  D) CONTROL: que se vea que la coma es lo que marca la diferencia
# =====================================================================
# Se reconstruye a mano el ANTES y el DESPUES en pequeno. Si estos dos casos
# dieran lo mismo, es que en esta version de PowerShell la coma no hace nada y
# toda la prueba estaria midiendo humo.
function __SinComa { $l = New-Object System.Collections.ArrayList; [void]$l.Add(@('a','b','c')); return $l }
function __ConComa { $l = New-Object System.Collections.ArrayList; [void]$l.Add(@('a','b','c')); return ,$l }
# Asignado, como lo hace el llamador real. Medido en esta maquina:
#   SIN coma, 1 fila -> tipo Object[]   @().Count=3   el primero es una CADENA
#   CON coma, 1 fila -> tipo ArrayList  @().Count=1   el primero es una FILA
# Eso es el fallo entero, en dos lineas.
$__sin = __SinComa
$__con = __ConComa
Probar 'control: SIN coma una fila se desenvuelve en celdas' '3'     ([string]@($__sin).Count)
Probar 'control: SIN coma el primero pasa a ser cadena'      'True'  ([string](@($__sin)[0] -is [string]))
Probar 'control: CON coma una fila se conserva'              '1'     ([string]@($__con).Count)
Probar 'control: CON coma el primero sigue siendo una fila'  'False' ([string](@($__con)[0] -is [string]))
# Y el foreach, que es lo que hacen seis de los siete llamadores: sin la coma
# iteraria sobre las CELDAS creyendo que son filas.
$__n = 0; foreach ($f in $__sin) { $__n++ }
Probar 'control: SIN coma el foreach itera sobre las celdas' '3' ([string]$__n)
$__n = 0; foreach ($f in $__con) { $__n++ }
Probar 'control: CON coma el foreach itera sobre las filas'  '1' ([string]$__n)

function __VacioSinComa { $l = New-Object System.Collections.ArrayList; return $l }
function __VacioConComa { $l = New-Object System.Collections.ArrayList; return ,$l }
$__vs = __VacioSinComa
$__vc = __VacioConComa
Probar 'control: SIN coma la lista vacia era nula' 'True'  ([string]($null -eq $__vs))
Probar 'control: CON coma la lista vacia existe'   'False' ([string]($null -eq $__vc))

# =====================================================================
#  E) EL SEGUNDO PARSEADOR: por que a ese NO se le puso la coma
# =====================================================================
# Buscando los cinco 'return' del primer parseador aparecio un SEGUNDO parseador,
# Get-WingetListRows, con exactamente el mismo patron: cinco salidas sin la coma,
# y ademas la salida BUENA tampoco la lleva. No estaba en el informe de auditoria.
#
# La primera reaccion es "es el mismo fallo". NO LO ES, y la diferencia esta en
# que hay DENTRO de la lista:
#     Parse-WingetTable  -> cada elemento es una LISTA de celdas
#     Get-WingetListRows -> cada elemento es un OBJETO {Name;Id}
#
# Sin la coma, PowerShell desenvuelve UN nivel. Si dentro hay listas, ese nivel se
# come la fila. Si dentro hay objetos, el objeto no es enumerable y sobrevive.
#
# Se dejo SIN TOCAR a proposito: anadir la coma cambiaria el caso de cero filas de
# $null a una lista vacia, y eso si es un cambio observable a cambio de nada.
#
# Pero se comprueba su COMPORTAMIENTO con 0, 1 y 2 filas. Se hace por
# comportamiento y no por estructura a proposito: si algun dia esas filas pasan a
# ser listas en vez de objetos, la comprobacion falla sin que nadie tenga que
# acordarse de venir aqui a cambiar una regla.
. ([scriptblock]::Create((Get-CodigoFunciones 'Get-WingetListRows')))

$sep2 = '-' * 45
$tabla0 = "Nombre                Id            Version`n" + $sep2
$tabla1 = $tabla0 + "`nGit                   Git.Git       2.51.0"
$tabla2 = $tabla1 + "`nCurl                  cURL.cURL     8.11.0"

foreach ($c in @(
    @{ Caso = '0 filas'; Raw = $tabla0; N = 0 }
    @{ Caso = '1 fila';  Raw = $tabla1; N = 1 }
    @{ Caso = '2 filas'; Raw = $tabla2; N = 2 }
)) {
    $res = Get-WingetListRows $c.Raw
    $n = 0; foreach ($f in $res) { $n++ }
    Probar ('segundo parseador, {0}: el foreach itera bien' -f $c.Caso) ([string]$c.N) ([string]$n)
    Probar ('segundo parseador, {0}: el recuento cuadra' -f $c.Caso)    ([string]$c.N) ([string]@($res).Count)
}

# Y lo que de verdad importa del caso de UNA fila: que el objeto llegue entero.
# Si el desenvolvido lo estropeara, esto seria una cadena y .Id vendria vacio.
$res = Get-WingetListRows $tabla1
$fila = @($res)[0]
Probar 'segundo parseador, 1 fila: NO es una cadena' 'False'   ([string]($fila -is [string]))
Probar 'segundo parseador, 1 fila: el nombre llega'  'Git'     ([string]$fila.Name)
Probar 'segundo parseador, 1 fila: el id llega'      'Git.Git' ([string]$fila.Id)

exit (Resumen 'Salidas del parseador')
