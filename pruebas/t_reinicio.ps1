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

# Replica de la clasificacion implementada.
#   0x00000BC2 = 3010  reinicio requerido
#   0x00000669 = 1641  el instalador inicia el reinicio
function EsReinicio {
    param($CodigoSalida)
    $hex = if ($null -eq $CodigoSalida) { '' } else { '0x{0:X8}' -f [int]$CodigoSalida }
    return ($hex -eq '0x00000BC2' -or $hex -eq '0x00000669')
}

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
