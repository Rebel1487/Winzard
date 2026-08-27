# =====================================================================
#  Winzard funciona aunque su carpeta lleve corchetes en el nombre
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Winzard es portable: se descomprime donde a cada uno le apetece. Y en
#  una carpeta como
#
#      D:\Programas [portatiles]\Winzard
#
#  los corchetes NO son parte del nombre para PowerShell: son un
#  comodin, una clase de caracteres. Test-Path devuelve FALSO sobre un
#  fichero que existe, y no da ningun error al hacerlo.
#
#  QUE PASABA DE VERDAD  (comprobado, no supuesto)
#  Con Winzard en una carpeta con corchetes:
#
#      fichero escrito : True
#      idioma releido  : NULO
#
#  Es decir: eliges idioma, parece que se guarda, y en el arranque
#  siguiente te vuelve a preguntar. Siempre. Lo mismo con el tema, la
#  posicion de la ventana, la ultima seleccion y la carpeta de registros
#  -- que sencillamente no se usaba.
#
#  Todo en silencio, porque un comodin que no encaja no es un error.
#
#  OJO CON EL ARREGLO
#  New-Item NO ADMITE -LiteralPath en PowerShell 5.1. Es justo la trampa
#  que avisa el checklist: parametros que uno da por hechos y no existen.
#  Ademas no hace falta -- se comprobo que New-Item -Path crea la carpeta
#  correctamente con corchetes en la ruta. El problema es solo de las
#  ordenes que LEEN.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Corchetes en la ruta del programa ===' -ForegroundColor Cyan

# ---------------------------------------------------------------------
#  1) Ninguna orden de lectura sobre las rutas del programa sin -LiteralPath
# ---------------------------------------------------------------------
$ast = [System.Management.Automation.Language.Parser]::ParseFile($script:FicheroWpi, [ref]$null, [ref]$null)

# Solo las que LEEN. New-Item se queda fuera a proposito (ver cabecera).
$ordenesLectura = @('Test-Path', 'Get-Content', 'Set-Content', 'Remove-Item',
                    'Get-ChildItem', 'Copy-Item', 'Move-Item', 'Get-Item')

function Get-LlamadasSinLiteral {
    param($Ast, [string[]]$Ordenes)
    $mal = @()
    foreach ($c in $Ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true)) {
        $nombre = $c.GetCommandName()
        if ($Ordenes -notcontains $nombre) { continue }
        $txt = $c.Extent.Text
        if ($txt -match '-LiteralPath') { continue }
        # Solo las que operan sobre rutas derivadas de donde vive el programa.
        if ($txt -notmatch '\$Config\.|\$PSScriptRoot') { continue }
        $mal += ('linea {0}: {1}' -f $c.Extent.StartLineNumber, $txt.Substring(0, [Math]::Min(70, $txt.Length)))
    }
    return @($mal)
}

$sinLiteral = @(Get-LlamadasSinLiteral -Ast $ast -Ordenes $ordenesLectura)
foreach ($t in $sinLiteral) { Write-Host ('         ' + $t) -ForegroundColor Yellow }
Probar 'ninguna lectura de rutas del programa sin -LiteralPath' '0' $sinLiteral.Count

# Que el barrido tenga algo que mirar: si un dia nadie tocara $Config,
# el cero de arriba seria cierto y no significaria nada.
$conLiteral = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true) |
                Where-Object { $_.Extent.Text -match '-LiteralPath' -and $_.Extent.Text -match '\$Config\.' })
Probar 'hay llamadas sobre rutas del programa que revisar' 'True' ($conLiteral.Count -ge 10)

# --- CONTROL: el barrido caza una metida a proposito ---
$cebo = [System.Management.Automation.Language.Parser]::ParseInput(
    'if (Test-Path $Config.SettingsFile) { $x = 1 }', [ref]$null, [ref]$null)
Probar 'caza una lectura sin -LiteralPath' '1' `
    (@(Get-LlamadasSinLiteral -Ast $cebo -Ordenes $ordenesLectura).Count)
$ceboBueno = [System.Management.Automation.Language.Parser]::ParseInput(
    'if (Test-Path -LiteralPath $Config.SettingsFile) { $x = 1 }', [ref]$null, [ref]$null)
Probar 'y no acusa a la forma correcta' '0' `
    (@(Get-LlamadasSinLiteral -Ast $ceboBueno -Ordenes $ordenesLectura).Count)


