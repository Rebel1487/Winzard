# =====================================================================
#  Detectar ediciones de la ISO: decir POR QUE cuando no se puede
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El boton "Detectar ediciones" del asistente abre la ISO y lista los
#  Windows que trae (Home, Pro...). Cuando no lo conseguia, la funcion
#  acababa en "catch { }" -- vacio del todo -- y el asistente soltaba
#  siempre el mismo aviso:
#
#      "No se pudieron detectar ediciones. Se usara Todas las ediciones."
#
#  Daba igual el motivo: sin permisos de administrador, la ISO ya montada
#  en el Explorador, o un fichero que ni siquiera es una imagen de
#  instalacion. Todo salia por el mismo sitio.
#
#  LO ENCONTRO EL USUARIO (23/08/2026) con una ISO oficial de Windows 11
#  descargada de Microsoft. Con esa ISO delante, un mensaje que no explica
#  nada solo consigue que desconfies de tu descarga o del programa.
#
#  Es lo que este proyecto tiene prohibido: un catch vacio en logica de
#  diagnostico convierte "ha fallado esto" en "no se sabe".
#
#  COMO SE COMPRUEBA SIN TOCAR NINGUNA ISO
#  Los dos caminos que se pueden recorrer sin montar nada son justo los
#  que mas se dan: fichero que no esta, y sesion sin administrador. Se
#  ejecuta la funcion REAL extraida del programa, no una copia.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Detectar ediciones dice por que falla ===' -ForegroundColor Cyan

# Tr no existe fuera del programa: aqui devuelve el texto tal cual, que es
# lo que hace la version en espanol.
function Tr { param([string]$t) return $t }

. ([scriptblock]::Create((Get-CodigoFunciones 'Get-IsoEditions')))

# --- 1: fichero que no esta ---
$script:IsAdminSession = $true
$motivo = ''
$r = @(Get-IsoEditions -IsoPath 'Z:\no_existe_esta_iso_12345.iso' -Motivo ([ref]$motivo))

Probar 'sin fichero: no devuelve ediciones' '0' $r.Count
Probar 'sin fichero: y dice que no lo encuentra' 'True' `
    ([bool]($motivo -match 'No encuentro el fichero'))

# --- 2: sesion sin permisos de administrador ---
# Se necesita un fichero que SI exista, para que no salga por el caso 1 y
# se llegue de verdad a la comprobacion de permisos.
$falsa = Join-Path ([IO.Path]::GetTempPath()) ('wpi_iso_' + [Guid]::NewGuid().ToString('N') + '.iso')
try {
    Set-Content -LiteralPath $falsa -Value 'no soy una iso' -Encoding ASCII

    $script:IsAdminSession = $false
    $motivo2 = ''
    $r2 = @(Get-IsoEditions -IsoPath $falsa -Motivo ([ref]$motivo2))

    Probar 'sin administrador: no devuelve ediciones' '0' $r2.Count
    Probar 'sin administrador: y lo dice con esa palabra' 'True' `
        ([bool]($motivo2 -match 'administrador'))
    Probar 'sin administrador: y explica como arreglarlo' 'True' `
        ([bool]($motivo2 -match 'Ejecutar como administrador'))

    # Y no debe intentar montar nada: si lo intentara, el fichero falso
    # daria un error de Windows en vez del aviso de permisos.
    Probar 'sin administrador: no intenta montar la imagen' 'False' `
        ([bool]($motivo2 -match 'Windows no dejo abrir'))
} finally {
    Remove-Item -LiteralPath $falsa -Force -ErrorAction SilentlyContinue
}

# --- 3: el motivo NUNCA se queda vacio cuando no hay ediciones ---
# Es lo que fallaba: devolver cero sin explicacion.
Probar 'siempre hay motivo cuando no hay ediciones' 'True' `
    ([bool]($motivo -and $motivo2))

# --- 4: no queda ningun catch vacio en esta funcion ---
# Sin esto, alguien podria volver a poner "catch { }" y las pruebas de
# arriba seguirian pasando por los dos caminos que no llegan al catch.
$codigo = Get-CodigoFunciones 'Get-IsoEditions'

# HAY QUE QUITAR LOS COMENTARIOS ANTES DE BUSCAR.
# La primera version de esta prueba fallo por esto: la propia funcion
# explica en su cabecera que "antes acababa en catch { }", y la busqueda
# contaba esa frase como si fuera codigo. Es el mismo tropiezo que ya hubo
# clasificando traducciones sin excluir comentarios.
function Quitar-Comentarios {
    param([string]$Texto)
    $t = [regex]::Replace($Texto, '(?s)<#.*?#>', '')          # bloques <# #>
    $t = [regex]::Replace($t, '(?m)(?<!`)#.*$', '')            # de # a fin de linea
    return $t
}
$codigoSinComentarios = Quitar-Comentarios $codigo

$vacios = ([regex]::Matches($codigoSinComentarios, 'catch\s*\{\s*\}')).Count
Probar 'sin catch vacios en Get-IsoEditions' '0' $vacios

# Y la prueba tiene que saber reconocer uno de verdad, o no vale nada.
Probar 'y sabria reconocer un catch vacio real' '1' `
    (([regex]::Matches((Quitar-Comentarios "try { x } catch { }"), 'catch\s*\{\s*\}')).Count)

# --- 4b: la coma del return, que rompia los dos extremos ---
# Con "return ,$res" la funcion devolvia UNA edicion tanto con cero como
# con dos. Con cero, el asistente creeria que detecto algo y no enseñaria
# el motivo -- justo lo que se arregla aqui.
Probar 'el return va sin coma (quien llama envuelve con @())' '0' `
    (([regex]::Matches($codigoSinComentarios, 'return\s+,\$res')).Count)

