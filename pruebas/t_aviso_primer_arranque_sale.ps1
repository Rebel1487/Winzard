# =====================================================================
#  El aviso de 30 segundos del primer arranque SE MUESTRA
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El aviso que pregunta antes de empezar -- "Winzard va a terminar de
#  preparar este equipo... ENTER = empezar ya, ESC = ahora no" -- es LA
#  NOVEDAD ANUNCIADA de la v1.4.0. Esta en el README, en las notas de la
#  version y en los manuales.
#
#  NO SE MOSTRABA NUNCA. En ninguna version. Para nadie.
#
#  EL CODIGO ERA ESTE:
#      $__segundos = 30
#      try { if ([int]$Config.FirstBootCountdown -ge 0) {
#                $__segundos = [int]$Config.FirstBootCountdown } } catch {}
#      if ($__segundos -gt 0) { ...mostrar el aviso... }
#
#  FirstBootCountdown NO EXISTE en $Config: solo se leia ahi, nunca se
#  definia. Y [int]$null vale CERO, que si cumple ">= 0". Asi que el 30
#  se pisaba con un 0 y el aviso se saltaba entero.
#
#  COMO SE ENCONTRO (25/08/2026)
#  Tras CUATRO instalaciones completas buscandolo en pantalla y no verlo
#  nunca, se leyo el registro del primer arranque dentro de la maquina:
#  salta del plan directo a "FASE 1/2", sin aviso de por medio.
#
#  Cuatro veces no es mala suerte. Es una senal.
#
#  Y ES EL MISMO PATRON QUE EL IDIOMA: un ajuste AUSENTE contando como
#  una eleccion del usuario.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El aviso del primer arranque se muestra ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1: un ajuste ausente ya NO cuenta como eleccion ---
# Este es el corazon del arreglo.
Probar 'exige que el ajuste exista y no este vacio' 'True' `
    ([bool]($src -match "\`$null -ne \`$Config\.FirstBootCountdown -and \[string\]\`$Config\.FirstBootCountdown -ne ''"))

# --- 2: y ya no se pisa el 30 con el resultado del casting ---
# HAY QUE QUITAR LOS COMENTARIOS ANTES DE BUSCAR: el propio codigo explica
# en su comentario como era la linea antigua, y contarla como codigo daria
# un falso positivo. Es el tercer sitio donde tropieza lo mismo.
$sinComentarios = [regex]::Replace(
    [regex]::Replace($src, '(?s)<#.*?#>', ''), '(?m)(?<!`)#.*$', '')
Probar 'ya no esta la linea que pisaba el 30' '0' `
    (([regex]::Matches($sinComentarios, "if \(\[int\]\`$Config\.FirstBootCountdown -ge 0\)")).Count)
# Y la prueba sabe reconocer la linea mala si volviera:
Probar 'y sabria reconocerla si volviera' '1' `
    (([regex]::Matches("if ([int]`$Config.FirstBootCountdown -ge 0) { }", "if \(\[int\]\`$Config\.FirstBootCountdown -ge 0\)")).Count)

# --- 3: el valor por defecto sigue siendo 30 ---
Probar 'el valor por defecto son 30 segundos' 'True' `
    ([bool]($src -match "\`$__segundos = 30"))

# --- 4: el aviso se sigue llamando, y solo en primer arranque real ---
Probar 'se llama a Wait-WpiFirstBootConfirm' 'True' `
    ([bool]($src -match "Wait-WpiFirstBootConfirm -Segundos \`$__segundos"))
Probar 'solo en -FirstBoot y fuera de simulacion' 'True' `
    ([bool]($src -match "if \(\`$FirstBoot -and -not \`$DryRun\) \{"))

# --- 5: la logica, reproducida de verdad ---
# No basta con mirar el texto: se ejecuta el mismo razonamiento con una
# configuracion SIN el ajuste, que es el caso real de cualquier usuario.
$Config = @{ Otra = 1 }          # sin FirstBootCountdown, como en el programa
$segundos = 30
try {
    if ($null -ne $Config.FirstBootCountdown -and [string]$Config.FirstBootCountdown -ne '') {
        $n = [int]$Config.FirstBootCountdown
        if ($n -ge 0) { $segundos = $n }
    }
} catch { }
Probar 'sin el ajuste, la cuenta atras son 30 s' '30' $segundos
Probar 'y por tanto el aviso SE MUESTRA' 'True' ($segundos -gt 0)

# --- 6: y si alguien lo pone a 0 a proposito, se respeta ---
# Es una opcion legitima: quien monta equipos en serie puede no querer el
# aviso. El arreglo no debe quitarle esa posibilidad.
$Config2 = @{ FirstBootCountdown = 0 }
$segundos2 = 30
try {
    if ($null -ne $Config2.FirstBootCountdown -and [string]$Config2.FirstBootCountdown -ne '') {
        $n2 = [int]$Config2.FirstBootCountdown
        if ($n2 -ge 0) { $segundos2 = $n2 }
    }
} catch { }
Probar 'quien lo ponga a 0 a proposito sigue sin aviso' '0' $segundos2

# --- 7: y un valor propio se respeta ---
$Config3 = @{ FirstBootCountdown = 10 }
$segundos3 = 30
try {
    if ($null -ne $Config3.FirstBootCountdown -and [string]$Config3.FirstBootCountdown -ne '') {
        $n3 = [int]$Config3.FirstBootCountdown
        if ($n3 -ge 0) { $segundos3 = $n3 }
    }
} catch { }
Probar 'un valor propio se respeta' '10' $segundos3

# --- 8: el texto del aviso esta traducido ---
# Si sale, tiene que salir en el idioma de quien lo lee.
$fn = Get-CodigoFunciones 'Wait-WpiFirstBootConfirm'
Probar 'el titulo del aviso pasa por el traductor' 'True' `
    ([bool]($fn -match "L2 '   Winzard va a terminar de preparar este equipo'"))
Probar 'y la linea del bloatware tambien' 'True' `
    ([bool]($fn -match "L2 '   El bloatware ya se quito durante la instalacion\.'"))

exit (Resumen 'El aviso del primer arranque sale')
