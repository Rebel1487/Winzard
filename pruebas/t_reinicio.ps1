# =====================================================================
#  Detectar "hay que reiniciar" por CODIGO, nunca por texto
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El mismo concepto tenia DOS implementaciones incompatibles a 40 lineas
#  de distancia. Una miraba el codigo de salida (correcto). La otra
#  buscaba la palabra ESPAÑOLA 'reinici' dentro de un mensaje YA
#  TRADUCIDO.
#
#  Resultado: con el programa en ingles, el aviso de "tienes que
#  reiniciar" no salia nunca y el contador se quedaba a cero.
#
#  REGLA QUE ESTA PRUEBA DEFIENDE:
#  ningun contador de estado puede depender de un literal traducido.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Aviso de reinicio: por codigo, no por idioma ===' -ForegroundColor Cyan

# =====================================================================
#  SE EJECUTAN LAS DOS LINEAS REALES, NO UNA COPIA
# ---------------------------------------------------------------------
#  Aqui habia una REPLICA de la clasificacion, con la nota "replica de lo
#  implementado". Una replica no prueba el producto: prueba la replica.
#  Si manana alguien volviera a decidir el reinicio mirando el texto, la
#  replica seguiria en verde -- y ese es, literalmente, el fallo que esta
#  prueba dice defender.
#
#  Se extraen del fichero real las DOS lineas que deciden, y se ejecutan.
$fuente = [IO.File]::ReadAllLines($script:FicheroWpi)
$lnHex = @($fuente | Where-Object { $_ -match '^\s*\$resultHex = if \(\$null -eq \$rawEc\)' })
$lnReb = @($fuente | Where-Object { $_ -match '^\s*\$isRebootResult = \(' })
Probar 'se localiza el calculo real del codigo' '1' $lnHex.Count
Probar 'se localiza la decision real de reinicio' '1' $lnReb.Count
if ($lnHex.Count -ne 1 -or $lnReb.Count -ne 1) {
    Write-Host '  No se pudieron extraer: se aborta antes de medir una copia.' -ForegroundColor Red
    exit (Resumen 'Aviso de reinicio')
}
# Y que decidan por CODIGO, no por texto: es la regla que da sentido a todo.
# Se miran solo los LITERALES ENTRECOMILLADOS de la linea, no la linea
# entera: la variable se llama $isRebootResult y "Reboot" esta en su
# nombre, que es un nombre, no un texto traducible.
$literales = @([regex]::Matches($lnReb[0], "'([^']*)'") | ForEach-Object { $_.Groups[1].Value })
Probar 'la decision se toma sobre literales, no sobre prosa' 'True' `
    ([bool](@($literales).Count -ge 2))
Probar 'y ninguno de esos literales es texto traducible' 'True' `
    ([bool](@($literales | Where-Object { $_ -notmatch '^0x[0-9A-Fa-f]{8}$' }).Count -eq 0))

$EsReinicio = [scriptblock]::Create(@"
param(`$rawEc)
$($lnHex[0])
$($lnReb[0])
return `$isRebootResult
"@)
function EsReinicio { param($CodigoSalida) return (& $script:BloqueReinicio $CodigoSalida) }
$script:BloqueReinicio = $EsReinicio

# Mensajes tal como los compone el programa en cada idioma.
function MensajeDe {
    param([int]$Codigo, [string]$Idioma)
    switch ($Codigo) {
        3010 { if ($Idioma -eq 'es') { 'instalada; requiere reiniciar el equipo' } else { 'installed; a reboot is required' } }
        1641 { if ($Idioma -eq 'es') { 'instalada; el instalador va a reiniciar' } else { 'installed; the installer will reboot' } }
        0    { if ($Idioma -eq 'es') { 'instalada correctamente' }                else { 'installed successfully' } }
        1618 { if ($Idioma -eq 'es') { 'otro instalador en curso' }               else { 'another installer is running' } }
        1603 { if ($Idioma -eq 'es') { 'error grave durante la instalacion' }     else { 'fatal error during installation' } }
    }
}

foreach ($c in @(3010, 1641, 0, 1618, 1603)) {
    $esperado = ($c -eq 3010 -or $c -eq 1641)
    foreach ($idioma in @('es', 'en')) {
        Probar ("codigo {0}, idioma {1}" -f $c, $idioma) $esperado (EsReinicio $c)
    }
}

# --- Un codigo de salida ilegible NO puede contar como reinicio ---
# Si no se pudo leer el resultado, no se sabe nada. Inventarse un aviso
# seria tan deshonesto como ocultarlo.
Probar 'codigo de salida ilegible (nulo)' $false (EsReinicio $null)

# --- Y la comprobacion que demuestra POR QUE se cambio ---
# El metodo viejo se deja aqui a proposito: si alguien vuelve a
# implementarlo por texto, esta prueba enseña exactamente que se rompe.
$falloViejo = 0
foreach ($c in @(3010, 1641)) {
    foreach ($idioma in @('es', 'en')) {
        $viejo = [bool]((MensajeDe $c $idioma) -match 'reinici')
        if (-not $viejo) { $falloViejo++ }
    }
}
Probar 'el metodo VIEJO por texto fallaba en ingles' '2' $falloViejo

exit (Resumen 'Aviso de reinicio')
