# =====================================================================
#  El aviso no empieza a contar mientras este TAPADO
# ---------------------------------------------------------------------
#  FALLO 13, ENCONTRADO EL 26/08/2026 INSTALANDO DE VERDAD
#
#  Con el fallo 10 arreglado, el aviso POR FIN se muestra. Esta en el
#  registro de la maquina, palabra por palabra, contando de 30 a 1:
#
#      Winzard va a terminar de preparar este equipo
#      Empieza solo en 30 s   ENTER = empezar ya   ESC = ahora no
#      ...
#      Empieza solo en  1 s   ENTER = empezar ya   ESC = ahora no
#
#  Y NADIE PODIA VERLO.
#
#  Windows 11 25H2, DESPUES del primer inicio de sesion, sigue enseñando
#  sus propias pantallas a pantalla completa, una detras de otra:
#      1. "Personalicemos su experiencia"
#      2. "Usa tu telefono desde tu PC"
#      3. "Continuar donde lo dejo importando desde el otro explorador"
#
#  Winzard arranca DETRAS de todas ellas. Los treinta segundos se agotan
#  tapados por Microsoft y la automatizacion empieza sola sin que el
#  usuario haya visto nunca la pregunta.
#
#  NO ES COSA DE LA MAQUINA VIRTUAL: le pasa a cualquiera que instale la
#  imagen. Y significa que arreglar el fallo 10 NO BASTABA.
#
#  EL ARREGLO
#  No empezar la cuenta atras hasta que la consola este DE VERDAD en
#  primer plano: se compara la ventana en primer plano con la propia
#  consola. Con un tope de tiempo, porque si nunca llega hay que empezar
#  igualmente -- el caso de uso principal es dejar un equipo solo e irse,
#  y quedarse esperando para siempre lo romperia.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El aviso no cuenta mientras esta tapado ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)
$fn  = Get-CodigoFunciones 'Wait-WpiFirstBootConfirm'

# --- 1: sabe mirar quien esta en primer plano ---
Probar 'sabe cual es la ventana en primer plano' 'True' `
    ([bool]($fn -match 'GetForegroundWindow'))
Probar 'y cual es su propia consola' 'True' `
    ([bool]($fn -match 'GetConsoleWindow'))

# --- 2: espera a estar visible ANTES de empezar a contar ---
# El orden importa: si esperara despues de arrancar la cuenta atras, no
# serviria de nada.
$posEspera = $fn.IndexOf('GetForegroundWindow')
$posCuenta = $fn.IndexOf('$fin = (Get-Date).AddSeconds($Segundos)')
Probar 'espera a estar visible antes de arrancar la cuenta' 'True' `
    ($posEspera -gt 0 -and $posCuenta -gt 0 -and $posEspera -lt $posCuenta)

# --- 3: pero no espera para siempre ---
# Sin tope, un equipo que se deja instalandose solo se quedaria parado
# para siempre esperando a alguien que no esta. Eso seria peor que el
# fallo que se arregla.
Probar 'la espera tiene un tope' 'True' `
    ([bool]($fn -match 'SegundosMaxEspera'))
# Y EL VALOR TIENE QUE SERVIR PARA ALGO.
# Aqui ponia '= \d+', que solo comprobaba que hubiera UN NUMERO. Y cero
# es un numero: poniendolo a 0 se anula la espera entera, el aviso vuelve
# a salir detras del menu de inicio -- el fallo 13, el que se caza viendo
# un video -- y las 43 pruebas seguian en verde. La comprobacion miraba
# lo que sabia mirar, no lo que ve el usuario.
$mTope = [regex]::Match($fn, '\[int\]\$SegundosMaxEspera = (\d+)')
Probar 'y ese tope tiene un valor por defecto' 'True' $mTope.Success
$segTope = if ($mTope.Success) { [int]$mTope.Groups[1].Value } else { -1 }
# 30 s es lo minimo para que Windows termine sus pantallas; por encima de
# 600 s un equipo desatendido se quedaria parado media hora esperando.
Probar 'el tope espera de verdad (30-600 s)' 'True' `
    ([bool]($segTope -ge 30 -and $segTope -le 600))

# --- 4: y no revienta donde no hay ventanas ---
# Una tarea programada o una sesion sin escritorio no tienen consola con
# ventana. Ahi no se puede preguntar y hay que empezar directamente, que
# es lo que esa invocacion espera.
Probar 'si no hay ventana de consola, no se queda esperando' 'True' `
    ([bool]($fn -match 'IntPtr\]::Zero'))

# --- 5: el aviso sigue estando, y sigue traducido ---
# Si por arreglar esto se rompiera lo de antes, no habriamos ganado nada.
Probar 'el titulo del aviso sigue pasando por el traductor' 'True' `
    ([bool]($fn -match "L2 '   Winzard va a terminar de preparar este equipo'"))
Probar 'la cuenta atras sigue traducida' 'True' `
    ([bool]($fn -match 'Starts by itself in \{0\} s'))
Probar 'ENTER sigue empezando ya' 'True' `
    ([bool]($fn -match "\`$k\.Key -eq 'Enter'"))
Probar 'ESC sigue cancelando' 'True' `
    ([bool]($fn -match "\`$k\.Key -eq 'Escape'"))

exit (Resumen 'El aviso no cuenta tapado')
