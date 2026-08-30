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
# (v1.4.0) La fila de cuenta cambio: ya no se pide nombre ni contraseña en
# el asistente, asi que el resumen dice quien la crea. Y si alguien activa
# el modo automatico editando el fichero de configuracion, avisa de que la
# contraseña viaja dentro de la imagen.
Probar 'dice como se instala' 'True' `
    ([bool]($bloque -match 'Forma de instalar'))
Probar 'y que la cuenta la crea quien instale' 'True' `
    ([bool]($bloque -match 'quien instale elige idioma, cuenta y contrasena'))
Probar 'en modo automatico avisa de la contrasena' 'True' `
    ([bool]($bloque -match 'la contrasena va dentro de la imagen'))

# --- Todo lo nuevo tiene traduccion ---
# Si faltara alguna, el resumen saldria medio en español en la version
# inglesa, que es justo lo que se arreglo en otro sitio esta misma sesion.
$piezas = @(
    'Requisitos de Windows 11'
    'SE SALTAN (TPM, Arranque seguro, CPU, RAM)'
    'se respetan'
    'Forma de instalar'
    'normal: quien instale elige idioma, cuenta y contrasena'
    'AUTOMATICA: cero teclas, y la contrasena va dentro de la imagen'
)
$sinClave = New-Object System.Collections.ArrayList
foreach ($p in $piezas) {
    $esc = [regex]::Escape($p)
    if ($src -notmatch ("(?m)^\`$script:TrMap\['" + $esc + "'\]")) { [void]$sinClave.Add($p) }
}
foreach ($p in $sinClave) { Write-Host ('         sin traduccion: ' + $p) -ForegroundColor Yellow }
Probar 'las piezas nuevas tienen traduccion' '0' $sinClave.Count

# --- Construir la ISO exige pulsar un boton, no pasa al pintar el resumen ---
#
# (v1.4.3) ESTA COMPROBACION NO PODIA FALLAR.
#   Antes comparaba posiciones de texto y terminaba en:
#       ... -and $idxResumen -gt $idxCrear -or $idxResumen -gt 0
#   En PowerShell -and se evalua antes que -or, asi que todo lo anterior
#   quedaba anulado: con solo encontrar el resumen ya salia verde.
#
#   Ademas comparaba la posicion de una variable con la de la DEFINICION
#   de una funcion. El orden en el texto no dice nada del orden en que se
#   ejecutan las cosas: la llamada vive dentro de un manejador de clic.
#
#   Lo que si es una garantia real: al pintar el paso del resumen no se
#   construye nada. Hace falta que la persona pulse el boton.
# Se usa el arbol sintactico, no la distancia en caracteres: la llamada de
# verdad esta dentro de un Add_Click, pero con un dialogo de confirmacion
# largo por delante. Medir por cercania daba un falso positivo.
function Llamadas-FueraDeBoton([string]$codigo) {
    $errs = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseInput($codigo, [ref]$null, [ref]$errs)
    if (@($errs).Count -gt 0 -and $null -ne $errs) { return -1 }
    $llamadas = $ast.FindAll({
        param($n)
        $n -is [System.Management.Automation.Language.CommandAst] -and $n.GetCommandName() -eq 'New-IsoBuildKit'
    }, $true)
    $sueltas = 0
    foreach ($c in $llamadas) {
        $dentro = $false
        $nodo = $c.Parent
        while ($null -ne $nodo) {
            if ($nodo -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and
                [string]$nodo.Member.Value -eq 'Add_Click') { $dentro = $true; break }
            $nodo = $nodo.Parent
        }
        if (-not $dentro) { $sueltas++ }
    }
    return $sueltas
}

$mResumen = [regex]::Match($src, '(?s)function Build-WizSummary.*??
\}?
')
Probar 'se encuentra el paso del resumen' 'True' $mResumen.Success

$cuerpoResumen = $(if ($mResumen.Success) { $mResumen.Value } else { '' })
Probar 'el resumen se construye y se ensena' 'True' `
    ([bool]($cuerpoResumen -match '\$resumen = '))
Probar 'ninguna construccion de ISO ocurre sin pulsar el boton' '0' `
    (Llamadas-FueraDeBoton $cuerpoResumen)

# Y el cebo: una llamada suelta, fuera de cualquier manejador, se caza.
$ceboSuelto = 'function X { $k = New-IsoBuildKit }'
Probar 'CEBO: una llamada fuera del boton si se detecta' '1' (Llamadas-FueraDeBoton $ceboSuelto)

# Y una dentro de un boton NO se cuenta, para que el barrido no sea
# simplemente 'todo esta mal'.
$ceboBueno = '$b = 1; $b.Add_Click({ $k = New-IsoBuildKit })'
Probar 'CEBO: una llamada dentro del boton no se cuenta' '0' (Llamadas-FueraDeBoton $ceboBueno)

exit (Resumen 'Resumen de la ISO')
