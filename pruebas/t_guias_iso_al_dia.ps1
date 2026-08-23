# =====================================================================
#  Las guias que van DENTRO del kit dicen la verdad
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El asistente de la ISO genera varios textos que acaban DENTRO del kit:
#  la guia de pasos, el aviso de como grabar con Rufus y la nota de
#  probarlo en maquina virtual. Los lee el usuario, no el programa.
#
#  Al quitar la cuenta y la contrasena de la imagen (v1.4.0), esas guias
#  se quedaron prometiendo lo viejo: 'cuenta local sin conexion', 'saltar
#  OOBE', 'la instalacion sera 100% desatendida'.
#
#  Y NADIE LO HABRIA NOTADO: no son cadenas traducidas, asi que el
#  verificador no las mira; y no son codigo, asi que ninguna prueba de
#  comportamiento las toca. Se descubrieron buscandolas a proposito.
#
#  Es el mismo patron de siempre en este proyecto: lo que ninguna
#  comprobacion vigila es lo que se queda viejo.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Las guias del kit no prometen lo que ya no se hace ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1: ninguna guia promete una cuenta creada por la imagen ---
# Se busca en TODO el fichero: estas frases no deberian existir en ningun
# texto que lea el usuario.
$prohibidas = @(
    @{ t = 'cuenta local sin conexion';  p = 'promete una cuenta creada por la imagen' }
    @{ t = 'saltar OOBE';                p = 'promete saltarse las pantallas de cuenta' }
    @{ t = 'sera 100% desatendida';      p = 'promete instalacion sin intervencion' }
    @{ t = 'unattended credentials';     p = 'habla de credenciales del desatendido' }
    @{ t = 'credenciales del desatendido'; p = 'habla de credenciales del desatendido' }
)
foreach ($x in $prohibidas) {
    $n = ([regex]::Matches($src, [regex]::Escape($x.t))).Count
    if ($n -gt 0) {
        foreach ($m in [regex]::Matches($src, '.{0,70}' + [regex]::Escape($x.t) + '.{0,40}')) {
            Write-Host ('         ' + ($m.Value -replace "`r?`n", ' ')) -ForegroundColor Yellow
        }
    }
    Probar ("no {0}" -f $x.p) '0' $n
}

# --- 2: y SI dicen lo que pasa de verdad ---
# Si solo se comprobara lo que no debe estar, se podria pasar la prueba
# borrando las guias enteras. Esto exige que digan lo correcto.
Probar 'la guia dice que no se pide cuenta ni contrasena' 'True' `
    ([bool]($src -match 'NO se pide cuenta ni contrasena'))

Probar 'el aviso de Rufus dice quien crea la cuenta' 'True' `
    ([bool]($src -match 'La cuenta y[\s\S]{0,40}la contrasena las creara quien instale'))

Probar 'la nota de maquina virtual explica que si haras' 'True' `
    ([bool]($src -match 'idioma, cuenta, contrasena\) la haras'))

# --- 3: el aviso de Rufus sigue en pie ---
# Es el error mas comun al grabar la ISO: si el usuario marca casillas en
# Rufus, este sobrescribe el fichero de respuesta y la imagen deja de
# hacer lo que prometia.
Probar 'sigue el aviso de no marcar casillas en Rufus' 'True' `
    ([bool]($src -match 'NO MARQUES[\s\S]{0,40}NINGUNA CASILLA'))

# --- 4: y el aviso del modo que borra el disco ---
Probar 'sigue el aviso del modo que borra el disco' 'True' `
    ([bool]($src -match 'PARTICIONA'))

exit (Resumen 'Guias del kit al dia')
