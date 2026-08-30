# =====================================================================
#  Tweaks: el contador, el perfil y el respaldo dicen la verdad
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Tres cosas distintas de la pestana de Tweaks, las tres del mismo tipo:
#  el programa hace una cosa y ensena otra.
#
#  1. EL CONTADOR EQUIVOCADO.
#     Seis sitios que cambian $script:TweakChecks -- presets, personas,
#     "Ninguno", recomendados, cargar perfil -- refrescaban Update-Count,
#     que cuenta $script:Checks, o sea las APLICACIONES. El boton de
#     Tweaks se quedaba con el numero de antes.
#
#  2. CARGAR UN PERFIL SE AUTODESMARCABA.
#     Se marcaban las casillas del perfil y DESPUES se llamaba a
#     Detect-TweakStates, que las reasigna segun el estado actual del
#     equipo. Desmarcaba justo los ajustes pendientes -- los que el perfil
#     queria aplicar -- mientras el mensaje seguia diciendo cuantos habia
#     marcado. En la primera carga el perfil no servia de nada.
#
#  3. EL RESPALDO DE IPv6 SE PISABA.
#     Cada aplicacion sobrescribia DisabledComponentsPrevio. La segunda
#     pasada guardaba el valor que habia puesto la primera, asi que
#     deshacer devolvia el valor del propio tweak, no el tuyo.
#
#  COMO SE COMPRUEBA
#  Sin abrir ventana y sin tocar el registro: se mira el codigo real y se
#  modela la secuencia aplicar/aplicar/deshacer con un registro de mentira.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Tweaks: contador, perfil y respaldo ===' -ForegroundColor Cyan

$ruta   = Join-Path $script:ProyectoRaiz 'WPI_Moderno.ps1'
$lineas = [IO.File]::ReadAllLines($ruta)

# --- 1: ningun sitio que toque TweakChecks refresca el contador de Apps ---
#  Se mira hacia atras desde cada llamada: si a menos de 15 lineas hay un
#  $script:TweakChecks, esa llamada pertenece al dominio de Tweaks.
function Contadores-Cruzados([string[]]$src) {
    $malos = @()
    for ($i = 0; $i -lt $src.Count; $i++) {
        # Los comentarios no ejecutan nada: el comentario de Update-TweakCount
        # nombra a Update-Count a proposito, y no es un contador cruzado.
        if ($src[$i].TrimStart().StartsWith('#')) { continue }
        if ($src[$i] -notmatch '\bUpdate-Count\b') { continue }
        if ($src[$i] -match 'function Update-Count') { continue }
        $desde = [Math]::Max(0, $i - 15)
        $ventana = ($src[$desde..$i] -join "`n")
        if ($ventana -match '\$script:TweakChecks') { $malos += ($i + 1) }
    }
    return @($malos)
}

$cruzados = Contadores-Cruzados $lineas
if ($cruzados.Count -gt 0) {
    foreach ($l in $cruzados) { Write-Host ('         linea ' + $l + ': toca TweakChecks y refresca el contador de Apps') -ForegroundColor Yellow }
}
Probar 'ningun sitio de Tweaks refresca el contador de Apps' '0' $cruzados.Count

# --- 2: control de mordida del barrido de arriba ---
$cebo = @(
    'foreach ($cb in $script:TweakChecks) {',
    '    $cb.IsChecked = $true',
    '}',
    'try { Update-Count } catch {}'
)
Probar 'CEBO: el barrido caza un contador cruzado puesto a proposito' '1' (Contadores-Cruzados $cebo).Count

# --- 3: cargar perfil detecta ANTES de marcar ---
$src = ($lineas -join "`n")
$m = [regex]::Match($src, '(?s)function Load-TweakProfile.*?\n\}')
Probar 'se encuentra Load-TweakProfile' 'True' $m.Success

if ($m.Success) {
    $cuerpo   = $m.Value
    $iDetecta = $cuerpo.IndexOf('Detect-TweakStates')
    $iMarca   = $cuerpo.IndexOf('foreach ($cb in $script:TweakChecks)')
    Probar 'la deteccion va antes de marcar las casillas' 'True' ([bool]($iDetecta -gt 0 -and $iMarca -gt 0 -and $iDetecta -lt $iMarca))
} else {
    Probar 'la deteccion va antes de marcar las casillas' 'True' $false
}

# --- 4: el respaldo del tweak de IPv6 no se pisa ---
Probar 'el respaldo de IPv6 mira si ya habia uno' 'True' `
    ($src.Contains('$yaHabia = (Get-ItemProperty -Path $bk -Name DisabledComponentsPrevio'))
Probar 'y solo escribe cuando no lo hay' 'True' `
    ($src.Contains('if ($null -eq $yaHabia) { Set-ItemProperty -Path $bk -Name DisabledComponentsPrevio'))

# --- 5: la secuencia aplicar / aplicar / deshacer, modelada ---
#  Registro de mentira. No se toca HKLM.
function Simular([bool]$conGuarda) {
    $reg = @{}                       # sin DisabledComponents: el estado de fabrica
    foreach ($vez in 1..2) {
        $prev  = $(if ($reg.ContainsKey('DisabledComponents')) { $reg['DisabledComponents'] } else { $null })
        $marca = $(if ($null -eq $prev) { 'ninguno' } else { [string]$prev })
        if ($conGuarda) {
            if (-not $reg.ContainsKey('Previo')) { $reg['Previo'] = $marca }
        } else {
            $reg['Previo'] = $marca
        }
        $reg['DisabledComponents'] = 33
    }
    return $reg['Previo']
}

Probar 'con guarda: el respaldo conserva el estado original'  'ninguno' (Simular $true)
Probar 'CEBO: sin guarda, la segunda pasada lo destruia'      '33'      (Simular $false)

exit (Resumen 'Tweaks coherentes' -Esperados 8)
