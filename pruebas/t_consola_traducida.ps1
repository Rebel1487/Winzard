# =====================================================================
#  Lo que sale por consola tambien esta traducido
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El verificador comprobaba que las 1434 cadenas del DICCIONARIO
#  estuvieran traducidas. Y lo estaban, todas.
#
#  Pero habia 62 textos que nunca entraron en el diccionario: iban
#  directos a la pantalla con Write-Host, W o Write-WpiPhase, escritos en
#  espanol a pelo. La comprobacion medía el diccionario, no la pantalla.
#
#  MEDIDO INSTALANDO UNA ISO EN INGLES (24/08/2026):
#  la imagen llevaba dentro {"Lang": "en"}, el programa lo leyo bien... y
#  el primer arranque entero salio en espanol. El banner, las fases, el
#  resumen, el aviso de reinicio. Todo lo que ve quien acaba de instalar
#  su Windows con esta herramienta.
#
#  Y el hilo del que sale esta version es de r/PowerShell, en ingles.
#
#  QUEDAN CINCO SIN TRADUCIR, Y ES A PROPOSITO
#  Son avisos de linea de ordenes que se imprimen ANTES de que el
#  programa sepa que idioma quieres (parametros mal combinados, -DryRun
#  obsoleto). Traducirlos exigiria reordenar el arranque del fichero, y
#  el riesgo es mayor que el beneficio. Se documentan aqui para que
#  nadie los tome por un descuido.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== La consola tambien esta traducida ===' -ForegroundColor Cyan

$acentos  = '[áéíóúñÁÉÍÓÚÑ¿¡]'
$palabras = '\b(el|la|los|las|una?|unos|unas|de|del|con|sin|por|para|que|esta|este|esto|estas|estos|tu|tus|su|sus|ya|no|se|te|le|lo|al|hay|son|estan|desde|hasta|sobre|entre|todo|toda|todos|todas|mas|menos|muy|aqui|ahora|luego|antes|despues|puede|puedes|debe|debes|va|vas|van|hacer|haciendo|instalando|aplicando|quitando|cerrando|creando|buscando|guardando|abriendo|error|aviso|correcto|fallo|fallos|ajustes|aplicaciones|equipo|ventana|carpeta|fichero|archivo|pantalla|reinicio|reiniciar|primer|arranque|limpieza|resumen|informe|registro)\b'

$err = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile(
    $script:FicheroWpi, [ref]$null, [ref]$err)

# Las ordenes que escriben directamente en pantalla.
$escriben = @('Write-Host', 'Write-WpiPhase', 'Show-WpiBanner', 'W')

$llamadas = $ast.FindAll({
    param($n) $n -is [System.Management.Automation.Language.CommandAst]
}, $true)

$sinTraducir = New-Object System.Collections.Generic.List[object]

foreach ($c in $llamadas) {
    $nombre = $null
    try { $nombre = $c.GetCommandName() } catch { }
    if (-not $nombre -or ($escriben -notcontains $nombre)) { continue }

    foreach ($el in $c.CommandElements) {
        # Un literal SUELTO como argumento: si estuviera envuelto en L2 o
        # Tr, el nodo seria una expresion, no una cadena constante.
        if ($el -isnot [System.Management.Automation.Language.StringConstantExpressionAst]) { continue }
        $txt = [string]$el.Value
        if ($txt -eq $nombre) { continue }        # el propio nombre de la orden
        if ($txt.Length -lt 12) { continue }      # trozos sueltos, no frases
        if ($txt -notmatch $acentos -and $txt -notmatch $palabras) { continue }
        $sinTraducir.Add([pscustomobject]@{ Linea = $el.Extent.StartLineNumber; Texto = $txt })
    }
}

foreach ($s in $sinTraducir) {
    $t = $s.Texto; if ($t.Length -gt 74) { $t = $t.Substring(0, 74) + '...' }
    Write-Host ('         linea {0,6}: {1}' -f $s.Linea, $t) -ForegroundColor Yellow
}

