# =====================================================================
#  El buscador trata lo que escribes como letras, no como patron
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El texto de la caja de busqueda entraba tal cual en un patron -like:
#
#      $cb.Content -like "*$q*"
#
#  Eso tiene dos consecuencias y las dos las ve el usuario:
#
#    1. Escribir un corchete "[" LANZA UNA EXCEPCION. El patron queda mal
#       formado y el filtro entero se rompe.
#    2. Escribir "*" o "?" no busca esos caracteres: los interpreta como
#       comodines y amplia la busqueda sin decir nada.
#
#  Nadie escribe corchetes a proposito, pero se cuelan al pegar texto.
#
#  COMO SE COMPRUEBA
#  No se abre la ventana. Se comprueba que el filtro usa la version
#  escapada, y se ejecuta el escape real de PowerShell con los caracteres
#  problematicos para ver que ya no rompe.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El buscador trata el texto como letras ===' -ForegroundColor Cyan

$ruta = Join-Path $script:ProyectoRaiz 'WPI_Moderno.ps1'
$src  = [IO.File]::ReadAllText($ruta)

# --- 1: el filtro usa la version escapada ---
Probar 'el filtro de Apps usa el texto escapado' 'True' `
    ($src.Contains('$cb.Content -like "*$qEsc*"'))

# --- 2: y esa version se calcula con el escape de PowerShell ---
Probar 'se calcula con WildcardPattern::Escape' 'True' `
    ($src.Contains('[System.Management.Automation.WildcardPattern]::Escape($q)'))

# --- 3: ya no queda ningun -like con el texto crudo ---
Probar 'no queda ningun -like con el texto sin escapar' '0' `
    ([regex]::Matches($src, '-like "\*\$q\*"').Count)

# --- 4: el escape real, con los caracteres que rompian ---
function Filtra([string]$texto, [string]$consulta) {
    $esc = [System.Management.Automation.WildcardPattern]::Escape($consulta)
    return ([bool]($texto -like "*$esc*"))
}

$rompio = $false
try { $r = Filtra 'Firefox' '[' } catch { $rompio = $true }
Probar 'un corchete ya no lanza excepcion' 'False' $rompio

Probar 'un corchete no casa con un texto que no lo tiene' 'False' (Filtra 'Firefox' '[')
Probar 'un corchete SI casa con un texto que lo tiene'    'True'  (Filtra 'Editor [beta]' '[')
Probar 'un asterisco se busca como letra, no como comodin' 'False' (Filtra 'Firefox' '*')
Probar 'una interrogacion tambien'                         'False' (Filtra 'Firefox' '?')
Probar 'y el texto normal sigue funcionando'               'True'  (Filtra 'Mozilla Firefox' 'firefox')

# --- 5: control de mordida ---
#  Sin escapar, el corchete TIENE que romper. Si el cebo no muerde, la
#  comprobacion de arriba no demuestra nada.
$ceboRompio = $false
try { $null = ('Firefox' -like "*[*") } catch { $ceboRompio = $true }
Probar 'CEBO: sin escapar, el corchete si rompia' 'True' $ceboRompio

exit (Resumen 'Buscador literal' -Esperados 10)
