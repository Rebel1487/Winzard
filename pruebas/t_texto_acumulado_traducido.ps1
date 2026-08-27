# =====================================================================
#  El texto que se ACUMULA para mostrarlo despues tambien se traduce
# ---------------------------------------------------------------------
#  LA QUINTA RUTA DE SALIDA, LA QUE NO MIRABA NADIE
#  El checklist de esta auditoria lista SIETE caminos por los que sale
#  texto a la pantalla. Los barridos que hay cubren Write-Host, los
#  ayudantes W, la franja de progreso, el titulo de la ventana y los
#  nombres de fichero.
#
#  Falta uno: el texto que NO se imprime donde se escribe, sino que se
#  va juntando en un StringBuilder y se muestra mucho despues, en otro
#  sitio -- por consola, en un recuadro o en un informe.
#
#  QUE SE ENCONTRO ASI
#  Dos funciones enteras en castellano, pasara lo que pasara con el
#  idioma:
#
#    Get-MasterProfilePlanText -- el "PLAN DEL PERFIL MAESTRO". Catorce
#    literales fijos en castellano. Solo tres trozos pasaban por el
#    traductor. Se muestra por consola Y en la ventana.
#
#    El informe de comparacion "antes / ahora / cambio": las cinco
#    etiquetas y el propio formato de la linea.
#
#  Ninguna de las dos sale por Write-Host, asi que ningun barrido de los
#  que habia las miraba. Es el patron de siempre en este proyecto: la
#  comprobacion medía lo que sabia mirar.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El texto acumulado tambien se traduce ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)
$sc  = [regex]::Replace($src, '(?s)<#.*?#>', '')
$sc  = [regex]::Replace($sc, '(?m)(?<!`)#.*$', '')

# Palabras castellanas. Se cuenta UNA como suficiente porque aqui no hay
# nombres de programa ni identificadores: es prosa que lee el usuario.
$palEs = 'el|la|los|las|del|una|unos|unas|que|para|con|por|se|su|sus|desde|sin|tras|' +
         'ninguno|ninguna|aplicar|quitar|instalar|desinstalar|ajuste|ajustes|evitalo|' +
         'omitir|omitiran|catalogo|perfil|resumen|equipo|fichero|carpeta|pantalla|' +
         'riesgo|cambios|antes|ahora|cambio|arranque|servicios|procesos|inicio|uso|' +
         'creado|generado|politica|programa|programas|preinstalada|preinstaladas'

function Get-AcumuladoSinTraducir {
    <#
      Devuelve los literales castellanos que se acumulan para mostrarse
      despues y no pasan por ningun traductor.
    #>
    param([string]$Codigo, [string]$Palabras)
    $hits = @()
    $n = 0
    foreach ($ln in ($Codigo -split "`r?`n")) {
        $n++
        if ($ln -notmatch 'AppendLine|\.Append\(') { continue }
        # Los cinco ayudantes de traduccion del proyecto. El orden importa:
        # en una alternancia van los largos primero, o 'Tr' se come a
        # 'TrI' y a 'TrV' antes de que les toque.
        if ($ln -match '\b(L2|TrI|TrV|Tr|L)\s*[\( ]') { continue }
        foreach ($m in [regex]::Matches($ln, "'((?:[^']|''){8,})'")) {
            $t = $m.Groups[1].Value
            if (@([regex]::Matches($t, ('(?i)\b(' + $Palabras + ')\b'))).Count -ge 1) {
                $hits += ('linea {0}: {1}' -f $n, $t.Substring(0, [Math]::Min(74, $t.Length)))
                break
            }
        }
    }
    return @($hits)
}

$pendientes = @(Get-AcumuladoSinTraducir -Codigo $sc -Palabras $palEs)
foreach ($t in $pendientes) { Write-Host ('         ' + $t) -ForegroundColor Yellow }
Probar 'ningun texto acumulado se queda sin traducir' '0' $pendientes.Count

# --- CONTROL: el barrido tiene que morder ---
# Sin esto, el cero de arriba podria significar "no se buscar".
$cebo = "    [void]`$sb.AppendLine('   (!) 3 tweak(s) del perfil no existen y se OMITIRAN:')"
Probar 'caza un texto acumulado sin traducir' '1' `
    (@(Get-AcumuladoSinTraducir -Codigo $cebo -Palabras $palEs).Count)
# Y no acusa al que SI pasa por el traductor.
$ceboBueno = "    [void]`$sb.AppendLine((L2 '   (ninguna)' '   (none)'))"
Probar 'y no acusa al que si esta traducido' '0' `
    (@(Get-AcumuladoSinTraducir -Codigo $ceboBueno -Palabras $palEs).Count)

# ---------------------------------------------------------------------
#  Y las dos funciones concretas que estaban rotas, una por una
# ---------------------------------------------------------------------
# Comprobar solo el total no basta: si manana alguien reescribe el plan
# sin AppendLine, el barrido de arriba dejaria de mirarlo sin avisar.
$plan = Get-FuncionReal -Nombre 'Get-MasterProfilePlanText'
Probar 'el plan del perfil maestro existe' 'True' ($plan.Length -gt 500)
Probar 'y no le queda ni un literal castellano suelto' '0' `
    (@(Get-AcumuladoSinTraducir -Codigo $plan -Palabras $palEs).Count)
# Que de verdad traduzca, no que simplemente no tenga texto.
Probar 'el plan pasa por el traductor' 'True' `
    ([bool](@([regex]::Matches($plan, '\b(L2|Tr)\s*[\( ]')).Count -ge 10))

# El nombre del tweak y su categoria SI se traducen; el identificador NO.
# Es la regla que no se puede romper: un preset hecho en ingles tiene que
# reconocerse en espanol.
Probar 'el plan traduce el nombre del tweak al mostrarlo' 'True' `
    ([bool]($plan -match 'Tr \(\[string\]\$t\.Name\)'))
Probar 'y tambien su descripcion' 'True' `
    ([bool]($plan -match 'Tr \(\[string\]\$t\.Desc\)'))

exit (Resumen 'Texto acumulado traducido')