# ---------------------------------------------------------------------
#  3 bis) Y las rutas que ELIGE EL USUARIO en un dialogo
# ---------------------------------------------------------------------
# El barrido de arriba mira las rutas del programa ($Config, $PSScriptRoot).
# Faltaban las otras: el fichero que se elige en un selector, la ISO de
# origen del asistente, el perfil que se carga. Esas las escribe el
# usuario, y son las MAS propensas a llevar corchetes -- una carpeta
# llamada "ISOs [nuevas]" no tiene nada de raro.
#
# Salieron seis. Entre ellas, cargar un perfil de tweaks desde un
# dialogo: el fichero existia y el programa decia que no.
$patronUsuario = '\$w\.SrcIso|\$w\.OutDir|\$dlg\.FileName|\$dlg\.SelectedPath|\$script:Wiz\.'
$deUsuario = @()
foreach ($c in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true)) {
    if ($ordenesLectura -notcontains $c.GetCommandName()) { continue }
    $txt = $c.Extent.Text
    if ($txt -match '-LiteralPath') { continue }
    if ($txt -notmatch $patronUsuario) { continue }
    $deUsuario += ('linea {0}: {1}' -f $c.Extent.StartLineNumber, $txt.Substring(0, [Math]::Min(70, $txt.Length)))
}
foreach ($t in $deUsuario) { Write-Host ('         ' + $t) -ForegroundColor Yellow }
Probar 'ninguna ruta elegida por el usuario sin -LiteralPath' '0' $deUsuario.Count

# Y que haya alguna de esas que mirar, o el cero no diria nada.
$conLiteralUsuario = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true) |
    Where-Object { $_.Extent.Text -match '-LiteralPath' -and $_.Extent.Text -match '\$dlg\.FileName' })
Probar 'hay rutas de dialogo que revisar' 'True' ($conLiteralUsuario.Count -ge 3)

# ---------------------------------------------------------------------
#  2) Y funciona de verdad: se ejecuta en una carpeta con corchetes
# ---------------------------------------------------------------------
# Mirar el codigo no basta. Se monta una carpeta con corchetes de verdad
# y se ejecutan las funciones REALES de ajustes.
$raiz = Join-Path ([IO.Path]::GetTempPath()) ('wpi [corchetes] ' + [Guid]::NewGuid().ToString('N').Substring(0, 6))
[void][IO.Directory]::CreateDirectory($raiz)
try {
    . ([scriptblock]::Create((Get-CodigoFunciones -Nombre @('Get-WpiSavedLang', 'Set-WpiSavedLang'))))
    $Config = @{ SettingsFile = (Join-Path $raiz 'wpi_settings.json') }

    Probar 'la carpeta de prueba lleva corchetes' 'True' `
        ([bool]($raiz -match '\[' -and $raiz -match '\]'))

    Set-WpiSavedLang 'en'
    Probar 'el fichero de ajustes se escribe' 'True' `
        ([IO.File]::Exists($Config.SettingsFile))
    # ESTE es el caso que fallaba: se escribia, pero al releerlo salia nulo.
    Probar 'y al releerlo sigue estando el idioma' 'en' ([string](Get-WpiSavedLang))

    Set-WpiSavedLang 'es'
    Probar 'y se puede cambiar' 'es' ([string](Get-WpiSavedLang))
} finally {
    Remove-Item -LiteralPath $raiz -Recurse -Force -ErrorAction SilentlyContinue
}

# ---------------------------------------------------------------------
#  3) New-Item se queda como esta, y conviene que se note
# ---------------------------------------------------------------------
# Si alguien lee el arreglo de arriba y decide "completarlo" anadiendo
# -LiteralPath a New-Item, rompe el programa entero: ese parametro no
# existe ahi en PowerShell 5.1.
Probar 'New-Item no admite -LiteralPath en este PowerShell' 'False' `
    ([string](Get-Command New-Item).Parameters.ContainsKey('LiteralPath'))
$src = [IO.File]::ReadAllText($script:FicheroWpi)
Probar 'y nadie se lo ha puesto' '0' `
    (@([regex]::Matches($src, 'New-Item[^\r\n]*-LiteralPath')).Count)

exit (Resumen 'Corchetes en la ruta')
