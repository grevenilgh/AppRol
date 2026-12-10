# Proyecto: AppRol

App de Android (Flutter) para llevar una partida de rol de D&D 5e desde el móvil: inventario,
dinero, conjuros, ranuras, notas y ficha de cada personaje, más **dados animados** que se tiran
agitando el móvil. Es la versión de móvil de la app web `C:\git\AppInventarioRol` (Apps Script +
Google Sheets), que sigue viva en su repositorio.

## Contexto imprescindible

- El usuario juega y lleva el inventario del grupo. **No es programador**: las explicaciones se le
  dan en español, claras y sin jerga.
- **Para decidir diseño quiere ver las opciones montadas y con captura**, no descritas. Y le
  gustan los diseños **recargados**: la primera tanda de maquetas le pareció demasiado simple.
- Este repositorio es **público** (<https://github.com/grevenilgh/AppRol>): **nunca** meter datos
  reales de la partida. `AppInventarioRol.xlsx` (la hoja de Google bajada, que dejó el usuario
  para probar), `datos-reales/` y `docs/maquetas/` (capturas con sus datos) están en
  `.gitignore`. Los datos de ejemplo salen de `inventario-app/local/ejemplo.js` de la app web.
  **Excepción** (2026-12-10, lo autorizó el usuario): las capturas del README
  (`docs/capturas/`) salen con su personaje; «son datos de un juego, no tengo problemas».
- La biblioteca de conjuros de la web era OGL 1.0a + CC-BY-4.0: si algún día se trae, incluir el
  **texto de la licencia OGL** en el repositorio y en la pantalla «Acerca de». Ver
  `datos/FUENTES.md` en la app web.
- Las reglas de comportamiento de la app web (su `CLAUDE.md`, `docs/DECISIONES.md`) valen aquí
  mientras no se diga otra cosa: la ficha no calcula nada, los vínculos no tienen tope, etc.
- **Modelo a seguir para la infraestructura**: `C:\git\mtglifecounter` (Flutter). De ahí salen
  el aviso de actualización (`lib/updater.dart`, ya copiado), y de ahí se copiarán la
  publicación con GitHub Actions (`.github/workflows/publicar.yml`), el movimiento de la mano
  (`lib/hand_motion.dart`) y el dado en 3D (`lib/draws.dart`).

## Plan acordado (por fases)

1. ~~Elegir estilo~~: hecho. Pergamino (claro) y Grimorio (oscuro).
2. ~~Esqueleto de la app~~: hecho (temas, Ajustes, navegación, aviso de actualización).
3. Pasar las pantallas de la app web: objetos, dinero, conjuros, ranuras, notas, ficha, biblioteca.
4. Dados en 3D (d4, d6, d8, d10, d12, d20, d100; varios a la vez; ventaja y desventaja)
   agitando el móvil.
5. Datos en el móvil + copia de seguridad en el Google Drive del usuario.
6. Importar los datos de la hoja actual (botón «Exportar todo» en la app web) y el PDF de la ficha.
7. APK automática con GitHub Actions (hecho: `publicar.yml`).

## Mapa de ficheros

| Fichero | Qué es |
|---|---|
| `lib/main.dart` | Arranque: carga Ajustes, busca actualizaciones, mantiene la pantalla encendida y elige el tema |
| `lib/estilo.dart` | Los temas: `pergamino` (claro) y `grimorio` (oscuro). Las pantallas no llevan colores a mano. `arcano` es la maqueta descartada: no se ofrece |
| `lib/fondo.dart` | El fondo de pantalla de cada tema, dibujado |
| `lib/adornos.dart` | Marcos de tarjeta, placas, emblemas, sellos, monedas, bandeja de dados y barra: todo dibujado, sin imágenes |
| `lib/dado_dibujo.dart` | Los dados dibujados en plano, con las caras sombreadas |
| `lib/ajustes.dart` | Lo que se elige en Ajustes (tema, pantalla encendida), guardado en el móvil |
| `lib/ajustes_page.dart` | La pantalla de Ajustes, con «Acerca de» y las actualizaciones |
| `lib/inicio.dart` | La pantalla principal: las cinco secciones y la barra de abajo |
| `lib/datos/modelo.dart` | El modelo: Personaje, Objeto, Movimiento, monedas en cobre, `norm()`, `uid()`. **Mismas columnas que la hoja de Google** al guardar |
| `lib/datos/partida.dart` | Toda la partida en memoria + guardado en el móvil (`partida.json`). Aquí viven las reglas: equipar, vincular, mover, vender, comprar, renombrar |
| `lib/piezas.dart` | Piezas comunes con el tema puesto: `Tema.of`, `Pagina`, `Boton`, `Campo`, `Interruptor`, `Opciones`, `hoja()`, `confirmar()`, `aviso()` |
| `lib/objetos_page.dart` | Objetos: tres pestañas (la misma lista filtrada), buscador, tarjetas que se despliegan con sus acciones |
| `lib/objeto_form.dart` | Añadir, comprar o editar un objeto |
| `lib/dinero_page.dart` | La bolsa: saldo, ingreso, gasto y movimientos |
| `lib/personajes.dart` | Cambiar de personaje, crearlo, editarlo, archivarlo |
| `lib/cabecera.dart` | Lo común de las secciones por personaje: `CabeceraPersonaje`, `SinPersonajes`, `Chapa`, `Pestana`, `BotonAnadir` |
| `lib/conjuros_page.dart`, `lib/conjuro_form.dart` | Conjuros: espacios de conjuro (rombos), lista por nivel, lanzar, preparar; y el formulario |
| `lib/notas_page.dart` | Notas del personaje y del grupo, y su formulario |
| `lib/ficha_page.dart`, `lib/ficha_adornos.dart` | La ficha en cuatro pestañas (Combate, Atributos, Perfil, Rasgos) y sus adornos dibujados: cinta, escudo, corazón, calavera, medallón |
| `lib/datos/ejemplo.dart` | Conjuros, espacios, notas y ficha de ejemplo. GENERADO desde el `ejemplo.js` de la app web |
| `tool/excel_a_json.dart` | Pasa el Excel real a `datos-reales/partida.json` para probar en el navegador (`dart run tool/excel_a_json.dart`) |
| `test/resto_test.dart` | Tests de las reglas de conjuros, espacios, notas y ficha |
| `lib/datos/ficha_pdf.dart`, `lib/ficha_pdf_hoja.dart` | Importar la ficha de la hoja rellenable en PDF (el lector de la web pasado a Dart) y su pantalla de revisión. Tests en `test/ficha_pdf_test.dart` |
| `lib/datos/pdf_cifrado.dart` | Leer PDF protegidos sin contraseña de apertura (RC4, AES-128, AES-256) y `objetosDelPdf`: todos los objetos legibles, con los flujos de objetos abiertos. Lo usan el importador y el relleno |
| `lib/datos/hoja_oficial.dart` | La hoja oficial: traduce los nombres de casilla de la 4.5 a los de la web (conjuros por POSICIÓN), saca los valores de la ficha (`valoresParaHoja`) y los escribe (`rellenarHoja`, añadiendo al final del PDF, cifrado igual). Tests en `test/hoja_oficial_test.dart` |
| `lib/datos/ficha_ilustrada.dart` | La ficha en PDF con el estilo de la app (paquete `pdf`, letras de la app) |
| `lib/ficha_exportar.dart` | El menú del botón PDF de la Ficha: ficha ilustrada, rellenar la hoja oficial (la hoja en blanco la elige el usuario una vez y se guarda en el móvil) e importar. Comparte con `share_plus` |
| `tool/ficha_pdf_maqueta_test.dart`, `tool/hoja_rellena_maqueta_test.dart`, `tool/hoja_real_test.dart` | Sacan los PDF con los datos reales a `docs/maquetas/` para verlos (no son tests de verdad) |
| `lib/datos/copia_drive.dart` | Copia automática en Google Drive (carpeta «Grimorio», una por día, 15 días). Tests con un Drive de mentira en `test/copia_drive_test.dart`. Registro en Google: `docs/DRIVE.md` |
| `lib/muestras.dart` | **Provisional**: Dados de muestra (tirada fija, botones que no hacen nada). Se sustituye en la fase 4 |
| `lib/updater.dart`, `lib/update_badge.dart` | Aviso de versión nueva e instalación de la APK. Copiados de mtglifecounter |
| `android/.../MainActivity.kt` | Abre el instalador de Android con la APK descargada (canal `approl/update`) |
| `assets/fonts/` | Las letras (Cinzel, Cinzel Decorative, EB Garamond, Cormorant Garamond) y sus licencias OFL. Las baja `tool/bajar-letras.js` |
| `tool/servir.js` | Sirve `build/web` en <http://localhost:8770>. Con `?e=a` o `?e=b` fuerza un tema y con `?p=0` a `?p=4` abre una sección (0 Objetos, 1 Conjuros, 2 Ficha, 3 Notas, 4 Dados). Sirve también `datos-reales/partida.json` si existe |
| `test/app_test.dart` | Tests: ajustes, actualizaciones y la app en los dos temas y dos tamaños, con las letras de verdad |
| `test/partida_test.dart` | Tests de las reglas de datos (las mismas que la app web) |

## Reglas

- **Dos temas**: Pergamino (claro) y Grimorio (oscuro). Por defecto sigue al móvil; en Ajustes
  se fija uno. Todo color sale de `Estilo`; todo adorno, de `adornos.dart`.
- **La pantalla no se apaga** mientras la app está abierta: activado por defecto y se quita en
  Ajustes (lo pidió el usuario).
- **Las letras van dentro de la app** (no el paquete google_fonts): en la mesa puede no haber
  conexión, y además así los tests miden con las letras de verdad.
- **Los tests cargan las letras reales** (`cargarLetras` en `test/app_test.dart`): con la letra
  de los tests, más ancha, los desbordamientos no dirían nada. Cazó dos reales a 320 px.
- **La firma es la clave de depuración del PC del autor**, la misma que mtglifecounter (huella
  SHA-256 `e451460b…b889`). Con otra, Android no deja actualizar encima.
- **Publicación automática** (`.github/workflows/publicar.yml`, 2026-12-10): cada push a
  `main` pasa los tests, fabrica `AppRol.apk` firmada con la clave del PC (secreto
  `ANDROID_KEYSTORE_BASE64`, que pone el usuario en Settings → Secrets and variables →
  Actions), comprueba la huella y crea la release `v<versión>-<número>`; la app la ve en
  Ajustes y se actualiza. **La versión que se ve sube sola** (0.1.1, 0.1.2…: los dos primeros
  números de `pubspec.yaml` y el tercero, cuántas etiquetas `v0.1.*` hay; para pasar a 0.2 se
  cambia `pubspec.yaml`). **El número de compilación es commits + 100** (antes se instalaron a
  mano hasta la 23): no bajar nunca ese 100. Las instalaciones por adb deben llevar un número mayor que la
  última release, o la app avisará de una «nueva» que es más vieja.
  **No hacer commit ni push sin que lo pida**: subir a `main` es publicar.
- Se prueba en el móvil del usuario por **depuración inalámbrica** (adb pair, adb connect) e
  instalando con adb install -r.
- **Los datos se guardan con las columnas de la hoja** (`PERSONAJES`, `OBJETOS`, `DINERO`…): así
  importar la hoja, exportar y la copia de seguridad son el mismo formato. Las pestañas que la
  app aún no maneja (conjuros, ficha, notas…) se conservan tal cual en `Partida.otras`.
- **Reglas de la web que ya están aquí y tienen test**: filas enlazadas por NOMBRE con `norm()`;
  las tres pestañas son la misma lista (`Objeto.zona`, el estado manda sobre equipado); vincular
  equipa y desequipar suelta el vínculo; vínculos sin tope; dinero en cobre; renombrar arrastra;
  quien tiene filas no se borra, se archiva; `uid()` nunca parece un número.
- **Todo cambio de datos pasa por `Partida`**, que avisa a las pantallas y guarda sola (a los
  300 ms). En los tests de pantalla hay que dejar pasar ese tiempo (`pump` de 400 ms).
- **No usar los diálogos de Material**: `hoja()`, `confirmar()` y `aviso()` de `piezas.dart`.
- **Ojo con los parches por script**: en JavaScript, `String.replace` interpreta `$'` y `$&` en
  el texto nuevo (duplicó medio fichero una vez). Mejor la herramienta Edit.
- **Ojo en la consola (Git Bash)**: no pasar texto con comillas invertidas dentro de comillas
  dobles (las ejecuta como órdenes). Para escribir ficheros, la herramienta Write.

## Comandos

```bash
flutter analyze
flutter test
flutter build web --release && node tool/servir.js   # verla en el navegador (puerto 8770)
flutter build apk --release --build-number 1         # APK de Android
```

## Estado

(2026-11-28) Esqueleto hecho y **Objetos, Dinero y Personajes funcionando de verdad**, con los
datos guardados en el móvil. Dados es de muestra; Conjuros, Ficha y Notas dicen «Próximamente».
47 tests en verde (ahora 110). Instalada en el Pixel 9a del usuario (por wifi), donde arranca vacía: sus
datos reales solo se ven en el navegador del PC.

**Importar y guardar copia ya están** (Ajustes → Datos): `lib/datos/importar.dart` lee el .xlsx
bajado de la hoja de Google (con `archive` + `xml`, sin el catálogo) o una copia .json de la
propia app; enseña un resumen y pide confirmar antes de sustituir. 56 tests; uno corre contra el
Excel real del usuario si está en la carpeta (7 personajes, 53 objetos, 12 movimientos).
El Excel está copiado en la carpeta Descargas de su móvil; **falta que él haga la importación**
(el selector de ficheros de Android no se ha probado).

La importación en el móvil **funcionó** (lo confirmó el usuario): ya tiene su partida real allí.

**Iconos del menú**: no le gustaban los de Material. Eligió entre tres juegos montados el de
mochila, varita, pergamino, dados y pluma, de game-icons.net (CC BY 3.0, Lorc y Delapouite,
citados en «Acerca de» y en `assets/iconos/LICENCIA.txt`). Los SVG de `assets/iconos/` NO van
en la app: `tool/generar-iconos.js` los convierte en `lib/iconos_datos.dart` y `IconoRol`
(`lib/iconos.dart`) los pinta del color que toque. Para más iconos de rol, sacarlos de ahí
(no se pudo usar flutter_svg: choca con la versión de `xml`).

**Dados hechos** (fase 4), en `lib/dados/` y `lib/dados_page.dart`:
- `tirada.dart`: las reglas (fórmula, ventaja/desventaja solo en d20, d100, crítico y pifia).
- `poliedros.dart`: los dados en 3D de verdad. Las caras se sacan solas de los vértices; el d10
  es un trapezoedro pentagonal; el d4 se lee por el vértice. `giroPara(valor)` deja el número
  mirando al frente (hay test de que ningún otro lo tapa).
- `mesa.dart`: **física de verdad** (el usuario rechazó la primera versión, una animación
  grabada: «acartonado»). Dados con peso que botan, ruedan, chocan con paredes y entre ellos,
  y se mueven con el acelerómetro (inclinar = resbalan; sacudir = saltan; una sacudida fuerte
  cuenta como tirada). **El resultado NO se decide antes: se lee la cara que queda arriba.**
  Es justo porque cada lanzamiento empieza con un giro al azar uniforme (hay test: 1.800 d6).
  `Formula.deMesa` dice qué dados físicos hay (d100 = dos d10; d20 con ventaja = dos d20) y
  `Formula.resultadoDe(valores)` saca la tirada.
- `bandeja.dart`: el reloj de la física (solo corre mientras algo se mueve), el sensor y el
  pintado: resina con canto biselado, brillo y números grabados (`letra3d.dart`). Cada bandeja
  lleva su juego: rubí/oro, marfil/tinta, zafiro/blanco. **El 6 y el 9 llevan raya debajo en
  todos los dados** (lo pidió el usuario).
- `modelos.dart`: **doce juegos de dados** (`modelosDeDado`: rubí, hueso, zafiro, esmeralda,
  amatista, obsidiana, oro viejo, acero, galaxia, fuego de dragón, bosque feérico, hielo) y
  `pintarDado3D`, que los pinta todos: lisos, veteados de dos colores (`segunda`), con
  purpurina o de metal. Hay un test de **contraste del número** contra la cara (cazó dos).
- **Ocho bandejas** (`Tapete`): cada una es madera + cuero teñidos y un `_Dibujo` grabado
  (d20, runas, mapa, sol, rosa de los vientos, mazmorra) y, si acaso, cenefa en el canto.
- **Dados y bandeja se eligen en la propia pantalla de Dados** (icono de la paleta), con
  muestras pintadas de verdad, y se guardan en `Ajustes` (`dado`, `tapete`). Lo pidió el
  usuario; en Ajustes ya no está la bandeja.
- **Ajustes de la física pedidos por el usuario tras probarla**: dados pequeños (radio máximo
  = 12,5 % del lado corto) para que tengan sitio; salto de casi medio segundo y «techo» alto
  (7 radios) para que boten y den tumbos en vez de «topar arriba».
- La ventaja y la desventaja **solo duplican los d20** (SRD 5.1); el usuario preguntó si debía
  ser a todos los dados y se le explicó que no.
- `bandeja_fondo.dart`: la caja vista desde arriba con **fotos de madera y cuero** (Poly Haven,
  CC0, en `assets/texturas/`) teñidas, paredes con sombra y grabado en relieve. Tres modelos
  (`Tapete`: roble con d20, nogal con círculo rúnico y cenefa de oro, cerezo con mapa), que
  salen de fotos de bandejas reales que mandó el usuario. Se elige en Ajustes.
- **La bandeja ocupa todo el sitio que sobra** (lo pidió el usuario): el resultado va dentro de
  ella y los controles, compactos, debajo. Tocar la bandeja también tira.
- Lo quiere **realista y que llame la atención**: en esta parte sí valen fotos (texturas).
- Se recuerdan la última fórmula y las tiradas guardadas (SharedPreferences `dados_v1`).
- Sin probar aún: el agitado con el sensor en el móvil real. Sin hacer: sonido, tirar desde la
  ficha, dados de colores.

**Ideas para la Ficha** (el usuario mandó una decena de fichas ilustradas como inspiración, no
para copiarlas): nombre en una cinta, CA en un escudo, PG en un libro abierto, iniciativa y
velocidad en un frasco o en letreros, monedas en redondeles apilados, características en
medallones con cinta, salvaciones contra muerte con corazones y calaveras, cabecera ilustrada
según la clase (instrumentos para el bardo, dragones, calaveras), fondo de acuarela.

**Fase 3 hecha** (2026-11-28, trabajando solo mientras el usuario no estaba; **él aún no la ha
visto ni opinado**): Conjuros, Ficha y Notas funcionan de verdad. 110 tests. Instalada en su
Pixel (build 9), donde se ve con su partida real.
- `Partida` tiene ya listas con clase para `conjuros`, `ranuras`, `notas` y `ficha`; en
  `otras` solo queda lo que la app no maneja (FOTOS).
- **La biblioteca de conjuros ya no existe** (2026-12-10, la quitó el usuario: «los conjuros
  los meteré yo a mano si no están en el libro»). Se buscan en el Libro («Buscar en el Libro»
  en Conjuros salta a su pestaña) o se apuntan a mano. `Partida.conjurosOficiales` son los
  del Libro (los pone `main.dart`); con ellos se completa la importación del PDF y se marca
  «Personalizado» lo que no está en el Libro (`esPersonalizado`). El `CATALOGO` del Excel se
  ignora y el `biblioteca.json` viejo se queda en el móvil sin usar. Los conjuros de los
  personajes son copias: no se perdió ninguno (comprobado con su partida: 17 → 17). Lo
  especial (de otros libros) irá más adelante en su hoja de Drive, y saldrá en el Libro.
- Espacios de conjuro: se guardan los GASTADOS; lanzar gasta el primero libre de su nivel o
  más; un ritual pregunta si se lanza sin gastar; descanso largo = todos a cero.
- Ficha: **no calcula nada**. Lo único que toca son los contadores (`sumarContador`,
  `ponerContador`): PG actuales (si no existen parten de los máximos), temporales,
  inspiración y salvaciones contra muerte. `partirAtributo` solo PARTE «16 (+3)» para el
  medallón; cualquier otro texto se enseña entero. Editar una línea la marca `Origen: mano`.
  Las casillas fijas (CA, iniciativa, los seis atributos…) salen aunque no existan, para
  poder rellenarlas. El bloque «Conjuros» de la ficha sale arriba en Conjuros y, editable,
  al final de Combate («Magia»).
- **Al probar en el móvil del usuario solo se navega: no se tocan sus datos.**

**Mejoras de estilo hechas** (2026-11-29; el usuario las vio montadas y aprobó cinco de seis):
- **Iconos de rol** también en tipos de objeto y escuelas de magia (`dibujoDeTipo`,
  `dibujoDeEscuela` en `lib/iconos.dart`; `Emblema(dibujo:)`). 38 SVG en `assets/iconos/`.
- **Una sola cabecera para las cuatro secciones** (`CabeceraPersonaje` en `lib/cabecera.dart`):
  retrato a la izquierda, cinta con el nombre, emblema de la clase (`dibujoDeClase`) al fondo y
  los botones en fila. **Baja a proposito** (unos 68 puntos): el usuario pidio dos veces que
  ocupara menos alto. Tocar el retrato cambia la foto (`cambiarRetrato`); tocar la cinta, de
  personaje. Fija en las cuatro secciones (en la Ficha tambien: que se escondiera «quedaba raro»).
- **Retrato**: foto de la galería, reducida a 320 px (`reducirFoto`), guardada en la pestaña
  `FOTOS` en base64 (`Partida.fotoDe`, `ponerFoto`). Sin foto, silueta encapuchada. Con
  foto sustituye al sello en las demás secciones.
- **El corazón de los PG se queda** (rechazó el libro abierto) y **se vacía con la vida**:
  `Corazon(nivel:)`, actuales / máximos. `CorazonVivo` lo anima: tiembla y rojo con el
  daño, late y verde con la cura, la cifra sube flotando y el número cuenta.
- **Destello al lanzar** un conjuro y chispas en el espacio gastado (`DestelloPainter`,
  `ChispasPainter`).
- **Tirar desde la ficha**: el dado junto a cada salvación y habilidad abre «Tirar X: 1d20 +
  n» con Desventaja/Normal/Ventaja y salta a Dados (`FichaPage.alTirar` → `Inicio._pedido`
  → `DadosPage.pedido`). No se guarda como «última tirada».
- **Salvaciones y habilidades como en la hoja de papel** (lo corrigió el usuario con una
  foto): casilla de competencia, el modificador GRANDE, el nombre y el extra aparte y de
  otro color. Es la regla `partirTirada` de la web (`lib/datos/modelo.dart`, con test):
  «+6 · competente;+1 capa» → +6, competente, «+1 capa». Tolerante con los separadores.
- **Al tirar desde la ficha se suman los extras** (`sumaDeExtras`: «+6» y «+1 capa» → 1d20 +
  7; solo números con signo, no dados) y **el modificador se cambia con − y +** antes de
  tirar. Lo pidió el usuario; es la única suma de toda la ficha y solo propone la tirada.
- **Orden del menú: Objetos, Conjuros, Ficha, Notas, Dados** (Dados el último, lo pidió).
- **Novena bandeja, «Calavera»**: cuero negro, calavera coronada (`lorc-crowned-skull`)
  dentro de un cerco de runas, canto de hueso tallado. La primera calavera, dibujada a mano
  con tibias, la rechazó: «muy de juguete». **Todas las bandejas llevan ya cantoneras de
  metal, y filete con clavos** las que no tienen cenefa (pidió bordes «menos sosos»).
- Los nombres de los dados, de una palabra (Oro, Dragón, Feérico): no caben dos líneas.
- **Las hojas (`hoja()`) llevan una X arriba a la derecha y un tirador**, y se cierran
  tirando hacia abajo (de la cabecera, o del contenido cuando está arriba del todo).
- **Armas con Atacar y Dano** (`TiradaDeArma.de` en `lib/tirar.dart`): solo si el Bonus esta
  escrito como en la hoja, ataque y luego dano (+6 1d4+3). Con cualquier otra cosa (+1 ataque
  y CD conjuros) NO salen botones: el usuario dijo que si no estaba claro no se pusiera. No
  se aplica ninguna regla del arma ni se dobla el dano en critico. `elegirTirada` es la hoja
  comun de antes de tirar (la usan la ficha y las armas).
- **Peonza**: un dado de pie girando sobre si mismo tardaba segundos en pararse; ahora el
  roce frena ese giro (`mesa.dart`, con test).
- **Icono y nombre** (2026-11-29, el usuario eligio el sello de lacre y el nombre; antes estuvo puesto el dado de oro (
  propuesta de Claude)): el icono lo dibuja `tool/icono_test.dart` con los mismos dibujos de la app (se
  lanza con `flutter test tool/icono_test.dart --dart-define=ICONO=sello` y escribe los PNG en
  `android/.../res`, con icono adaptable). Hay cuatro propuestas: oro, sello (ELEGIDA por el usuario), dragon y
  grimorio; las tres ultimas usan dibujos de game-icons (`tool/icono/`) y habria que citarlos.
  El nombre en el movil es «Grimorio» (`android:label`); el paquete y el repositorio siguen
  siendo AppRol.
- 123 tests. Instalada en su Pixel (build 16).

Pendiente de respuesta del usuario: si quiere un botón de
micrófono propio para dictar notas (el del teclado de Android ya vale hoy).

**Fases 5 y 6 hechas** (2026-12-10; el usuario pidió empezar por ellas, el micrófono se
analiza después y la publicación automática al final):
- **Importar del PDF** (botón del PDF en la cabecera de la Ficha): mismo lector y mismas
  reglas que la web (`MAPA_PDF`, `partirRasgos`, `partirCompetencias`, `NIVEL_CASILLA`,
  parecido de nombres, lo de mano gana y se coloca donde diga el PDF). Además lee cadenas en
  hexadecimal y separa los flujos de objetos (`/ObjStm`) comprimidos, que la web no hacía.
  Probado con PDF fabricados en el test, **NO con la hoja real del usuario** (no está en el PC).
- **Copia en Google Drive** (Ajustes): el usuario eligió la automática con su cuenta (frente a
  un botón manual o fiarse de la copia oculta de Android). Solo pide `drive.file` con
  `google_sign_in` 7 (solo autorización, sin `serverClientId`): no hace falta ninguna clave en
  la app, pero **sí el registro en Google Cloud** (cliente Android con el paquete y la SHA-1
  `31:48:A5:…:0E:9D`), siguiendo `docs/DRIVE.md`. **Hecho y FUNCIONANDO** en su móvil
  (primera copia subida y listada). El proyecto de Google Cloud se queda «En
  prueba» con él como usuario de prueba: para «Publicar» Google pide página principal y
  política de privacidad (URL públicas). **Pendiente para la fase de GitHub**: crear esas dos
  páginas, ponerlas en «Información de la marca» y publicar; si no, el permiso caduca cada 7
  días y hay que volver a pulsar «Conectar». En el navegador la sección no sale.
- 152 tests. Instalada en su Pixel (build 17).

**Exportar a PDF** (2026-12-10; el usuario vio las dos opciones montadas y **se queda con las
dos**): botón del PDF de la Ficha → menú con «Ficha ilustrada», «Rellenar la hoja
oficial» e «Importar de la hoja».
- La hoja del usuario es `hojapersonaje_edit 4.5.pdf` (la dejó en `C:\git\imagenes-avisos`;
  copia privada en `datos-reales/hoja.pdf`). **Va cifrada** (AES-128, sin contraseña de
  apertura) y **usa los nombres de la hoja oficial inglesa de 2014**, no los de la web: XP,
  Initiative, HPCurrent, «Spells 1014», «SlotsTotal 19»… Sin descifrar, el importador no leía
  NADA. Ahora el importador y el relleno entienden las dos familias.
- Los conjuros de la 4.5 se colocan por posición (caja de nivel encima, misma columna): salen
  exactamente los bloques de la web (8, 12, 13, 13, 13, 9, 9, 9, 7, 7) y 92 casillas de
  «preparado». Ida y vuelta probada: rellenar la hoja con Mamacita y volver a importarla da
  sus 17 conjuros y sus espacios.
- La hoja en blanco NO va en la app ni en el repositorio (no es nuestra): el usuario la elige
  una vez en el móvil y se guarda (`hoja-en-blanco.pdf` en los documentos de la app).
- En la hoja, «Espacios gastados» lleva los gastados; las salvaciones y habilidades llevan el
  extra entre paréntesis («+6 (+1)»), que es lo que cabe.
- Las capturas se sacan con el lector de PDF de Windows (script `pdf2png.ps1`, WinRT
  `Windows.Data.Pdf`); Chrome sin ventana no dibuja PDF.
- 156 tests. **Instalada en su Pixel (build 18).**
- Su hoja RELLENA real (copia privada en `datos-reales/`, que no se sube) se importa entera:
  ficha, conjuros y espacios.

**La ficha ya CALCULA** (2026-12-10, lo pidió el usuario: «lo suyo es que sea de verdad como
la ficha oficial»). Cambia la regla de la web «la ficha no calcula nada». `lib/datos/reglas.dart`
(tests en `test/reglas_test.dart`): modificador, competencia por nivel (de «Clase y nivel»),
salvaciones y habilidades (competente / pericia ×2), iniciativa, percepción pasiva, CD y ataque
de conjuros (de «Aptitud mágica»). Los datos se siguen guardando como TEXTO con las columnas de
la hoja: «+6 · competente;+1 capa», más las palabras «pericia» y «fijo» (fijado a mano: manda
lo escrito). Los extras se suman al tirar, no a la cuenta. Si lo escrito no cuadra con la cuenta
se AVISA («En la ficha pone +4» / «La cuenta da 6»), no se cambia solo.
- Las 6 salvaciones y las 18 habilidades salen SIEMPRE (orden de la hoja española); la Magia
  de Combate son cuatro casillas fijas. Un personaje nuevo sale con la hoja entera en blanco.
- Las cuentas de Mamacita cuadran con su hoja (ningún aviso). Capturas en
  `docs/maquetas/ficha-nueva/`. **Instalada en su Pixel (build 19).** Falta (si lo quiere):
  asistente para crear personaje desde cero.

**Compendio hecho (parte 1 de 3, 2026-12-10)**: `datos/compendio/Grimorio-compendio-SRD5.1.xlsx`
(37 armas, 13 armaduras, 319 conjuros, 317 criaturas, 946 acciones; pestañas LEEME con la
atribución CC-BY y REVISAR). Sale del SRD 5.1 OFICIAL en español (reglas de 2014: en las de 2024
«Conjurar animales» ya no trae bestias) cruzado con 5e-bits (inglés 2014): 294 de 308 criaturas
cuadran. Cómo rehacerlo: `tool/compendio/LEEME.md`. CONJUROS lleva las mismas columnas que el
CATALOGO de la web. «InvocableCon» dice qué conjuro trae cada criatura.
Parte 2: el usuario la sube a Drive como hoja pública y la app la lee (publicar en la web).
Parte 3, lo pidió así: **una sección nueva en el menú, como un catálogo**, desde la que se
AÑADE a la ficha del personaje respetando restricciones (conjuros de su clase/nivel, armas
según competencia, criaturas según el conjuro y el ND). Enseñarle opciones con capturas.

**Contexto de la hoja de datos**: una hoja de Google PÚBLICA con datos oficiales del
SRD 5.1 en español (CC-BY-4.0; PDF oficial en media.wizards.com/2023/downloads/dnd/
SRD_CC_v5.1_ES.pdf) + lo que él añada (columna «Fuente»), estructurada para que la app tire
dados: ARMAS, ARMADURAS, CONJUROS, CRIATURAS y ACCIONES. «Invocaciones» = **los animales y
criaturas que se invocan con magia** (Conjurar animales, Encontrar familiar…), no las del
brujo. Lo de libros no libres (Xanathar, Tasha…) NO puede ir en la hoja pública.

**Compendio en la app (parte 3 montada, 2026-12-10, pendiente de que el usuario la vea)**:
sexta sección del menú «Compendio» (icono `lorc-evil-book`), ANTES de Dados (Dados sigue la
última: ahora es la 5; `?p=4` abre el Compendio y `?p=5` Dados en `tool/servir.js`). Los rótulos
de la barra van en `FittedBox` para que quepan seis a 320 px.
- Los datos van DENTRO de la app (`assets/compendio/srd51.json`, CC-BY): funciona sin conexión.
  `lib/datos/compendio.dart` (modelo + `Perfil` con las restricciones), `lib/compendio_page.dart`.
- Pestañas Criaturas / Conjuros / Armas / Armaduras, buscador y filtros («Las que invoca», «De
  Bardo», niveles, categorías). Ficha de bestiario con botones de ataque y daño (saltan a Dados).
- Añadir comprueba y AVISA (no bloquea: «… igualmente»): conjuro de su clase y de nivel ≤ el
  que lanza (sus espacios; si no tiene, la tabla de su clase); arma/armadura según
  «Competencias e idiomas» («simples» = «sencillas»); el arma va a la mochila con el bonus
  calculado como en la hoja («+6 1d8+3») para que salgan Atacar/Daño; invocar exige tener el
  conjuro. Las invocaciones se guardan en la pestaña INVOCACIONES (ID, Personaje, Criatura,
  Conjuro, PG, PGMax) y salen arriba en Criaturas con − / + y sus ataques.
- Mamacita tiene Conjurar animales: le sale el lobo como invocable. Capturas en
  `docs/maquetas/compendio/`. 167 tests (`test/compendio_test.dart`). Instalado en su Pixel (build 20).

**Temas: 14** (2026-12-10). El usuario pidió quitar la división «de color» / «de clase» y que
los temas no cambien solo colores y fondos «sino las cajas, las esquinas, los detalles»:
Pergamino, Grimorio y DOCE de clase (`temasDeClase`, ids k1…k12; `Estilo.clase` = la clase como
en la hoja). Los de color que gustaron se quedaron en su clase (Rosal → Bardo, Aquelarre →
Brujo, Amatista → Hechicero, Lavanda → Mago; `temasAntiguos` traduce lo ya elegido). Seis
claros y seis oscuros. Cada tema de clase lleva:
- **Colores**: `Estilo.tenido` gira la gama de uno de los tres de siempre (`matrizDeTinte`);
  `conTinte` tiñe los dibujos que no cambian (emblemas, sellos, cinta, escudo, medallones…),
  pintados con los colores del tema ORIGEN (`Estilo.origen`) para no teñir dos veces.
- **Fondo** (`lib/fondo_clases.dart`): motivos propios (zarpazos, pentagramas, ojo del pacto,
  rayos, enredaderas, curvas de nivel y huellas, remaches, escamas y ascuas, carta de
  estrellas, ensō y bambú, sol heráldico, luna y tejados) y su emblema grande abajo.
- **Cajas** (`lib/cajas_clases.dart`): `contornoDeClase` da la silueta de tarjetas, botones y
  pestañas (bordes de hacha, esquinas de teatro, muescas, arco de vitral, hoja, mapa doblado,
  placa octogonal, garras, esquinas redondas, caja sencilla, escudo, esquinas cortadas) y
  `_esquinas` sus adornos (flejes con clavos, rizos, ojos y runas, sol y cruces, ramitas,
  brújula, remaches, llamitas, estrellas, pincelada y sello rojo, cruces patadas, dagas).
  **Regla de los adornos** (el usuario vio que pisaban el texto): caben en ~12 px pegados a la
  esquina o van en la parte recortada de la caja (rizos del bardo en las esquinas curvas, ojos
  del brujo en las muescas); `Marco` da 4/3 px más de margen en los temas de clase.
- El **separador** lleva su emblema y la **barra** una cenefa con él.
En Ajustes: «Como el móvil», «Según el personaje» (`segunPersonaje`: el de la clase del
personaje elegido; `main.dart` escucha también la partida) y los 14 en MINIATURA, dos por fila
(`lib/tema_miniatura.dart`: una pantallita con fondo, cabecera, chapas, tarjetas y barra del
tema; lo pidió el usuario para ver cómo queda antes de elegir).
**Plegado** (lo pidió: Ajustes se hacía muy largo): en Ajustes solo sale una fila con la
miniatura del tema actual; al tocarla sube una `hoja()` con todo, y elegir la cierra. `?e=k1…k12` en el navegador. Capturas en `docs/maquetas/temas/`.

**Mejoras de diseño** (2026-12-10, las siete que propuso Claude, aprobadas): el «+» se esconde
al bajar (`EscondeAlBajar` en Inicio, `BotonAnadir` lo pregunta); CA y CD como suma grande +
lo escrito pequeño (`numeroConExtras`); el Compendio se llama «Libro» en la barra; «Preparados»
solo si la clase prepara (clérigo, druida, mago, paladín) o ya hay alguno; pantallas vacías
con `Vacio` (emblema, frase y botón); la invocada lleva la CA junto a los PG.

**Enlazar conjuros con el compendio** (lo pidió para Mamacita): en Libro → Conjuros, si alguno
de sus conjuros está en el SRD sale «Enlazar sus conjuros»; enseña la lista y los cambia por
la versión oficial (se queda con «preparado» y sus etiquetas). `enlacesDeConjuros` (nombre ES
o EN exacto; si no, parecido ≥ 0,6 y MISMO nivel: si no, «Tronada» acababa en «Ola
atronadora») y `Partida.enlazarConjuros`. Con su personaje real se enlazan casi todos; los que no están en
el SRD libre se quedan como están. Filtro «Los que tiene». **El enlace lo hace el usuario
en su móvil** (no se tocan sus datos desde el PC). Instalado en su Pixel (build 21). Con los 14 temas y sus miniaturas: 193 tests, build 23.

**Objetos mágicos** (2026-12-10, los pidió el usuario: «la capa de protección, las botas
aladas…»): los 240 del SRD 5.1 (`tool/compendio/5_objetos_magicos.py`; pestaña
OBJETOS_MAGICOS del Excel y del JSON de la app, que ahora monta `6_a_app.py`). Quinta pestaña
«Mágicos» del Libro: filtros (los que lleva, sintonía, rareza, tipo), «A la mochila» (con
«requiere vínculo» si pide sintonización) y avisa si la sintonización es de otra clase.
«Enlazar sus objetos» (`enlacesDeObjetos`: nombre igual o parecido ≥ 0,8 sin empate; en la hoja
se puede quitar cualquiera) les pone nombre, texto y sintonización oficiales y deja lo que
tenían escrito debajo (`Partida.enlazarObjetos`). Lo que no es del SRD (los guantes de ladrón,
del DMG) se queda como está. 196 tests.

**El Libro es solo SRD 5.1** (reglas de 2014; decidido con el usuario, no mezclar el 5.2 de
2024). No hay botón de «actualizar de la página oficial»: el PDF no cambia y las mejoras llegan
con las versiones de la app; lo propio irá en su hoja de Drive (botón «Actualizar desde mi
hoja» cuando se monte).

Siguiente: lo que diga el usuario del Compendio; que la app lea además su hoja de Drive (otra
«Fuente»); luego el micrófono. Pendientes menores: teñir la barra de navegación de Android, citar el dibujo
del icono (sello) en «Acerca de», sonido de los dados.
