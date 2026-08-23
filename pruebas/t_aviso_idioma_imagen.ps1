# =====================================================================
#  Avisa si pides un idioma que la imagen de origen no contiene
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El asistente deja elegir el idioma de la imagen. Pero una ISO de
#  Windows solo trae los idiomas que trae: una ISO espanola contiene
#  es-ES y nada mas.
#
#  MEDIDO ARRANCANDO UNA ISO DE VERDAD (23/08/2026):
#  se pidio en-US sobre una ISO espanola. Windows no puede aplicar un
#  idioma que no tiene dentro, asi que descarto esa parte del fichero de
#  respuesta y ENSENO las paginas de idioma y teclado -- las dos que
#  deberian estar ya respondidas.
#
#  El resto SI funciono: edicion, licencia, disco y el primer arranque.
#  Asi que no es un fallo grave; son dos pantallas.
#
#  PERO NADIE AVISABA. Quien monta la imagen se enteraba arrancandola,
#  despues de veinte minutos construyendola. Ahora se dice durante la
#  construccion, con los idiomas que SI tiene la imagen delante.
#
#  Se avisa y se sigue, no se bloquea: la ISO sirve igual, y negarse a
#  construirla seria peor que dos pantallas de mas.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Aviso si el idioma no esta en la imagen de origen ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1: la comprobacion existe y usa el dato real de la imagen ---
Probar 'lee los idiomas de la imagen' 'True' `
    ([bool]($src -match '\$infoIdioma\.Languages'))
Probar 'los pide con Get-WindowsImage -Index' 'True' `
    ([bool]($src -match 'Get-WindowsImage -ImagePath \$wim -Index \$idxMirar'))

# --- 2: compara contra el idioma pedido en la configuracion ---
Probar 'compara con el Locale del kit' 'True' `
    ([bool]($src -match '\$idiomaPedido = \[string\]\$cfg\.Locale'))
Probar 'avisa solo si NO esta' 'True' `
    ([bool]($src -match '\$idiomasImagen -notcontains \$idiomaPedido'))

# --- 3: no avisa si la imagen no declara idiomas ---
# Sin esta guarda, una imagen que no los declare daria un aviso falso en
# todas las construcciones.
Probar 'no avisa si la imagen no declara idiomas' 'True' `
    ([bool]($src -match '\$idiomasImagen\.Count -gt 0 -and'))

# --- 4: el aviso dice QUE idiomas si tiene ---
# Un aviso que solo diga "no se puede" no sirve: hay que poder actuar.
Probar 'el aviso enumera los idiomas disponibles' 'True' `
    ([bool]($src -match "esta imagen solo trae: ' \+ \(\`$idiomasImagen -join"))

# --- 5: y dice que el resto sigue funcionando ---
# Si no, parece que la ISO este rota y la gente la tira.
Probar 'aclara que lo demas si funciona' 'True' `
    ([bool]($src -match 'sigue funcionando solo'))

# --- 6: avisa, pero NO bloquea la construccion ---
# Es el criterio: dos pantallas de mas no justifican negarse a construir.
$i = $src.IndexOf('$idiomaPedido = [string]$cfg.Locale')
$bloque = if ($i -ge 0) { $src.Substring($i, [Math]::Min(1800, $src.Length - $i)) } else { '' }
Probar 'el bloque se localiza' 'True' ($bloque.Length -gt 500)
Probar 'avisa pero no detiene la construccion' '0' `
    (([regex]::Matches($bloque, '\bDie\b')).Count)

# --- 7: y si la comprobacion falla, tampoco calla ---
Probar 'sin catch vacio en la comprobacion' 'True' `
    ([bool]($src -match 'No se pudo comprobar el idioma de la imagen'))

exit (Resumen 'Aviso de idioma de la imagen')
