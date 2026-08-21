# =====================================================================
# Fugas de idioma que el verificador NO puede ver
# ---------------------------------------------------------------------
# QUE PROTEGE ESTA PRUEBA
#
# Verificar_Proyecto.ps1 tiene un check de fugas de espanol muy util,
# pero su alcance es concreto: busca literales que pasan por Tr, y
# literales asignados DIRECTAMENTE a .Text/.Content/.Header. Eso deja
# fuera tres formas de fuga que SI existian en el codigo:
#
#   1. El literal viaja como ARGUMENTO de una funcion que lo asigna
#      dentro ('Add-IsoTextRow $c "Carpeta de salida" ...' acaba en
#      '$lb.Text = $Label'). El verificador ve una variable, no el texto.
#   2. La asignacion esta dentro de un 'if' en la misma linea. El
#      verificador descarta las lineas con 'if (' a proposito, para no
#      marcar las ramas de idioma, y de paso se le escapan estas.
#   3. La clave de la tabla de ayudas se busca con el texto YA TRADUCIDO
#      del boton. Es el patron de "decidir por texto traducido" que ya
#      rompio el aviso de reinicio, aplicado a los tooltips.
#
# Los tres casos se comprueban de forma GENERICA, no uno a uno: si
# manana alguien anade otra etiqueta al asistente de ISO sin su
# traduccion, esta prueba lo caza sin tocarla.
#
# No se carga la aplicacion: se lee el fichero real.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Fugas de idioma fuera del alcance del verificador ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi, [Text.Encoding]::UTF8)

$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($script:FicheroWpi, [ref]$null, [ref]$errs)
if ($errs -and $errs.Count -gt 0) { throw "El fichero tiene $($errs.Count) error(es) de sintaxis" }

# --- Tabla de traducciones, leida del ARBOL y no con expresiones regulares ---
# Importa la diferencia: una linea comentada sigue casando con una expresion
# regular sobre el texto. Se comprobo comentando una entrada a proposito y la
# prueba la seguia dando por existente. En el arbol, el codigo comentado no
# existe. (El check equivalente del verificador extrae por regex, asi que
# comparte esa limitacion: ver el informe de auditoria.)
$tr = @{}
foreach ($a in @($ast.FindAll({
    param($n)
    $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and
    $n.Left -is [System.Management.Automation.Language.IndexExpressionAst] -and
    $n.Left.Target.Extent.Text -eq '$script:TrMap' -and
    $n.Left.Index -is [System.Management.Automation.Language.StringConstantExpressionAst] -and
    $n.Right -is [System.Management.Automation.Language.CommandExpressionAst] -and
    $n.Right.Expression -is [System.Management.Automation.Language.StringConstantExpressionAst]
}, $true))) {
    $tr[[string]$a.Left.Index.Value] = [string]$a.Right.Expression.Value
}
Probar 'se leen las traducciones' 'True' ([string]($tr.Count -gt 500))

# ---------------------------------------------------------------------
# 1) Etiquetas que viajan como ARGUMENTO y se traducen por el arbol
# ---------------------------------------------------------------------
# Para cada llamada, el argumento indicado es un rotulo visible. Si es un
# literal, tiene que existir en la tabla o se quedara en espanol.
$rotulos = @(
    @{ Comando = 'Add-IsoTextRow'; Pos = 2 }   # (Parent, Label, ...)
    @{ Comando = 'New-SummaryRow'; Pos = 1 }   # (Label, Valor, ...)
    @{ Comando = 'Add-WpiStatCard'; Pos = 2 }  # (Parent, Titulo, ...)
)
# NOMBRES PROPIOS: no se traducen, y marcarlos seria un falso positivo. La
# lista es explicita a proposito: preferimos anadir una linea aqui, con su
# motivo, antes que una regla automatica que decida sola que es traducible.
$nombresPropios = @(
    'winget (App Installer)'   # nombre del motor y de su paquete en la Store
)
$sinTraducir = New-Object System.Collections.ArrayList
foreach ($r in $rotulos) {
    foreach ($c in @($ast.FindAll({
        param($n)
        $n -is [System.Management.Automation.Language.CommandAst] -and
        $n.GetCommandName() -eq $r.Comando
    }, $true))) {
        $elems = @($c.CommandElements)
        if ($elems.Count -le $r.Pos) { continue }
        $arg = $elems[$r.Pos]
        # Solo interesan los literales a pelo: si ya pasa por Tr o es una
        # variable, el texto se resuelve en otro sitio.
        if ($arg -isnot [System.Management.Automation.Language.StringConstantExpressionAst]) { continue }
        $lit = [string]$arg.Value
        if ([string]::IsNullOrWhiteSpace($lit)) { continue }
        if ($tr.ContainsKey($lit)) { continue }
        if ($nombresPropios -contains $lit) { continue }
        [void]$sinTraducir.Add(('{0} L{1}: "{2}"' -f $r.Comando, $arg.Extent.StartLineNumber, $lit))
    }
}
Probar 'rotulos pasados como argumento sin traduccion' '0' $sinTraducir.Count
foreach ($s in $sinTraducir) { Write-Host ('         ' + $s) -ForegroundColor Yellow }

