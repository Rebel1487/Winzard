# =====================================================================
# Ayuda de la linea de comandos: que no haya parametros a oscuras
# ---------------------------------------------------------------------
# QUE PROTEGE ESTA PRUEBA
#
# Winzard declara 16 parametros. Antes de la v1.4.0:
#
#   - el bloque "# USO:" de la cabecera describia SEIS
#   - no habia ayuda incorporada de ninguna clase, asi que
#     'Get-Help .\WPI_Moderno.ps1' no describia nada
#
# Para un guion de PowerShell eso ultimo es lo grave: Get-Help es el
# primer sitio donde mira quien va a automatizar algo. Y aqui hay
# parametros que quitan aplicaciones sin vuelta atras y otros que
# reinician el equipo.
#
# La prueba vigila cuatro cosas, y las cuatro son de las que se rompen
# solas con el tiempo:
#
#   1. Que la ayuda incorporada siga existiendo y completa.
#   2. Que CADA parametro declarado tenga su explicacion. Si manana
#      alguien anade uno y no lo documenta, esto lo canta.
#   3. Que no haya explicaciones de parametros que ya no existen
#      (documentacion que miente, que es peor que no tenerla).
#   4. Que cada explicacion este en los DOS idiomas.
#
# Y ademas: que cada parametro aparezca en el manual de cada idioma.
#
# Se lee el arbol sintactico del fichero. No se ejecuta el programa ni
# se llama a Get-Help (que tendria que resolver el fichero entero).
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Ayuda de la linea de comandos ===' -ForegroundColor Cyan

$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($script:FicheroWpi, [ref]$null, [ref]$errs)
if ($errs -and $errs.Count -gt 0) { throw "El fichero tiene $($errs.Count) error(es) de sintaxis" }

# ---------------------------------------------------------------------
#  1) La ayuda incorporada existe y esta completa
# ---------------------------------------------------------------------
$help = $ast.GetHelpContent()
Probar 'hay ayuda incorporada'          'True' ([string][bool]$help)
Probar 'tiene resumen (.SYNOPSIS)'      'True' ([string][bool]$help.Synopsis)
Probar 'tiene descripcion'              'True' ([string][bool]$help.Description)
Probar 'tiene notas'                    'True' ([string][bool]$help.Notes)
Probar 'tiene enlace al proyecto'       'True' ([string](@($help.Links).Count -ge 1))
# Los ejemplos son lo que la gente copia y pega. Uno solo no basta para una
# herramienta que tiene modo ventana, modo desatendido y modo imagen.
Probar 'tiene al menos 4 ejemplos'      'True' ([string](@($help.Examples).Count -ge 4))

# El ejemplo del plan sin tocar nada tiene que estar: es el que evita disgustos.
$ejemplos = (@($help.Examples) -join "`n")
Probar 'hay un ejemplo con -WhatIf'     'True' ([string]($ejemplos -match '-WhatIf'))

# ---------------------------------------------------------------------
#  2) y 3) Cada parametro declarado tiene explicacion, y viceversa
# ---------------------------------------------------------------------
$declarados = @($ast.ParamBlock.Parameters | ForEach-Object { [string]$_.Name.VariablePath.UserPath })
Probar 'se leen los parametros declarados' 'True' ([string]($declarados.Count -ge 16))

# Las claves de la ayuda vienen en MAYUSCULAS del analizador de PowerShell.
$documentados = @($help.Parameters.Keys | ForEach-Object { [string]$_ })

$sinDocumentar = New-Object System.Collections.ArrayList
foreach ($p in $declarados) {
    if ($documentados -contains $p.ToUpperInvariant()) { continue }
    [void]$sinDocumentar.Add($p)
}
Probar 'parametros declarados SIN explicacion' '0' $sinDocumentar.Count
foreach ($p in $sinDocumentar) { Write-Host ('         -' + $p) -ForegroundColor Yellow }

# El sentido contrario. Documentar un parametro que no existe es peor que no
# documentarlo: quien lo lea escribira algo que PowerShell va a rechazar.
$fantasmas = New-Object System.Collections.ArrayList
$declaradosMay = @($declarados | ForEach-Object { $_.ToUpperInvariant() })
foreach ($d in $documentados) {
    if ($declaradosMay -contains $d) { continue }
    [void]$fantasmas.Add($d)
}
Probar 'explicaciones de parametros que no existen' '0' $fantasmas.Count
foreach ($p in $fantasmas) { Write-Host ('         -' + $p) -ForegroundColor Yellow }

