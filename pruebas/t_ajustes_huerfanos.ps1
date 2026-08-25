# =====================================================================
#  Ningun ajuste se lee sin que nadie lo escriba
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Dos de los once fallos encontrados instalando de verdad tenian la
#  MISMA forma exacta:
#
#      un ajuste AUSENTE contando como una eleccion del usuario.
#
#  1. El IDIOMA. La imagen sin ventana no escribia 'Lang' en ningun
#     sitio, y al no encontrarlo el programa se quedaba en espanol. Una
#     imagen creada por alguien que no habla espanol corria entera en
#     espanol.
#
#  2. LA CUENTA ATRAS del primer arranque:
#
#         $__segundos = 30
#         try { if ([int]$Config.FirstBootCountdown -ge 0) {
#                   $__segundos = [int]$Config.FirstBootCountdown } } catch {}
#
#     'FirstBootCountdown' no existia en la configuracion. Y en
#     PowerShell [int]$null vale CERO, que si cumple ">= 0". El 30 se
#     pisaba con un 0, y el aviso -- LA NOVEDAD ANUNCIADA de la v1.4.0,
#     escrita en el README, en las notas y en tres manuales -- no se
#     mostraba NUNCA, en ninguna version, para nadie.
#
#     Costo CUATRO instalaciones completas encontrarlo.
#
#  ASI QUE ESTA PRUEBA BUSCA EL PATRON, NO EL FALLO
#  Recorre todo lo que se lee de un objeto de configuracion y comprueba
#  que ALGUIEN lo escriba en algun sitio. Lo que solo se lee es un ajuste
#  que nadie puede poner: o esta muerto, o esta decidiendo por su cuenta.
#
#  Los que si son legitimos van en la lista de abajo, CON SU MOTIVO. Si
#  aparece uno nuevo, la prueba falla y hay que mirarlo: puede ser el
#  tercero de la serie.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Ningun ajuste se lee sin que nadie lo escriba ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# HAY QUE QUITAR LOS COMENTARIOS ANTES DE BUSCAR. Los propios comentarios
# de este proyecto explican los fallos citando el codigo viejo, y contar
# esas citas como codigo da falsos positivos. Ya ha pasado tres veces.
$sc = [regex]::Replace($src, '(?s)<#.*?#>', '')
$sc = [regex]::Replace($sc, '(?m)(?<!`)#.*$', '')

# --- Lo que se LEE de un objeto de configuracion ---
$leidas = @{}
foreach ($m in [regex]::Matches($sc, '\$(?:Config|Cfg|cfg|W|w|Wiz)\.([A-Za-z_][A-Za-z0-9_]*)')) {
    $n = $m.Groups[1].Value
    if ($leidas.ContainsKey($n)) { $leidas[$n]++ } else { $leidas[$n] = 1 }
}
Probar 'hay ajustes que mirar' 'True' ($leidas.Count -gt 20)

# --- Lo que ademas se ESCRIBE en algun sitio ---
function SeEscribe([string]$n) {
    $e = [regex]::Escape($n)
    foreach ($p in @(
        ('\.' + $e + '\s*='),          # $cfg.Ajuste = ...
        ('(?m)^\s*' + $e + '\s*='),    # Ajuste = ...  dentro de @{ }
        ("'" + $e + "'\s*="),          # 'Ajuste' = ...
        ('"' + $e + '"\s*[:=]')        # "Ajuste": ...  en JSON
    )) {
        if ([regex]::IsMatch($sc, $p)) { return $true }
    }
    return $false
}

# --- Los que se leen sin escribirse, y por que se permiten ---
$permitidos = @{
    'ContainsKey'        = 'no es un ajuste: es el metodo de las tablas hash'
    'FirstBootCountdown' = 'opcional a proposito, y desde el 25/08 EXIGE existir y no estar vacio para contar (ver t_aviso_primer_arranque_sale)'
    'ProductKey'         = 'opcional: quien quiera meter su clave la anade a mano a kit-config.json. Sin ella se omite la pagina de clave, que es el comportamiento seguro'
}

$nuevos = @()
foreach ($n in ($leidas.Keys | Sort-Object)) {
    if (SeEscribe $n) { continue }
    if ($permitidos.ContainsKey($n)) { continue }
    $nuevos += $n
}
foreach ($n in $nuevos) {
    Write-Host ('         ' + $n + ': se lee ' + $leidas[$n] + ' vez/veces y no lo escribe nadie') -ForegroundColor Yellow
}
Probar 'ningun ajuste nuevo se lee sin que nadie lo escriba' '0' $nuevos.Count

# --- Y los permitidos siguen siendo de verdad los que decimos ---
# Sin esto, la lista de permitidos podria envejecer sin que nadie mire:
# un ajuste que YA se escribe no tiene por que seguir en la lista, y uno
# que desaparecio del codigo tampoco.
foreach ($n in $permitidos.Keys) {
    Probar ('sigue existiendo el caso permitido: ' + $n) 'True' ($leidas.ContainsKey($n))
}

# --- Y el escaneo sabria ver uno nuevo ---
# Tres comprobaciones de este proyecto han dado cero por no estar
# mirando donde debian. Esta lleva su propia red.
$falso = '$Cfg.AjusteQueNadieEscribeJamas'
$pillado = ([regex]::Matches($falso, '\$(?:Config|Cfg|cfg|W|w|Wiz)\.([A-Za-z_][A-Za-z0-9_]*)')).Count
Probar 'y pillaria uno nuevo si se colara' '1' $pillado

# --- El caso concreto que costo cuatro instalaciones ---
Probar 'la cuenta atras exige que el ajuste exista' 'True' `
    ([bool]($sc -match "\`$null -ne \`$Config\.FirstBootCountdown"))

exit (Resumen 'Ajustes huerfanos')
