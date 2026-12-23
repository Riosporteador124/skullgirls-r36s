# Skullgirls · R36S Max

![Dani Skull Brawl](skullgirls.webp)

**[Descargar skullgirls-r36s.zip · 36,1 MiB](https://github.com/Riosporteador124/skullgirls-r36s/releases/download/r36s-2026-12-23/skullgirls-r36s.zip)** · [Releases](https://github.com/Riosporteador124/skullgirls-r36s/releases) · [SHA-256](SHA256SUMS.txt)

> Necesitas **tu propia copia original de Skullgirls para Windows** de la revisión compatible. El ZIP de Dani incluye el adaptador y las bibliotecas de ejecución. Debes aportar el ejecutable y los datos del juego. El modo de juego es local, sin conexión.

## Tienda oficial y compatibilidad

[Skullgirls 2nd Encore en Steam](https://store.steampowered.com/app/245170/Skullgirls_2nd_Encore/?l=spanish) es la edición comercial de PC. No se ha confirmado que la descarga actual incluya el ejecutable compatible. Antes de comprar para usar este port, confirma la revisión. Si ya tienes el juego, compara el tamaño y el SHA-256 de `SkullGirls.exe` con los indicados abajo.

## Instalación

1. Descarga el ZIP indicado arriba desde **Assets** en Releases. Extrae su contenido en `ports/` de la microSD. Deja `Skullgirls.sh` y `skullgirls/` juntos.
2. Copia los archivos de tu instalación original en `ports/skullgirls/gamedata/`. Respeta los nombres y conserva las carpetas completas, sin extraer los archivos internos.
3. Expulsa la microSD de forma segura, insértala con la consola apagada y abre **Ports → Skullgirls**. El sistema necesita **Python 3** para preparar los gráficos.
4. En el primer inicio espera a que termine la verificación y la preparación de los shaders. El lanzador reutiliza la caché válida en los siguientes arranques.

| Dentro de `ports/skullgirls/gamedata/` | Requisito |
| --- | --- |
| `SkullGirls.exe` | Ejecutable de Windows x86 de 4 711 936 bytes |
| `LOCALE.txt` y `ProgressionInit.txt` | Ambos archivos originales |
| `data01/` | Los 17 archivos .gfs, incluido `dev.gfs` |
| `Salmon/` | Los 12 archivos .sal |

**SHA-256 de la revisión compatible de SkullGirls.exe**

```text
ecdad9eedf8ac9f438448f6c6c4afd147d1e20fcfe7bacdfa22edd4fc46dbe4a
```

## Controles

| Mando | Acción |
| --- | --- |
| Cruceta o stick izquierdo | Movimiento |
| A, B, X, Y, L1 y R1 | Puñetazos y patadas |
| L2 y R2 | Asistencias |
| R3 | Mostrar u ocultar el contador de FPS |
| Start + Select | Salir y restaurar los ajustes de la sesión |

## Cómo se hizo el port

El adaptador usa **recompilación estática de x86 a ARM64**. La lógica adaptada se ejecuta en Linux mediante `sg.bin`, un ejecutable ARM64 nativo. El paquete incluye el aviso de **PCRecomp** de sp00nz. El lanzador comprueba la revisión del ejecutable original y los tamaños de los datos. No requiere Wine ni Box86.

- **Python 3 y OpenGL ES 3.0.** El script `runtime/prepare.py` genera shaders a partir de tu `data01/dev.gfs`, comprueba sus sumas SHA-256 y guarda el resultado en `state/shaders/`. Si se regeneran, descarta los binarios anteriores de `state/progbin/`.
- **Gráficos.** El port dibuja a 640 × 480 y escala la imagen a pantalla completa. Durante los efectos especiales, la sincronización de los búferes evita sobrescribir datos que la GPU aún está usando.
- **SDL2 y FAudio.** SDL2 gestiona el mando y FAudio se encarga del audio. El lanzador puede recurrir a ALSA cuando no hay un servidor de sonido activo.
- **PortCompat.** Selecciona rutas y bibliotecas del sistema. En equipos con poca RAM y sin suficiente intercambio, el perfil puede activar ZRAM temporal. Al salir se restauran la memoria y las frecuencias.

Créditos y licencias en `skullgirls/licenses/PCRecomp.txt` y `skullgirls/licenses/FAudio.txt`.

## Rendimiento documentado

Pruebas del paquete en **R36S Max · RK3326 · dArkOS4Clone**. La revisión Wave 6d validó los 23 pares de shaders. En la prueba de Arcade con ataques especiales registró **19–39 FPS**, mediana de **29 FPS** y 60 actualizaciones de la lógica por segundo. Los 19 FPS coincidieron con la primera compilación de un efecto. Las actualizaciones de la lógica y los cuadros mostrados son mediciones distintas.

En la revisión anterior Wave 6c se midieron 35–45 FPS en el primer combate de la historia de Annie y 60 FPS en sus diálogos. La selección ampliada de personajes y otros equipos siguen pendientes de validación física.

## Si no arranca

Comprueba la revisión del ejecutable y el contenido de ambas carpetas. Si falla la preparación gráfica, revisa Python 3 y `data01/dev.gfs`. Consulta `skullgirls/log.txt` y `skullgirls/VERSION REQUERIDA.txt`. Conserva `skullgirls/state/` al actualizar para proteger tus partidas.
