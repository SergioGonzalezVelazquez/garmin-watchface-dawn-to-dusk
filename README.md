# Dawn to Dusk

Esfera digital para el Garmin Venu 4 de 41 mm, hecha con Connect IQ. El sol cruza el mar desde el amanecer hasta el ocaso, con el cielo cambiando de color, y de noche lo hace la luna con su fase real.

![Dawn to Dusk a distintas horas del día](docs/preview.png)

Muestra hora, fecha, pulso, pasos, batería corporal y horas de recuperación; y del tiempo, temperatura actual, máxima y mínima, viento (km/h), probabilidad de lluvia e índice UV.

## 1. Instalar (solo la primera vez)
1. **Java** (17 o posterior): https://adoptium.net
2. **Visual Studio Code**: https://code.visualstudio.com
3. **SDK Manager de Garmin**: https://developer.garmin.com/connect-iq/sdk/
   Ábrelo, entra con tu cuenta de Garmin, descarga el SDK más reciente y márcalo como activo.
   En la pestaña de dispositivos (Devices) descarga **Venu 4 41mm**.
4. En VS Code, abre Extensiones, busca **Monkey C** (de Garmin) e instálala.
5. Pulsa Ctrl+Shift+P (Mac: Cmd+Shift+P) y ejecuta **Monkey C: Verify Installation**.
6. Igual, ejecuta **Monkey C: Generate a Developer Key** y guarda la clave fuera de esta carpeta.
   Consérvala: la necesitarás para actualizar la esfera.

## 2. Probarla en el ordenador
1. En VS Code: Archivo > Abrir carpeta, y elige `EsferaCielo`.
2. Abre `source/CieloView.mc`, pulsa F5 y elige **venu441mm**.
3. Se abre el simulador. Desde sus menús puedes simular hora, pulso y tiempo.
   Que algún dato salga como `--` en el simulador es normal.

## 3. Pasarla al reloj
1. Ctrl+Shift+P > **Monkey C: Build for Device** > venu441mm, y elige una carpeta. Se crea un archivo `.prg`.
2. Conecta el reloj por USB.
   - Windows: aparece en el Explorador de archivos.
   - Mac: hace falta una app para transferir archivos, por ejemplo OpenMTP (https://openmtp.ganeshrvel.com). Cierra antes Garmin Express.
3. Copia el `.prg` en la carpeta `GARMIN/Apps` del reloj.
4. Desconéctalo. En la esfera, desliza a la izquierda, entra en Esfera y elige **Dawn to Dusk**.

## Cambiar cosas
En `source/CieloView.mc`, arriba del todo:
- **Colores de los textos**: líneas que empiezan por `C_`.
- **Colores del cielo y el mar**: `NOCHE`, `ALBA`, `AMANECER`, `MANANA`, `DIA`, `TARDE`, `ATARDECER`, `CREPUSCULO`.
- **Qué datos se ven**: funciones `dibujarDatos` y `dibujarTiempo`.

## Si algo falla
Copia el texto del error de la pestaña Terminal o Problemas de VS Code y pégalo en el chat.

Fuente: Jost (licencia SIL Open Font License).
