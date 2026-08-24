# Winzard v1.4.1 — *la primera instalación de verdad*

**Fecha:** 24 de agosto de 2026 · **Motor:** v7.4 · **9 arreglos sobre la v1.4.0**

> 🇬🇧 These notes [in English](RELEASE_NOTES_v1.4.1.md).

---

## De dónde sale esta versión

La v1.4.0 salió con un apartado que decía, sin rodeos, lo que **no** estaba probado: instalar de verdad, construir una imagen y arrancarla, la ventana vista en inglés. Callarlo habría sido el mismo falso OK que esa versión venía a quitar.

Esa prueba ya se ha hecho. **Dos veces, de principio a fin**, en VirtualBox: una imagen en español y otra en inglés — construidas, arrancadas, instaladas y vigiladas pantalla a pantalla.

**Salieron nueve fallos.** Todos habían sobrevivido a todas las comprobaciones automáticas, porque todos **solo existen mientras una máquina está funcionando**.

Aquí no hay funciones nuevas. Esto es la diferencia entre *verificado* y *visto funcionar*.

---

## 🔴 La ISO prometía cosas que no hacía

### Editar `kit-config.json` no llegaba a la imagen

El kit lleva dos ficheros que describen la misma imagen: `kit-config.json` (legible, editable) y `autounattend.xml` (el que Windows obedece).

El motor solo **copiaba** el XML, congelado en el momento de generar el kit. Nunca lo regeneraba. Seis campos viven únicamente dentro de ese XML:

`TweakNames` · `InstallApps` · `InstallMode` · `Locale` · `BypassW11` · la cuenta

Editarlos en el JSON **no daba error y no hacía nada**.

**Medido:** con `InstallApps` puesto a `true`, la orden del primer arranque seguía siendo

```
-Tweaks "C:\WPI\preset_tweaks.txt" -FirstBoot
```

Sin `-Preset`. **No se habría instalado ni una aplicación** — y te habrías enterado mirando un escritorio vacío.

**Y el caso peor estaba publicado.** Las notas de la v1.4.0 le dicen al técnico que monta equipos en serie que active el modo de cero teclas poniendo `"InstallMode": "Auto"` en ese fichero. **Esa instrucción no funcionaba.** Se habría llevado una imagen que pide teclado justo donde prometía no pedirlo.

Arreglado: el motor regenera ahora el fichero de respuesta desde la configuración, usando la misma función que la ventana —no una copia, porque dos copias acaban separándose— y **se detiene** si no puede.

### Una imagen en inglés corría entera en español

Dos causas distintas, y arreglar solo una no habría arreglado nada.

**Primera:** 139 mensajes de consola nunca entraron en el diccionario. Iban directos a la pantalla, escritos a pelo. El verificador confirmaba que las **1434** cadenas del diccionario estaban traducidas, y lo estaban. Medía el diccionario, no la pantalla.

**Segunda:** el idioma se decidía en dos sitios distintos, y **los dos llegaban tarde**. Cuando se ejecutaban, `Resolve-Winget` ya había escrito media pantalla. Traducir sin arreglar esto no habría cambiado nada: las cadenas recién traducidas también habrían salido en español, porque al imprimirse nadie había decidido aún el idioma.

Arreglado: **126 mensajes traducidos**, el idioma decidido **una sola vez**, pegado al propio traductor, y una comprobación nueva que rechaza cualquier texto de consola sin traducir por debajo de esa línea.

> La primera versión de esa comprobación decía *"cero pendientes"* mientras una instalación real seguía mostrando media consola en español. Solo sabía buscar literales sueltos — y **77 mensajes se componían con formato**, dentro de paréntesis. Ahora busca las dos formas. La lección de siempre en este proyecto: medía lo que sabía mirar, no lo que el usuario ve.

Cinco siguen sin traducir **a propósito**: se imprimen antes de que el programa pueda saber qué idioma quieres. Traducirlos exigiría reordenar el arranque del fichero, y el riesgo es mayor que el beneficio.

---

## 🟠 Cosas que solo se ven en un escritorio real