# Los cinco tolerados viven todos en la cabecera del fichero, antes de que
# exista el traductor. Si aparece uno mas ABAJO, es nuevo y hay que
# traducirlo: por eso el limite es la linea, no solo el numero.
$lineaL2 = 0
$i = 0
foreach ($l in ([IO.File]::ReadAllLines($script:FicheroWpi))) {
    $i++
    if ($l -match '^function L2\(') { $lineaL2 = $i; break }
}
Probar 'se localiza donde nace el traductor' 'True' ($lineaL2 -gt 0)

$tarde = @($sinTraducir | Where-Object { $_.Linea -gt $lineaL2 })
Probar 'ningun texto sin traducir DESPUES de que exista L2' '0' $tarde.Count

# (v1.4.3) ANTES ERAN CINCO Y AHORA SON DOS.
#   Tres de los tolerados estaban en el aviso de modos incompatibles y SI
#   se podian traducir: se hizo. Los dos que quedan nacen antes de que
#   exista el traductor, asi que no hay con que traducirlos.
#
#   El limite es 'no mas de los conocidos', no 'exactamente N'. Traducir
#   uno mas debe seguir estando permitido; anadir uno nuevo, no.
$TOLERADOS_CONOCIDOS = 2
Probar 'no aparecen mas textos sin traducir que los conocidos' 'True' `
    ([bool]($sinTraducir.Count -le $TOLERADOS_CONOCIDOS))

# --- Y el idioma se decide antes de imprimir nada ---
# Traducir no sirve de nada si cuando se imprime aun no se sabe el idioma:
# eso es exactamente lo que pasaba.
$src = [IO.File]::ReadAllText($script:FicheroWpi)
Probar 'el idioma se decide junto a L2' 'True' `
    ([bool]($src -match "function L2\(\[string\]\`$es, \[string\]\`$en\)[\s\S]{0,2600}\r?\nInitialize-WpiLang"))

# =====================================================================
#  SEGUNDA PASADA: los textos que se COMPONEN
# ---------------------------------------------------------------------
#  La busqueda de arriba solo ve literales SUELTOS como argumento. Se me
#  escaparon 77 textos que van dentro de un parentesis:
#
#      Write-Host ('  Fases  : {0}' -f $steps)
#
#  Lo descubri viendo la consola de una instalacion real: salia mitad en
#  ingles y mitad en espanol. La primera version de esta prueba daba
#  "cero pendientes" mientras la pantalla decia lo contrario.
#
#  Es el mismo patron de siempre: la comprobacion medía lo que sabia
#  mirar, no lo que el usuario ve.
# =====================================================================
$acentosRx  = [regex]$acentos
$palabrasRx = [regex]$palabras
$escribeRx  = [regex]'\b(Write-Host|Write-WpiPhase|Show-WpiBanner)\b|^\s*W\s+(ok|info|head|warn|err)\b'
$cadenaRx   = [regex]"'([^']{12,})'|`"([^`"]{12,})`""

$compuestos = New-Object System.Collections.Generic.List[object]
$nl = 0
foreach ($linea in [IO.File]::ReadAllLines($script:FicheroWpi)) {
    $nl++
    if (-not $escribeRx.IsMatch($linea)) { continue }
    # TrV y TrI son los otros dos traductores del proyecto: el del
    # verificador de ISO generado y el del motor. Una linea que pasa
    # por ellos SI esta traducida, aunque no lleve L2.
    if ($linea -match '\b(L2|TrV|TrI)\b' -or $linea -match '\bL\s+[''"]') { continue }
    if ($linea.TrimStart().StartsWith('#')) { continue }
    foreach ($m in $cadenaRx.Matches($linea)) {
        $s = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
        if (-not $s) { continue }
        if ($acentosRx.IsMatch($s) -or $palabrasRx.IsMatch($s)) {
            $compuestos.Add([pscustomobject]@{ Linea = $nl; Texto = $s })
            break
        }
    }
}

foreach ($c in $compuestos) {
    $x = $c.Texto; if ($x.Length -gt 74) { $x = $x.Substring(0, 74) + '...' }
    Write-Host ('         linea {0,6}: {1}' -f $c.Linea, $x) -ForegroundColor Yellow
}

$compTarde = @($compuestos | Where-Object { $_.Linea -gt $lineaL2 })
Probar 'ningun texto COMPUESTO sin traducir despues de L2' '0' $compTarde.Count

exit (Resumen 'Consola traducida')
