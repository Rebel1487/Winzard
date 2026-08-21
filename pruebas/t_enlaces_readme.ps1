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
$publicados = @()
try {
    Push-Location $script:ProyectoRaiz
    $publicados = @(& git ls-files '*.md' 2>$null | ForEach-Object { Join-Path $script:ProyectoRaiz $_ })
    Pop-Location
} catch { try { Pop-Location } catch {} }

if (@($publicados).Count -eq 0) {
    Write-Host '         (no se pudo consultar git: se revisan todos los .md)' -ForegroundColor DarkGray
    $publicados = @(Get-ChildItem -Path $script:ProyectoRaiz -Filter '*.md' -Recurse -File |
                    Where-Object { $_.FullName -notlike '*\build\*' } | ForEach-Object { $_.FullName })
}

$rotos = 0
$publicados |
    Where-Object { Test-Path -LiteralPath $_ } |
    Get-Item |
    ForEach-Object {
        $t = [IO.File]::ReadAllText($_.FullName)
        for ($i = 0; $i -lt $t.Length; $i++) {
            if ([char]::IsHighSurrogate($t[$i]) -and $i + 1 -lt $t.Length) {
                $cp = [char]::ConvertToUtf32($t[$i], $t[$i + 1])
                if ($cp -ge 0x1FA70) {
                    Write-Host ('         {0}  U+{1:X5}' -f $_.Name, $cp) -ForegroundColor Yellow
                    $rotos++
                }
                $i++
            }
        }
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
