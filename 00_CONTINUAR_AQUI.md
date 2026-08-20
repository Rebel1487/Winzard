# ▶️ CONTINUAR AQUÍ — relevo de trabajo en Winzard

> **Si estás leyendo esto y no eres quien escribió lo anterior: este documento es para ti.**
>
> Contiene el estado exacto, lo que falta, cómo hacerlo y las reglas que hay que respetar. Está pensado para arrancar en frío sin haber visto nada del proyecto.

**Última actualización:** 20/08/2026 · **Rama:** `saneado-v1.4.0` · **HEAD:** `9d9b8e0`

---

## 0 · Lo primero, en 30 segundos

| | |
|---|---|
| **Proyecto** | `c:\Users\alex\Desktop\KIRO PROYECTOS\WINZARD` |
| **Qué es** | Winzard: aplicación de PowerShell + WPF para post-instalación, reparación y creación de imágenes de Windows. **Un solo fichero de ~19.600 líneas** (`WPI_Moderno.ps1`) |
| **Rama de trabajo** | `saneado-v1.4.0` — **14 commits sin publicar** |
| **Publicado en GitHub** | v1.3.1. **El público NO ve nada de lo que hay en esta rama** |
| **Estado de salud** | Verificador **29/29** · pruebas **6 de 6** · sintaxis limpia · árbol de git limpio |
| **El autor** | No programa. Hay que **explicarle las cosas en lenguaje llano** y no darle jerga |

### Comprueba que sigue sano antes de tocar nada

```powershell
cd "c:\Users\alex\Desktop\KIRO PROYECTOS\WINZARD"
powershell -NoProfile -ExecutionPolicy Bypass -File Verificar_Proyecto.ps1        # debe dar 29/29
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\Ejecutar_Pruebas.ps1  # debe dar 6 de 6
```

---

## 1 · Reglas que NO se negocian

Vienen de instrucciones directas del autor y de errores ya cometidos.

### Obligatorio

1. **Una cosa cada vez.** Implementa, **pruébala de verdad**, y solo entonces pasa a la siguiente. El autor lo pidió expresamente: *"comprueba muy bien cada cosa que corrijas antes de pasar al siguiente, haz tus pruebas"*.

2. **Copia de seguridad por cada trabajo terminado**, en subcarpeta nueva:
   ```
   C:\Users\alex\Desktop\KIRO PROYECTOS\winzard copias de seguridad\NN_LOTEnn_nombre-descriptivo\
       proyecto\          (copia completa, sin .git ni build ni logs)
       COMMIT.txt         (hash + rama)
       QUE-CAMBIA.md      (qué cambia respecto al lote anterior, y cómo se comprobó)
   ```
   El autor insistió: *"aunque acabemos teniendo muchas copias"*. La última es la `16`.

3. **El verificador tiene que dar 29/29 después de cada cambio.** Si baja, párate y arréglalo.

4. **Cada cadena nueva en español necesita su traducción** en `$script:TrMap`. El verificador lo caza — ya paró tres cambios por esto.

5. **Prueba con la función REAL extraída del fichero por número de línea**, nunca con una copia escrita a mano.

6. **Actualiza este documento** cada vez que termines algo.

### Prohibido

| No hagas | Por qué |
|---|---|
| Ejecutar winget, DISM, SFC, Appx, drivers, imágenes o montajes | Es el ordenador real del autor |
| `-ExportCatalog -Preset` | Aplica ajustes y quita aplicaciones de verdad |
| Tocar los recuadros de ancho fijo (`┌ │ └`) de los README | Rompería la alineación de un pull request aceptado en público |
| `catch {}` vacío en lógica de estado, diagnóstico o seguridad | Ocultó el fallo H1 durante toda su vida |
| Detectar nada por texto traducido | Es lo que rompía el aviso de reinicio en inglés |
| Instalar módulos de PowerShell | El programa va a equipos recién instalados |
| Publicar en GitHub sin permiso explícito | Es su repositorio público |

### Dos trampas que ya han mordido

