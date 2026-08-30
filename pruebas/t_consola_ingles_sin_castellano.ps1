# =====================================================================
#  En ingles, la consola del primer arranque NO dice ni una palabra
#  en castellano
# ---------------------------------------------------------------------
#  DE DONDE SALE ESTA PRUEBA (26/08/2026)
#  El dueno del proyecto instalo la imagen INGLESA en un Windows 11
#  INGLES y fue anotando lo que veia en pantalla. Salio esto, mezclado
#  con el ingles:
#
#      "primer arranque"  (en la franja azul de progreso)
#      "Barras de desplazamiento siempre visibles"
#      "OneDrive desinstalado"
#      "Cerrada tras instalar: msedge"
#
#  Y ademas el fichero de registro se guardaba como
#  primer_arranque_20260826_045612.log  en una instalacion inglesa.
#
#  POR QUE NO LO VIO NINGUNA COMPROBACION ANTERIOR
#  Habia TRES rutas de salida que nadie miraba:
#
#   1. Write-Progress -Activity  -- la franja azul de arriba. No es un
#      Write-Host, asi que el barrido de traducciones no la tocaba.
#
#   2. LOS NOMBRES DE LOS TWEAKS. El motor los imprime tal cual:
#          W info ('>>> {0}' -f $t.Name)
#      y el nombre es SIEMPRE castellano, porque es el IDENTIFICADOR con
#      el que se reconoce cada ajuste. En la imagen inglesa, el fichero
#      preset_tweaks.txt lleva los 56 nombres en castellano.
#
#      ARREGLO: el identificador NO cambia -- eso rompeeria la regla de
#      "nunca detectes nada por texto traducido" -- pero AL IMPRIMIRLO se
#      pasa por el traductor, donde ya estaban casi todos porque son los
#      que se ven en la ventana.
#
#   3. El NOMBRE DEL FICHERO de registro, que nadie considero un texto.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== La consola inglesa no dice nada en castellano ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)
# Sin comentarios: este fichero explica sus propios fallos citando el
# codigo viejo, y contar esas citas da falsos positivos. Ya ha pasado.
$sc = [regex]::Replace($src, '(?s)<#.*?#>', '')
$sc = [regex]::Replace($sc, '(?m)(?<!`)#.*$', '')

# --- 1) La franja azul de progreso ---
Probar 'la franja de progreso pasa por el traductor' '0' `
    (([regex]::Matches($sc, "Write-Progress -Activity 'WPI - primer arranque'")).Count)
Probar 'y tiene su version inglesa' 'True' `
    ([bool]($sc -match "L2 'WPI - primer arranque' 'WPI - first boot'"))

# --- 2) El nombre del fichero de registro ---
Probar 'el registro no se llama siempre en castellano' '0' `
    (([regex]::Matches($sc, "\('primer_arranque_\{0\}\.log'")).Count)
Probar 'en ingles se llama first_boot' 'True' `
    ([bool]($sc -match "L2 'primer_arranque_\{0\}\.log' 'first_boot_\{0\}\.log'"))

# --- 3) Los nombres de tweak se traducen AL IMPRIMIRLOS ---
Probar 'el nombre del tweak se traduce al imprimirlo' '0' `
    (([regex]::Matches($sc, "W info \('>>> \{0\}' -f \`$t\.Name\)")).Count)
Probar 'y pasa por Tr' 'True' `
    ([bool]($sc -match "W info \('>>> \{0\}' -f \(Tr \`$t\.Name\)\)"))

# --- 4) Y el identificador SIGUE siendo el castellano ---
# Esto es lo que no se puede romper: si el nombre cambiara con el idioma,
# un preset creado en ingles no se reconoceria en espanol y al reves.
Probar 'el identificador del tweak sigue sin traducirse' 'True' `
    ([bool]($sc -match "Name='Barras de desplazamiento siempre visibles'") -or `
     [bool]($sc -match "Name = 'Barras de desplazamiento siempre visibles'"))

# --- 5) Ni un mensaje de consola sin traducir ---
# El barrido de verdad: toda salida por pantalla que lleve palabras
# castellanas tiene que pasar por L2 o por Tr.
# LA LISTA SE QUEDO CORTA, Y ASI SE VIO.
# La primera version enumeraba palabras sueltas: 'desactivado', 'aviso',
# 'equipo'... Y se le escaparon 'Aplicando: {0}' y '[X] fallo: {0}',
# que estaban a la vista en el video de la instalacion inglesa.
#
# El problema es que una lista de palabras concretas solo caza lo que
# alguien penso en apuntar. Ahora se anaden las TERMINACIONES verbales
# castellanas -- ando, iendo, ado, ada, cion, mente -- que cubren
# familias enteras sin tener que enumerarlas.
#
# Con eso salieron catorce mensajes mas que llevaban meses ahi.
$palabrasEs = 'el|la|los|las|del|una|unos|unas|que|para|con|por|se|su|sus|tras|desde|como|esta|este|ya|al|' +
              '\w+ando|\w+iendo|\w+ado|\w+ada|\w+ados|\w+adas|\w+cion|\w+ciones|\w+mente|' +
              'fallo|fallos|aviso|avisos|equipo|pantalla|carpeta|fichero|ficheros|archivo|archivos|' +
              'ajustes?|arranque|reinicio|reiniciar|comprobar|quitar|borrar|abrir|cerrar|guardar|' +
              'ninguno|ninguna|hecho|listo|correcto|correcta|omitido|omitida|perfil|maestro|' +
              'no se|se ha|se han|hay|puede|debe|sera|todos|todas|mismo|otra|otro|antes|despues|' +
              'forenses|colgado'
