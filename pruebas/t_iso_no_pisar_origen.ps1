# =====================================================================
#  La imagen de salida no puede ser la de origen
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  La ventana ya impedia que la ISO de salida fuera la misma que la de
#  origen. El camino SIN ventana (-BuildIsoKit, el que se usa desde un
#  guion) no comprobaba nada.
#
#  Consecuencia: un nombre de salida equivocado en una automatizacion
#  podia SOBRESCRIBIR la ISO original de Windows. Y esa no se recupera:
#  hay que volver a descargarla entera.
#
#  QUE SE PRUEBA Y QUE NO -- IMPORTA LA DISTINCION
#  Se prueba LA GUARDA: la comparacion de rutas, que es lo que decide.
#  Eso no necesita una ISO de verdad y se puede comprobar aqui entero.
#
#  NO se prueba la construccion de la imagen (montar, DISM, oscdimg).
#  Eso necesita una ISO real de Windows y una maquina de pruebas.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== La ISO de salida no puede pisar la de origen ===' -ForegroundColor Cyan

# Replica EXACTA de la comparacion implementada en New-IsoBuildKit.
function EsElMismoFichero {
    param([string]$Origen, [string]$CarpetaSalida, [string]$NombreSalida)
    try {
        $out = Join-Path $CarpetaSalida $NombreSalida
        return ([IO.Path]::GetFullPath($out) -eq [IO.Path]::GetFullPath($Origen))
    } catch { return $null }   # nulo = no se pudo comprobar
}

# --- Casos que DEBEN bloquearse ---
Probar 'misma carpeta y mismo nombre' 'True' `
    (EsElMismoFichero 'D:\isos\Win11.iso' 'D:\isos' 'Win11.iso')

Probar 'la misma ruta escrita con barra final' 'True' `
    (EsElMismoFichero 'D:\isos\Win11.iso' 'D:\isos\' 'Win11.iso')

# GetFullPath resuelve los '..', asi que este rodeo tampoco se cuela.
Probar 'ruta con rodeo (..) que acaba en el mismo fichero' 'True' `
    (EsElMismoFichero 'D:\isos\Win11.iso' 'D:\isos\salida\..' 'Win11.iso')

# En Windows las rutas no distinguen mayusculas.
Probar 'mismo fichero con otras mayusculas' 'True' `
    (EsElMismoFichero 'D:\isos\Win11.iso' 'D:\ISOS' 'WIN11.ISO')

# --- Casos que DEBEN dejarse pasar (si no, la funcion no serviria) ---
Probar 'carpeta distinta, mismo nombre' 'False' `
    (EsElMismoFichero 'D:\isos\Win11.iso' 'D:\salida' 'Win11.iso')

Probar 'misma carpeta, nombre distinto' 'False' `
    (EsElMismoFichero 'D:\isos\Win11.iso' 'D:\isos' 'WPI_Custom.iso')

Probar 'subcarpeta de la de origen' 'False' `
    (EsElMismoFichero 'D:\isos\Win11.iso' 'D:\isos\salida' 'Win11.iso')

Probar 'unidad distinta' 'False' `
    (EsElMismoFichero 'D:\isos\Win11.iso' 'E:\isos' 'Win11.iso')

# Con la marca de borrado de disco el nombre cambia, asi que ya no coincide.
Probar 'el nombre con marca de peligro no coincide' 'False' `
    (EsElMismoFichero 'D:\isos\Win11.iso' 'D:\isos' 'Win11_BORRA-DISCO0.iso')

# --- Rutas imposibles: no se puede comprobar -> no se construye ---
# El resultado nulo significa "no lo se". El codigo real lo trata como
# motivo para NO construir: mejor no generar nada que arriesgarse a
# machacar la imagen del usuario.
$__r = EsElMismoFichero 'D:\isos\Win11.iso' "D:\sal`0ida" 'Win11.iso'
Probar 'ruta imposible: devuelve "no se pudo comprobar"' 'NOSESABE' $(if ($null -eq $__r) { 'NOSESABE' } else { [string]$__r })

# --- Y la guarda existe DE VERDAD en el codigo, no solo aqui ---
$codigo = Get-FuncionReal -Nombre 'New-IsoBuildKit'
Probar 'New-IsoBuildKit compara las dos rutas' 'True' `
    ([bool]($codigo -match 'GetFullPath\(\$__outIso\)\s+-eq\s+\[IO\.Path\]::GetFullPath\(\$srcIso\)'))

Probar 'y si no puede comprobarlas, NO construye' 'True' `
    ([bool]($codigo -match '(?s)catch \{.{0,400}No se pudieron comprobar las rutas.{0,200}return \$null'))

Probar 'el aviso esta en los dos idiomas' 'True' `
    ([bool]($codigo -match "L2 'La imagen de SALIDA seria el mismo archivo"))

exit (Resumen 'ISO: no pisar el origen')