# --- 5: la plantilla se traduce ANTES de meterle el mensaje de Windows ---
# Al reves, la version inglesa mostraria el texto en espanol. Ya paso con
# cuatro textos en esta misma version.
Probar 'traduce antes de componer el mensaje de Windows' 'True' `
    ([bool]($codigo -match "\(Tr 'Windows no dejo abrir la ISO: \{0\}'\)\s*-f"))

# --- 6: si la ISO ya estaba montada, no se expulsa ---
# Expulsar una imagen que abrio el usuario seria pisarle el trabajo.
Probar 'solo expulsa la ISO si la monto el programa' 'True' `
    ([bool]($codigo -match 'if \(\$montadaPorMi\)'))

# --- 7: los siete mensajes nuevos estan traducidos al ingles ---
$src = [IO.File]::ReadAllText($script:FicheroWpi)
$mensajes = @(
    'No encuentro el fichero .iso en la ruta indicada.'
    'La ISO se monto pero Windows no le asigno ninguna letra de unidad.'
    'La imagen se abrio pero no declara ninguna edicion dentro.'
    'Windows no dejo abrir la ISO: {0}'
)
foreach ($m in $mensajes) {
    $clave = "`$script:TrMap['" + $m + "']="
    Probar ('traducido: "' + $m.Substring(0, [Math]::Min(34, $m.Length)) + '..."') 'True' `
        ([bool]($src.Contains($clave)))
}

# ---------------------------------------------------------------------
#  Y en el COMPROBADOR: un montaje que falla no es contenido que falta
# ---------------------------------------------------------------------
#  MISMO FALLO, OTRO SITIO, ENCONTRADO EL 28/08/2026
#
#  Al comprobar la ISO inglesa recien construida, el veredicto salio ROJO:
#
#      [X]  FALTA C:\WPI\WPI_Moderno.ps1: no se aplicaria nada.
#      !!! 1 PROBLEMA(S) CRITICO(S) !!!  No la grabes.
#
#  La imagen estaba PERFECTA. Montada a mano, todo estaba dentro.
#
#  C:\_wpichk habia quedado en estado de montaje CORRUPTO de una ejecucion
#  anterior que se corto. Windows lo deja asi: la carpeta parece vacia y
#  Get-WindowsImage -Mounted no la lista, pero DISM se niega a montar ahi.
#  Como el comprobador corre con SilentlyContinue y la llamada a
#  Mount-WindowsImage no comprobaba nada, el fallo no se veia: los
#  Test-Path miraban una carpeta vacia y todo salia "falta".
#
#  Es el ESPEJO del cerrojo de arriba. Alli el veredicto podia salir VERDE
#  sin haber mirado dentro; aqui salia ROJO sin haber CONSEGUIDO mirar.
#  Menos peligroso -- nadie graba una imagen mala -- pero hace tirar una
#  imagen buena de 8 GB y repetir veinticinco minutos.
$ver = [regex]::Match($src, '(?s)Hdr \(.EDICION \[.{0,2600}?\$wpi = Join-Path \$mnt')
Probar 'se encuentra el bucle de ediciones del comprobador' 'True' $ver.Success
$b = $ver.Value

Probar 'el montaje del comprobador se hace con -ErrorAction Stop' 'True' `
    ([bool]($b -match 'Mount-WindowsImage[^\r\n]*-ErrorAction Stop'))
Probar 'y dentro de un try/catch que guarda el motivo' 'True' `
    ([bool]($b -match '\$montada\s*=\s*\$true') -and $b -match '\$errMontaje\s*=')
Probar 'se comprueba que la edicion se monto DE VERDAD' 'True' `
    ([bool]($b -match 'Chk \$montada'))
Probar 'y si no se monto, NO se dice que falte nada: se salta' 'True' `
    ([bool]($b -match 'if \(-not \$montada\) \{'))
Probar 'se limpian los puntos de montaje corruptos antes' 'True' `
    ([bool]($src -match 'Clear-WindowsCorruptMountPoint'))

# El aviso tiene que estar en los DOS idiomas: un comprobador ingles que
# suelta el motivo en castellano es la fuga de siempre en otro sitio.
foreach ($k in @(
    'La edicion se ha podido montar para mirar dentro.',
    'NO SE PUDO MONTAR la edicion: su contenido NO se ha comprobado. No significa que falte nada. Cierra todo y repite; si sigue, ejecuta: Dism /Cleanup-Mountpoints')) {
    Probar ('tiene traduccion: ' + $k.Substring(0, [Math]::Min(46, $k.Length))) 'True' `
        ([bool]($src.Contains("`$script:TrVer['" + $k + "']=")))
}

# --- CONTROL: el barrido tiene que morder ---
$cebo = '    Mount-WindowsImage -ImagePath $wim -Index $i -Path $mnt -ReadOnly | Out-Null'
Probar 'y caza un montaje sin comprobar puesto a proposito' 'False' `
    ([bool]($cebo -match 'Mount-WindowsImage[^\r\n]*-ErrorAction Stop'))

exit (Resumen 'Ediciones de la ISO: el motivo')
