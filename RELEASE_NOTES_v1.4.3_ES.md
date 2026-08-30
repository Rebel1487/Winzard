# Winzard v1.4.3 — *el asistente que se bloqueaba a sí mismo*

**Fecha:** 30 de agosto de 2026 · **Build de la app:** v7.4 · **19 arreglos sobre la v1.4.2**

> 🇬🇧 These notes [in English](RELEASE_NOTES_v1.4.3.md).

---

## De dónde sale esta versión

Todo el código se auditó bloque por bloque con una segunda IA independiente, con el encargo de **mirar e informar, nada más**: ni una edición, ni un "esto lo arreglo de paso". Antes de empezar se tomó una huella SHA-256 de los 269 ficheros y se comparó al terminar, para que *"no toques nada"* dejara de ser una promesa del prompt y pasara a ser un hecho medido. Salió limpia: ni un byte.

Informó de 298 hallazgos confirmados. **Se actuó sobre diecinueve.** El resto se leyó, se valoró y se descartó a propósito — en su mayoría bloques `catch` vacíos que pierden un diagnóstico sin cambiar el comportamiento, y seis mil avisos de indentación. Cada uno de los diecinueve se volvió a verificar contra el código antes de tocar nada.

Aquí no hay ninguna función nueva.

---

## 🔴 El asistente de ISO no se podía terminar

**El paso de la cuenta se bloqueaba a sí mismo.** Desde la v1.4.0 el asistente ya no pide cuenta: el paso la vacía a propósito para no dejar nada tuyo escrito dentro de la imagen. Pero la comprobación de ese mismo paso se quedó de la versión anterior y seguía exigiendo que **no** estuviera vacía.

Siguiente hace `Save-IsoStep` y después `Test-IsoStep`. El guardado vaciaba el nombre y la comprobación, dos líneas más abajo, lo rechazaba por vacío. En modo Normal —el predeterminado— **no se podía pasar de ese paso**: ni resumen, ni botón de crear. La función entera quedaba inutilizable desde la ventana.

Sobrevivió a todas las pruebas de la v1.4.2 porque las ISO se crearon con los `.bat`, que van por la línea de comandos y no tocan el asistente.

---

## 🔴 Quitar OneDrive podía borrarte los documentos

`%UserProfile%\OneDrive` no son restos del instalador: es tu carpeta sincronizada, con tus archivos dentro. Se borraba recursiva, exactamente igual que las dos que sí son basura del programa.

Ahora solo se retira **si está vacía**. Si tiene algo dentro, se te avisa —en los dos idiomas— y se queda donde está.

**Y el disparador también estaba mal.** Bastaba con que un token *contuviera* la palabra `onedrive` para poner en marcha la limpieza, así que `notonedrive` —que dice justo lo contrario— desinstalaba y borraba carpetas. Ahora es coincidencia exacta. Para algo que borra, parecerse no basta.

---

## 🔴 Tres comprobaciones que no podían fallar

Es la lección recurrente de este proyecto, encontrada tres veces más:

- **`t_consola_traducida.ps1` llevaba seis caracteres de control U+0008 reales** donde debía poner `\b`. La expresión no casaba con ninguna línea. Y no era una comprobación cualquiera: era la **segunda pasada**, añadida precisamente porque la primera dejaba escapar los textos compuestos con `-f`. Al arreglarla aparecieron **cuatro mensajes sin traducir de verdad**, ya traducidos.
- **`t_duplicados.ps1` comprobaba `100 * $total / $total`.** Un número dividido por sí mismo es 100 siempre. Ahora comprueba lo que de verdad protege: que el total se cuente **después** de quitar los repetidos, que era el fallo original —la barra se quedaba en 66,7 %.
- **`t_resumen_iso_completo.ps1` terminaba su condición en `-or $idxResumen -gt 0`.** En PowerShell `-and` se evalúa antes que `-or`, así que todo lo anterior quedaba anulado. Ahora usa el árbol sintáctico para comprobar la garantía real: construir una ISO exige pulsar un botón.

**Y el propio arnés daba verde a baterías que reventaban a la mitad.** Ya protegía el "cero casos"; el caso intermedio no. Una batería que se rompía por el camino informaba *"10 de 10 correctos"* habiendo escrito doce. Se descubrió escribiendo una batería nueva que hizo exactamente eso.

---

## 🔴 Un parche de seguridad silencioso en Discord

Winzard reescribía los accesos directos de Discord para arrancarlo con `--no-sandbox`, desactivando su aislamiento de proceso. No estaba **documentado en ningún sitio** —ni README, ni changelog, ni manuales— y al usuario no se le decía. Además machacaba los argumentos que él tuviera puestos.

Peor: en el script de reintento diferido el bloque estaba **fuera** del bucle de identificadores, así que instalar cualquier cosa podía llegar a modificar un Discord ya instalado que nadie había pedido tocar.

Retirado. Un post-instalador no debe rebajar en silencio la seguridad de una aplicación ajena.

---

## 🟠 Más pequeños, pero reales

- Escribir **`[`** en el buscador **lanzaba una excepción** y rompía el filtro; `*` y `?` ampliaban la búsqueda en vez de buscarse como letras. Ahora el texto del usuario se escapa.
- **Seis sitios de Ajustes** —presets, perfiles de persona, "Ninguno", recomendados, cargar perfil— refrescaban el contador de **Aplicaciones** en vez del suyo.
- **Cargar un perfil de Ajustes marcaba las casillas y después detectaba**, desmarcando justo los ajustes pendientes que el perfil quería aplicar, mientras el mensaje seguía diciendo cuántos había marcado.
- **Aplicar el tweak de IPv6 dos veces destruía el respaldo original**, así que deshacer devolvía el valor del propio tweak en vez del tuyo.
- **"Continuar sin drivers" dejaba pasar pero no desactivaba la inyección**: el resumen seguía prometiendo drivers desde una carpeta que ya sabíamos vacía.
- **El catálogo remoto sustituía al actual aunque fallara su copia de seguridad**, en silencio. Sin copia no hay vuelta atrás, así que ahora se detiene.
- **El plan Ultimate Performance creaba un duplicado nuevo en cada aplicación** y no lo borraba nunca, y deshacer forzaba Equilibrado vinieras de donde vinieras. Ahora recuerda el plan que tenías, reutiliza el suyo y lo elimina.
- **El aviso de que la ISO borra el disco 0 estaba solo en castellano**, también dentro de los kits ingleses. Es el aviso más importante que produce este proyecto. Ahora es bilingüe.

---

## 🔵 Tres promesas más grandes que el comportamiento

No son cambios de código: son textos que prometían más de lo que el programa hace.

- **Los tweaks de DNS decían "reversible".** Deshacer deja el adaptador en **DHCP**; no recupera un DNS fijo que tuvieras puesto.
- **Desactivar la detección de tipo de carpeta borra las vistas guardadas y la agrupación**, y revertir no las devuelve.
- **Deshacer el tweak de servicios aplica los valores de inicio típicos** de Windows, que pueden no ser los que tenía tu equipo.

Los tres lo dicen ya.

---

## Comprobado

- **55 de 55** baterías de prueba (51 antes — cuatro nuevas, cada una con su control de mordida)
- **32 de 32** comprobaciones del proyecto
- 64 ficheros PowerShell analizados bajo 5.1: **0 errores de sintaxis**
- Huella de la auditoría externa al terminar: **ni un byte tocado**

**Changelog completo:** [CHANGELOG.md](CHANGELOG.md)