- **Variables automáticas.** `$matches` causó el fallo H1: el operador `-match` la sobrescribe. Cuidado también con `$args`, `$input`, `$error`, `$host`, `$this`. *(`$args` mordió dos veces en un día.)*
- **`return $coleccion` desenvuelve.** Con un solo elemento lo desenvuelve **dos veces** y el llamador recibe basura. Usa `return ,$coleccion`. Esto causó dos fallos reales.

---

## 2 · Qué se ha hecho ya — **no lo rehagas**

15 tandas, cada una probada y con copia. Resumen por bloques:

### Del hilo de r/PowerShell (18/08) — 8 de 9

`-WhatIf` nativo · módulo de winget · registros por aplicación emparejados por identificador de proceso · liberar memoria al terminar · fuera el "17 fases" de reclamo · fuera las siglas.
**Aplazado:** el nº 9 (capa PowerShell 7), por depender de dividir en módulos.

### De la auditoría independiente (20/08) — todos

**Bloqueantes:** H1 (buscador de registros muerto), N1 (aviso de consola congelaba la ventana), N2 (la puerta de consentimiento abortaba el programa).
**Medios:** N5, N4, N3, N6, H2, H3.

### Fallos reales encontrados de paso

- La verificación posterior a actualizar **estaba muerta**: nunca se ejecutó
- Una búsqueda con **un solo resultado** no mostraba nada
- Dos **emojis que no se ven en Windows 10**
- Dos **enlaces rotos** en el índice de los README
- `WPI` aparecía 20 veces — **el nombre viejo del proyecto**

### El verificador es más fuerte

`Test-WpiShouldProcessI18n` inspecciona por AST los textos de consentimiento. **28 → 29 comprobaciones.** Probado rompiendo algo a propósito para ver si lo cazaba.

> **Detalle completo:** `winzard copias de seguridad\*\QUE-CAMBIA.md` (uno por lote) y `..\mejoras winzard\07_ESTADO_DE_TAREAS.md`.

---

## 3 · LO SIGUIENTE — por orden de lo que más rinde

### ✅ Tarea 1 · Guardar las pruebas — **HECHA** *(20/08, `6a71819`)*

Están en `WINZARD\pruebas\`. **6 pruebas, 44 casos, todas pasan.**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\Ejecutar_Pruebas.ps1
```

Sale con 0 si todo pasa y con 1 si algo falla. Lee `pruebas\LEEME.md` antes de añadir ninguna.

**Amplíala** cuando arregles algo nuevo: cada arreglo debería dejar su prueba. Aún faltan por versionar las del puente `-WhatIf`, las colecciones y la comparación del módulo de winget — están descritas en `..\mejoras winzard\09_PENDIENTE_Y_POSPUESTO.md`.

---

### 🥇 Tarea 2 · Emojis rotos fuera de los documentos

**Hueco reconocido y probablemente real.** Solo se revisaron los 68 ficheros `.md`. **No se miró la interfaz del programa ni las suites de reparación.**

Busca puntos de código **≥ `U+1FA70`** (Unicode 12 en adelante) en `WPI_Moderno.ps1` y en los `.cmd`/`.bat` de `Suite_Reparacion_ES/` y `Suite_Reparacion_EN/`.

Sustitutos ya usados en este proyecto: 🪟 → 🛡️ (`U+1F6E1`), 🩹 → 🚑 (`U+1F691`).

⚠️ **Cuidado con los `.cmd`**: llevan sumas de verificación. Si tocas uno, hay que regenerarlas (mira cómo lo hace `generar.ps1`).

---

### 🥉 Tarea 3 · Terminar de quitar siglas

Se hizo **solo en los dos README**. Siguen con siglas: `Manuales/es/`, `Manuales/en/`, `SECURITY.md`, `docs/`, `CHANGELOG.md`.

Criterio ya aplicado: **quitar CBS, OOBE, WU, GUI** · **explicar UAC, ADK la primera vez** · **SFC y DISM → decir qué hacen, con el comando entre paréntesis** · **ISO se queda** (universal).

---

### Tarea 4 · Los 10 detalles de severidad baja

