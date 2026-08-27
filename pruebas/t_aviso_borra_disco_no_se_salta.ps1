# =====================================================================
#  El aviso de "esta imagen BORRA EL DISCO 0" no se puede saltar
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El "modo VM" hace que la imagen PARTICIONE Y FORMATEE EL DISCO 0 sin
#  preguntar nada. Es util -- en una maquina virtual o en un disco de
#  pruebas te ahorra el unico paso manual que quedaba -- pero si esa
#  imagen acaba en un USB y alguien arranca su equipo con ella, se lleva
#  el disco principal por delante.
#
#  Contra eso hay tres avisos: uno en la ventana al marcarlo, un fichero
#  LEEME-ATENCION-BORRA-DISCO-0.txt en la raiz de la imagen, y LA MARCA
#  EN EL NOMBRE DEL FICHERO. La marca es la mas importante de las tres:
#  es la unica que se ve en el explorador y en Rufus SIN ABRIR NADA. Si
#  ese USB acaba en un cajon y se arranca meses despues, el nombre es el
#  ultimo aviso que queda.
#
#  EL AGUJERO (26/08/2026)
#  La marca la ponia SOLO la ventana. El motor -- que es el que de verdad
#  escribe el fichero, leyendo kit-config.json -- no la ponia nunca.
#
#  Y la ayuda le dice al tecnico que active el modo VM EDITANDO
#  kit-config.json. O sea: POR EL CAMINO RECOMENDADO, EL AVISO
#  DESAPARECIA.
#
#  No es teoria: las dos imagenes de prueba del 25/08 se construyeron asi
#  y salieron llamandose WPI_v142_ES.iso y WPI_v142_EN.iso, a secas, sin
#  nada que avisara de que formatean el disco 0.
#
#  Lo pregunto el dueno del proyecto: "eso de particionar y formatear el
#  disco 0, no seria mejor quitarlo por si algun descuidado lo hace via
#  USB?". La respuesta no fue quitar la funcion -- es legitima y util --
#  sino que el aviso NO SE PUEDA SALTAR.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El aviso de BORRA-DISCO0 no se puede saltar ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)
$sc = [regex]::Replace($src, '(?s)<#.*?#>', '')
$sc = [regex]::Replace($sc, '(?m)(?<!`)#.*$', '')

# --- 1) La ventana sigue poniendo la marca ---
Probar 'la ventana sigue poniendo la marca' 'True' `
    ([bool]($sc -match "\`$marca = '_BORRA-DISCO0'"))

# --- 2) Y AHORA TAMBIEN EL MOTOR ---
# Este es el arreglo: el motor es el ultimo que toca el nombre, asi que
# ponerla ahi cierra el agujero para siempre.
Probar 'el motor tambien la pone' 'True' `
    ([bool]($sc -match "\`$marcaVm = '_BORRA-DISCO0'"))
Probar 'y lo decide por lo que diga kit-config.json' 'True' `
    ([bool]($sc -match "if \(\`$cfg\.VmMode\) \{[\s\S]{0,200}marcaVm"))

# --- 3) La marca se anade al nombre de salida de verdad ---
Probar 'la marca se anade al nombre de la imagen' 'True' `
    ([bool]($sc -match "\`$outIso = \(\`$outIso -replace '\\\.iso\$', ''\) \+ \`$marcaVm \+ '\.iso'"))

# --- 4) Y no se duplica si ya estaba ---
# Quien ya puso la marca a mano no debe acabar con
# WPI_BORRA-DISCO0_BORRA-DISCO0.iso.
Probar 'no se duplica si el nombre ya la lleva' 'True' `
    ([bool]($sc -match "if \(\`$outIso -notmatch \[regex\]::Escape\(\`$marcaVm\)\)"))

# --- 5) Y se dice por pantalla, no solo en el nombre ---
Probar 'ademas se avisa por pantalla' 'True' `
    ([bool]($sc -match 'Esa imagen BORRA Y PARTICIONA EL DISCO 0 al instalar'))
Probar 'y ese aviso esta traducido' 'True' `
    ([bool]($sc -match 'That image WIPES AND PARTITIONS DISK 0 when installing'))

# --- 6) Y el fichero de aviso en la raiz sigue estando ---
# Tres avisos, no uno. Si se cae uno, quedan dos.
Probar 'sigue el aviso en la raiz de la imagen' 'True' `
    ([bool]($sc -match 'LEEME-ATENCION-BORRA-DISCO-0\.txt'))
Probar 'y la ventana sigue avisando al marcarlo' 'True' `
    ([bool]($src -match 'PELIGRO: formatea y particiona el disco 0 sin preguntar'))

exit (Resumen 'El aviso de BORRA-DISCO0 no se salta')
