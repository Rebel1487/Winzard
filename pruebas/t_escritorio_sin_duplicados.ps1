# =====================================================================
#  El primer arranque no deja el escritorio lleno de iconos repetidos
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Tres sitios del primer arranque dejaban cosas en el Escritorio: la
#  copia del registro, los accesos directos (lanzador + carpeta) y el
#  informe HTML. Los tres escribian en el Escritorio del usuario Y en el
#  Escritorio publico, con el comentario "respaldo".
#
#  Pero Windows FUSIONA los dos en la misma vista. El usuario no veia un
#  respaldo: lo veia TODO DOS VECES.
#
#  MEDIDO EN UNA INSTALACION REAL (23/08/2026, maquina virtual):
#  al terminar el primer arranque el escritorio tenia SEIS iconos
#  repetidos:
#
#      WPI (carpeta) x2   Winzard x2   Informe x2   registro x2
#
#  Y es doblemente feo porque pasa justo despues de que el programa
#  anuncie por consola "EXPERIENCIA SERENA: escritorio limpio".
#
#  POR QUE NO LO CAZO NADA
#  No es un error: las tres escrituras funcionaban. Solo se ve
#  INSTALANDO DE VERDAD y mirando el escritorio con los ojos. Ninguna
#  comprobacion estatica ni ninguna prueba de logica podia verlo.
#
#  AHORA: se usa el Escritorio del usuario, y el publico SOLO si el del
#  usuario no existe y no se puede crear. El respaldo se conserva; la
#  duplicacion desaparece.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El escritorio no queda con iconos repetidos ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1: existe la funcion que decide UN solo escritorio ---
Probar 'existe Get-WpiDesktopPath' 'True' `
    ([bool]($src -match 'function Get-WpiDesktopPath'))

$fn = Get-CodigoFunciones 'Get-WpiDesktopPath'

# --- 2: prefiere el del usuario ---
Probar 'prueba primero el del usuario' 'True' `
    ([bool]($fn -match "GetFolderPath\('Desktop'\)"))

# --- 3: y el publico solo como respaldo, no siempre ---
# Si devolviera los dos, o el publico sin condicion, volveria el fallo.
Probar 'el publico va DESPUES del return del usuario' 'True' `
    ($fn.IndexOf('$env:PUBLIC') -gt $fn.IndexOf('return $duser'))

# --- 4: devuelve UNA ruta, no una lista ---
$devuelveLista = [bool]($fn -match 'return\s+@\(')
Probar 'devuelve una sola ruta, no una lista' 'False' $devuelveLista

# --- 5: los tres sitios usan la funcion ---
$usos = ([regex]::Matches($src, 'Get-WpiDesktopPath')).Count
# 1 definicion + 3 usos (informe, log, accesos directos)
Probar 'la usan los tres sitios que escriben en el escritorio' 'True' ($usos -ge 4)

# --- 6: y ya no queda ningun recorrido de los DOS escritorios a la vez ---
# Este es el corazon del arreglo. Se excluye a proposito el unico caso
# legitimo que queda: quitar los accesos de Edge, donde SI hay que mirar
# los dos porque se estan BORRANDO cosas, no creando.
$sinComentarios = [regex]::Replace($src, '(?m)(?<!`)#.*$', '')
$paresPeligrosos = 0
foreach ($m in [regex]::Matches($sinComentarios, '(?s).{0,400}\$env:PUBLIC.{0,400}')) {
    $trozo = $m.Value
    if ($trozo -match 'Remove-Item') { continue }          # borrar de los dos es correcto
    if ($trozo -match 'function Get-WpiDesktopPath') { continue }  # es el respaldo
    if ($trozo -match "GetFolderPath\('Desktop'\)") { $paresPeligrosos++ }
}
Probar 'ya nadie escribe en los dos escritorios a la vez' '0' $paresPeligrosos

# --- 7: la funcion no se traga los fallos en silencio ---
# Un catch vacio aqui dejaria "no hay escritorio" indistinguible de
# "fallo al crearlo", que es el patron prohibido en este proyecto.
$fnSinComentarios = [regex]::Replace(
    [regex]::Replace($fn, '(?s)<#.*?#>', ''), '(?m)(?<!`)#.*$', '')
Probar 'sin catch vacios' '0' `
    (([regex]::Matches($fnSinComentarios, 'catch\s*\{\s*\}')).Count)

# --- 8: los DOS accesos del escritorio van en el idioma de la instalacion ---
# En la ISO inglesa, el Escritorio mostraba "Winzard.lnk" (bien) junto a
# "WPI (carpeta).lnk" (mal), con todo lo demas de la pantalla en ingles.
# Ningun barrido de textos podia verlo: es un NOMBRE DE FICHERO, no un
# mensaje, y los barridos miran mensajes.
#
# Se comprueba sobre el codigo real que crea los accesos.
$src = [IO.File]::ReadAllText($script:FicheroWpi)
$bloque = [regex]::Match($src,
    '(?s)\$lnk\s*=\s*\$wsh\.CreateShortcut.{0,3000}?\$lnkF\.Save\(\)')
Probar 'se encuentra el bloque que crea los accesos' 'True' $bloque.Success
$b = $bloque.Value

Probar 'el nombre del acceso a la carpeta pasa por el traductor' 'True' `
    ([bool]($b -match "CreateShortcut\(\(Join-Path \`$dt \`$nomF\)\)"))
Probar 'y ese nombre se elige con L2' 'True' `
    ([bool]($b -match "\`$nomF\s*=\s*\(L2 'WPI \(carpeta\)\.lnk' 'WPI \(folder\)\.lnk'\)"))

# Las dos descripciones son el globo de ayuda que sale al pasar el raton.
$descSueltas = @([regex]::Matches($b, "\.Description\s*=\s*'")).Count
Probar 'ninguna descripcion se escribe sin traducir' '0' $descSueltas

# Y no puede quedar el acceso del OTRO idioma: seria el fallo de los
# duplicados otra vez, esta vez por idioma en vez de por escritorio.
Probar 'se retira el acceso del otro idioma' 'True' `
    ([bool]($b -match "\`$otroF" -and $b -match 'Remove-Item -LiteralPath \$vF'))

# --- CONTROL: la comprobacion tiene que morder ---
$cebo = "  `$lnkF.Description = 'Carpeta del WPI'"
Probar 'y caza una descripcion sin traducir puesta a proposito' '1' `
    (@([regex]::Matches($cebo, "\.Description\s*=\s*'")).Count)

exit (Resumen 'Escritorio sin duplicados')
