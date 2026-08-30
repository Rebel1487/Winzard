# =====================================================================
#  Identificadores de paquete: que no puedan alterar la orden de winget
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El identificador acaba DENTRO de la linea de ordenes de winget, entre
#  comillas:
#          install --id "AQUI" -e --silent ...
#
#  Un identificador con una comilla doble SE SALE de ellas, y lo que venga
#  detras se convierte en argumentos mas para winget. Quien controle el
#  catalogo podria cambiar COMO se instala, no solo QUE se instala.
#
#  Y el catalogo puede venir de fuera por dos caminos: un catalogo.json
#  editado a mano, y el boton de catalogo remoto (una URL que pega el
#  usuario). Antes no se comprobaba el formato en ninguno de los dos.
#
#  LO QUE ESTO NO ARREGLA -- Y CONVIENE TENERLO CLARO
#  Quien publique un catalogo sigue eligiendo QUE programas se instalan.
#  Eso no lo puede impedir ninguna comprobacion de formato; por eso el
#  aviso de la aplicacion lo dice con todas las letras.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Identificadores de paquete: formato seguro ===' -ForegroundColor Cyan

. ([scriptblock]::Create((Get-CodigoFunciones 'Test-WpiPackageId')))

# --- 1: los identificadores REALES del catalogo deben pasar todos ---
# Si esta prueba fallara, la comprobacion seria demasiado estricta y
# dejaria fuera aplicaciones legitimas.
$src = [IO.File]::ReadAllText($script:FicheroWpi)
$reales = @([regex]::Matches($src, "Id\s*=\s*'([^']+)'") | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$rechazados = @($reales | Where-Object { -not (Test-WpiPackageId $_) })
if ($rechazados.Count -gt 0) {
    $rechazados | Select-Object -First 10 | ForEach-Object { Write-Host ('         rechazado: ' + $_) -ForegroundColor Yellow }
}
Probar 'hay identificadores reales que comprobar' 'True' ([bool]($reales.Count -ge 300))
Probar 'ninguno del catalogo real se rechaza'      '0'    $rechazados.Count

# --- 2: los formatos legitimos poco comunes tambien pasan ---
Probar 'formato normal'                'True' (Test-WpiPackageId '7zip.7zip')
Probar 'con guion'                     'True' (Test-WpiPackageId 'Mozilla.Firefox-ESR')
Probar 'con signo mas'                 'True' (Test-WpiPackageId 'Notepad++.Notepad++')
Probar 'de Windows, con virgulillas'   'True' (Test-WpiPackageId 'OpenSSH.Client~~~~0.0.1.0')
Probar 'con digitos y puntos'          'True' (Test-WpiPackageId 'Microsoft.VCRedist.2015+.x64')

# --- 3: LO QUE HAY QUE BLOQUEAR ---
# Cada uno de estos rompe el entrecomillado o mete opciones de mas.
Probar 'comilla doble (se sale del entrecomillado)' 'False' (Test-WpiPackageId 'x" --force "y')
Probar 'espacio y opcion adicional'                 'False' (Test-WpiPackageId '7zip.7zip --scope machine')
Probar 'comilla simple'                             'False' (Test-WpiPackageId "x' --y")
Probar 'ampersand (encadenar ordenes)'              'False' (Test-WpiPackageId 'a&calc')
Probar 'barra vertical (tuberia)'                   'False' (Test-WpiPackageId 'a|calc')
Probar 'punto y coma'                               'False' (Test-WpiPackageId 'a;calc')
Probar 'acento grave (escape de PowerShell)'        'False' (Test-WpiPackageId 'a`ncalc')
Probar 'dolar (expansion de variable)'              'False' (Test-WpiPackageId 'a$(calc)')
Probar 'barra invertida (ruta)'                     'False' (Test-WpiPackageId '..\..\evil.exe')
Probar 'barra normal'                               'False' (Test-WpiPackageId 'http://x/y')
Probar 'parentesis'                                 'False' (Test-WpiPackageId 'a(b)')
Probar 'mayor que (redireccion)'                    'False' (Test-WpiPackageId 'a>b')
Probar 'salto de linea'                             'False' (Test-WpiPackageId "a`nb")
Probar 'tabulador'                                  'False' (Test-WpiPackageId "a`tb")

# --- 4: casos limite ---
Probar 'vacio'                    'False' (Test-WpiPackageId '')
Probar 'solo espacios'            'False' (Test-WpiPackageId '   ')
Probar 'nulo'                     'False' (Test-WpiPackageId $null)
Probar 'empieza por un punto'     'False' (Test-WpiPackageId '.oculto')
Probar 'empieza por un guion'     'False' (Test-WpiPackageId '-Force')
Probar 'demasiado largo'          'False' (Test-WpiPackageId ('a' * 129))
Probar 'justo en el limite'       'True'  (Test-WpiPackageId ('a' * 128))

# --- 5: y que se USE de verdad en los dos caminos ---
$catalogo = Get-FuncionReal -Nombre 'Import-ExternalCatalog'
Probar 'catalogo.json valida los identificadores' 'True' `
    ([bool]($catalogo -match 'Test-WpiPackageId'))

Probar 'y avisa de lo que descarta' 'True' `
    ([bool]($catalogo -match 'descartada'))

# El boton del catalogo remoto no es una funcion: se busca en el fichero.
$idxBoton = $src.IndexOf('$script:BtnCatRemote.Add_Click(')
$bloque = if ($idxBoton -ge 0) { $src.Substring($idxBoton, [Math]::Min(7000, $src.Length - $idxBoton)) } else { '' }
Probar 'el catalogo remoto valida los identificadores' 'True' ([bool]($bloque -match 'Test-WpiPackageId'))
Probar 'rechaza el catalogo entero si alguno es malo'  'True' ([bool]($bloque -match 'NO se puede usar'))
Probar 'avisa de que NO ha comprobado el contenido'    'True' ([bool]($bloque -match 'NO se ha comprobado'))
Probar 'guarda copia del catalogo anterior'            'True' ([bool]($bloque -match "\.anterior"))
# (v1.4.3) Y que la copia sea CONDICION, no un intento silencioso.
#   Antes el fallo de Copy-Item se tragaba con un catch vacio y el catalogo
#   se sustituia igual. La promesa de poder volver atras dependia de una
#   operacion que podia no haber ocurrido.
Probar 'sin copia no se sustituye el catalogo'         'True' ([bool]($bloque -match 'NO se ha sustituido'))
# Se busca en TODO el fichero, no solo en el bloque del boton: la cadena
# vieja tambien vivia como clave de traduccion, lejos de aqui. Buscar solo
# en el bloque dejaba pasar esa copia huerfana.
$aviso = 'Catalogo remoto valido'
Probar 'ya no queda el aviso viejo en ninguna parte' '0' ([regex]::Matches($src, [regex]::Escape($aviso)).Count)

exit (Resumen 'Identificadores de catalogo')
