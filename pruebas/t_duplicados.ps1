# =====================================================================
#  Identificadores repetidos en un lote
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Un identificador repetido -- o que solo se diferenciara en las
#  mayusculas -- se encolaba y se EJECUTABA varias veces, pero colapsaba
#  en una sola clave de la tabla de estados.
#
#  Lo visible era que la barra de progreso se quedaba en el 66,7 % y no
#  llegaba nunca al final. Lo grave era otra cosa: SE INSTALABA DOS VECES
#  LA MISMA APLICACION.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Identificadores unicos antes de encolar ===' -ForegroundColor Cyan

# =====================================================================
#  SE EJECUTA EL CODIGO REAL, NO UNA COPIA
# ---------------------------------------------------------------------
#  Aqui habia una REPLICA escrita a mano de la deduplicacion, con un
#  comentario que pedia acordarse de cambiarla si cambiaba la de verdad.
#  Eso no es una prueba: es una nota adhesiva. Si el worker cambiara, la
#  replica seguiria en verde probando codigo que ya no existe -- que es
#  exactamente el fallo que la cabecera de _comun.ps1 cuenta que costo
#  tres resultados falsos en un dia.
#
#  La deduplicacion no vive en una funcion propia, sino suelta dentro
#  del cuerpo del worker. Asi que se EXTRAE ese trozo del fichero real,
#  por sus anclas, y se envuelve en una funcion para poder llamarlo.
#  Si alguien lo toca alla, esto lo ejecuta tal cual.
# =====================================================================
$fuente = [IO.File]::ReadAllLines($script:FicheroWpi)
$deA = -1; $aB = -1
for ($i = 0; $i -lt $fuente.Count; $i++) {
    if ($deA -lt 0 -and $fuente[$i] -match '^\s*\$__idsOrig = @\(\$Ids\)\s*$') { $deA = $i }
    elseif ($deA -ge 0 -and $fuente[$i] -match '^\s*\$script:WpiIdsDuplicados = @\(\)\s*$') { $aB = $i + 1; break }
}
Probar 'se localiza la deduplicacion real en el fichero' 'True' `
    ($deA -ge 0 -and $aB -gt $deA)
if ($deA -lt 0 -or $aB -le $deA) {
    Write-Host '  No se pudo extraer el bloque real: se aborta antes de medir nada falso.' -ForegroundColor Red
    exit (Resumen 'Identificadores unicos antes de encolar')
}
$bloqueReal = ($fuente[$deA..$aB] -join "`n")
# Que de verdad se trajo la logica, y no cuatro lineas sueltas.
Probar 'el bloque extraido contiene la comparacion sin distinguir mayusculas' 'True' `
    ([bool]($bloqueReal -match 'OrdinalIgnoreCase'))

# El bloque trabaja sobre $Ids y deja lo omitido en $script:WpiIdsDuplicados.
$Depurar = [scriptblock]::Create(@"
param(`$Ids)
$bloqueReal
return @{ Ids = @(`$Ids); Dup = @(`$script:WpiIdsDuplicados) }
"@)
function Depurar { param($Ids) return (& $script:BloqueDedup $Ids) }
$script:BloqueDedup = $Depurar

# --- La lista resultante ---
Probar 'duplicado exacto' 'Git.Git|7zip.7zip' ((Depurar @('Git.Git','Git.Git','7zip.7zip')).Ids -join '|')
Probar 'distinta caja se considera el mismo' 'Git.Git' ((Depurar @('Git.Git','git.git')).Ids -join '|')
Probar 'triple repeticion' 'A.A' ((Depurar @('A.A','A.A','A.A')).Ids -join '|')
Probar 'mezcla de cajas y repetidos' 'A.A|B.B' ((Depurar @('A.A','a.a','B.B','A.A','b.b')).Ids -join '|')
Probar 'entrada vacia se descarta' 'A.A|B.B' ((Depurar @('A.A','','B.B')).Ids -join '|')
Probar 'lista vacia' '' ((Depurar @()).Ids -join '|')

# --- EL CASO QUE MAS IMPORTA: sin duplicados NO debe cambiar nada ---
# Si esta prueba fallara, la deduplicacion estaria alterando listas que
# ya eran correctas. Es la que descarta la regresion.
Probar 'sin duplicados: sale identica' 'Git.Git|7zip.7zip|Mozilla.Firefox' `
    ((Depurar @('Git.Git','7zip.7zip','Mozilla.Firefox')).Ids -join '|')

# --- El orden es el de la primera aparicion ---
# El usuario eligio ese orden al marcar las casillas; no se le cambia.
Probar 'conserva el orden de la primera aparicion' 'Z.Z|A.A|M.M' `
    ((Depurar @('Z.Z','A.A','Z.Z','M.M','a.a')).Ids -join '|')

# --- Lo omitido se puede informar ---
Probar 'informa de cuantos se omitieron' '2' ((Depurar @('A.A','A.A','B.B','a.a')).Dup.Count)

# --- El progreso llega al 100 % ---
# --- El progreso llega al 100 %: el total se cuenta DESPUES de depurar ---
#
# (v1.4.3) ESTA COMPROBACION NO PODIA FALLAR.
#   Antes decia:  Probar '...' '100' ([math]::Round(100 * $total / $total, 0))
#   Un numero dividido por si mismo es 100 siempre. Daba igual lo que
#   hiciera el programa: verde asegurado. No medía nada.
#
#   Lo que de verdad hay que proteger es el ORDEN. La regresion original
#   era contar el total ANTES de quitar los repetidos: con tres entradas
#   y una repetida, el worker recorria dos y la barra se quedaba en 66,7 %.
#   Se comprueba que el total se calcula despues de reasignar la lista.
$fuenteTxt = [IO.File]::ReadAllText($script:FicheroWpi)
$iDepura = $fuenteTxt.IndexOf('$Ids = @($__unicos)')
$iTotal  = $fuenteTxt.IndexOf('$S.Total = [Math]::Max(@($Ids).Count')
Probar 'se localiza donde se depura la lista' 'True' ([bool]($iDepura -gt 0))
Probar 'se localiza donde se cuenta el total' 'True' ([bool]($iTotal -gt 0))
Probar 'el total se cuenta DESPUES de quitar los repetidos' 'True' `
    ([bool]($iDepura -gt 0 -and $iTotal -gt 0 -and $iTotal -gt $iDepura))

# Y el cebo: contando antes, la barra se quedaria corta.
$r = Depurar @('Git.Git','Git.Git','7zip.7zip')
$totalDepurado = @($r.Ids).Count          # 2
$totalOriginal = 3
Probar 'contar despues y contar antes NO dan lo mismo' 'True' `
    ([bool](([math]::Round(100 * $totalDepurado / $totalDepurado, 0)) -ne ([math]::Round(100 * $totalDepurado / $totalOriginal, 0))))
Probar 'CEBO: contando antes, se quedaria en 67' '67'  ([math]::Round(100 * $totalDepurado / $totalOriginal, 0))

exit (Resumen 'Identificadores unicos')
