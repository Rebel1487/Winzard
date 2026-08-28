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
# El COMO se pide el primer plano vive ahora en Set-WpiConsolaAlFrente,
# no suelto aqui dentro: se saco fuera al descubrir que hacia falta el
# truco de AttachThreadInput, y para no tenerlo duplicado.
Probar 'y cual es su propia consola' 'True' `
    ([bool]($fn -match 'GetConsoleWindow'))
Probar 'pide el primer plano por la via buena' 'True' `
    ([bool]($fn -match 'Set-WpiConsolaAlFrente'))
$__frenteFn = Get-FuncionReal -Nombre 'Set-WpiConsolaAlFrente'
Probar 'y esa via sabe quien esta delante' 'True' `
    ([bool]($__frenteFn -match 'GetForegroundWindow'))

# --- 2: espera a estar visible ANTES de empezar a contar ---
# El orden importa: si esperara despues de arrancar la cuenta atras, no
# serviria de nada.
$posEspera = $fn.IndexOf('Set-WpiConsolaAlFrente')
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


# =====================================================================
#  Y SI LO QUE TAPA ES EL MENU DE INICIO  (visto en las DOS pruebas)
# ---------------------------------------------------------------------
#  Tanto en la instalacion espanola como en la inglesa paso lo mismo: al
#  llegar al escritorio por primera vez, Windows deja el MENU DE INICIO
#  abierto encima de todo. Y ahi se queda hasta que alguien hace clic.
#
#  Con el menu abierto Windows NIEGA el primer plano a todo el mundo:
#  SetForegroundWindow no da error, simplemente no hace nada. Se
#  esperaban los tres minutos enteros y la cuenta atras corria tapada.
# =====================================================================
$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- El tipo nativo se declara UNA sola vez ---
# Estaba duplicado en dos funciones. El tipo se cachea por nombre, asi
# que anadir un metodo en una copia y no en la otra deja la segunda sin
# el, y el error solo sale en ejecucion, en casa del usuario.
Probar 'el tipo nativo se declara en un solo sitio' '1' `
    (@([regex]::Matches($src, "Add-Type -Namespace '' -Name 'WpiPrimerPlano'")).Count)
Probar 'y hay una funcion que lo prepara' 'True' `
    ([bool]($src -match 'function Initialize-WpiPrimerPlano'))

# --- El truco que hace falta para ganar el primer plano ---
$frente = Get-FuncionReal -Nombre 'Set-WpiConsolaAlFrente'
Probar 'se engancha al hilo que tiene el foco' 'True' `
    ([bool]($frente -match 'AttachThreadInput'))
# Y SE SUELTA SIEMPRE. Quedarse enganchado a la cola de entrada de otro
# proceso cuelga el escritorio entero.
Probar 'y suelta el enganche pase lo que pase' 'True' `
    ([bool]($frente -match 'finally' -and $frente -match '\$false\)'))
Probar 'dice si lo consiguio, no solo lo intenta' 'True' `
    ([bool]($frente -match 'GetForegroundWindow\(\) -eq \$Ventana'))

# --- El ESC que cierra el menu, y DONDE se manda ---
$espera = Get-FuncionReal -Nombre 'Wait-WpiFirstBootConfirm'
Probar 'la espera manda ESC para cerrar el menu de inicio' 'True' `
    ([bool]($espera -match 'keybd_event\(0x1B'))
Probar 'y no en la primera vuelta (deja que Windows termine solo)' 'True' `
    ([bool]($espera -match '\$__vueltas -ge 3'))

# ESTO ES LO IMPORTANTE DE VERDAD:
# Show-WpiConsoleFront se llama en CADA cambio de fase, y para entonces
# ya hay instaladores abiertos. Un ESC suelto ahi podria cancelar uno.
# El ESC va SOLO en la espera inicial, antes de instalar nada.
$porFase = Get-FuncionReal -Nombre 'Show-WpiConsoleFront'
Probar 'el cambio de fase NO manda ninguna tecla' '0' `
    (@([regex]::Matches($porFase, 'keybd_event')).Count)
Probar 'pero si trae la consola al frente' 'True' `
    ([bool]($porFase -match 'Set-WpiConsolaAlFrente'))

# ---------------------------------------------------------------------
#  La consola dice quien es DESDE LA PRIMERA LINEA
# ---------------------------------------------------------------------
#  Que la ventana este delante no basta si no se sabe que ventana es.
#
#  El titulo se ponia en Invoke-WingetInstall, al FINAL del bucle de
#  instalacion. Hasta entonces la barra mostraba lo que le hubiera puesto
#  PowerShell al arrancar: en la maquina de prueba, solo "Administrador:".
#
#  Justo al reves de lo que hace falta. Quien acaba de instalar su Windows
#  llega al Escritorio, se encuentra una consola sola trabajando en su
#  equipo, y lo primero que mira para decidir si aquello es de fiar o es
#  algo raro es el titulo de la ventana. Los minutos en que mas importa
#  eran precisamente los minutos en que no lo tenia.
#
#  Se vio en una captura de la prueba inglesa del 27/08: barra de titulo
#  con "Administrator:" y nada mas, mientras la consola ya estaba pintando
#  el panel entero.
$fb = [IO.File]::ReadAllText($script:FicheroWpi)

# El titulo se pone ANTES de imprimir la primera linea del banner.
$mTit = [regex]::Match($fb,
    '(?s)Initialize-WpiLang.{0,900}?WindowTitle\s*=\s*\(L2 ' +
    "'Winzard - Primer arranque' 'Winzard - First boot'\).{0,400}?Show-WpiBanner")
Probar 'el titulo se pone antes de pintar el banner' 'True' $mTit.Success

# Y en los dos idiomas: un titulo suelto en castellano seria la misma fuga
# que el acceso directo del Escritorio, en otro sitio.
$titulos = [regex]::Matches($fb, 'WindowTitle\s*=\s*[^\r\n]+')
$sinIdioma = 0
foreach ($m in $titulos) {
    $v = $m.Value
    if ($v -match '\(L2 ' -or $v -match '\$\(if \(\$lang') { continue }
    if ($v -match "=\s*'WPI - (Windows ADK|Drivers \.inf)'") { continue }  # iguales en los dos
    $sinIdioma++
}
Probar 'ningun titulo de ventana se queda en un solo idioma' '0' $sinIdioma

# --- CONTROL: el barrido tiene que morder ---
$cebo = "  `$Host.UI.RawUI.WindowTitle = 'Winzard - Primer arranque'"
$mordido = 0
foreach ($m in [regex]::Matches($cebo, 'WindowTitle\s*=\s*[^\r\n]+')) {
    if ($m.Value -notmatch '\(L2 ') { $mordido++ }
}
Probar 'y caza un titulo en un solo idioma puesto a proposito' '1' $mordido

exit (Resumen 'El aviso no cuenta tapado')