# ---------------------------------------------------------------------
#  4) Cada explicacion, en los dos idiomas
# ---------------------------------------------------------------------
# El proyecto es bilingue completo y esta es su puerta de entrada para quien
# automatiza. Una explicacion solo en espanol dejaria fuera justo al publico
# que pidio que existiera esta ayuda.
$soloUnIdioma = New-Object System.Collections.ArrayList
foreach ($clave in $documentados) {
    $texto = [string]$help.Parameters[$clave]
    $tieneEs = $texto -match '(?m)^\s*ES\s'
    $tieneEn = $texto -match '(?m)^\s*EN\s'
    if ($tieneEs -and $tieneEn) { continue }
    [void]$soloUnIdioma.Add(('{0} (ES={1} EN={2})' -f $clave, $tieneEs, $tieneEn))
}
Probar 'explicaciones que no estan en los dos idiomas' '0' $soloUnIdioma.Count
foreach ($p in $soloUnIdioma) { Write-Host ('         ' + $p) -ForegroundColor Yellow }

# ---------------------------------------------------------------------
#  5) Y que el MANUAL de cada idioma los mencione
# ---------------------------------------------------------------------
# La ayuda incorporada es para quien ya esta en la consola. El manual es para
# quien esta leyendo el proyecto en GitHub. Hacen falta los dos.
#
# -ProfilePath se cuenta como documentado si aparece su alias -Profile: es el
# nombre por el que se ofrece al usuario, y el que usan los ejemplos.
$alias = @{ 'ProfilePath' = 'Profile' }

$manuales = @(
    @{ Idioma = 'es'; Ruta = (Join-Path $script:ProyectoRaiz 'Manuales\es\15_Temas_idioma_y_CLI.md') }
    @{ Idioma = 'en'; Ruta = (Join-Path $script:ProyectoRaiz 'Manuales\en\15_Themes_language_and_CLI.md') }
)
foreach ($m in $manuales) {
    Probar ('existe el manual de linea de comandos ({0})' -f $m.Idioma) 'True' ([string](Test-Path -LiteralPath $m.Ruta))
    if (-not (Test-Path -LiteralPath $m.Ruta)) { continue }
    $texto = [IO.File]::ReadAllText($m.Ruta, [Text.Encoding]::UTF8)
    $faltan = New-Object System.Collections.ArrayList
    foreach ($p in $declarados) {
        $nombres = @($p)
        if ($alias.ContainsKey($p)) { $nombres += $alias[$p] }
        $encontrado = $false
        foreach ($n in $nombres) {
            # \b al final para que -Iso no cuente como -IsoPath, y al principio
            # para no casar dentro de otra palabra.
            if ($texto -match ('(?i)`?-' + [regex]::Escape($n) + '\b')) { $encontrado = $true; break }
        }
        if (-not $encontrado) { [void]$faltan.Add($p) }
    }
    Probar ('parametros que faltan en el manual ({0})' -f $m.Idioma) '0' $faltan.Count
    foreach ($p in $faltan) { Write-Host ('         -' + $p) -ForegroundColor Yellow }

    # Los dos avisos que no se pueden perder al reescribir el manual, porque
    # describen cosas que HOY pueden estropear el equipo de alguien.
    Probar ('el manual avisa de no mezclar modos ({0})' -f $m.Idioma) 'True' ([string]($texto -match '(?i)SelfTestGui.*ExportCatalog|no mezcles|do not mix'))
    Probar ('el manual avisa del hueco de -Confirm ({0})' -f $m.Idioma) 'True' ([string]($texto -match '(?i)OneDrive'))
}

# ---------------------------------------------------------------------
#  6) CONTROL: la prueba tiene que poder fallar
# ---------------------------------------------------------------------
# Se inventa un parametro que nadie ha documentado y se comprueba que la
# comparacion lo detectaria. Sin esto, si la lectura del arbol devolviera una
# lista vacia, todos los casos de arriba darian 0 y pasarian en verde.
$inventado = 'ParametroQueNadieHaDocumentado'
Probar 'el control detecta un parametro sin documentar' 'False' ([string]($documentados -contains $inventado.ToUpperInvariant()))
$textoEs = [IO.File]::ReadAllText($manuales[0].Ruta, [Text.Encoding]::UTF8)
Probar 'el control detecta que no esta en el manual'    'False' ([string]($textoEs -match ('-' + $inventado)))

exit (Resumen 'Ayuda de la linea de comandos')
