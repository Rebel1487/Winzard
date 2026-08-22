# =====================================================================
#  No mezclar un modo de comprobacion con uno que cambia el equipo
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Era el peor defecto que quedaba, y se cuenta en una linea:
#
#      WPI_Moderno.ps1 -SelfTestGui -Debloat all
#
#  El bloque desatendido corre ANTES que el autodiagnostico y TERMINA el
#  programa. Resultado: se quitaban las aplicaciones DE VERDAD, el
#  autodiagnostico no se ejecutaba nunca, y el programa salia con codigo
#  0 -- es decir, "todo bien".
#
#  Para una persona: pediste una comprobacion y te desinstalo cosas.
#  Para un guion es peor: el codigo 0 le dice que la comprobacion paso,
#  asi que sigue adelante sobre un equipo que acaba de cambiar.
#
#  LO QUE MAS IMPORTA DE ESTA PRUEBA no son los casos que se rechazan:
#  son los que TIENEN que seguir funcionando. Una barrera demasiado
#  ancha romperia el uso normal, que es peor que el fallo original.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Modos de comprobacion y modos que cambian: no se mezclan ===' -ForegroundColor Cyan

# Replica EXACTA de la barrera implementada.
function SeRechaza {
    param(
        [switch]$SelfTestGui, [switch]$ExportCatalog, [switch]$BuildIsoKit,
        [string]$Preset, [string]$Tweaks, [string]$Debloat, [string]$Update, [string]$ProfilePath
    )
    $esp = @()
    if ($SelfTestGui)   { $esp += '-SelfTestGui' }
    if ($ExportCatalog) { $esp += '-ExportCatalog' }
    if ($BuildIsoKit)   { $esp += '-BuildIsoKit' }

    $cam = @()
    if ($Preset)      { $cam += '-Preset' }
    if ($Tweaks)      { $cam += '-Tweaks' }
    if ($Debloat)     { $cam += '-Debloat' }
    if ($Update)      { $cam += '-Update' }
    if ($ProfilePath) { $cam += '-Profile' }

    return ($esp.Count -gt 0 -and $cam.Count -gt 0)
}

# --- 1: LAS MEZCLAS QUE HAY QUE RECHAZAR ---
# El caso concreto que se descubrio, primero.
Probar 'el caso real: -SelfTestGui -Debloat' 'True' (SeRechaza -SelfTestGui -Debloat 'all')

# Y todas las demas combinaciones, porque el fallo no era de un modo
# concreto: era de mezclar las dos familias.
foreach ($modo in @('SelfTestGui', 'ExportCatalog', 'BuildIsoKit')) {
    foreach ($cambio in @('Preset', 'Tweaks', 'Debloat', 'Update', 'ProfilePath')) {
        $p = @{ $modo = $true; $cambio = 'valor' }
        Probar ("mezcla -{0} con -{1}" -f $modo, $cambio) 'True' (SeRechaza @p)
    }
}

# --- 2: LO QUE TIENE QUE SEGUIR FUNCIONANDO ---
# Esta es la parte que descarta que la barrera rompa el uso normal.
Probar 'solo -SelfTestGui'   'False' (SeRechaza -SelfTestGui)
Probar 'solo -ExportCatalog' 'False' (SeRechaza -ExportCatalog)
Probar 'solo -BuildIsoKit'   'False' (SeRechaza -BuildIsoKit)

Probar 'solo -Preset'  'False' (SeRechaza -Preset 'apps.txt')
Probar 'solo -Tweaks'  'False' (SeRechaza -Tweaks 'all')
Probar 'solo -Debloat' 'False' (SeRechaza -Debloat 'all')
Probar 'solo -Update'  'False' (SeRechaza -Update 'recommended')
Probar 'solo -Profile' 'False' (SeRechaza -ProfilePath 'perfil.json')

# Varios que cambian a la vez SI es un uso legitimo: es el desatendido
# tipico del primer arranque de una imagen.
Probar 'el desatendido completo (varios cambios juntos)' 'False' `
    (SeRechaza -Preset 'apps.txt' -Tweaks 'all' -Debloat 'all')

# Sin nada: abre la ventana. No se rechaza.
Probar 'sin ningun parametro' 'False' (SeRechaza)

# --- 3: la barrera existe DE VERDAD en el codigo ---
$src = [IO.File]::ReadAllText($script:FicheroWpi)
Probar 'la barrera esta en el codigo' 'True' `
    ([bool]($src -match '\$__modosEspeciales\.Count -gt 0 -and \$__modosQueCambian\.Count -gt 0'))

# --- 4: y sale con CODIGO DE ERROR, no con 0 ---
# Es lo que hace que una tarea programada se entere. Sin esto, el arreglo
# valdria para una persona pero no para una automatizacion.
$idx = $src.IndexOf('$__modosEspeciales.Count -gt 0 -and $__modosQueCambian.Count -gt 0')
$bloque = if ($idx -ge 0) { $src.Substring($idx, [Math]::Min(1200, $src.Length - $idx)) } else { '' }
Probar 'sale con codigo de error, no con 0' 'True' ([bool]($bloque -match 'exit 2'))
Probar 'y dice que NO se ha hecho nada'     'True' ([bool]($bloque -match 'NO se ha hecho nada'))

# --- 5: la barrera va ANTES de aplicar nada ---
# Si estuviera despues, rechazaria despues de haber cambiado el equipo,
# que es exactamente el fallo que se viene a arreglar.
$idxBarrera = $src.IndexOf('$__modosEspeciales = @()')
$idxAplica = $src.IndexOf('Write-WpiPhase')
Probar 'la barrera va antes de aplicar cambios' 'True' `
    ([bool]($idxBarrera -gt 0 -and $idxAplica -gt 0 -and $idxBarrera -lt $idxAplica))

exit (Resumen 'No mezclar modos')
