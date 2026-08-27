# =====================================================================
#  El primer arranque no llama a funciones que todavia no existen
# ---------------------------------------------------------------------
#  EL FALLO QUE ENCONTRO ESTA PRUEBA
#  En PowerShell una funcion tiene que estar definida CUANDO SE EJECUTA
#  LA LLAMADA. No basta con que aparezca en el fichero: si el guion pasa
#  por la llamada antes de pasar por la definicion, no existe.
#
#  WPI_Moderno.ps1 tiene dos caminos muy distintos:
#
#    LA VENTANA        se ejecuta el fichero entero, se define todo, y
#                      luego el usuario pulsa botones. Todo esta ahi.
#
#    EL PRIMER ARRANQUE  entra por el bloque desatendido, hace su trabajo
#                      y TERMINA. Nunca llega al final del fichero.
#
#  El traductor Tr estaba definido 4.500 lineas DESPUES del bloque
#  desatendido. En la ventana funcionaba. En el primer arranque, no.
#
#  Lo que se veia en una instalacion inglesa real, por cada tweak:
#
#      Tr : The term 'Tr' is not recognized as the name of a cmdlet,
#      function, script file, or operable program.
#      At C:\WPI\WPI_Moderno.ps1:5687 char:31
#      +     W info ('>>> {0}' -f (Tr $t.Name))
#
#  Seis lineas rojas por tweak, y el nombre del tweak sin imprimir. Lo
#  peor: el fallo lo introdujo un ARREGLO ANTERIOR -- el que traducia el
#  nombre del tweak al imprimirlo.
#
#  Y no lo cazaba nada, porque el analizador de sintaxis no comprueba el
#  ORDEN DE EJECUCION, y las pruebas extraen funciones sueltas: en
#  aislamiento no se nota.
#
#  COMO SE COMPRUEBA
#  Se localiza la linea del disparo desatendido. Todo lo que ese camino
#  llame -- directamente o a traves de otras funciones -- tiene que estar
#  definido ANTES de esa linea.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El primer arranque no llama a fantasmas ===' -ForegroundColor Cyan

$ast = [System.Management.Automation.Language.Parser]::ParseFile($script:FicheroWpi, [ref]$null, [ref]$null)

# --- 1) Donde arranca el modo desatendido ---
# Es el 'if' de nivel de script que decide entrar en el camino sin ventana.
$lineas = [IO.File]::ReadAllLines($script:FicheroWpi)
$lineaDisparo = 0
for ($i = 0; $i -lt $lineas.Count; $i++) {
    if ($lineas[$i] -match '^if \(\$Preset -or \$Tweaks -or \$Debloat -or \$Update -or \$ProfilePath\)') {
        $lineaDisparo = $i + 1
        break
    }
}
Probar 'se localiza el disparo del modo desatendido' 'True' ($lineaDisparo -gt 0)
if ($lineaDisparo -le 0) { exit (Resumen 'Primer arranque sin fantasmas') }
Write-Host ('         (el modo desatendido arranca en la linea {0})' -f $lineaDisparo) -ForegroundColor DarkGray

# --- 2) Cada funcion, con la linea donde queda definida ---
$defs = @{}
foreach ($f in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
    # Solo las de nivel de script cuentan: una funcion anidada dentro de
    # otra no existe hasta que se ejecuta la de fuera.
    if (-not $defs.ContainsKey($f.Name)) { $defs[$f.Name] = $f.Extent.StartLineNumber }
    elseif ($f.Extent.StartLineNumber -lt $defs[$f.Name]) { $defs[$f.Name] = $f.Extent.StartLineNumber }
}
Probar 'hay funciones que revisar' 'True' ($defs.Count -ge 100)

# --- 3) Que llama el camino desatendido, en cadena ---
# Se parte de las ordenes que hay DESPUES del disparo y se sigue el hilo
# hacia dentro de cada funcion propia que se invoque.
function Get-LlamadasDe {
    param($Ast, [int]$Desde, [int]$Hasta)
    return @($Ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true) |
             Where-Object { $_.Extent.StartLineNumber -ge $Desde -and $_.Extent.StartLineNumber -le $Hasta } |
             ForEach-Object { $_.GetCommandName() } | Where-Object { $_ })
}

# SOLO EL BLOQUE DESATENDIDO, no todo lo que va detras.
# El primer intento tomo desde el disparo hasta el final del fichero y
# se trajo la ventana entera: 184 falsos avisos. El camino desatendido
# es el CUERPO de ese if, y termina donde termina el if.
$ifDesatendido = @($ast.FindAll({ param($n)
    $n -is [System.Management.Automation.Language.IfStatementAst] -and
    $n.Extent.StartLineNumber -eq $lineaDisparo
}, $true)) | Select-Object -First 1
Probar 'se acota el bloque desatendido' 'True' ($null -ne $ifDesatendido)
if (-not $ifDesatendido) { exit (Resumen 'Primer arranque sin fantasmas') }
$finBloque = $ifDesatendido.Extent.EndLineNumber
Write-Host ('         (el bloque desatendido va de la {0} a la {1})' -f $lineaDisparo, $finBloque) -ForegroundColor DarkGray

