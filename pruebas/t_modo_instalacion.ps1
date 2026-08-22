# =====================================================================
#  Dos formas de instalar: automatica y normal
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Hasta la v1.4.0 solo habia una forma: la imagen creaba la cuenta, le
#  ponia la contraseña escrita en el asistente, entraba sola y empezaba a
#  instalar. Cero teclas.
#
#  Esta muy bien si la imagen es para ti. Pero esa contraseña viaja EN
#  TEXTO PLANO dentro del fichero de respuesta: cualquiera que abra la
#  ISO la lee. Si se la das a alguien, o la publicas, ese precio no tiene
#  sentido.
#
#  El modo NORMAL resuelve eso solo: Windows se instala como siempre, la
#  persona elige su cuenta y su contraseña, y la automatizacion arranca
#  cuando entra por primera vez.
#
#  LO QUE HAY QUE DEMOSTRAR AQUI:
#    1. En modo normal NO hay contraseña en el fichero
#    2. En modo normal NO se crea cuenta ni se entra sola
#    3. La AUTOMATIZACION sigue estando en los dos (si no, el modo normal
#       seria solo un debloater y perderiamos lo que hace util al programa)
#    4. El modo automatico sigue EXACTAMENTE como estaba
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Modo de instalacion: automatica y normal ===' -ForegroundColor Cyan

. ([scriptblock]::Create((Get-CodigoFunciones 'New-IsoAutounattendXml')))

function Cfg {
    param([string]$Modo)
    return [pscustomobject]@{
        InstallMode     = $Modo
        LocalAccount    = $true
        AccountName     = 'Alex'
        AccountPassword = 'MiClaveSecreta123'
        Locale          = 'es-ES'
        BypassW11       = $true
        VmMode          = $false
        InstallApps     = $true
        TweakNames      = @('Telemetria')
        ProductKey      = ''
    }
}

$auto   = New-IsoAutounattendXml -Cfg (Cfg 'Auto')
$normal = New-IsoAutounattendXml -Cfg (Cfg 'Normal')

# --- 1: el modo normal NO lleva la contraseña ---
# Es la razon de ser del modo. Si esto fallara, no serviria de nada.
Probar 'AUTOMATICO: la contrasena esta en el fichero' 'True'  ([bool]($auto   -match 'MiClaveSecreta123'))
Probar 'NORMAL: la contrasena NO esta'                'False' ([bool]($normal -match 'MiClaveSecreta123'))

# --- 2: el modo normal no crea cuenta ni entra solo ---
Probar 'AUTOMATICO: crea la cuenta local'  'True'  ([bool]($auto   -match '<LocalAccount wcm:action="add">'))
Probar 'NORMAL: NO crea ninguna cuenta'    'False' ([bool]($normal -match '<LocalAccount wcm:action="add">'))

Probar 'AUTOMATICO: entra solo'            'True'  ([bool]($auto   -match '<AutoLogon>'))
Probar 'NORMAL: NO entra solo'             'False' ([bool]($normal -match '<AutoLogon>'))

Probar 'AUTOMATICO: el nombre de cuenta va dentro' 'True'  ([bool]($auto   -match '<Name>Alex</Name>'))
Probar 'NORMAL: el nombre NO va dentro'            'False' ([bool]($normal -match '<Name>Alex</Name>'))

# --- 3: la automatizacion sigue en LOS DOS ---
# Si el modo normal perdiera esto, seria solo un limpiador de imagenes y
# el programa dejaria de aportar lo que lo hace util.
Probar 'AUTOMATICO: lanza la automatizacion' 'True' ([bool]($auto   -match '<FirstLogonCommands>'))
Probar 'NORMAL: lanza la automatizacion'     'True' ([bool]($normal -match '<FirstLogonCommands>'))

Probar 'AUTOMATICO: instala las apps elegidas' 'True' ([bool]($auto   -match 'preset_apps\.txt'))
Probar 'NORMAL: instala las apps elegidas'     'True' ([bool]($normal -match 'preset_apps\.txt'))

# --- 4: en modo normal se le dejan SUS pantallas de cuenta ---
# Si se ocultaran, no podria elegir entre cuenta local y de Microsoft, que
# es justo lo que este modo le devuelve.
Probar 'NORMAL: no se le ocultan las pantallas de cuenta' 'False' `
    ([bool]($normal -match 'HideOnlineAccountScreens'))
Probar 'AUTOMATICO: si se ocultan (no las necesita)' 'True' `
    ([bool]($auto -match 'HideOnlineAccountScreens'))

# --- 5: los dos siguen siendo XML valido ---
# Un fichero de respuesta mal formado hace fallar la instalacion entera
# con un error que no dice nada util.
foreach ($par in @(@{n='automatico'; x=$auto}, @{n='normal'; x=$normal})) {
    $ok = $false
    try { $null = [xml]$par.x; $ok = $true } catch {}
    Probar ("el fichero {0} es XML valido" -f $par.n) 'True' $ok
}

# --- 6: sin indicar modo, se comporta como ANTES ---
# Compatibilidad: un kit generado con una version anterior no trae este
# campo, y tiene que seguir funcionando igual que siempre.
$sinModo = New-IsoAutounattendXml -Cfg ([pscustomobject]@{
    LocalAccount = $true; AccountName = 'Alex'; AccountPassword = 'MiClaveSecreta123'
    Locale = 'es-ES'; BypassW11 = $true; VmMode = $false
    InstallApps = $true; TweakNames = @('Telemetria'); ProductKey = ''
})
Probar 'sin indicar modo: se comporta como el automatico' 'True' `
    ([bool]($sinModo -match '<AutoLogon>' -and $sinModo -match 'MiClaveSecreta123'))

exit (Resumen 'Modo de instalacion')
