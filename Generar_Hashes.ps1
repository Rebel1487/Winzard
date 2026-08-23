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

    POR QUE EL MANIFIESTO NO LISTA EL PAQUETE .ZIP
    Hubo un parametro -IncluirZip que anadia la huella del paquete. Se
    quito el 23/08/2026 al comprobar que no puede funcionar: el manifiesto
    VIAJA DENTRO del zip, asi que la linea que describiera al zip estaria
    describiendo al fichero que la contiene. Cualquier valor que se
    escriba ahi cambia el zip y deja de valer al instante.

    Quien lo comprobara veria una discrepancia -- es decir, una falsa
    alarma de manipulacion, justo lo que este manifiesto existe para
    evitar. La huella del paquete se publica en la pagina de la version,
    que es donde si se puede comprobar.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File Generar_Hashes.ps1
#>
[CmdletBinding(SupportsShouldProcess)]
param()

$raiz = Split-Path -Parent $PSCommandPath
$destino = Join-Path $raiz 'HASHES.sha256'

# Los ficheros que el usuario descarga sueltos y puede querer verificar.
$ficheros = @('WPI_Moderno.ps1', 'Iniciar_WPI.bat')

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

if ($PSCmdlet.ShouldProcess($destino, 'Escribir el manifiesto de hashes')) {
    # Sin marca de codificacion: es un fichero de datos que leen otras
    # herramientas (certutil, sha256sum), no un script de PowerShell.
    [IO.File]::WriteAllLines($destino, $lineas, (New-Object Text.UTF8Encoding $false))
    Write-Host ''
    Write-Host ('[OK] HASHES.sha256 regenerado con {0} entrada(s).' -f $lineas.Count) -ForegroundColor Green
    Write-Host '     Comprueba con: powershell -File Verificar_Proyecto.ps1' -ForegroundColor DarkGray
}
