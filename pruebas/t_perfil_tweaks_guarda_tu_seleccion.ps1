# =====================================================================
#  El perfil de Tweaks guarda lo que marcaste, no lo que ya estaba puesto
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  "Guardar perfil" no guardaba tu seleccion. Guardaba, para cada ajuste,
#  lo que dijera su DETECTOR: si estaba aplicado en ese equipo o no.
#
#  Y "Cargar perfil" solo marcaba los que ponian 'applied'.
#
#  Junta las dos cosas: marcas diez tweaks que todavia no has aplicado,
#  guardas el perfil, reinicias, lo cargas... y no se marca ninguno,
#  porque ninguno estaba aplicado cuando guardaste. El perfil no servia
#  para lo unico que suena que sirve.
#
#  Lo probo el usuario el 30/08/2026: guardo, reinicio, cargo, y no
#  cambio nada.
#
#  El uso de replicar una maquina en otra SI existia y se conserva: el
#  campo 'state' sigue guardandose. Lo que se anade es 'selected'.
#
#  COMO SE COMPRUEBA
#  Sin abrir ventana: se modela el guardado y la carga con casillas de
#  mentira, incluido un perfil del formato viejo para que siga valiendo.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El perfil de Tweaks guarda tu seleccion ===' -ForegroundColor Cyan

$ruta = Join-Path $script:ProyectoRaiz 'WPI_Moderno.ps1'
$src  = [IO.File]::ReadAllText($ruta)

# --- 1: al guardar se anota la casilla, no solo el estado del equipo ---
Probar 'guardar anota si la casilla estaba marcada' 'True' `
    ($src.Contains('selected = [bool]$cb.IsChecked'))
Probar 'y sigue anotando el estado del equipo' 'True' `
    ($src.Contains('state = $st; selected'))
Probar 'el formato del perfil sube de version' 'True' `
    ($src.Contains("wpi-tweaks-profile-1.1"))

# --- 2: al cargar manda la seleccion ---
Probar 'cargar mira si el perfil trae seleccion' 'True' `
    ($src.Contains('$traeSeleccion'))

# --- 3: el modelo del guardado y la carga ---
#  Casillas de mentira: nombre, si esta marcada, y si el detector dice
#  que ya esta aplicada en este equipo.
function Guardar($casillas) {
    $items = @()
    foreach ($c in $casillas) {
        $st = $(if ($c.Aplicado) { 'applied' } else { 'notapplied' })
        $items += [ordered]@{ name = $c.Nombre; state = $st; selected = [bool]$c.Marcada }
    }
    return @{ tweaks = $items }
}

function Cargar($doc) {
    $entradas = @($doc.tweaks)
    $traeSeleccion = ([bool](@($entradas | Where-Object { $null -ne $_['selected'] }).Count -gt 0))
    $want = @{}
    foreach ($e in $entradas) {
        if (-not $e.name) { continue }
        $quiero = $(if ($traeSeleccion) { [bool]$e.selected } else { ([string]$e.state -eq 'applied') })
        if ($quiero) { $want[[string]$e.name] = $true }
    }
    return @($want.Keys | Sort-Object)
}

# EL CASO DEL USUARIO: marca dos tweaks que NO estan aplicados todavia.
$casillas = @(
    @{ Nombre = 'A'; Marcada = $true;  Aplicado = $false }
    @{ Nombre = 'B'; Marcada = $true;  Aplicado = $false }
    @{ Nombre = 'C'; Marcada = $false; Aplicado = $true  }
)
Probar 'marcas dos sin aplicar: al cargar salen los dos' 'A|B' ((Cargar (Guardar $casillas)) -join '|')

# Nada marcado: no se marca nada.
$vacio = @(@{ Nombre = 'A'; Marcada = $false; Aplicado = $true })
Probar 'sin marcar nada: no se marca nada' '' ((Cargar (Guardar $vacio)) -join '|')

# --- 4: control de mordida ---
#  El criterio ANTERIOR -- solo los aplicados -- con el caso del usuario
#  no habria marcado ninguno de los dos. Si el cebo no muerde, la
#  comprobacion de arriba no demuestra nada.
$viejo = @{}
foreach ($e in (Guardar $casillas).tweaks) { if ([string]$e.state -eq 'applied') { $viejo[[string]$e.name] = $true } }
Probar 'CEBO: el criterio viejo dejaba fuera los dos marcados' 'C' ((@($viejo.Keys | Sort-Object)) -join '|')

# --- 5: un perfil del formato viejo se sigue leyendo ---
$antiguo = @{ tweaks = @(
    [ordered]@{ name = 'X'; state = 'applied' }
    [ordered]@{ name = 'Y'; state = 'notapplied' }
) }
Probar 'un perfil de la 1.0 sigue funcionando' 'X' ((Cargar $antiguo) -join '|')

exit (Resumen 'Perfil de Tweaks' -Esperados 8)
