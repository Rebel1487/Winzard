# =====================================================================
#  El consentimiento va ANTES de tocar nada
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  La deteccion de winget ajustaba la ruta de busqueda del proceso ANTES
#  de pedir permiso. Es una mutacion pequeña y se deshace al cerrar el
#  programa, pero contradecia el "no toca nada" del modo de simulacion.
#
#  Aqui se comprueba que la comprobacion PREVIA al permiso no cambia el
#  entorno, y que la que si lo cambia solo corre despues.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El permiso va antes de la primera mutacion ===' -ForegroundColor Cyan

# --- 1: la comprobacion pura no toca la ruta de busqueda ---
# Replica de los dos bloques implementados en Resolve-Winget.
$findExe = { 'C:\ruta\falsa\que\no\existe\winget.exe' }
$disponible = { [bool](Get-Command 'winget_que_no_existe_xyz' -ErrorAction SilentlyContinue) }
$ok = { if (& $disponible) { return $true }; $e = & $findExe; if ($e) { $env:Path = (Split-Path $e) + ';' + $env:Path }; & $disponible }

$pathAntes = $env:Path
$null = & $disponible
Probar 'la comprobacion PURA no cambia la ruta de busqueda' 'True' ($env:Path -eq $pathAntes)

$null = & $ok
Probar 'la comprobacion que normaliza SI la cambia' 'True' ($env:Path -ne $pathAntes)
$env:Path = $pathAntes   # se deja como estaba

# --- 2: el orden en el codigo real ---
# Se lee el fichero y se comprueba que dentro de Resolve-Winget la puerta
# de consentimiento aparece ANTES de cualquier escritura en $env:Path.
$codigo = Get-FuncionReal -Nombre 'Resolve-Winget'
$lineas = $codigo -split "`r?`n"

$lineaPuerta = -1
$lineaMutacion = -1
for ($i = 0; $i -lt $lineas.Count; $i++) {
    if ($lineaPuerta -lt 0 -and $lineas[$i] -match 'Test-WpiShouldProcess') { $lineaPuerta = $i }
    # Solo cuenta la EJECUCION de la mutacion, no su definicion dentro del
    # bloque: por eso se busca la invocacion '& $ok', no la asignacion.
    if ($lineaMutacion -lt 0 -and $lineas[$i] -match '&\s*\$ok\b' -and $lineas[$i] -notmatch '^\s*\$ok\s*=') { $lineaMutacion = $i }
}

Probar 'existe la puerta de consentimiento' 'True' ($lineaPuerta -ge 0)
Probar 'existe la normalizacion de la ruta' 'True' ($lineaMutacion -ge 0)
Probar 'el permiso va ANTES de normalizar la ruta' 'True' ($lineaPuerta -lt $lineaMutacion)

# --- 3: la comprobacion previa es la PURA, no la que muta ---
$antesDeLaPuerta = $lineas[0..([Math]::Max(0, $lineaPuerta - 1))] -join "`n"
Probar 'antes del permiso NO se invoca la que muta' 'False' ([bool]($antesDeLaPuerta -match '&\s*\$ok\b'))
Probar 'antes del permiso SI se invoca la pura'     'True'  ([bool]($antesDeLaPuerta -match '&\s*\$disponible\b'))

# --- 4: en los modos de solo lectura ni se entra ---
Probar 'los modos sin resolucion salen antes de todo' 'True' `
    ([bool]($codigo -match '\$DryRun\s+-or\s+\$SelfTestGui\s+-or\s+\$ExportCatalog\s+-or\s+\$BuildIsoKit'))

exit (Resumen 'Consentimiento antes de mutar')
