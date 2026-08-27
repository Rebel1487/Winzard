# =====================================================================
#  Los guiones que Winzard ESCRIBE no llaman a nada que no exista
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Winzard genera dos guiones grandes como texto y los mete en el kit:
#
#     New-IsoBuildScriptText   -> Crear_ISO_WPI.ps1  (718 lineas)
#     Get-IsoVerifyScriptText  -> Verificar_ISO.ps1  (246 lineas)
#
#  El primero construye la imagen: 25 minutos como administrador,
#  montando un Windows. El segundo decide si esa imagen se puede grabar
#  en un USB.
#
#  Para cualquier analizador esos dos guiones son DATOS -- texto dentro
#  de un here-string. No se lintean, no se comprueban, no se miran.
#
#  EL FALLO QUE ENCONTRO ESTA PRUEBA
#  Los dos llamaban a L2, el ayudante de traduccion... QUE SOLO EXISTE EN
#  WPI_Moderno.ps1. Ahi dentro no llega. Y como los dos guiones ponen
#  $ErrorActionPreference = 'SilentlyContinue', el error "no se reconoce
#  L2" se tragaba y LA LINEA ENTERA NO SE IMPRIMIA. Sin ruido, sin aviso.
#
#  Lo que se perdia:
#
#    En el verificador, SEIS lineas -- entre ellas LAS DOS DEL VEREDICTO.
#    Ni el cartel verde de "ISO lista para grabar" ni, lo grave de
#    verdad, el rojo de "NO la grabes hasta corregirlo". Una imagen
#    defectuosa terminaba la comprobacion sin decir que estaba mal.
#
#    En el motor, LA ULTIMA LINEA: " ISO creada: <ruta>". Despues de 25
#    minutos, el mensaje que dice que salio bien y donde esta.
#
#  POR QUE ESTA PRUEBA ES ASI Y NO BUSCA 'L2'
#  Buscar la palabra L2 solo caza este fallo. Se analiza el guion
#  generado con el arbol sintactico, se recogen TODAS las ordenes que
#  llama, y se exige que cada una exista: o la define el propio guion, o
#  es un cmdlet o un programa de verdad. Asi caza tambien el proximo,
#  que no se llamara L2.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Los guiones generados no llaman a fantasmas ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)
$ast = [System.Management.Automation.Language.Parser]::ParseInput($src, [ref]$null, [ref]$null)

function Get-OrdenesFantasma {
    <#
      Devuelve las ordenes que el guion llama y nadie define.
      Se acepta una orden si: la define el propio guion, o Get-Command la
      encuentra (cmdlet, funcion, alias o programa del sistema).
    #>
    param([string]$Texto, [string[]]$Permitidas)
    $a = [System.Management.Automation.Language.Parser]::ParseInput($Texto, [ref]$null, [ref]$null)
    $definidas = @($a.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true) |
                   ForEach-Object { $_.Name })
    $llamadas = @($a.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true) |
                  ForEach-Object { $_.GetCommandName() } |
                  Where-Object { $_ } | Sort-Object -Unique)
    $fantasma = @()
    foreach ($c in $llamadas) {
        if ($definidas -contains $c) { continue }
        if ($Permitidas -contains $c) { continue }
        if (Get-Command $c -ErrorAction SilentlyContinue) { continue }
        $fantasma += $c
    }
    return @{ Fantasma = @($fantasma); Definidas = @($definidas); Llamadas = @($llamadas) }
}

# Programas que existen en el equipo de destino pero pueden no estar en
# el que corre las pruebas. No se dan por buenos a la ligera: son los
# que el propio proyecto documenta como requisitos del kit.
$permitidas = @('oscdimg', 'winget')

$generadores = @(
    @{ Nombre = 'New-IsoBuildScriptText';  Que = 'el motor que construye la ISO'; MinLineas = 500 },
    @{ Nombre = 'Get-IsoVerifyScriptText'; Que = 'el comprobador de la ISO';      MinLineas = 150 }
)

foreach ($g in $generadores) {
    $fn = $ast.FindAll({ param($n)
        $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $g.Nombre
    }, $true) | Select-Object -First 1

    Probar ('esta ' + $g.Que) 'True' ($null -ne $fn)
    if (-not $fn) { continue }

    . ([scriptblock]::Create($fn.Extent.Text))
    $texto = & $g.Nombre

    # Que de verdad se genero algo: con texto vacio, "0 fantasmas" seria
    # cierto y no significaria nada.
    $nLineas = ($texto -split "`r?`n").Count
    Probar ($g.Nombre + ': genera un guion completo') 'True' ($nLineas -ge $g.MinLineas)

    # Y que sea PowerShell valido. Un guion generado que no analiza es un
    # fallo que aparece a los 25 minutos, en casa del usuario.
    $errs = $null
    [void][System.Management.Automation.Language.Parser]::ParseInput($texto, [ref]$null, [ref]$errs)
    Probar ($g.Nombre + ': analiza sin errores de sintaxis') '0' (@($errs).Count)

    $r = Get-OrdenesFantasma -Texto $texto -Permitidas $permitidas
    foreach ($f in $r.Fantasma) { Write-Host ('         llama a ' + $f + ', que nadie define') -ForegroundColor Yellow }
    Probar ($g.Nombre + ': no llama a nada inexistente') '0' $r.Fantasma.Count

    # Que el barrido tenga algo que mirar de verdad.
    Probar ($g.Nombre + ': hay ordenes que comprobar') 'True' ($r.Llamadas.Count -ge 20)
}

# --- CONTROL: el barrido tiene que cazar uno metido a proposito ---
# Sin esto, los ceros de arriba podrian significar "no se buscar".
$cebo = @'
$ErrorActionPreference = 'SilentlyContinue'
function Log($m) { Write-Host $m }
Log 'esto si existe'
Write-Host (L2 'y esto no' 'and this does not')
'@
$rc = Get-OrdenesFantasma -Texto $cebo -Permitidas @()
Probar 'el barrido caza una llamada a algo que no existe' '1' $rc.Fantasma.Count
Probar 'y senala precisamente cual' 'L2' ($rc.Fantasma -join ',')
# Y no acusa a lo que si esta definido dentro del propio guion.
Probar 'y no acusa a las funciones propias del guion' 'False' `
    ([bool]($rc.Fantasma -contains 'Log'))

exit (Resumen 'Guiones generados sin fantasmas')
