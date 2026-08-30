# =====================================================================
#  Quitar OneDrive no puede borrar los archivos de nadie
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Dos cosas distintas, las dos con consecuencia de perdida de datos.
#
#  1. EL DISPARADOR ERA "CONTIENE", NO "ES".
#     La limpieza se ponia en marcha si algun token CONTENIA la palabra
#     onedrive. Con eso, "notonedrive" -- que dice justo lo contrario --
#     desinstalaba OneDrive y borraba carpetas. Para algo que borra,
#     parecerse no basta.
#
#  2. SE BORRABA LA CARPETA PERSONAL ENTERA.
#     "%UserProfile%\OneDrive" no es un residuo del programa: es la
#     carpeta sincronizada del usuario. Ahi estan sus documentos y sus
#     fotos. Se borraba con -Recurse -Force igual que las otras dos, que
#     esas si son basura del instalador.
#
#  COMO SE COMPRUEBA SIN TOCAR NADA
#  La funcion real mata procesos y lanza desinstaladores, asi que no se
#  ejecuta. Se saca del programa la CONDICION EXACTA del disparador y se
#  evalua con tokens de mentira; y se comprueba por texto que el borrado
#  de la carpeta personal esta separado y con guarda de vacio.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Quitar OneDrive no borra tus archivos ===' -ForegroundColor Cyan

$ruta = Join-Path $script:ProyectoRaiz 'WPI_Moderno.ps1'
$src  = [IO.File]::ReadAllText($ruta)

# --- 1: el disparador, extraido del programa y evaluado ---
$m = [regex]::Match($src, "Split-CliTokens \`$Debloat \| Where-Object \{ (?<cond>[^\r\n]*?) \}")
Probar 'se encuentra el disparador de la limpieza' 'True' $m.Success

if (-not $m.Success) {
    Write-Host '  No se pudo extraer el disparador: se aborta antes de medir nada falso.' -ForegroundColor Red
    exit (Resumen 'OneDrive' -Esperados 12)
}

$filtro = [scriptblock]::Create($m.Groups['cond'].Value)

function Dispara([string[]]$tokens) { return ([bool](@($tokens | Where-Object $filtro).Count -gt 0)) }

Probar 'onedrive: dispara'                'True'  (Dispara @('onedrive'))
Probar 'OneDrive con mayusculas: dispara' 'True'  (Dispara @('OneDrive'))
Probar '  onedrive  con espacios: dispara' 'True' (Dispara @('  onedrive  '))
Probar 'notonedrive: NO dispara'          'False' (Dispara @('notonedrive'))
Probar 'onedriveplus: NO dispara'         'False' (Dispara @('onedriveplus'))
Probar 'xbox: NO dispara'                 'False' (Dispara @('xbox'))

# --- 2: control de mordida ---
#  El filtro ANTERIOR tiene que aceptar notonedrive. Si el cebo no muerde,
#  la comprobacion de arriba no demuestra nada.
$filtroViejo = [scriptblock]::Create("`$_.ToLower().Contains('onedrive')")
$muerde = ([bool](@(@('notonedrive') | Where-Object $filtroViejo).Count -gt 0))
Probar 'CEBO: el filtro viejo si aceptaba notonedrive' 'True' $muerde

# --- 3: la carpeta personal esta separada de los residuos ---
$separada = $src.Contains('$carpetaPersonal  = "$env:UserProfile\OneDrive"') -and $src.Contains('$residuosPrograma = @(')
Probar 'la carpeta personal se trata aparte de los residuos' 'True' $separada

# --- 4: y solo se borra si esta vacia ---
$conGuarda = [regex]::IsMatch($src, '(?s)\$carpetaPersonal.{0,600}?\$dentro\s*=\s*@\(Get-ChildItem.{0,400}?if \(\$dentro\.Count -eq 0\)')
Probar 'solo se borra la carpeta personal si esta vacia' 'True' $conGuarda

# --- 5: y con algo dentro, se avisa y se deja ---
$avisa = [regex]::IsMatch($src, 'TUS ARCHIVOS SE QUEDAN') -and [regex]::IsMatch($src, 'YOUR FILES STAY')
Probar 'si tiene archivos, avisa en los dos idiomas' 'True' $avisa

# --- 6: ya no queda un borrado recursivo de la carpeta personal en bucle ---
$enBucle = $src.Contains('foreach ($dir in @("$env:UserProfile\OneDrive", "$env:LocalAppData')
Probar 'la carpeta personal ya no va en el bucle de borrado' 'False' $enBucle

exit (Resumen 'OneDrive' -Esperados 12)
