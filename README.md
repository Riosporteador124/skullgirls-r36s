<h1 align="center">Skullgirls para R36S</h1>
<p align="center"><strong>Port por Dani · R36S</strong><br>PC · ≈ 32,5 FPS estimados</p>
<p align="center">
  <a href="https://github.com/Riosporteador124/skullgirls-r36s/releases/tag/r36s-2026-12-23"><img src="skullgirls.webp" width="760" alt="Dani Skull Brawl"></a>
</p>
<p align="center">
  <a href="https://github.com/Riosporteador124/skullgirls-r36s/releases/download/r36s-2026-12-23/skullgirls-r36s.zip"><img src="https://img.shields.io/badge/Descargar_port-ZIP-c81f35?style=for-the-badge" alt="Descargar port en ZIP"></a>
  <a href="https://riosporteador124.github.io/ports-by-dani/#ports"><img src="https://img.shields.io/badge/Ports_by_Dani-Catálogo-24292f?style=for-the-badge" alt="Catálogo de Ports by Dani"></a>
</p>
<p align="center"><a href="#instalación">Instalación</a> · <a href="#controles">Controles</a> · <a href="#si-no-arranca">Ayuda</a> · <a href="https://github.com/Riosporteador124/skullgirls-r36s/releases/tag/r36s-2026-12-23">Ver release</a></p>

**Sistemas compatibles según Dani** · dArkOSClone · ArkOSClone · dArkOSRE · dArkOSEN · DavOS

ZIP · 36,1 MiB · [SHA-256](SHA256SUMS.txt)

> Necesitas **tu propia copia original de Skullgirls para Windows** de la revisión compatible. El ZIP de Dani incluye el port y las bibliotecas de ejecución. Debes aportar el ejecutable y los datos del juego. El modo de juego es local, sin conexión.

## Código del port

[Explorar el código en GitHub](src/) · [Skullgirls.sh](src/Skullgirls.sh)

El lanzador comprueba los datos originales y prepara el entorno gráfico. Los scripts de compatibilidad configuran la memoria y las bibliotecas.

- [memory-session.sh](src/skullgirls/compat/memory-session.sh)
- [native-graphics.sh](src/skullgirls/compat/native-graphics.sh)
- [portcompat.sh](src/skullgirls/compat/portcompat.sh)
- [portlibs.sh](src/skullgirls/compat/portlibs.sh)

La carpeta `src/` reúne los archivos de código disponibles en el paquete de distribución. Es una publicación parcial. Faltan componentes para recompilar el port completo desde cero. Para jugar, descarga el ZIP de [Releases](https://github.com/Riosporteador124/skullgirls-r36s/releases/latest) y usa tu propia copia del juego.

## Compatibilidad y compra

**Sistemas compatibles** · dArkOSRE, dArkOSClone, dArkOSEN y ArkOSClone.

Adquiere [Skullgirls 2nd Encore en Steam](https://store.steampowered.com/app/245170/Skullgirls_2nd_Encore/?l=spanish).

**Versión requerida para el port** · Windows x86 con `SkullGirls.exe` de 4 711 936 bytes. El SHA-256 figura en la guía de instalación.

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

El port usa **recompilación estática de x86 a ARM64**. La lógica adaptada se ejecuta en Linux mediante `sg.bin`, un ejecutable ARM64 nativo. El paquete incluye el aviso de **PCRecomp** de sp00nz. El lanzador comprueba la revisión del ejecutable original y los tamaños de los datos. No requiere Wine ni Box86.

- **Python 3 y OpenGL ES 3.0.** El script `runtime/prepare.py` genera shaders a partir de tu `data01/dev.gfs`, comprueba sus sumas SHA-256 y guarda el resultado en `state/shaders/`. Si se regeneran, descarta los binarios anteriores de `state/progbin/`.
- **Gráficos.** El port dibuja a 640 × 480 y escala la imagen a pantalla completa. Durante los efectos especiales, la sincronización de los búferes evita sobrescribir datos que la GPU aún está usando.
- **SDL2 y FAudio.** SDL2 gestiona el mando y FAudio se encarga del audio. El lanzador puede recurrir a ALSA cuando no hay un servidor de sonido activo.
- **PortCompat.** Selecciona rutas y bibliotecas del sistema. En equipos con poca RAM y sin suficiente intercambio, el perfil puede activar ZRAM temporal. Al salir se restauran la memoria y las frecuencias.

Créditos y licencias en `skullgirls/licenses/PCRecomp.txt` y `skullgirls/licenses/FAudio.txt`.

## Rendimiento en combate

**25–40 FPS** según las pruebas de Dani. Pulsa **R3** para ver los FPS durante la partida. El rendimiento puede variar según los efectos y la primera compilación de shaders.

## Si no arranca

Comprueba la revisión del ejecutable y el contenido de ambas carpetas. Si falla la preparación gráfica, revisa Python 3 y `data01/dev.gfs`. Consulta `skullgirls/log.txt` y `skullgirls/VERSION REQUERIDA.txt`. Conserva `skullgirls/state/` al actualizar para proteger tus partidas.

## Créditos y licencias

Port para Linux ARM por **Dani**. Los derechos del juego y sus recursos corresponden a sus autores. Cada componente de terceros conserva su licencia. Consulta los avisos incluidos en la descarga.

## Más ports para R36S

Explora el [índice de Ports by Dani](https://github.com/Riosporteador124/ports-by-dani#juegos) para encontrar otros juegos de lucha como Guilty Gear X2 #Reload y consultar sus requisitos.
