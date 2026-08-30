# =====================================================================
#  El asistente de ISO no se atasca en el paso de la cuenta
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Desde la v1.4.0 el asistente ya NO pide cuenta ni contrasena: la crea
#  quien instale, para no dejar nada del usuario escrito dentro de la
#  imagen. El paso 6 las vacia a proposito.
#
#  Pero la comprobacion de ese mismo paso se quedo de la version anterior
#  y seguia exigiendo que el nombre NO estuviera vacio. Y el boton
#  Siguiente hace las dos cosas seguidas:
#
#      Save-IsoStep   -> vacia AccountName
#      Test-IsoStep   -> lo rechaza por vacio
#
#  Resultado: en modo Normal -- el predeterminado -- era IMPOSIBLE pasar
#  del paso 6. No se llegaba al resumen ni al boton de crear la ISO. La
#  funcion entera quedaba inutilizable desde la ventana.
#
#  No se vio en las pruebas de la v1.4.2 porque las ISO se crearon con
#  los .bat, que van por la linea de comandos y no tocan el asistente.
#
#  COMO SE COMPRUEBA
#  No se abre WPF. Se saca del programa la CONDICION EXACTA de esa
#  comprobacion y se evalua con los dos estados posibles. Asi la prueba
#  mide el codigo de verdad, no una copia a mano que puede envejecer.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El asistente de ISO no se atasca en la cuenta ===' -ForegroundColor Cyan

$ruta = Join-Path $script:ProyectoRaiz 'WPI_Moderno.ps1'
$src  = [IO.File]::ReadAllText($ruta)

# --- 1: el paso 6 sigue vaciando la cuenta (es lo correcto desde la v1.4.0) ---
$vacia = [regex]::IsMatch($src, "(?s)function Save-IsoStep.{0,4000}?\`$script:Wiz\.AccountName\s*=\s*''")
Probar 'el paso 6 vacia la cuenta a proposito' 'True' $vacia

# --- 2: el boton Siguiente guarda y DESPUES comprueba ---
#  Ese orden es el que convertia el vaciado en un rechazo.
$orden = [regex]::IsMatch($src, 'Save-IsoStep;\s*if \(Test-IsoStep\)')
Probar 'Siguiente guarda y luego comprueba (el orden del atasco)' 'True' $orden

# --- 3: la condicion real, evaluada con los dos estados ---
#  Se extrae del fichero la linea que rechaza la cuenta vacia y se
#  convierte en algo ejecutable. No hay copia manual de la logica.
$m = [regex]::Match($src, "(?m)^\s*if \((?<cond>[^\r\n]*?AccountName[^\r\n]*?)\) \{ return \(Deny-IsoStep")
Probar 'se encuentra la comprobacion de la cuenta' 'True' $m.Success

if (-not $m.Success) {
    Write-Host '  No se pudo extraer la condicion: se aborta antes de medir nada falso.' -ForegroundColor Red
    exit (Resumen 'Asistente de ISO' -Esperados 7)
}

$cond = $m.Groups['cond'].Value
$rechaza = [scriptblock]::Create('param($w) ' + $cond)

# Modo Normal (el predeterminado) con la cuenta vacia: TIENE que pasar.
$wNormal = @{ InstallMode = 'Normal'; AccountName = '' }
Probar 'modo Normal con cuenta vacia: deja pasar' 'False' ([bool](& $rechaza $wNormal))

# Modo Auto con la cuenta vacia: ahi si hace falta, porque se crea usuario.
$wAuto = @{ InstallMode = 'Auto'; AccountName = '' }
Probar 'modo Auto sin cuenta: la pide' 'True' ([bool](& $rechaza $wAuto))

# Modo Auto con cuenta: pasa.
$wAutoOk = @{ InstallMode = 'Auto'; AccountName = 'Usuario' }
Probar 'modo Auto con cuenta: deja pasar' 'False' ([bool](& $rechaza $wAutoOk))

# --- 4: control de mordida ---
#  La condicion ANTERIOR, sin mirar el modo, tiene que atascar el modo
#  Normal. Si este cebo no muerde, la prueba no vale para nada.
$cebo = [scriptblock]::Create('param($w) -not [string]$w.AccountName')
Probar 'CEBO: la condicion vieja si atasca el modo Normal' 'True' ([bool](& $cebo $wNormal))

exit (Resumen 'Asistente de ISO' -Esperados 7)