$porVisitar = New-Object System.Collections.Generic.Queue[string]
$vistas = @{}
foreach ($c in (Get-LlamadasDe -Ast $ifDesatendido -Desde 0 -Hasta 999999)) {
    if ($defs.ContainsKey($c)) { $porVisitar.Enqueue($c) }
}
$arranque = $porVisitar.Count
Probar 'el camino desatendido llama a funciones propias' 'True' ($arranque -ge 3)

$funcionesDelCamino = @{}
while ($porVisitar.Count -gt 0) {
    $n = $porVisitar.Dequeue()
    if ($vistas.ContainsKey($n)) { continue }
    $vistas[$n] = $true
    $funcionesDelCamino[$n] = $defs[$n]
    $fn = $ast.FindAll({ param($x)
        $x -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $x.Name -eq $n
    }, $true) | Select-Object -First 1
    if (-not $fn) { continue }
    foreach ($c in (Get-LlamadasDe -Ast $fn -Desde 0 -Hasta 999999)) {
        if ($defs.ContainsKey($c) -and -not $vistas.ContainsKey($c)) { $porVisitar.Enqueue($c) }
    }
}
Write-Host ('         (funciones alcanzables desde el primer arranque: {0})' -f $funcionesDelCamino.Count) -ForegroundColor DarkGray
Probar 'la cadena de llamadas se sigue de verdad' 'True' ($funcionesDelCamino.Count -ge 20)

# --- 4) Ninguna se define DESPUES del disparo ---
# UNA EXCEPCION, Y CON CANDADO.
# Show-WpiMessage se alcanza desde Test-WpiShouldProcess, pero solo dentro
# de 'if ($script:WpiGuiViva)' -- es decir, con la ventana abierta, que es
# justo cuando el fichero ya se ha leido entero y la funcion existe. En el
# primer arranque esa rama no se pisa nunca. Y por si acaso, la llamada va
# dentro de un try que deniega si algo falla.
#
# La exencion NO se da por buena a ciegas: mas abajo se comprueba que ese
# guardia sigue estando. Si alguien lo quita, la exencion deja de valer.
$exentas = @('Show-WpiMessage')

$tarde = @()
foreach ($n in $funcionesDelCamino.Keys) {
    if ($exentas -contains $n) { continue }
    if ($funcionesDelCamino[$n] -gt $lineaDisparo) {
        $tarde += ('{0} se define en la linea {1}, pero el primer arranque empieza en la {2}' -f $n, $funcionesDelCamino[$n], $lineaDisparo)
    }
}
foreach ($t in $tarde) { Write-Host ('         ' + $t) -ForegroundColor Yellow }
Probar 'ninguna funcion del camino se define demasiado tarde' '0' $tarde.Count

# --- 5) Y las tres que importan, por su nombre ---
# El barrido de arriba es lo general; esto es el candado concreto sobre
# lo que ya fallo una vez.
foreach ($n in @('Tr', 'L2', 'Repair-WpiText')) {
    Probar ($n + ' esta definida antes del primer arranque') 'True' `
        ([bool]($defs.ContainsKey($n) -and $defs[$n] -lt $lineaDisparo))
}
# El diccionario tambien: Tr sin tabla devuelve el castellano tal cual,
# que es exactamente el fallo que Tr venia a arreglar.
$lineaMapa = 0
for ($i = 0; $i -lt $lineas.Count; $i++) {
    # Vale tanto el @{} de antes como el diccionario ordinal de ahora: lo
    # que se comprueba es DONDE nace la tabla, no de que tipo es.
    if ($lineas[$i] -match '^\$script:TrMap = ') { $lineaMapa = $i + 1; break }
}
Probar 'el diccionario se llena antes del primer arranque' 'True' `
    ([bool]($lineaMapa -gt 0 -and $lineaMapa -lt $lineaDisparo))
$ultimaClave = 0
for ($i = 0; $i -lt $lineas.Count; $i++) {
    if ($lineas[$i] -match "^\`$script:TrMap\['") { $ultimaClave = $i + 1 }
}
Probar 'y la ULTIMA clave tambien (no solo la primera)' 'True' `
    ([bool]($ultimaClave -gt 0 -and $ultimaClave -lt $lineaDisparo))

# --- 6) El candado de la unica exencion ---
# Show-WpiMessage se exime porque solo se llama con la ventana viva. Si ese
# guardia desapareciera, el primer arranque intentaria abrir un MessageBox
# que no existe todavia -- y volveriamos al bloque rojo en consola.
$puerta = Get-FuncionReal -Nombre 'Test-WpiShouldProcess'
Probar 'la llamada a Show-WpiMessage sigue protegida por la ventana' 'True' `
    ([bool]($puerta -match 'if \(\$script:WpiGuiViva\)'))
$posGuardia = $puerta.IndexOf('$script:WpiGuiViva')
$posAviso   = $puerta.IndexOf('Show-WpiMessage')
Probar 'y el guardia va ANTES de la llamada' 'True' `
    ([bool]($posGuardia -ge 0 -and $posAviso -gt $posGuardia))

exit (Resumen 'Primer arranque sin fantasmas')
