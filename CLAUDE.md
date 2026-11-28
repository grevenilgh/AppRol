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
- La biblioteca de conjuros (cuando se traiga) es OGL 1.0a + CC-BY-4.0: hay que incluir el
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
7. **Al final**: APK automática con GitHub Actions y primera subida al repositorio.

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
| `lib/muestras.dart` | **Provisional**: Dados de muestra (tirada fija, botones que no hacen nada). Se sustituye en la fase 4 |
| `lib/updater.dart`, `lib/update_badge.dart` | Aviso de versión nueva e instalación de la APK. Copiados de mtglifecounter |
| `android/.../MainActivity.kt` | Abre el instalador de Android con la APK descargada (canal `approl/update`) |
| `assets/fonts/` | Las letras (Cinzel, Cinzel Decorative, EB Garamond, Cormorant Garamond) y sus licencias OFL. Las baja `tool/bajar-letras.js` |
| `tool/servir.js` | Sirve `build/web` en <http://localhost:8770>. Con `?e=a` o `?e=b` fuerza un tema y con `?p=0` a `?p=4` abre una sección. Sirve también `datos-reales/partida.json` si existe |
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
- **La publicación en GitHub se deja para el final** (lo pidió el usuario: primero probarla en
  su móvil). Falta `.github/workflows/publicar.yml` (copiar el de mtglifecounter, solo el job de
  la APK, con el fichero `AppRol.apk`) y el secreto `ANDROID_KEYSTORE_BASE64` en el
  repositorio. **No hacer commit ni push sin que lo pida.**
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
47 tests en verde. Instalada en el Pixel 9a del usuario (por wifi), donde arranca vacía: sus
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

Siguiente: fase 3 (conjuros, ranuras, notas, ficha). Pendientes menores: icono de la app, teñir
la barra de navegación de Android, usar iconos de rol también en los tipos de objeto (siguen
siendo de Material). Nada subido a GitHub todavía.
