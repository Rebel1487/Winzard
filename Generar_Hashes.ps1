# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: 2026 Rebel1487
<#
.SYNOPSIS
    Regenera HASHES.sha256 de la raiz.

.DESCRIPTION
    SECURITY.md le dice a quien descarga el programa que verifique los
    ficheros contra HASHES.sha256. Si ese manifiesto se queda viejo, la
    verificacion falla y parece que la descarga esta manipulada.

    Eso ocurrio de verdad: el 22/08/2026 el script llevaba 29 commits de
    cambios y el manifiesto seguia con el hash de la version anterior. El
    verificador no lo cazaba porque solo miraba los manifiestos de las
    suites de reparacion, no el de la raiz.

    Ahora hay dos redes:
      - Verificar_Proyecto.ps1 comprueba este manifiesto y FALLA si miente
      - este guion lo regenera con una sola orden

    CUANDO EJECUTARLO
    Siempre que cambie WPI_Moderno.ps1 o Iniciar_WPI.bat, y sin falta
    ANTES DE PUBLICAR una version.

.PARAMETER IncluirZip
    Incluye el paquete .zip de la version. Solo tiene sentido al preparar
    una publicacion, cuando el zip ya esta construido y es el definitivo.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File Generar_Hashes.ps1
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$IncluirZip
)

$raiz = Split-Path -Parent $PSCommandPath
$destino = Join-Path $raiz 'HASHES.sha256'

# Los ficheros que el usuario descarga sueltos y puede querer verificar.
$ficheros = @('WPI_Moderno.ps1', 'Iniciar_WPI.bat')

if ($IncluirZip) {
    $zips = @(Get-ChildItem -LiteralPath $raiz -Filter 'Winzard_v*.zip' -File -ErrorAction SilentlyContinue |
              Sort-Object LastWriteTime -Descending)
    if ($zips.Count -eq 0) {
        Write-Host '[!] Se pidio incluir el zip pero no hay ninguno en la raiz.' -ForegroundColor Yellow
    } else {
        if ($zips.Count -gt 1) {
            Write-Host ('[!] Hay {0} zips; se usa el mas reciente: {1}' -f $zips.Count, $zips[0].Name) -ForegroundColor Yellow
        }
        $ficheros += $zips[0].Name
    }
} else {
    # Si el manifiesto anterior ya listaba un zip, se conserva su linea tal
    # cual: borrarla dejaria sin verificacion a quien descargo esa version.
    if (Test-Path -LiteralPath $destino) {
        foreach ($l in [IO.File]::ReadAllLines($destino)) {
            if ($l -match '^[0-9a-fA-F]{64}\s+\*?(.+\.zip)\s*$') {
                $nz = $Matches[1].Trim()
                if (-not (Test-Path -LiteralPath (Join-Path $raiz $nz))) {
                    Write-Host ('[i] Se conserva la linea del paquete publicado: {0} (no esta en el arbol)' -f $nz) -ForegroundColor DarkGray
                }
                $script:LineaZipPrevia = $l
            }
        }
    }
}

$lineas = New-Object System.Collections.ArrayList
foreach ($f in $ficheros) {
    $ruta = Join-Path $raiz $f
    if (-not (Test-Path -LiteralPath $ruta -PathType Leaf)) {
        Write-Host ('[X] Falta {0}: no se genera un manifiesto incompleto.' -f $f) -ForegroundColor Red
        exit 1
    }
    # Calcular un hash NO cambia nada, pero Get-FileHash respeta
    # $WhatIfPreference por dentro (usa operaciones de proveedor) y en
    # simulacion devuelve NULO. Y no admite -WhatIf:$false como parametro,
    # asi que hay que neutralizar la preferencia solo durante el calculo.
    # Sin esto, el modo simulacion de este guion reventaba en vez de
    # enseñar el plan -- que es justo lo contrario de lo que promete.
    $h = $null
    $prevWhatIf = $WhatIfPreference
    try {
        $WhatIfPreference = $false
        $h = (Get-FileHash -LiteralPath $ruta -Algorithm SHA256).Hash.ToUpperInvariant()
    } finally { $WhatIfPreference = $prevWhatIf }
    [void]$lineas.Add(('{0}  {1}' -f $h, $f))
    Write-Host ('    {0}...  {1}' -f $h.Substring(0, 16), $f) -ForegroundColor DarkGray
}
if ($script:LineaZipPrevia) { [void]$lineas.Add($script:LineaZipPrevia) }

if ($PSCmdlet.ShouldProcess($destino, 'Escribir el manifiesto de hashes')) {
    # Sin marca de codificacion: es un fichero de datos que leen otras
    # herramientas (certutil, sha256sum), no un script de PowerShell.
    [IO.File]::WriteAllLines($destino, $lineas, (New-Object Text.UTF8Encoding $false))
    Write-Host ''
    Write-Host ('[OK] HASHES.sha256 regenerado con {0} entrada(s).' -f $lineas.Count) -ForegroundColor Green
    Write-Host '     Comprueba con: powershell -File Verificar_Proyecto.ps1' -ForegroundColor DarkGray
}
