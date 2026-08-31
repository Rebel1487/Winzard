# =====================================================================
#  La version que se ensena es la misma que la de la release
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El numero interno del motor era 7.4 y salia en tres sitios visibles de
#  cada idioma: el banner del lanzador, el titulo de la ventana y la
#  barra lateral. En GitHub, mientras tanto, ponia v1.4.2.
#
#  Quien veia "Winzard v7.4" en pantalla no tenia forma de saber si tenia
#  la ultima version o una de hace medio ano.
#
#  AL SACAR UNA VERSION NUEVA se cambia $WpiVersion y ya esta: de esa
#  sola linea salen los seis sitios. Esta prueba comprueba que sigue
#  siendo asi, y que el numero tiene forma de version publicable.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== La version a la vista es la de la release ===' -ForegroundColor Cyan

$ruta = Join-Path $script:ProyectoRaiz 'WPI_Moderno.ps1'
$src  = [IO.File]::ReadAllText($ruta)

$m = [regex]::Match($src, "(?m)^\`$WpiVersion\s*=\s*'([0-9\.]+)'")
Probar 'se encuentra el numero de version' 'True' $m.Success

$ver = $(if ($m.Success) { $m.Groups[1].Value } else { '' })
Write-Host ('         version declarada: ' + $ver) -ForegroundColor DarkGray

# Tres numeros: 1.4.3. El viejo tenia dos (7.4) y no valia como etiqueta.
Probar 'tiene forma de version publicable (x.y.z)' 'True' `
    ([bool]($ver -match '^\d+\.\d+\.\d+$'))

# --- los tres sitios visibles salen de esa variable, no de un literal ---
Probar 'el banner del lanzador usa la variable' 'True' `
    ($src.Contains("'  WINZARD v{0}  -  motor winget asincrono' '  WINZARD v{0}  -  async winget engine') -f `$WpiVersion"))
Probar 'la barra lateral usa la variable' 'True' `
    ($src.Contains("('v{0}{1}' -f `$WpiVersion, `$script:SepText)"))
Probar 'el titulo de la ventana usa la variable' 'True' `
    ($src.Contains("('Winzard v{0}  -  ' -f `$WpiVersion)"))

# --- y no queda ningun 7.4 escrito a mano en sitios visibles ---
$sueltos = [regex]::Matches($src, "Winzard v7\.4|WINZARD v7\.4").Count
Probar 'no queda ningun v7.4 escrito a mano' '0' $sueltos

exit (Resumen 'Version a la vista' -Esperados 6)
