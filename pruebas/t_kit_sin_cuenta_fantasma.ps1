# =====================================================================
#  kit-config.json no anuncia una cuenta que la imagen no va a crear
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Desde la v1.4.0 el modo Normal NO crea ninguna cuenta: la crea quien
#  instala, como en cualquier Windows. Es la novedad de la version.
#
#  Pero el kit seguia escribiendo en su configuracion:
#
#      "LocalAccount": true,
#      "AccountName": "Usuario",
#
#  Quien abriera kit-config.json -- que es EL FICHERO que la ayuda del
#  programa le dice que edite para personalizar la imagen -- leia que su
#  ISO iba a crear un usuario llamado "Usuario". Y no era verdad.
#
#  No rompia nada: el generador del fichero de respuesta ignora esos
#  campos en modo Normal. Pero mentia al leerlo, y en un fichero que la
#  gente abre a proposito.
#
#  Visto revisando el kit de la prueba real (23/08/2026).
#
#  EN MODO AUTO SI SE USAN, asi que ahi se conservan: el tecnico que
#  monta equipos en serie sigue necesitando esos campos.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El kit no anuncia cuentas que no existen ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1: en modo Normal la cuenta se escribe vacia ---
Probar 'AccountName va vacio si el modo es Normal' 'True' `
    ([bool]($src -match "AccountName   = \`$\(if \(\[string\]\`$w\.InstallMode -eq 'Normal'\) \{ '' \}"))
Probar 'AccountPassword tambien' 'True' `
    ([bool]($src -match "AccountPassword = \`$\(if \(\[string\]\`$w\.InstallMode -eq 'Normal'\) \{ '' \}"))

# --- 2: pero en modo Auto se conservan ---
# Es lo que separa un arreglo de un destrozo: el tecnico que usa
# "InstallMode": "Auto" sigue necesitando esos campos.
Probar 'en modo Auto se sigue escribiendo el nombre' 'True' `
    ([bool]($src -match "elseif \(\`$w\.AccountName\) \{ \[string\]\`$w\.AccountName \} else \{ 'Usuario' \}"))

# --- 3: y el generador del XML sigue ignorandolos en Normal ---
# Si esto cambiara, una cuenta vacia acabaria dentro de la imagen.
$fn = Get-CodigoFunciones 'New-IsoAutounattendXml'
Probar 'el XML no crea cuenta en modo Normal' 'True' `
    ([bool]($fn -match "if \(\`$modoInstall -eq 'Normal'\) \{[\s\S]{0,200}\`$cuentaXml = ''"))
Probar 'ni entra solo en modo Normal' 'True' `
    ([bool]($fn -match "\`$autoLogonXml = ''"))

exit (Resumen 'Kit sin cuenta fantasma')
