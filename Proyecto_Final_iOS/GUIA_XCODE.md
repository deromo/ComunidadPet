# Guía de Integración y Ejecución en Xcode — ComunidadPet

## Abrir el proyecto incluido (Mac)

El repositorio ya incluye `ComunidadPet.xcodeproj` con el código Swift, SwiftData, los tres audios y el permiso de ubicación configurados. Los pasos 1 a 4 de esta guía quedan como referencia para reconstruirlo desde cero.

1. Abre `Proyecto_Final_iOS/ComunidadPet.xcodeproj` en Xcode.
2. Selecciona el esquema **ComunidadPet** y un simulador con **iOS 17 o posterior**.
3. Presiona **Cmd + B** para compilar y **Cmd + R** para ejecutar.
4. Configura una ubicación simulada y continúa con las pruebas y capturas del paso 5.

Para ejecutar en un iPhone físico, selecciona tu equipo de desarrollo en **Signing & Capabilities** y usa un identificador de paquete disponible para tu cuenta. El simulador no requiere configurar un equipo.

Validado en Mac con Xcode 27: compilación correcta y ejecución en iPhone 12 con iOS 18.6. Se comprobó registro con foto y GPS simulado, swipe, zoom/arrastre y persistencia después de terminar y reabrir la app. El botón de audio se pulsó, pero no se confirmó auditivamente la reproducción.

---

¡Hola! Toda la programación de la aplicación (pantallas, base de datos local, sensor GPS, gestos táctiles y validaciones) ya está lista dentro de las carpetas `App`, `Models`, `Services` y `Views`, junto con los efectos de sonido dentro de `Resources`.

**No es necesario escribir código nuevo.** Solo debes seguir estos 5 pasos en tu Mac para crear el proyecto oficial de Xcode, conectar los archivos y probar la app.

## Paso 1: Crear el proyecto base en Xcode

1. Abre **Xcode** en tu Mac y selecciona **Create New Project...**
2. En la pestaña **iOS**, elige la plantilla **App** y haz clic en *Next*.
3. Configura el proyecto con exactamente estos datos:
   * **Product Name:** `ComunidadPet`
   * **Interface:** `SwiftUI`
   * **Language:** `Swift`
   * **Storage:** `SwiftData` *(Muy importante seleccionar esta opción)*
4. Guarda el proyecto en una carpeta limpia de tu Mac.
5. Una vez abierto Xcode, en el panel izquierdo (*Project Navigator*), **elimina** los archivos de ejemplo que genera Xcode por defecto:
   * `Item.swift` (Move to Trash)
   * `ContentView.swift` (Move to Trash)
   * `ComunidadPetApp.swift` (Move to Trash, ya que usaremos el nuestro).

## Paso 2: Importar el código fuente y recursos

1. Abre en el **Finder** la carpeta compartida del proyecto (`ComunidadPetIOS`).
2. Selecciona las carpetas **`Models`**, **`Services`**, **`Views`**, **`Resources`** y el archivo **`ComunidadPetApp.swift`** (que está dentro de `App/`).
3. Arrástralos directamente hacia el panel izquierdo de Xcode, soltándolos dentro de la carpeta principal `ComunidadPet`.
4. En la ventana emergente de opciones de importación:
   * Marca la casilla **Copy items if needed** (o selecciona *Copy files to destination* según tu versión de Xcode).
   * En *Added folders*, selecciona **Create groups**.
   * Asegúrate de que la casilla del target **`ComunidadPet`** esté marcada.
   * Haz clic en **Finish**.

## Paso 3: Configurar permiso de GPS (`Info.plist`)

Para que iOS permita usar el sensor de ubicación sin cerrar la app:

1. Haz clic en el icono azul del proyecto **`ComunidadPet`** en la parte superior del panel izquierdo.
2. En el panel central, selecciona el Target **`ComunidadPet`** y ve a la pestaña **Info**.
3. En la sección *Custom iOS Target Properties*, pasa el cursor sobre cualquier fila y haz clic en el botón **`+`**.
4. Busca y selecciona la clave:
   * **`Privacy - Location When In Use Usage Description`**
5. En la columna **Value** (a la derecha), escribe el siguiente mensaje:
   * `Necesitamos tu ubicación para registrar el punto de avistamiento y calcular la distancia hacia las mascotas.`

## Paso 4: Verificar los archivos de audio en el paquete (`Copy Bundle Resources`)

Los archivos `ladrido.mp3`, `maullido.mp3` y `silbato.mp3` ya vienen incluidos dentro de la carpeta **`Resources`**. Para confirmar que Xcode los empaquetará correctamente al compilar:

1. Selecciona el icono azul del proyecto **`ComunidadPet`** en el panel izquierdo y elige el Target **`ComunidadPet`**.
2. Ve a la pestaña **Build Phases** y despliega la sección **Copy Bundle Resources**.
3. Verifica que aparezcan listados los tres archivos:
   * `ladrido.mp3`
   * `maullido.mp3`
   * `silbato.mp3`
4. Si alguno no aparece, haz clic en el botón **`+`** de esa misma sección y agrégalos desde la carpeta `Resources` del proyecto.

## Paso 5: Compilar, probar y generar entregables

1. **Compilar:** Presiona **`Cmd + B`** para verificar que todo compila sin errores. *(Si aparece algún aviso menor, avisa al equipo para revisarlo).*
2. **Ejecutar:** Selecciona un simulador (ej. *iPhone 16* o *iPhone 15*) o conecta un iPhone físico por cable USB y presiona **`Cmd + R`**.
3. **Simular GPS (si usas el simulador):** En el menú superior de la Mac, ve a **Features > Location > Apple** (o *Custom Location*) para que el sensor calcule distancias reales.
4. **Tomar capturas para el PDF:**
   * Captura 1: Pantalla principal mostrando las 3 categorías (`Extraviados`, `Adopción`, `Paseos`) y el gesto *Swipe* deslizando una tarjeta.
   * Captura 2: Formulario de registro con una foto cargada de galería y coordenadas GPS.
   * Captura 3: Vista de detalle con la foto ampliada mediante *Doble Tap / Drag* y el botón de audio.
   * Captura 4: Prueba de persistencia (cerrar la app por completo y volverla a abrir mostrando que los registros siguen ahí).
5. **Empaquetar el código:** Cierra Xcode, ve al Finder y comprime toda la carpeta del proyecto (la que contiene `ComunidadPet.xcodeproj` y las carpetas de código) en un archivo **`.zip`** para la entrega final.

## Resumen rápido para la exposición (¿Cómo funciona el código?)

* **`PublicacionMascota.swift`:** Modelo de `@Model` en `SwiftData` que guarda texto, coordenadas y la foto (`Data`) de forma persistente en el dispositivo.
* **`LocationManager.swift`:** Gestiona `CLLocationManager` para obtener la ubicación y calcular los metros/kilómetros de distancia (`distance(from:)`).
* **`AudioManager.swift`:** Usa `AVAudioPlayer` para reproducir los sonidos asociados a cada ficha.
* **`MuroPrincipalView.swift`:** Lista filtrable por categoría y búsqueda, con gesto `.swipeActions` para eliminar o marcar como resuelto.
* **`FormularioPublicacionView.swift`:** Formulario CRUD con `PhotosPicker` (galería) y validación de campos obligatorios y teléfono a 10 dígitos.
* **`DetallePublicacionView.swift`:** Ficha detallada con gestos `.onTapGesture(count: 2)` (zoom) y `DragGesture` (arrastre) sobre la fotografía.