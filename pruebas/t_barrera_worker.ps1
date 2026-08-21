# =====================================================================
# N7: la barrera del worker y por que no se alcanza
# ---------------------------------------------------------------------
# QUE PROTEGE ESTA PRUEBA
#
# Dentro del worker hay una barrera: si el modo MODIFICA el sistema y no
# viene con ExecutionMode=Apply, no se ejecuta nada. Es defensa en
# profundidad.
#
# Se auditó y resulta que HOY NO SE PUEDE ALCANZAR: hay tres puertas
# anteriores que ya lo impiden. Eso no es malo, pero tiene un riesgo: una
# defensa que nunca se ejecuta tampoco se comprueba nunca, y puede estar
# rota sin que nadie lo note.
#
# Esta prueba hace dos cosas:
#
#   1. Fija que la barrera sigue ahí y que su CONTABILIDAD cuadra. Antes
#      subía el contador de fallos a 1 sin apuntar el motivo en la lista,
#      y el resumen final decía "Fallidas: 1" seguido de una viñeta
#      vacía: un fallo sin explicación.
#
#   2. Comprueba de verdad DOS de las tres puertas que la hacen
#      inalcanzable, para que si alguien las quita se vea aquí y no en el
#      ordenador de un usuario.
#
# No se ejecuta el worker ni se abre ninguna ventana.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Barrera del worker: contabilidad y puertas previas ===' -ForegroundColor Cyan

$rutaWpi = Join-Path (Split-Path -Parent (Split-Path -Parent $PSCommandPath)) 'WPI_Moderno.ps1'
$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($rutaWpi, [ref]$null, [ref]$errs)
if ($errs -and $errs.Count -gt 0) { throw "El fichero tiene $($errs.Count) error(es) de sintaxis" }

# ---------------------------------------------------------------------
# 1) La barrera existe y su contabilidad cuadra
# ---------------------------------------------------------------------
# Se localiza por AST el 'if' cuya condicion menciona las dos variables de
# la barrera. Buscarlo por texto suelto encontraria tambien comentarios.
$barrera = $ast.FindAll({
    param($n)
    $n -is [System.Management.Automation.Language.IfStatementAst] -and
    $n.Clauses.Count -ge 1 -and
    $n.Clauses[0].Item1.Extent.Text -match 'workerMutates' -and
    $n.Clauses[0].Item1.Extent.Text -match 'ExecutionMode'
}, $true) | Select-Object -First 1

Probar 'existe la barrera del worker' 'True' ([bool]$barrera)

$cuerpo = if ($barrera) { $barrera.Clauses[0].Item2 } else { $null }

# OJO: aqui NO se busca por texto. El texto de un bloque incluye sus
# COMENTARIOS, asi que una linea comentada valdria como si estuviera
# ejecutandose -- se comprobo, y daba el caso por bueno con el codigo
# desactivado. Se buscan NODOS del arbol, que es lo que de verdad corre.
function Hay-Nodo($bloque, [type]$tipo, [string]$patron) {
    if (-not $bloque) { return $false }
    return [bool](@($bloque.FindAll({
        param($n)
        $n.GetType() -eq $tipo -and $n.Extent.Text -match $patron
    }, $true)).Count -gt 0)
}

# El contador y la lista los lee el MISMO cuadro de resumen: si se toca uno
# hay que tocar el otro. Esto es lo que estaba descuadrado.
$sube = Hay-Nodo $cuerpo ([System.Management.Automation.Language.AssignmentStatementAst]) '^\$S\.Fail\s*='
$apunta = Hay-Nodo $cuerpo ([System.Management.Automation.Language.InvokeMemberExpressionAst]) '\$S\.FailList\.Add'
Probar 'la barrera sube el contador de fallos' 'True' ([string]$sube)
Probar 'la barrera APUNTA el motivo en la lista' 'True' ([string]$apunta)
Probar 'contador y lista van juntos (no uno sin el otro)' 'True' ([string]($sube -eq $apunta))

# El motivo tiene que salir en los dos idiomas: el cuadro de resumen lo
# muestra tal cual, y un fallo explicado solo en espanol no vale.
$dosIdiomas = $false
if ($cuerpo) {
    $dosIdiomas = [bool](@($cuerpo.FindAll({
        param($n)
        $n -is [System.Management.Automation.Language.CommandAst] -and
        $n.GetCommandName() -eq 'L2'
    }, $true)).Count -gt 0)
}
Probar 'el motivo esta en los dos idiomas' 'True' ([string]$dosIdiomas)

# ---------------------------------------------------------------------
# 2a) Puerta previa: -SelfTestGui sale ANTES de mostrar la ventana
# ---------------------------------------------------------------------
# Si el autodiagnostico llegara a mostrar la ventana, existiria una
# interfaz viva en modo simulacion y la barrera pasaria a ser alcanzable.
$selfTest = $ast.FindAll({
    param($n)
    $n -is [System.Management.Automation.Language.IfStatementAst] -and
    $n.Clauses.Count -ge 1 -and
    $n.Clauses[0].Item1.Extent.Text -match '^\$SelfTestGui$'
}, $true) | Sort-Object { $_.Extent.EndLineNumber } | Select-Object -Last 1

Probar 'existe el bloque de -SelfTestGui' 'True' ([bool]$selfTest)

# La ventana PRINCIPAL es la que se muestra junto a $script:WpiGuiViva = $true.
$lineaVentana = -1
$asigna = $ast.FindAll({
    param($n)
    $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and
    $n.Left.Extent.Text -match 'WpiGuiViva' -and $n.Right.Extent.Text -match 'true'
}, $true) | Select-Object -First 1
if ($asigna) { $lineaVentana = $asigna.Extent.StartLineNumber }

Probar 'se localiza donde se abre la ventana principal' 'True' ([string]($lineaVentana -gt 0))

$saleAntes = $false
if ($selfTest -and $lineaVentana -gt 0) {
    # 'exit' dentro del bloque del autodiagnostico, y el bloque termina antes
    # de que se abra la ventana principal.
    $tieneExit = [bool]($selfTest.Clauses[0].Item2.FindAll({
        param($n) $n -is [System.Management.Automation.Language.ExitStatementAst]
    }, $true))
    $saleAntes = ($tieneExit -and $selfTest.Extent.EndLineNumber -lt $lineaVentana)
}
Probar '-SelfTestGui sale antes de abrir la ventana' 'True' ([string]$saleAntes)

# ---------------------------------------------------------------------
# 2b) Puerta previa: con la ventana viva y -WhatIf NO se pasa
# ---------------------------------------------------------------------
# Esta se comprueba EJECUTANDO la funcion real, no leyendola.
. ([scriptblock]::Create((Get-CodigoFunciones 'Test-WpiShouldProcess')))

$script:WpiRootCmdlet = $true
$script:WpiGuiViva = $true

$WhatIfPreference = $true
Probar 'ventana viva + WhatIf: se deniega' 'False' ([string](Test-WpiShouldProcess -Target 'x' -Action 'y'))

$WhatIfPreference = $false
$ConfirmPreference = 'High'
Probar 'ventana viva sin WhatIf ni Confirm: se permite' 'True' ([string](Test-WpiShouldProcess -Target 'x' -Action 'y'))

# Sin cmdlet raiz falla CERRADO: nunca al reves.
$script:WpiRootCmdlet = $false
Probar 'sin cmdlet raiz: falla cerrado' 'False' ([string](Test-WpiShouldProcess -Target 'x' -Action 'y'))

exit (Resumen 'Barrera del worker')
