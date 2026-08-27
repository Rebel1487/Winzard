# =====================================================================
#  Enlaces internos de los README
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Los README tienen un indice con enlaces a sus propias secciones. Si
#  alguien cambia un titulo, el enlace deja de funcionar y NADIE SE
#  ENTERA: no hay error, simplemente el enlace no lleva a ninguna parte.
#
#  Ya paso: al renombrar el proyecto quedaron dos enlaces apuntando al
#  nombre viejo, en los dos idiomas, y estuvieron rotos meses. Solo
#  aparecieron cuando se escribio esta comprobacion.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Enlaces internos de los README ===' -ForegroundColor Cyan

function Get-Ancla {
    <#
      Reproduce como genera GitHub el ancla de un titulo:
      minusculas -> fuera puntuacion y emojis -> espacios a guiones.
    #>
    param([string]$Titulo)
    $t = $Titulo -replace '^#+\s*', ''
    $t = $t.ToLowerInvariant()
    $t = $t -replace '[^\p{L}\p{N}\s_-]', ''
    $t = $t -replace '\s', '-'
    return '#' + $t
}

# Los manuales COMPLETOS entran aqui porque su indice tambien estuvo roto:
# los 15 enlaces, en los dos idiomas, desde la v1.1.0. Nadie lo vio porque
# esta comprobacion solo miraba los README. Ese indice NO se escribe a mano:
# lo genera Manuales\generar_manual_completo.ps1, asi que lo que se esta
# fijando aqui es que el generador siga calculando el ancla como GitHub.
foreach ($nombre in @(
    'README.md',
    'README_ES.md',
    (Join-Path 'Manuales' (Join-Path 'es' '00_MANUAL_COMPLETO.md')),
    (Join-Path 'Manuales' (Join-Path 'en' '00_COMPLETE_MANUAL.md'))
)) {
    $ruta = Join-Path $script:ProyectoRaiz $nombre
    if (-not (Test-Path -LiteralPath $ruta)) {
        Probar ("{0} existe" -f $nombre) 'True' 'False'
        continue
    }
    $lineas = [IO.File]::ReadAllLines($ruta)

    $existen = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($l in $lineas) { if ($l -match '^#{1,6}\s') { [void]$existen.Add((Get-Ancla $l)) } }

    $usados = New-Object System.Collections.ArrayList
    foreach ($l in $lineas) {
        foreach ($m in [regex]::Matches($l, '\]\((#[^)]*)\)')) { [void]$usados.Add($m.Groups[1].Value.ToLowerInvariant()) }
    }

    $rotos = @(@($usados) | Sort-Object -Unique | Where-Object { -not $existen.Contains($_) })
    Probar ("{0}: enlaces rotos" -f $nombre) '0' $rotos.Count
    if ($rotos.Count -gt 0) { $rotos | ForEach-Object { Write-Host ("         roto -> " + $_) -ForegroundColor Yellow } }

    # Que haya enlaces que comprobar: si el indice desapareciera, "0 rotos"
    # seria cierto y sin valor.
    Probar ("{0}: hay indice que comprobar" -f $nombre) 'True' ([bool](@($usados).Count -ge 10))
}

# --- Emojis que no se ven en Windows 10 ---
# Unicode 12 en adelante no esta en la fuente del sistema de Windows 10,
# que es justo el publico al que va este programa: equipos viejos o
# recien instalados. Se ven como un cuadrado vacio.
#
# SOLO SE MIRAN LOS FICHEROS QUE SE PUBLICAN. Los documentos internos de
# trabajo quedan fuera a proposito: varios HABLAN de estos emojis como
# ejemplo del problema, y marcarlos seria un falso positivo que acabaria
# haciendo que se ignore la prueba entera.
#
# SE MIRA LO VERSIONADO **Y TAMBIEN LO NUEVO SIN VERSIONAR.**
# Solo con 'git ls-files' se miraba unicamente lo YA guardado en git. Un
# manual recien escrito -- publico, a punto de subirse, todavia sin
# 'git add' -- no lo miraba nadie. Es justo el momento en que un emoji
# nuevo entra en el proyecto, y la comprobacion llegaba tarde: empezaba
# a mirarlo despues de haberlo publicado.
#
# '--others --exclude-standard' anade lo nuevo SIN traer los documentos
# internos, porque esos estan en .gitignore. Se comprobo: los 20 y pico
# informes de trabajo de la raiz salen como ignorados.
$publicados = @()
try {
    Push-Location $script:ProyectoRaiz
    $publicados = @(& git ls-files '*.md' 2>$null | ForEach-Object { Join-Path $script:ProyectoRaiz $_ })
    $publicados += @(& git ls-files --others --exclude-standard '*.md' 2>$null | ForEach-Object { Join-Path $script:ProyectoRaiz $_ })
    Pop-Location
} catch { try { Pop-Location } catch {} }
$publicados = @($publicados | Sort-Object -Unique)

