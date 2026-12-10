# Grimorio

**Grimorio** es una app de Android para llevar una partida de **Dragones y Mazmorras 5ª
edición** (reglas de 2014) desde el móvil, sin papeles ni hojas de cálculo. Está pensada para
la mesa de juego: funciona **sin conexión**, la pantalla no se apaga mientras está abierta y
los **dados se tiran agitando el móvil**.

Cada jugador lleva en ella a su personaje (o a varios): la ficha, lo que carga, el dinero, los
conjuros, las notas… Y consulta en el **Libro** las reglas oficiales libres del juego en
español.

> En el móvil se llama *Grimorio*; el proyecto y el paquete se llaman *AppRol*.

<p align="center">
  <img src="docs/capturas/objetos.jpg" width="200" alt="Objetos">
  <img src="docs/capturas/conjuros.jpg" width="200" alt="Conjuros">
  <img src="docs/capturas/ficha-combate.jpg" width="200" alt="Ficha: combate">
  <img src="docs/capturas/ficha-atributos.jpg" width="200" alt="Ficha: atributos">
</p>
<p align="center">
  <img src="docs/capturas/libro.jpg" width="200" alt="El Libro">
  <img src="docs/capturas/dados.jpg" width="200" alt="Dados">
  <img src="docs/capturas/tema-hechicero.jpg" width="200" alt="Tema del hechicero">
</p>
<p align="center"><i>Objetos · Conjuros · Ficha (combate y atributos) · El Libro · Dados ·
el tema del hechicero</i></p>

---

## Qué hace

### 🎒 Objetos y dinero
- **Inventario por personaje** en tres pestañas: lo que **lleva equipado**, lo que va en la
  **mochila** y lo que tiene **guardado** en otro sitio.
- Equipar, **vincular** (sintonizar) objetos mágicos, mover objetos de un personaje a otro,
  vender y comprar.
- **La bolsa**: el saldo en platino, oro, electro, plata y cobre, con los ingresos, los gastos
  y la lista de movimientos.
- Cada objeto lleva un icono según lo que es: una daga, unas botas, una capa, una poción…

### ✨ Conjuros
- Los conjuros del personaje, ordenados por nivel, con su tiempo de lanzamiento, alcance,
  duración, escuela y tirada.
- **Espacios de conjuro** como rombos: lanzar gasta uno, el **descanso largo** los recupera
  todos y un ritual pregunta si se lanza sin gastar.
- Arriba, la **magia del personaje**: clase lanzadora, aptitud, **CD de salvación** y **ataque
  de conjuro** (calculados si no se escriben).
- Los conjuros se buscan en el Libro o se apuntan a mano; los que no son del Libro se marcan
  como **«Personalizado»**.

### 📜 Ficha del personaje
La hoja de personaje entera, en cuatro pestañas y **calculada como la hoja oficial**:
- **Combate**: clase de armadura en un escudo, puntos de golpe en un corazón que **se vacía
  con el daño** (y late al curarse), iniciativa, velocidad, dados de golpe, temporales,
  inspiración, salvaciones contra muerte, ataques y armadura. Todo en una pantalla.
- **Atributos**: las seis características, las salvaciones y las 18 habilidades, con la
  competencia y la pericia. Cada una se tira con su dado, sumando lo que se haya apuntado
  aparte (una capa de protección, un anillo…).
- **Perfil** y **Rasgos**: raza, trasfondo, aspecto, personalidad, idiomas, dotes, rasgos de
  clase…
- Si lo escrito no cuadra con la cuenta, **avisa** en vez de cambiarlo.
- Las armas bien escritas («+6 1d8+3») tienen botones de **Atacar** y **Daño**.
- **PDF**: importa la ficha de la **hoja rellenable oficial**, rellena esa misma hoja con los
  datos de la app o saca una **ficha ilustrada** con el estilo de la app, lista para compartir.

### 📝 Notas
Notas del personaje y del grupo, con las más importantes fijadas arriba.

