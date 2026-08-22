# =====================================================================
#  Dos funciones no pueden llamarse igual
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Habia DOS funciones llamadas 'Show-WpiPremiumDialog' con firmas
#  INCOMPATIBLES. PowerShell se queda con la ultima que lee, asi que a
#  partir de ese punto la primera dejaba de existir.
#
#  Lo que ocurria de verdad:
#    - el selector de idioma funcionaba POR CASUALIDAD (corre antes)
#    - el aviso de administrador la llamaba DESPUES, con parametros que
#      la otra no tiene: habria fallado al enlazarlos... salvo que esta
#      dentro de un 'try/catch {}' y el bloque esta desenganchado
#
#  Es decir: el dia que alguien reactivara ese aviso, no aparecia nada y
#  el error quedaba tragado. Un fallo invisible esperando.
#
#  Esta prueba vigila DOS cosas: que no vuelva a haber nombres repetidos
#  en todo el programa, y que cada llamada use los parametros que su
#  funcion admite de verdad.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Nombres de funcion sin colisiones ===' -ForegroundColor Cyan

$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($script:FicheroWpi, [ref]$null, [ref]$errs)
Probar 'el fichero analiza sin errores' '0' @($errs).Count

$funcs = $ast.FindAll({
    param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst]
}, $true)

# --- 1: ningun nombre definido dos veces en el ambito principal ---
#
# Se excluyen dos casos, y los dos son legitimos:
#
#   a) Funciones DENTRO de otra funcion: viven en su propio ambito.
#
#   b) Funciones dentro de un BLOQUE DE CODIGO (los { } que se pasan a
#      AddScript). El worker de este programa corre en un espacio de
#      ejecucion APARTE y necesita sus propias copias de 'W' y 'L2': ahi
#      no llegan las del guion principal. Repetir el nombre no solo es
#      valido, es OBLIGATORIO.
#
# Esta distincion no es teorica: la primera version de esta prueba marco
# esas dos como colision. Se fue a mirar el codigo y estaban bien. Se
# afino la prueba en vez de "arreglar" algo que funcionaba.
$deNivelSuperior = @($funcs | Where-Object {
    $p = $_.Parent
    $anidada = $false
    while ($p) {
        if ($p -is [System.Management.Automation.Language.FunctionDefinitionAst] -or
            $p -is [System.Management.Automation.Language.ScriptBlockExpressionAst]) { $anidada = $true; break }
        $p = $p.Parent
    }
    -not $anidada
})

$repes = @($deNivelSuperior | Group-Object Name | Where-Object { $_.Count -gt 1 })
if ($repes.Count -gt 0) {
    foreach ($r in $repes) {
        $lineas = ($r.Group | ForEach-Object { $_.Extent.StartLineNumber }) -join ', '
        Write-Host ("         '{0}' definida {1} veces: lineas {2}" -f $r.Name, $r.Count, $lineas) -ForegroundColor Yellow
    }
}
Probar 'funciones con nombre repetido' '0' $repes.Count

# --- 2: las dos de dialogo existen y son distintas ---
$choice  = @($deNivelSuperior | Where-Object { $_.Name -eq 'Show-WpiChoiceDialog' })
$premium = @($deNivelSuperior | Where-Object { $_.Name -eq 'Show-WpiPremiumDialog' })
Probar 'Show-WpiChoiceDialog existe una vez'  '1' $choice.Count
Probar 'Show-WpiPremiumDialog existe una vez' '1' $premium.Count

# --- 3: cada llamada usa parametros que su funcion admite ---
# Es lo que de verdad rompia: llamar con -Message a la que solo tiene
# -Sections. Se comprueba sobre el codigo real.
function Get-NombresParametro {
    param($Fn)
    $ps = @()
    if ($Fn.Parameters) { $ps = $Fn.Parameters }
    elseif ($Fn.Body -and $Fn.Body.ParamBlock) { $ps = $Fn.Body.ParamBlock.Parameters }
    return @($ps | ForEach-Object { $_.Name.VariablePath.UserPath })
}

$mapa = @{
    'Show-WpiChoiceDialog'  = (Get-NombresParametro $choice[0])
    'Show-WpiPremiumDialog' = (Get-NombresParametro $premium[0])
}

$llamadas = $ast.FindAll({
    param($n)
    $n -is [System.Management.Automation.Language.CommandAst] -and
    @('Show-WpiChoiceDialog', 'Show-WpiPremiumDialog') -contains $n.GetCommandName()
}, $true)

$malas = 0
foreach ($c in $llamadas) {
    $nombre = $c.GetCommandName()
    $admitidos = $mapa[$nombre]
    foreach ($el in $c.CommandElements) {
        if ($el -isnot [System.Management.Automation.Language.CommandParameterAst]) { continue }
        $p = $el.ParameterName
        # Se admite el nombre abreviado, como hace PowerShell.
        $ok = @($admitidos | Where-Object { $_ -like ($p + '*') }).Count -gt 0
        if (-not $ok) {
            Write-Host ("         L{0}: {1} no admite -{2}" -f $el.Extent.StartLineNumber, $nombre, $p) -ForegroundColor Yellow
            $malas++
        }
    }
}
Probar 'llamadas con parametros que la funcion no admite' '0' $malas
Probar 'hay llamadas que comprobar' 'True' ([bool](@($llamadas).Count -ge 8))

exit (Resumen 'Dialogos sin colision')