$pendientes = @()
foreach ($ln in ($sc -split "`r?`n")) {
    if ($ln -notmatch '\b(Write-Host|W\s+(ok|err|warn|head|info|dim)|Write-Warning)\b') { continue }
    # Se admiten los CINCO ayudantes de traduccion que hay. Eran tres
    # cuando se escribio esto, y la lista se quedo vieja sin que nadie lo
    # notara: al traducir el comprobador de ISO con TrV, esta prueba
    # empezo a acusar cinco lineas que SI estaban traducidas.
    #
    #   L2   el del programa principal
    #   Tr   el del diccionario de la ventana
    #   L    el de los guiones generados antiguos
    #   TrI  el del motor que construye la ISO
    #   TrV  el del comprobador de ISO
    #
    # El orden importa: en una alternancia hay que poner los largos
    # primero, o 'Tr' se come a 'TrI' y a 'TrV' antes de que les toque.
    if ($ln -match '\b(L2|TrI|TrV|Tr|L)\s*[\( ]') { continue }
    foreach ($m in [regex]::Matches($ln, "'((?:[^']|''){10,})'")) {
        $t = $m.Groups[1].Value
        if ($t -notmatch ('\b(' + $palabrasEs + ')\b')) { continue }
        # AQUI PONIA UN FILTRO QUE SE TRAGABA LA MITAD DEL PROBLEMA.
        # Descartaba todo lo que encajara en un conjunto de caracteres
        # "de ruta o identificador", con la idea de saltarse rutas. Pero
        # en este proyecto el codigo se escribe SIN TILDES, y una frase
        # castellana sin tildes cabe entera en ese conjunto: solo
        # sobrevivian los mensajes con corchetes o parentesis.
        #
        # Se tragaba diez mensajes reales -- 'Perfil maestro aplicado.',
        # 'ejecutando desinstalador: {0}', 'quitado: {0}' -- que es
        # justo la familia que se vio en castellano en un video de una
        # instalacion inglesa mientras el barrido decia que estaba limpio.
        #
        # Ahora se descarta solo lo que de verdad NO es prosa: una sola
        # palabra (un identificador) o algo con pinta de ruta.
        if ($t -notmatch '\s') { continue }
        if ($t -match '^[A-Za-z]:\\') { continue }
        if ($t -match '^HK(LM|CU|CR|U|CC):') { continue }
        $pendientes += $t.Substring(0, [Math]::Min(80, $t.Length))
        break
    }
}
# LOS PERMITIDOS SE NOMBRAN, NO SE CUENTAN.
# Antes habia un cupo: "$pendientes.Count -le 5". Un cupo es un fondo de
# maniobra: cualquier mensaje castellano nuevo se metia en el hueco libre
# y la prueba seguia en verde. Asi se colo el ultimo.
#
# Estos cinco se imprimen ANTES de que el programa sepa que idioma quiere
# el usuario -- no se pueden traducir sin adivinar -- y estan documentados.
# (v1.4.3) DE SEIS SE PASO A DOS.
#   Cuatro de estos avisos SI se podian traducir -- los del choque entre
#   un modo de comprobacion y uno que cambia el equipo -- y se tradujeron.
#   Solo quedan los dos que nacen antes de que exista el traductor, que no
#   tienen con que traducirse.
#
#   La lista se recorta a la vez que el codigo: si se dejara larga,
#   protegeria a fantasmas y taparia a los nuevos que ocuparan su sitio.
$permitidos = @(
    '-DryRun esta obsoleto',
    'Modo plan solicitado, pero no se indico ninguna accion headless'
)
$sinPermiso = @($pendientes | Where-Object {
    $t = $_
    @($permitidos | Where-Object { $t -like ('*' + $_ + '*') }).Count -eq 0
})
foreach ($t in $sinPermiso) { Write-Host ('         ' + $t) -ForegroundColor Yellow }
Probar 'no quedan mensajes de consola sin traducir' '0' $sinPermiso.Count
# Y que los cinco conocidos SIGAN estando: si desaparecieran, la lista de
# permitidos protegeria a fantasmas y taparia a los nuevos que ocuparan
# su sitio.
Probar 'los dos avisos previos al idioma siguen ahi' '2' `
    (@($permitidos | Where-Object { $p = $_; @($pendientes | Where-Object { $_ -like ('*' + $p + '*') }).Count -gt 0 }).Count)

# --- 6) Y el barrido sabria ver uno nuevo ---
$falso = "W ok 'Se ha quitado la carpeta del equipo correctamente.'"
$pillado = 0
if ($falso -notmatch '\b(L2|TrI|TrV|Tr|L)\s*[\( ]') {
    foreach ($m in [regex]::Matches($falso, "'((?:[^']|''){10,})'")) {
        if ($m.Groups[1].Value -match ('\b(' + $palabrasEs + ')\b')) { $pillado++ }
    }
}
Probar 'y pillaria uno nuevo si se colara' '1' $pillado

exit (Resumen 'Consola inglesa sin castellano')
