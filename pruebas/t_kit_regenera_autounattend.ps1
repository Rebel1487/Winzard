# =====================================================================
#  Editar kit-config.json tiene que llegar a la ISO construida
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El kit que genera Winzard trae dos ficheros que describen la misma
#  imagen: kit-config.json (legible, editable) y autounattend.xml (el que
#  Windows obedece de verdad).
#
#  El motor del kit solo COPIABA el XML tal como quedo al generar el kit.
#  Nunca lo regeneraba. Pero la ayuda del programa y las notas de la
#  version dicen que se personaliza "editando kit-config.json".
#
#  Resultado: SEIS campos no llegaban nunca a la ISO, porque solo viven
#  dentro del XML:
#
#      TweakNames  InstallApps  InstallMode  Locale  BypassW11  cuenta
#
#  Y no daba error. La ISO salia distinta de lo que ponia su propia
#  configuracion, en silencio.
#
#  EL CASO PUBLICADO Y ROTO
#  Las notas de la v1.4.0 le dicen al tecnico que monta equipos en serie
#  que ponga "InstallMode": "Auto" en kit-config.json. Eso NO funcionaba:
#  se habria llevado una imagen que pide teclado justo donde prometia no
#  pedirlo.
#
#  Encontrado el 23/08/2026 construyendo una ISO de verdad, no leyendo.
#  Ninguna prueba lo veia porque nadie construia una ISO.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Editar kit-config.json llega a la ISO ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1: existe el modo que regenera el XML ---
Probar 'existe el parametro -EmitAutounattend' 'True' `
    ([bool]($src -match '\[switch\]\$EmitAutounattend'))
Probar 'existe -IsoKitDir para decirle donde' 'True' `
    ([bool]($src -match '\[string\]\$IsoKitDir'))

# --- 2: y es un modo de comprobacion, no puede mezclarse con lo que cambia el equipo ---
# Sin esto se podria llamar junto a -Debloat y arrasar la maquina creyendo
# que solo se generaba un fichero. Es el fallo que ya paso con -SelfTestGui.
Probar 'esta en la barrera de modos' 'True' `
    ([bool]($src -match "if \(\`$EmitAutounattend\) \{ \`$__modosEspeciales"))

# --- 3: no abre ventana ni toca winget ---
Probar 'no lanza el selector de idioma ni la splash' 'True' `
    ([bool]($src -match '-not \$BuildIsoKit -and -not \$EmitAutounattend'))
Probar 'no resuelve winget' 'True' `
    ([bool]($src -match '\$__sinResolverWinget = \(\$DryRun[^\r\n]*\$EmitAutounattend'))

# --- 4: el motor del kit lo llama de verdad ---
# Es el corazon del arreglo: si el motor vuelve a limitarse a copiar, todo
# lo de arriba existe y no sirve de nada.
Probar 'el motor del kit invoca -EmitAutounattend' 'True' `
    ([bool]($src -match '-EmitAutounattend -IsoKitDir \$PSScriptRoot'))

# --- 5: y si falla, PARA ---
# Seguir en silencio produciria una ISO que no corresponde a su
# configuracion, que es justo el fallo original.
Probar 'si no puede regenerarlo, se detiene' 'True' `
    ([bool]($src -match "No se pudo regenerar autounattend.xml"))

# --- 6: el XML se genera con LA MISMA funcion, no con una copia ---
# Dos copias de esta logica acabarian separandose. Ya paso con las dos
# copias del verificador de ISO.
$bloque = ''
$i = $src.IndexOf('if ($EmitAutounattend) {')
$j = $src.IndexOf('if ($BuildIsoKit) {', [Math]::Max(0, $i))
if ($i -ge 0 -and $j -gt $i) { $bloque = $src.Substring($i, $j - $i) }
Probar 'el bloque se localiza entero' 'True' ($bloque.Length -gt 500)
Probar 'usa New-IsoAutounattendXml, no una copia' 'True' `
    ([bool]($bloque -match 'New-IsoAutounattendXml -Cfg'))

# --- 7: los seis campos que solo viven en el XML siguen ahi ---
# Si alguno dejara de leerse del Cfg, volveria a perderse por el camino.
$fn = Get-CodigoFunciones 'New-IsoAutounattendXml'
foreach ($campo in @('TweakNames', 'InstallApps', 'InstallMode', 'Locale', 'BypassW11', 'VmMode')) {
    Probar ('el XML sigue leyendo ' + $campo) 'True' `
        ([bool]($fn -match ('\$Cfg\.' + $campo + '\b')))
}

exit (Resumen 'El kit regenera su autounattend')