if (@($publicados).Count -eq 0) {
    Write-Host '         (no se pudo consultar git: se revisan todos los .md)' -ForegroundColor DarkGray
    $publicados = @(Get-ChildItem -Path $script:ProyectoRaiz -Filter '*.md' -Recurse -File |
                    Where-Object { $_.FullName -notlike '*\build\*' } | ForEach-Object { $_.FullName })
}

# El detector, en una funcion aparte para poder DEMOSTRAR QUE MUERDE.
# Estaba suelto dentro del bucle y no habia forma de comprobarlo: si un
# dia dejara de detectar nada, saldria '0 rotos' y pasaria por bueno.
# Ese es el fallo que este proyecto lleva persiguiendo desde el principio.
function Contar-EmojisNuevos {
    param([string]$Texto, [string]$Donde = '')
    $n = 0
    for ($i = 0; $i -lt $Texto.Length; $i++) {
        if ([char]::IsHighSurrogate($Texto[$i]) -and $i + 1 -lt $Texto.Length) {
            $cp = [char]::ConvertToUtf32($Texto[$i], $Texto[$i + 1])
            if ($cp -ge 0x1FA70) {
                if ($Donde) { Write-Host ('         {0}  U+{1:X5}' -f $Donde, $cp) -ForegroundColor Yellow }
                $n++
            }
            $i++
        }
    }
    return $n
}

# CONTROL: el detector tiene que encontrar uno puesto a proposito.
# Se construye por su numero, no pegando el emoji en el fichero: asi esta
# misma prueba no se acusa a si misma al revisarse.
$cebo = [char]::ConvertFromUtf32(0x1FA79)
Probar 'el detector encuentra un emoji nuevo puesto a proposito' '1' (Contar-EmojisNuevos ($cebo + ' texto'))
Probar 'y no acusa a un emoji que Windows 10 SI dibuja'        '0' (Contar-EmojisNuevos ([char]::ConvertFromUtf32(0x1F600)))

# CONTROL: que haya ficheros que mirar. Con la lista vacia, '0 rotos'
# seria cierto y no significaria nada.
$aMirar = @($publicados | Where-Object { Test-Path -LiteralPath $_ })
Probar 'hay documentacion que revisar' 'True' ([bool](@($aMirar).Count -ge 20))

$rotos = 0
foreach ($ruta in $aMirar) {
    $rotos += Contar-EmojisNuevos ([IO.File]::ReadAllText($ruta)) (Split-Path -Leaf $ruta)
}
Probar 'emojis que fallan en Windows 10 (documentacion)' '0' $rotos

# --- Y los mismos emojis DENTRO del programa ---
# La documentacion se reviso pronto; el codigo y las suites no, y quedo
# como sospecha abierta. Se comprobo y estaba limpio. Esta comprobacion
# existe para que SIGA estandolo: los textos de la interfaz y los avisos
# de las suites tambien los lee gente con Windows 10.
$rotosCodigo = 0
foreach ($ext in @('*.ps1', '*.cmd', '*.bat', '*.xaml', '*.json')) {
    Get-ChildItem -Path $script:ProyectoRaiz -Filter $ext -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notlike '*\build\*' -and $_.FullName -notlike '*\.git\*' } |
        ForEach-Object {
            $t = ''
            try { $t = [IO.File]::ReadAllText($_.FullName) } catch { return }
            for ($i = 0; $i -lt $t.Length; $i++) {
                if ([char]::IsHighSurrogate($t[$i]) -and $i + 1 -lt $t.Length) {
                    $cp = [char]::ConvertToUtf32($t[$i], $t[$i + 1])
                    if ($cp -ge 0x1FA70) {
                        Write-Host ('         {0}  U+{1:X5}' -f $_.Name, $cp) -ForegroundColor Yellow
                        $rotosCodigo++
                    }
                    $i++
                }
            }
        }
}
Probar 'emojis que fallan en Windows 10 (programa y suites)' '0' $rotosCodigo

exit (Resumen 'Enlaces y emojis')
