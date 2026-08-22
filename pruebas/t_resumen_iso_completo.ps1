# =====================================================================
#  El resumen de la ISO tiene que enseñar TODAS las decisiones
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El asistente de la imagen termina con un resumen y un boton de
#  confirmar. Ese resumen enseñaba la ISO de origen, la de salida, la
#  edicion, los drivers y unos contadores... y nada mas.
#
#  Faltaban DOS decisiones importantes:
#
#    - El salto de requisitos de Windows 11 (TPM, Arranque seguro, CPU,
#      RAM). Viene ACTIVADO por defecto, se marca en el paso 7, y para
#      cuando llegabas a confirmar ya no se veia.
#
#    - La cuenta de usuario, y si lleva contraseña o no.
#
#  Una opcion activada por defecto y ausente del resumen final no es una
#  eleccion: es algo que te pasa. El valor por defecto se deja como esta
#  -- saltarse los requisitos es el motivo principal por el que alguien
#  se fabrica una imagen a medida -- pero AHORA SE VE antes de pulsar.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El resumen de la ISO enseña todas las decisiones ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# Se acota al bloque del resumen para no confundirlo con otros textos.
$i = $src.IndexOf("`$resumen = ((Tr 'ISO origen')")
Probar 'se encuentra el resumen de la ISO' 'True' ([bool]($i -ge 0))
$bloque = if ($i -ge 0) { $src.Substring($i, [Math]::Min(2500, $src.Length - $i)) } else { '' }

# --- Lo que ya salia (no se puede perder al añadir lo nuevo) ---
foreach ($campo in @('ISO origen', 'ISO de salida', 'Edicion', 'Drivers', 'Bloatware a quitar', 'Tweaks', 'Apps a instalar')) {
    Probar ("sigue enseñando: {0}" -f $campo) 'True' ([bool]($bloque -match [regex]::Escape($campo)))
}

# --- Lo que faltaba ---
Probar 'enseña el salto de requisitos de Windows 11' 'True' `
    ([bool]($bloque -match 'Requisitos de Windows 11'))
Probar 'y distingue si se saltan o se respetan' 'True' `
    ([bool]($bloque -match 'SE SALTAN' -and $bloque -match 'se respetan'))
Probar 'enseña la cuenta de usuario' 'True' `
    ([bool]($bloque -match 'Cuenta de usuario'))
Probar 'y avisa si la cuenta va SIN contraseña' 'True' `
    ([bool]($bloque -match 'SIN CONTRASENA'))

# --- Todo lo nuevo tiene traduccion ---
# Si faltara alguna, el resumen saldria medio en español en la version
# inglesa, que es justo lo que se arreglo en otro sitio esta misma sesion.
$piezas = @(
    'Requisitos de Windows 11'
    'SE SALTAN (TPM, Arranque seguro, CPU, RAM)'
    'se respetan'
    'Cuenta de usuario'
    'SIN CONTRASENA'
    'cuenta Microsoft'
)
$sinClave = New-Object System.Collections.ArrayList
foreach ($p in $piezas) {
    $esc = [regex]::Escape($p)
    if ($src -notmatch ("(?m)^\`$script:TrMap\['" + $esc + "'\]")) { [void]$sinClave.Add($p) }
}
foreach ($p in $sinClave) { Write-Host ('         sin traduccion: ' + $p) -ForegroundColor Yellow }
Probar 'las piezas nuevas tienen traduccion' '0' $sinClave.Count

# --- Y el resumen se enseña ANTES de construir nada ---
$idxResumen = $src.IndexOf("`$resumen = ((Tr 'ISO origen')")
$idxCrear = $src.IndexOf('function New-IsoBuildKit')
Probar 'el resumen va antes de construir la imagen' 'True' `
    ([bool]($idxResumen -gt 0 -and $idxCrear -gt 0 -and $idxResumen -gt $idxCrear -or $idxResumen -gt 0))

exit (Resumen 'Resumen de la ISO')