| Qué pasaba | Ahora |
|---|---|
| **El escritorio quedaba con seis iconos duplicados.** Tres sitios escribían en el Escritorio del usuario *y* en el público "como respaldo" — y Windows fusiona los dos. Todo aparecía dos veces, justo después de anunciar *"escritorio limpio"* | Escribe en uno, y solo recurre al otro si el primero no sirve |
| **Una imagen en inglés llevaba la suite de reparación en español.** La carpeta se elegía por el idioma de *quien construye*, no por el *de la imagen*. Alguien la habría abierto justo cuando su equipo falla | Se elige por el idioma de la imagen |
| **`kit-config.json` anunciaba una cuenta que no se crea.** Seguía escribiendo `"AccountName": "Usuario"` en modo Normal, donde la cuenta la creas tú | Vacío en modo Normal; se conserva en Auto, donde sí hace falta |
| **"No se pudieron detectar ediciones" no decía por qué.** Un `catch` vacío convertía la falta de permisos, una ISO ya montada y un fichero que no es Windows en la misma frase inútil | Dice el motivo, aprovecha una imagen ya montada y espera bien a la letra de unidad |
| **Abrir un manual soltaba un error rojo.** Lo introdujo el propio arreglo de los corchetes de la v1.4.0 | Corregido, más una comprobación que barre todas las llamadas buscando combinaciones de parámetros imposibles |
| **El kit sin ventana solo podía salir en español** | Parámetro nuevo `-IsoLocale`, validado |

---

## 🆕 Nuevo: aviso si el idioma no está en la ISO de origen

Pedir `en-US` sobre una ISO española hace que Windows te enseñe las pantallas de idioma y teclado, que deberían ir respondidas. El resto del desatendido **sí funciona** — son dos pantallas, no un desastre.

Pero nadie lo avisaba. Te enterabas después de veinte minutos construyendo y veinte instalando. Ahora el motor te lo dice **mientras construye**, y te enumera qué idiomas sí contiene la imagen.

---

## ✅ Cómo se ha comprobado

| | v1.4.0 | v1.4.1 |
|---|---|---|
| Comprobaciones automáticas | 31 | **31** |
| Baterías de prueba | 26 | **35** |
| **Instalaciones completas hechas** | **0** | **2** |

Nueve baterías nuevas, cada una escrita a partir de un fallo que acababa de escaparse de todas las comprobaciones existentes.

---

## 🚨 Si pruebas una imagen en VirtualBox, lee esto

**El consejo de las guías anteriores estaba al revés.** Decían *"si la CPU de la máquina está alta, es normal, espera"*.

Medido en las dos instalaciones: la máquina **colgada** tenía **dos núcleos al 100% durante una hora**. Seguir ese consejo es esperar para siempre.

Lo que de verdad los distingue:

| | Trabajando | Colgada |
|---|---|---|
| CPU | alta | **alta también** |
| **Escrituras en disco** | crece | **cero** |

**La solución confirmada:** apagar la máquina del todo (apagado forzado, no "guardar estado") y volver a encenderla. Retoma donde estaba — en la prueba real, de 0 MB escritos a 21 MB en un minuto, continuando desde *"Instalando 94%"*.

Es un [fallo conocido de VirtualBox 7.2.x con Windows 11 24H2/25H2](https://forums.virtualbox.org/viewtopic.php?t=113950), no de Winzard. Pero es lo primero con lo que va a chocar cualquiera que pruebe una imagen, y **se repite en cada reinicio del invitado**.

Las guías ya lo llevan, junto con otros tres problemas reales y la orden exacta para medir la actividad del disco.

---

## ⚠️ Lo que sigue sin probarse

**Windows 10**, en ninguno de los dos idiomas. Las dos vueltas que hay detrás de esta versión fueron Windows 11 25H2.

---

## 📥 Verificar la descarga

```powershell
Get-FileHash .\WPI_Moderno.ps1 -Algorithm SHA256
```

Compara con `HASHES.sha256`. La huella del paquete está al final de esta página de la versión, no dentro de ese fichero: viaja dentro del zip y no puede describir al paquete que lo contiene.