### 📖 El Libro (compendio)
Las reglas libres del juego (**SRD 5.1 en español**), dentro de la app y sin conexión:
- **317 criaturas** con su ficha de bestiario, y botones para tirar sus ataques y su daño.
- **319 conjuros**, **37 armas**, **13 armaduras** y **240 objetos mágicos**.
- Filtros por clase, nivel, tipo, rareza, sintonización… y buscador.
- **Añadir al personaje** con un toque, con avisos si no le corresponde: un conjuro de otra
  clase o de un nivel que aún no lanza, un arma sin competencia, un objeto que pide otra clase
  para sintonizarse…
- **Invocaciones**: las criaturas que trae un conjuro (*Conjurar animales*, *Encontrar
  familiar*…) se invocan, y se llevan sus puntos de golpe y sus ataques durante la pelea.
- **Enlazar**: los conjuros y objetos apuntados a mano se pueden cambiar por la versión oficial
  del Libro, sin perder lo que tenían escrito.

### 🎲 Dados
- **Dados en 3D con física de verdad**: botan, ruedan y chocan dentro de una bandeja. **El
  resultado es la cara que queda arriba**, no se decide antes.
- Se tiran **agitando el móvil**, tocando la bandeja o con un botón; al inclinar el móvil
  resbalan.
- d4, d6, d8, d10, d12, d20 y d100, varios a la vez, con **ventaja y desventaja**, críticos y
  pifias. Se guardan las tiradas favoritas.
- **Doce juegos de dados** (rubí, hueso, zafiro, obsidiana, fuego de dragón, galaxia…) y
  **nueve bandejas** de madera y cuero con grabados.
- Desde la ficha, el Libro o un arma, la tirada llega preparada a los dados.

### 🎨 Temas
**Catorce temas**: *Pergamino* (claro), *Grimorio* (oscuro) y doce inspirados en cada clase
(bárbaro, bardo, brujo, clérigo, druida, explorador, guerrero, hechicero, mago, monje,
paladín y pícaro). No cambian solo los colores: también la forma de las cajas, las esquinas,
los adornos y el fondo. Se puede seguir el modo del móvil o usar **el de la clase del
personaje**.

### 💾 Datos y copias
- Todo se guarda **en el propio móvil**.
- **Copia automática en Google Drive** (opcional), una al día, guardando las de los últimos
  15 días.
- **Importar** una partida desde una hoja de cálculo (.xlsx) o desde una copia de la app.
- La app **avisa cuando hay una versión nueva** y se actualiza desde Ajustes.

---

## Instalar

1. En el móvil Android, abre la página de
   [**Releases**](https://github.com/grevenilgh/AppRol/releases/latest) del proyecto.
2. Descarga **`AppRol.apk`** y ábrela. Android pedirá permiso para instalar apps de fuera de
   la tienda.
3. A partir de ahí, la propia app avisa de las versiones nuevas (en **Ajustes**).

---

## Para quien quiera tocar el código

Es una app de **Flutter** (Dart).

```bash
flutter test                                       # los tests
flutter build web --release && node tool/servir.js # verla en el navegador (puerto 8770)
flutter build apk --release                        # la APK de Android
```

- `lib/` tiene las pantallas y `lib/datos/` las reglas y el modelo de datos.
- `CLAUDE.md` es el mapa detallado del proyecto: qué hace cada fichero y por qué.
- **Publicación automática**: cada cambio que se sube a `main` pasa los tests, fabrica la APK
  firmada y crea una *release* nueva, con la versión que sube sola (0.1.1, 0.1.2…). Está en
  `.github/workflows/publicar.yml`.
- El Libro se genera desde el PDF oficial con los scripts de `tool/compendio/` (ver su
  `LEEME.md`).

---

## Créditos y licencias

- **Reglas del Libro**: *System Reference Document 5.1* en español, de Wizards of the Coast,
  bajo licencia [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/legalcode).
  Esta app no está afiliada ni respaldada por Wizards of the Coast. *Dungeons & Dragons* es
  marca de Wizards of the Coast.
- **Iconos**: [game-icons.net](https://game-icons.net), de Lorc, Delapouite y Carl Olsen,
  bajo licencia [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Ver
  `assets/iconos/LICENCIA.txt`.
- **Letras**: Cinzel, Cinzel Decorative, EB Garamond y Cormorant Garamond, bajo licencia SIL
  Open Font License (en `assets/fonts/`).
- **Texturas de madera y cuero** de los dados: [Poly Haven](https://polyhaven.com) (CC0).
