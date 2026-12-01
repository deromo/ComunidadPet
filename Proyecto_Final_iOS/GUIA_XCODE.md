# ComunidadPet

ComunidadPet es una app para iPhone que reúne en un solo mapa a las mascotas de una colonia: las que se perdieron, las que buscan hogar y los paseos en grupo. Quien pierde a su mascota publica una foto, la zona y su teléfono. Sus vecinos la ven en el mapa, saben a qué distancia está y pueden llamar o escribir con un toque.

Está hecha con SwiftUI y SwiftData, funciona en iOS 17 o posterior y guarda todo en el dispositivo.

---

## Contenido

1. [Abrir y ejecutar](#1-abrir-y-ejecutar)
2. [Requisitos del proyecto y dónde se cumplen](#2-requisitos-del-proyecto-y-dónde-se-cumplen)
3. [Recorrido por la app](#3-recorrido-por-la-app)
4. [Cómo está construida](#4-cómo-está-construida)
5. [Decisiones de diseño](#5-decisiones-de-diseño)
6. [Pruebas antes de entregar](#6-pruebas-antes-de-entregar)
7. [Capturas para el reporte](#7-capturas-para-el-reporte)
8. [Guion para la exposición](#8-guion-para-la-exposición)
9. [Limitaciones y siguientes pasos](#9-limitaciones-y-siguientes-pasos)

---

## 1. Abrir y ejecutar

1. Abre `ComunidadPet.xcodeproj` en Xcode 15 o posterior.
2. Elige el esquema **ComunidadPet** y un simulador de iPhone con iOS 17 o posterior.
3. Presiona `Cmd + B` para compilar y `Cmd + R` para ejecutar.
4. Para que la app calcule distancias en el simulador, activa una ubicación en **Features > Location > Custom Location**. Las publicaciones de ejemplo están en la Ciudad de México; con `19.4126, -99.1662` (colonia Roma) quedan entre 300 m y 4 km.

**En un iPhone físico:** en **Signing & Capabilities**, elige tu equipo de desarrollo y, si Xcode lo pide, cambia el identificador del paquete por uno propio.

**Ya viene configurado:**

- El texto del permiso de ubicación (`NSLocationWhenInUseUsageDescription`).
- Los tres sonidos (`silbato.mp3`, `ladrido.mp3`, `maullido.mp3`) en *Copy Bundle Resources*.
- El catálogo `Assets.xcassets` con el ícono de la app y el color de acento.

**Volver a ver la bienvenida:** borra la app del simulador y vuelve a ejecutarla. Así también se borran los datos guardados.

---

## 2. Requisitos del proyecto y dónde se cumplen

| Requisito | Cómo se cumple | Archivo |
| --- | --- | --- |
| Persistencia local | `PublicacionMascota` es un modelo de SwiftData. Crear, editar, marcar como resuelta y borrar sobreviven al cierre de la app. La foto se guarda con `@Attribute(.externalStorage)`. | `Models/PublicacionMascota.swift` |
| CRUD completo | Crear y editar en el formulario. Leer en la lista, el mapa y la ficha. Borrar deslizando la tarjeta o desde el menú de la ficha, con opción de deshacer. | `Views/FormularioPublicacionView.swift`, `Views/MuroPrincipalView.swift` |
| Sensor GPS (3.2) | `CLLocationManager` obtiene la ubicación y `CLGeocoder` la traduce a colonia. La distancia a cada publicación se calcula con `distance(from:)` y se muestra en el formato local ("a 1.2 km"). | `Services/LocationManager.swift` |
| Multimedia (3.4) | Cada publicación tiene un sonido para llamar a la mascota (`AVAudioPlayer`, suena aunque el iPhone esté en silencio) y una foto de la galería (`PhotosPicker`). | `Services/AudioManager.swift`, `Views/FormularioPublicacionView.swift` |
| Gestos | Deslizar las tarjetas para resolver, guardar o eliminar. En la foto ampliada: doble toque para acercar al punto tocado, pellizco, arrastre para moverla y deslizar hacia abajo para cerrar. | `Views/MuroPrincipalView.swift`, `Views/DetallePublicacionView.swift` |
| Validación de datos | Nombre, título y teléfono son obligatorios. El teléfono se formatea mientras se escribe y exige 10 dígitos. Si falta algo, el campo se marca en rojo con un mensaje y el cursor salta ahí. | `Views/FormularioPublicacionView.swift` |
| Mapa | MapKit para SwiftUI con pines por categoría, ubicación propia y botón de "Cómo llegar" que abre Apple Maps. | `Views/MapaComunidadView.swift` |

---

## 3. Recorrido por la app

La app tiene una sola pantalla, como Encontrar de Apple: el mapa ocupa el fondo y encima hay un panel que se desliza. El panel tiene tres alturas. La más baja deja ver solo el encabezado y casi todo el mapa, la de en medio es la normal y la más alta ocupa la pantalla.

### Bienvenida
Aparece solo la primera vez. Explica en tres puntos para qué sirve la app y para qué se usa la ubicación. El permiso del sistema se pide justo después, cuando ya se entiende por qué.

### Panel principal
- **Encabezado:** "Cerca de ti", la colonia detectada, el botón de filtro/ordenamiento y el botón amarillo para publicar.
- **Estados de la ubicación:** si se negó el permiso, en lugar de la colonia aparece un enlace para abrir Ajustes. Si todavía no se ha decidido, aparece "Permitir ubicación". También se puede deslizar la lista hacia abajo (*pull to refresh*) para actualizar el GPS.
- **Búsqueda:** recorre todas las categorías, porque quien busca "Max" no tiene por qué saber dónde quedó. Al tocarla, el panel sube a pantalla completa.
- **Categorías:** chips de Todas, Extraviados, Adopción y Paseos, cada uno con su contador. El chip elegido se ve levantado.
- **Filtro y ordenamiento:** filtra por Todas, Activas, Guardadas y Resueltas, y ordena por **Más recientes** o **Más cercanas** (usando distancia GPS en tiempo real). Si hay un filtro u orden activo, aparece una etiqueta para quitarlo con un toque, así nunca queda una lista vacía sin explicación.
- **Tarjetas:** foto grande, sello ("Se busca", "En adopción", "Paseo" o "Encontrado"), nombre, distancia, título y hace cuánto se publicó.
  - Deslizar a la derecha marca como resuelta.
  - Deslizar a la izquierda guarda o elimina.
  - Mantener presionado abre un menú con las mismas acciones, "Compartir texto" y **"Compartir cartel"** (genera una imagen neubrutalista lista para WhatsApp o imprimir).
- **Estados vacíos:** cada caso tiene su propio mensaje y un botón para salir de él: sin publicaciones, sin resultados, categoría vacía y filtro vacío. El primero ofrece cargar 4 publicaciones de ejemplo.

### Mapa
Muestra las mismas publicaciones que la lista, con los mismos filtros. Tocar un pin abre la ficha en el panel, centra el mapa en la mascota y el pin da un pequeño salto. Al cerrar la ficha se vuelve a encuadrar toda la colonia. Las publicaciones resueltas se ven en gris.

### Ficha de la mascota
- Foto con el sello, que se "estampa" al abrir la ficha. Al tocarla se abre a pantalla completa.
- Nombre, título y, si ya se resolvió, un aviso verde ("Esta mascota ya volvió a casa").
- **Tres acciones rápidas:**
  - **Sonido:** reproduce el sonido elegido con respuesta háptica y muestra ondas ecualizadoras animadas mientras suena.
  - **Ver en mapa:** baja el panel para mostrar dónde está y reencuadra el mapa en ese punto.
  - **Cómo llegar:** abre Apple Maps con la ruta a pie (o **Cartel** si no tiene coordenadas).
- **Datos de la ficha:**
  - Mascota, zona, distancia y hace cuánto se publicó.
  - Contacto: al tocar el teléfono aparecen Llamar, WhatsApp, Enviar SMS y Copiar.
  - Estado, con un botón para cambiarlo.
- **Barra inferior:**
  - **Llamar.**
  - **Mensaje:** con un toque abre Mensajes con un texto ya escrito según la categoría ("Hola, vi tu publicación sobre Max en ComunidadPet."); manteniendo presionado ofrece abrir directamente en **WhatsApp** o **SMS**.
- **Menú (···):** editar, marcar como resuelta, compartir texto, **compartir cartel**, copiar teléfono y eliminar. Eliminar pide confirmación y se puede deshacer.

### Formulario
- **Categoría:** tres botones grandes. Al cambiarla cambian los textos de ayuda y los ejemplos del formulario.
- **Foto:** de la galería. Se reduce a 1800 px en JPEG antes de guardarla, porque las fotos de la cámara pesan varios MB.
- **Mascota:** nombre, especie y edad.
- **Título:** si ya hay nombre y el título está vacío, la app sugiere uno ("Se busca a Max en Hipódromo Condesa") y se usa con un toque.
- **Ubicación:** un botón usa la ubicación actual y otro abre un **selector interactivo en el mapa** (`SelectorMapaView`) para colocar el pin exacto donde se vio a la mascota o será el paseo, incluso si no estás físicamente ahí. La colonia se llena sola con `CLGeocoder`.
- **Teléfono:** se le da formato mientras se escribe (55 1234 5678). Si se pega con lada de país (+52), se quita sola.
- **Sonido:** se puede escuchar cada opción antes de elegirla; al cerrar el formulario el audio se detiene solo.
- **Cerrar con cambios:** si hay cambios sin guardar, la app pregunta antes de descartarlos.
- **Al publicar:** la ficha nueva se abre sola y el mapa se centra en ella, para ver de inmediato cómo la verán los vecinos.

### Avisos
Cada acción confirma con un aviso breve en la parte de abajo (que también se puede descartar deslizando hacia abajo). Borrar y marcar como resuelta incluyen "Deshacer" y duran más para que dé tiempo de tocarlo.

---

## 4. Cómo está construida

```
ComunidadPetApp
└── MainTabContainerView          mapa de fondo + panel permanente (.sheet con tres alturas)
    ├── MapaComunidadView         pines, cámara y ubicación propia
    └── MuroPrincipalView         encabezado, búsqueda, chips y lista (NavigationStack)
        ├── DetallePublicacionView    ficha, acciones rápidas y VisorFoto
        └── FormularioPublicacionView crear y editar
```

**Datos**
- **Lecturas:** las vistas leen las publicaciones con `@Query`, así que cualquier cambio en SwiftData se refleja al instante en la lista y en el mapa.
- **Estado compartido:** `EstadoApp` guarda lo que comparten el mapa y el panel: categoría, filtro, publicación abierta y altura del panel. Por eso tocar un pin abre la ficha en el panel, y filtrar la lista también filtra el mapa.
- **Acciones:** `AccionesPublicacion` concentra guardar, resolver, eliminar y copiar teléfono, que se usan en tres pantallas distintas. Cada una da su respuesta háptica y su aviso.
- **Deshacer un borrado:** antes de borrar se guarda una copia en memoria (`CopiaPublicacion`). "Deshacer" la vuelve a insertar con el mismo identificador.

**Servicios**
- `LocationManager` pide el permiso, obtiene la ubicación con precisión de 100 m, traduce las coordenadas a colonia y formatea distancias.
- `AudioManager` reproduce los sonidos, avisa cuál está sonando para animar el botón y usa un tono del sistema si falta un archivo.

**Tema**
`Theme/DesignSystem.swift` reúne todo lo visual en un solo lugar:
- colores dinámicos para modo claro y oscuro;
- tipografía;
- las superficies neubrutalistas y el efecto al tocarlas;
- sellos, pines, chips, ondas animadas de audio y estados vacíos;
- avisos y el generador de carteles compartibles (`GeneradorCartel` con `ImageRenderer`);
- una caché de fotos reducidas.

La caché existe porque decodificar la foto completa en cada tarjeta trababa el scroll.

### Estructura de archivos

| Carpeta | Contenido |
| --- | --- |
| `App/` | Punto de entrada y apariencia de la barra de navegación. |
| `Models/` | `PublicacionMascota`, las categorías con sus textos y `CopiaPublicacion`. |
| `Services/` | `LocationManager` y `AudioManager`. |
| `Theme/` | Sistema de diseño. |
| `Views/` | Pantalla principal, mapa, panel, ficha, formulario y bienvenida. |
| `Resources/` | Sonidos y `Assets.xcassets`. |

---

## 5. Decisiones de diseño

**Una sola pantalla con mapa.** El problema de la app es geográfico: una mascota se pierde en un lugar y la encuentra alguien que pasa cerca. Por eso el mapa está siempre de fondo en vez de estar escondido en una pestaña. La forma de combinarlo con la lista se tomó de Encontrar de Apple, que resuelve justo eso: buscar algo perdido.

**La foto primero.** Lo que más importa es reconocer a la mascota, así que la foto es lo más grande de cada tarjeta.

**Neubrutalismo medido.** El estilo recuerda a un cartel de "Se busca" pegado en un poste: papel crema, tinta negra, bordes gruesos y sellos.
- Se aplica solo a lo que se toca: tarjetas, botones, chips, sellos y pines.
- Textos, formularios, menús y diálogos son los nativos de iOS, para que la app se sienta de iPhone y no se cargue visualmente.
- El amarillo se reserva para la acción principal.
- Coral, menta y azul cielo distinguen las tres categorías, siempre con texto negro encima, también en modo oscuro.

**Animaciones con un propósito.** La principal es la respuesta al tacto: la superficie baja y tapa su sombra con un rebote corto. Las demás solo marcan momentos importantes:
- el sello que se estampa al abrir una ficha o al resolverla;
- el pin que salta al elegirlo;
- el chip elegido que se levanta;
- la entrada de la bienvenida.

Ninguna se repite al hacer scroll, y todas se desactivan con **Reducir movimiento**.

**La app guía en cada paso.** Siempre hay una forma de avanzar:
- Ningún estado vacío deja a la persona sin salida: siempre hay un botón que explica qué hacer.
- Los errores del formulario dicen qué falta y llevan al campo.
- El permiso de ubicación se explica antes de pedirlo.
- Si se negó, la app ofrece ir a Ajustes en lugar de fallar en silencio.

**Accesibilidad.** Se usan los estilos de texto del sistema, así que todo crece con la letra grande. Hay etiquetas para VoiceOver en los botones que solo tienen ícono, colores con buen contraste en ambos modos y respuesta háptica en las acciones importantes.

---

## 6. Pruebas antes de entregar

**Compilación**
- [ ] `Cmd + B` termina sin errores. Revisa también las advertencias.

**Primer uso**
- [ ] Con la app recién instalada aparece la bienvenida. Al continuar, aparece el panel y después el permiso de ubicación.
- [ ] Con el panel vacío, "Ver con publicaciones de ejemplo" carga 4 publicaciones que también aparecen en el mapa.

**Lista y mapa**
- [ ] Al arrastrar el panel desde arriba, se acomoda en las tres alturas.
- [ ] Los chips y el filtro cambian la lista y el mapa al mismo tiempo.
- [ ] Al buscar "max", aparece la tarjeta aunque esté en otra categoría.
- [ ] Al deslizar una tarjeta a la derecha, se marca como resuelta. "Deshacer" la regresa.
- [ ] Al deslizar una tarjeta a la izquierda y eliminarla, "Deshacer" la regresa con sus datos y su foto.
- [ ] Al tocar un pin, se abre su ficha y el mapa se centra.

**Ficha**
- [ ] El sonido se reproduce y el botón se anima. Se escucha con el iPhone en silencio.
- [ ] La foto se abre a pantalla completa. El doble toque acerca, se puede mover arrastrando y se cierra deslizando hacia abajo.
- [ ] "Cómo llegar" abre Apple Maps. "Llamar" y "Mensaje" solo funcionan en un iPhone físico.
- [ ] Al eliminar desde el menú, pide confirmación, regresa a la lista y ofrece deshacer.

**Formulario**
- [ ] Al publicar vacío, se marca "Nombre" en rojo y el cursor salta ahí.
- [ ] Con un teléfono de 7 dígitos, aparece "Faltan 3 dígitos".
- [ ] Al escribir solo el nombre, aparece la sugerencia de título.
- [ ] Al publicar con foto y ubicación, se abre la ficha nueva y aparece en el mapa.
- [ ] Al cancelar con cambios, la app pregunta antes de descartar.

**Casos especiales**
- [ ] Con el permiso de ubicación negado (Ajustes > ComunidadPet > Ubicación > Nunca), aparece el enlace a Ajustes y las distancias dicen "Activa tu ubicación para verla".
- [ ] Al cerrar la app por completo y volverla a abrir, los datos siguen ahí.
- [ ] Repite un recorrido en modo oscuro y con letra grande (Ajustes > Accesibilidad > Pantalla y tamaño de texto).

---

## 7. Capturas para el reporte

1. **Pantalla principal:** el mapa con el panel a media altura y una tarjeta deslizada mostrando sus acciones.
2. **Formulario:** con foto de la galería, ubicación y el teléfono completo.
3. **Ficha:** con el sonido reproduciéndose.
4. **Foto ampliada:** acercada con doble toque.
5. **Persistencia:** la app cerrada y vuelta a abrir, con las mismas publicaciones.
6. **Opcional:** la misma pantalla principal en modo oscuro.

Para tomar capturas en el simulador: `Cmd + S`.

---

## 8. Guion para la exposición

Unos 4 minutos.

1. **El problema (30 s).** Cuando una mascota se pierde, los avisos quedan dispersos en grupos de WhatsApp y carteles. ComunidadPet los junta en un mapa de la colonia.
2. **Pantalla principal (45 s).** Mostrar el mapa con el panel, cambiar de categoría y ver cómo cambian a la vez la lista y los pines. Buscar "Max".
3. **Una ficha (60 s).**
   - Tocar un pin.
   - Reproducir el sonido (requisito de multimedia).
   - Abrir la foto y acercar con doble toque y arrastre (gestos).
   - Mostrar la distancia calculada con el GPS.
4. **Publicar (60 s).**
   - Intentar publicar vacío para mostrar la validación.
   - Llenar con foto y ubicación.
   - Mostrar que la ficha se abre sola en el mapa.
5. **Gestión (30 s).** Deslizar una tarjeta para marcarla como encontrada, eliminar otra y deshacer.
6. **Persistencia (15 s).** Cerrar la app desde el selector de apps, volver a abrirla y mostrar que todo sigue ahí.

Si preguntan por el diseño: la base es Encontrar de Apple porque el problema es encontrar algo perdido, y el estilo es el de un cartel de "Se busca".

---

## 9. Limitaciones y siguientes pasos

**Limitaciones actuales**
- **Los datos son locales.** Cada iPhone ve solo sus propias publicaciones. Para que la comunidad sea real, el siguiente paso es sincronizar con CloudKit (base de datos pública de iCloud). Para eso hace falta una cuenta del Apple Developer Program.
- **Solo iPhone.** El panel deslizable no tiene equivalente directo en iPad. Una versión para iPad usaría una barra lateral con la lista y el mapa al lado.
- **Fotos solo de la galería.** Todavía no se puede tomar la foto con la cámara desde la app.

**Ideas para una siguiente versión**
- **Avistamientos:** que un vecino marque "La vi aquí" con hora y lugar, para dibujar en el mapa el recorrido probable de la mascota.
- **Código QR en el cartel:** agregar al cartel compartible un enlace universal o código QR que abra directamente la ficha en la app cuando se sincronice con CloudKit.
- **Notificaciones:** avisar cuando se publique una mascota perdida cerca.
- **Más datos de la mascota:** recompensa, señas como el collar, el tamaño o si tiene chip, y fecha y hora en que se perdió.