# ---------------------------------------------------------------------
# 2) La tabla de ayudas no puede depender del texto traducido
# ---------------------------------------------------------------------
# Apply-WpiToolTips usa como clave el .Content del control, y corre
# DESPUES de traducir el arbol. Asi que si una clave de la tabla espanola
# es a su vez una cadena traducible, la tabla inglesa necesita la clave
# TRADUCIDA: con la interfaz en ingles se buscara esa, no la espanola.
$ttAst = $ast.FindAll({
    param($n)
    $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and
    $n.Left.Extent.Text -eq '$script:ToolTipText'
}, $true) | Select-Object -First 1
Probar 'se localiza la tabla de ayudas' 'True' ([bool]$ttAst)

$clavesEs = @(); $clavesEn = @()
if ($ttAst) {
    $tabla = $ttAst.Right.FindAll({
        param($n) $n -is [System.Management.Automation.Language.HashtableAst]
    }, $true)
    # La primera es la externa (es/en); las dos siguientes, cada idioma.
    foreach ($par in @($tabla[0].KeyValuePairs)) {
        $idioma = ([string]$par.Item1.Extent.Text).Trim("'", '"')
        $interna = @($par.Item2.FindAll({
            param($n) $n -is [System.Management.Automation.Language.HashtableAst]
        }, $true)) | Select-Object -First 1
        if (-not $interna) { continue }
        $ks = @($interna.KeyValuePairs | ForEach-Object { ([string]$_.Item1.Extent.Text).Trim("'", '"') })
        if ($idioma -eq 'es') { $clavesEs = $ks } elseif ($idioma -eq 'en') { $clavesEn = $ks }
    }
}
Probar 'la tabla tiene ayudas en espanol' 'True' ([string]($clavesEs.Count -gt 10))
Probar 'la tabla tiene ayudas en ingles'  'True' ([string]($clavesEn.Count -gt 10))

$faltanEn = New-Object System.Collections.ArrayList
foreach ($k in $clavesEs) {
    # Solo aplica a las claves que son TEXTO VISIBLE traducible. Las claves
    # que son nombres de control (CboLang, BtnInstall...) no se traducen
    # nunca y por eso son inmunes: no estan en la tabla de traducciones.
    if (-not $tr.ContainsKey($k)) { continue }
    $traducida = [string]$tr[$k]
    if ($clavesEn -contains $traducida) { continue }
    [void]$faltanEn.Add(('"{0}" -> falta la clave inglesa "{1}"' -f $k, $traducida))
}
Probar 'ayudas que se pierden al traducir el boton' '0' $faltanEn.Count
foreach ($s in $faltanEn) { Write-Host ('         ' + $s) -ForegroundColor Yellow }

# ---------------------------------------------------------------------
# 3) Titulos de ventana: Translate-Tree NO los toca
# ---------------------------------------------------------------------
# Translate-Tree recorre Text/Content/Header. Window.Title queda fuera,
# asi que un titulo literal se queda en espanol pase lo que pase.
# Se hace por AST, no por texto, porque hay que saber si la asignacion esta
# dentro de una RAMA DE IDIOMA. La pantalla de carga vive en otro hilo y se
# ejecuta ANTES de que exista la tabla de traducciones, asi que resuelve el
# idioma con un 'if' propio: eso es correcto y no debe marcarse.
$titulos = New-Object System.Collections.ArrayList
foreach ($a in @($ast.FindAll({
    param($n)
    $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and
    $n.Left.Extent.Text -match '\.Title$' -and
    $n.Right -is [System.Management.Automation.Language.CommandExpressionAst] -and
    $n.Right.Expression -is [System.Management.Automation.Language.StringConstantExpressionAst]
}, $true))) {
    $lit = [string]$a.Right.Expression.Value
    if ([string]::IsNullOrWhiteSpace($lit)) { continue }
    if ($lit -eq 'Winzard') { continue }              # nombre propio, no se traduce

    # Rama de idioma explicita en algun ancestro: correcto, no es fuga.
    $enRamaIdioma = $false
    $nodo = $a.Parent
    while ($null -ne $nodo -and -not $enRamaIdioma) {
        if ($nodo -is [System.Management.Automation.Language.IfStatementAst]) {
            foreach ($cl in $nodo.Clauses) {
                if ($cl.Item1.Extent.Text -match '\$isEn|\$lang|Lang\s*-eq') { $enRamaIdioma = $true; break }
            }
        }
        $nodo = $nodo.Parent
    }
    if ($enRamaIdioma) { continue }

    [void]$titulos.Add(('L{0}: "{1}"' -f $a.Extent.StartLineNumber, $lit))
}
Probar 'titulos de ventana con literal sin Tr' '0' $titulos.Count
foreach ($s in $titulos) { Write-Host ('         ' + $s) -ForegroundColor Yellow }

exit (Resumen 'Huecos de i18n')