Están detallados en `..\mejoras winzard\09_PENDIENTE_Y_POSPUESTO.md`. Orden sugerido, de menos a más riesgo:

1. **N9** — borrar `Get-IniciarBatText` (~30 líneas que no llama nadie). Cinco minutos, riesgo cero
2. **H5** — la detección de winget toca el entorno antes de pedir permiso
3. **D1 y D2** — una asignación muerta y un fallo que sale duplicado en el resumen
4. **N12** — la carpeta de registros solo se crea en el camino normal
5. **N10** — detectar "cero actualizaciones" depende del idioma
6. **N11** — el lector de versiones puede confundir columnas con un identificador incompleto
7. **N7** — una defensa que no es alcanzable desde ningún camino
8. **N8** — tres relanzamientos montan los argumentos a mano

---

### Tarea 5 · Publicar la v1.4.0

**⚠️ REQUIERE PERMISO EXPLÍCITO DEL AUTOR. No lo hagas por tu cuenta.**

Cuando lo dé:
1. Fusionar `saneado-v1.4.0` en `main`
2. Actualizar `CHANGELOG.md` y crear `RELEASE_NOTES_v1.4.0.md`
3. Etiqueta `v1.4.0` y publicación en GitHub
4. **Volver al hilo de r/PowerShell** y decirles que sus 9 avisos están implementados — mencionando a BlackV, MonkeyNin, MechaCola, JSChronicles y Veriosity
5. **Decirle a ninmonkey** que su aviso de los emojis también se arregló

---

## 4 · Lo que NADIE puede cerrar desde aquí

**11 pruebas necesitan una máquina virtual**: instalar de verdad, reiniciar de verdad, arrancar una imagen. Están listadas en `09_PENDIENTE_Y_POSPUESTO.md`.

**No las des por buenas.** Decir que están probadas sería exactamente el falso OK contra el que va este proyecto.

---

## 5 · Cómo hablarle al autor

- **No programa.** Nada de jerga: en vez de *"colisión con la variable automática"*, di *"el nombre que usé ya lo usa PowerShell para otra cosa"*
- **Le preocupa haber roto algo.** Cuando arregles un fallo antiguo, **deja claro que ya estaba ahí** y que no lo has provocado tú
- **Prefiere la verdad.** Ha valorado más que le digan *"esto no está probado"* que un "todo correcto" fácil
- **Escribe en español.** Los textos de Reddit los escribe él en español y se traducen **fielmente, sin pulir** — pulirlos ya salió mal una vez: se notó que eran de una IA

---

## 6 · Documentos que conviene leer

| Documento | Para qué |
|---|---|
| `13_INFORME_ESTADO_REAL_v1.4.0.md` | La auditoría independiente completa. **La autoridad sobre los hallazgos** |
| `14_ENCARGO_PARA_GPT_medias.md` | Encargo de los medios — **ya implementados**, sirve como referencia de criterio |
| `..\mejoras winzard\07_ESTADO_DE_TAREAS.md` | Panel de estado de todo |
| `..\mejoras winzard\09_PENDIENTE_Y_POSPUESTO.md` | Todo lo pendiente con su motivo |
| `..\winzard copias de seguridad\*\QUE-CAMBIA.md` | Qué cambió en cada tanda y cómo se comprobó |

---

## 7 · Registro de avance

*(Añade una línea cada vez que termines algo.)*

| Fecha | Qué | Commit | Copia |
|---|---|---|---|
| 19/08 | Las 8 mejoras de r/PowerShell | `ee4ee3f` … `b977adb` | 06-11 |
| 20/08 | Bloqueantes H1, N1, N2 | `fd43bd8` | 12 |
| 20/08 | Medios N5, N4, N3 + check nuevo | `3ab9e7b` | 13 |
| 20/08 | Medios N6, H2 | `a6c538d`, `afcbf78` | 14 |
| 20/08 | Medio H3 | `b49cc8a` | 15 |
| 20/08 | **Suite de pruebas versionada** — 6 pruebas, 44 casos | `6a71819`, `9d9b8e0` | 16 |
