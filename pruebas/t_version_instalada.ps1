# =====================================================================
# N11: el lector de versiones no puede confundir columnas
# ---------------------------------------------------------------------
# QUE PROTEGE ESTA PRUEBA
# Get-InstalledVer lee la tabla de 'winget list --id X -e' para decir que
# version hay instalada. Antes emparejaba el identificador en CUALQUIER
# palabra de la fila: con un identificador incompleto (7zip en vez de
# 7zip.7zip) emparejaba el NOMBRE y devolvia el propio identificador
# ('7zip.7zip') como si fuera un numero de version.
#
# Ahora se exige la coincidencia en la COLUMNA del identificador, con el
# mismo recorte por columnas que usa el resto del programa.
#
# Aqui NO se ejecuta winget: se define una funcion 'winget' que devuelve
# salidas sinteticas. PowerShell prefiere las funciones a los .exe, asi
# que la funcion REAL extraida del fichero se prueba contra el doble.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Version instalada: el ID debe emparejar en su columna ===' -ForegroundColor Cyan

$Lang = 'es'
function L2 { param([string]$es, [string]$en) if ($Lang -eq 'en') { $en } else { $es } }
. ([scriptblock]::Create((Get-CodigoFunciones 'Parse-WingetTable', 'Test-WgModulo', 'Get-InstalledVer')))

# El modulo nativo NO esta: asi Test-WgModulo no toca la red ni la galeria.
$script:WgModuloOK = $false

# --- Doble de winget: devuelve la salida sintetica y el codigo de salida ---
$script:WingetSalida = ''
$script:WingetExit = 0
function global:winget {
    $script:WingetSalida
    $global:LASTEXITCODE = $script:WingetExit
}

function TablaLista([string[]]$Filas) {
    $cab = '{0,-24} {1,-20} {2,-9} {3,-9} {4}' -f 'Name', 'Id', 'Version', 'Available', 'Source'
    ($cab, ('-' * 72)) + $Filas + '' | Out-String
}

try {
    # --- ID completo: version correcta ---
    $script:WingetExit = 0
    $script:WingetSalida = (TablaLista @('{0,-24} {1,-20} {2,-9} {3,-9} {4}' -f '7-Zip 24.08 (x64)', '7zip.7zip', '24.08', '25.01', 'winget'))
    $r = Get-InstalledVer '7zip.7zip'
    Probar 'ID completo: estado' 'Found' $r.Status
    Probar 'ID completo: version' '24.08' $r.Version

    # --- EL CASAZO: ID incompleto debe ser NotFound, no una version inventada.
    # Antes devolia '7zip.7zip' como version (la palabra siguiente al nombre).
    $r = Get-InstalledVer '7zip'
    Probar 'ID incompleto (7zip): estado' 'NotFound' $r.Status
    Probar 'ID incompleto (7zip): sin version' '' $r.Version

    # --- El nombre CONTIENE el id buscado como palabra: tampoco vale ---
    $script:WingetSalida = (TablaLista @('{0,-24} {1,-20} {2,-9} {3,-9} {4}' -f 'Git', 'Git.Git', '2.47.1', '', 'winget'))
    $r = Get-InstalledVer 'Git'
    Probar 'id como palabra del nombre: NotFound' 'NotFound' $r.Status

    # --- winget no distingue mayusculas en los ids ---
    $r = Get-InstalledVer 'GIT.GIT'
    Probar 'ID en otras mayusculas: Found' 'Found' $r.Status

    # --- Version no plausible (Unknown, sin digito): Unverifiable ---
    $script:WingetSalida = (TablaLista @('{0,-24} {1,-20} {2,-9} {3,-9} {4}' -f 'VideoLAN VLC', 'VideoLAN.VLC', 'Unknown', '', 'winget'))
    $r = Get-InstalledVer 'VideoLAN.VLC'
    Probar 'version Unknown (sin digito)' 'Unverifiable' $r.Status

    # --- Codigo de salida distinto de 0 con texto de no-instalado ---
    $script:WingetExit = -1978335276   # 0x8A15002F: no installed package found
    $script:WingetSalida = "No installed package found matching input criteria.`r`n"
    $r = Get-InstalledVer 'App.Inexistente'
    Probar 'exit != 0 + no instalado' 'NotFound' $r.Status

    # --- Codigo 0 sin tabla: no se puede afirmar nada ---
    $script:WingetExit = 0
    $script:WingetSalida = ''
    $r = Get-InstalledVer '7zip.7zip'
    Probar 'exit 0 sin tabla' 'Unverifiable' $r.Status
}
finally {
    Remove-Item Function:\global:winget -ErrorAction SilentlyContinue
}

exit (Resumen 'Version instalada')
