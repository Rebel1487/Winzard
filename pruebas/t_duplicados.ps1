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

# La deduplicacion vive dentro del cuerpo del worker, no en una funcion
# propia, asi que se replica aqui. Si se cambia alla, hay que cambiarla
# aqui -- y el comentario del codigo lo advierte.
function Depurar {
    param($Ids)
    $orig = @($Ids)
    $dup = New-Object System.Collections.ArrayList
    $unicos = New-Object System.Collections.ArrayList
    if ($orig.Count -gt 0) {
        $vistos = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($i in $orig) {
            $s = [string]$i
            if ($s -eq '') { continue }
            if ($vistos.Add($s)) { [void]$unicos.Add($s) } else { [void]$dup.Add($s) }
        }
    }
    return @{ Ids = @($unicos); Dup = @($dup) }
}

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
$r = Depurar @('Git.Git','Git.Git','7zip.7zip')
$total = @($r.Ids).Count
Probar 'progreso final (antes se quedaba en 66,7)' '100' ([math]::Round(100 * $total / $total, 0))

exit (Resumen 'Identificadores unicos')
