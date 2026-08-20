# =====================================================================
#  Estado de winget: no afirmar lo que no se ha comprobado
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Una sola variable booleana mezclaba dos cosas distintas:
#      "se comprobo y no esta"   y   "no se llego a comprobar"
#
#  Con -ExportCatalog, -SelfTestGui o -BuildIsoKit quedaba en falso SIN
#  HABER MIRADO NADA, y eso acababa ESCRITO en primer_arranque_OK.txt
#  como "winget: NO disponible".
#
#  Una afirmacion falsa en un fichero de diagnostico. En un proyecto cuya
#  bandera es "nada de falsos OK", eso era un falso NO -- igual de malo.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Estado de winget: comprobado / no comprobado / ausente ===' -ForegroundColor Cyan

$Lang = 'es'
function L2 { param([string]$es, [string]$en) if ($Lang -eq 'en') { $en } else { $es } }
. ([scriptblock]::Create((Get-CodigoFunciones 'Get-WpiWingetEstadoTexto')))

function Resolver {
    param([switch]$DryRun, [switch]$ExportCatalog, [switch]$SelfTestGui, [switch]$BuildIsoKit, $WingetResponde)
    $sinResolver = ($DryRun -or $SelfTestGui -or $ExportCatalog -or $BuildIsoKit)
    if ($sinResolver) {
        $script:WingetEstado = 'NoComprobado'
        return [bool]$DryRun
    }
    $ok = [bool]$WingetResponde
    $script:WingetEstado = if ($ok) { 'Disponible' } else { 'NoDisponible' }
    return $ok
}

# --- Los modos que SI comprueban ---
$null = Resolver -WingetResponde $true
Probar 'modo normal, winget presente' 'Disponible' $script:WingetEstado
Probar '  texto corto' 'OK' (Get-WpiWingetEstadoTexto -Corto)

$null = Resolver -WingetResponde $false
Probar 'modo normal, winget ausente' 'NoDisponible' $script:WingetEstado
Probar '  texto corto' 'NO disponible' (Get-WpiWingetEstadoTexto -Corto)

# --- Los modos que NO comprueban: NINGUNO puede afirmar nada ---
foreach ($m in @('DryRun', 'ExportCatalog', 'SelfTestGui', 'BuildIsoKit')) {
    $p = @{ $m = $true }
    $null = Resolver @p
    Probar ("modo -{0}: no se comprobo" -f $m) 'NoComprobado' $script:WingetEstado
    Probar ("  texto corto de -{0}" -f $m) 'no comprobado' (Get-WpiWingetEstadoTexto -Corto)
}

# --- El texto tambien existe en ingles ---
$Lang = 'en'
$script:WingetEstado = 'NoComprobado'
Probar 'en ingles hay texto para no comprobado' 'not checked (this mode does not resolve it)' (Get-WpiWingetEstadoTexto)
$script:WingetEstado = 'Disponible'
Probar 'en ingles hay texto para disponible' 'enabled' (Get-WpiWingetEstadoTexto)
$Lang = 'es'

# --- Lo que de verdad se defiende: cero afirmaciones sin comprobar ---
$mentiras = 0
foreach ($m in @('DryRun', 'ExportCatalog', 'SelfTestGui', 'BuildIsoKit')) {
    # OJO: esparcir parametros necesita una VARIABLE (@p), no una tabla
    # escrita en linea. 'Resolver @{...}' pasaria la tabla como argumento
    # posicional y la prueba mediria otra cosa -- que es justo lo que
    # paso la primera vez que se escribio esto.
    $p = @{ $m = $true }
    $null = Resolver @p
    if ((Get-WpiWingetEstadoTexto -Corto) -ne 'no comprobado') { $mentiras++ }
}
Probar 'afirmaciones sin haber comprobado' '0' $mentiras

exit (Resumen 'Estado de winget')
