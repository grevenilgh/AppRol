import 'datos/modelo.dart';

// Qué icono de rol (iconos.dart) lleva cada cosa del Libro y de la mochila.
// Se mira primero el NOMBRE (un lobo, una ballesta, unas botas) y, si no hay
// uno propio, el tipo. Las palabras se buscan enteras y sin acentos, para
// que «Águila gigante» no sea un gigante ni «pirata» una rata.
//
// Los iconos son de game-icons.net (CC BY 3.0): Lorc, Delapouite y Carl
// Olsen (la ballesta). Ver assets/iconos/LICENCIA.txt.

/// El primero de [reglas] cuya palabra aparece en [nombre], o null.
String? _porNombre(String nombre, List<(String, String)> reglas) {
  final t = paraBuscar(nombre);
  for (final (palabras, icono) in reglas) {
    if (RegExp('\\b($palabras)(s|es)?\\b').hasMatch(t)) return icono;
  }
  return null;
}

// --- Criaturas ---------------------------------------------------------------

const _criaturas = [
  (
    'hombre lagarto|lagarto|cocodrilo|kobold|tiranosaurio|triceratops|plesiosaurio',
    'lorc-lizardman',
  ),
  ('dragon|dracoliche|wyrm|draco|pseudodragon', 'lorc-dragon-head'),
  ('lobo|chacal|hiena|mastin|perro', 'lorc-wolf-head'),
  ('oso', 'delapouite-bear-head'),
  ('aguila|buitre', 'delapouite-eagle-head'),
  ('buho|lechuza', 'lorc-owl'),
  ('araña|arana|tarantula|ettercap', 'lorc-angular-spider'),
  ('serpiente|naga|culebra', 'delapouite-sand-snake'),
  ('murcielago', 'delapouite-bat'),
  ('rata|comadreja|tejon', 'delapouite-rat'),
  ('gato', 'lorc-cat'),
  ('leon|tigre|pantera|manticora', 'lorc-lion'),
  ('jabali', 'lorc-boar-tusks'),
  ('tiburon|orca', 'delapouite-shark-fin'),
  ('rana|sapo', 'lorc-frog'),
  ('simio|babuino', 'delapouite-gorilla'),
  ('halcon|estirge', 'lorc-hawk-emblem'),
  ('cuervo', 'lorc-raven'),
  ('escorpion', 'lorc-scorpion'),
  ('pulpo', 'lorc-octopus'),
  ('cangrejo', 'lorc-crab'),
  (
    'caballo|poni|mula|camello|alce|ciervo|cabra|elefante|mamut|rinoceronte|pegaso|unicornio',
    'lorc-horse-head',
  ),
  ('zombi|necrofago|gul', 'delapouite-shambling-zombie'),
  ('esqueleto|liche|tumulario', 'lorc-crowned-skull'),
  ('fantasma|espectro|aparicion|sombra|espiritu', 'lorc-ghost'),
  ('vampiro|engendro vampirico', 'delapouite-vampire-dracula'),
  ('momia', 'delapouite-mummy-head'),
  (
    'golem|armadura animada|escudo guardian|espada voladora',
    'lorc-robot-golem',
  ),
  ('hidra', 'lorc-hydra'),
  ('cieno|limo|pudin|cubo gelatinoso|gelatina', 'delapouite-slime'),
  ('enjambre|avispa|escarabajo|ciempies', 'delapouite-flying-beetle'),
  ('orco', 'delapouite-orc-head'),
  ('goblin|trasgo|hobgoblin|osgo', 'delapouite-goblin-head'),
  ('minotauro', 'lorc-minotaur'),
  ('grifo|hipogrifo', 'delapouite-griffin-symbol'),
  ('mimico', 'delapouite-mimic-chest'),
  ('centauro', 'delapouite-centaur'),
  ('arpia', 'lorc-harpy'),
  ('kraken|aboleth|otyugh|gibosa', 'delapouite-kraken-tentacle'),
  ('caballito de mar|pez', 'delapouite-shark-fin'),
];

const _tiposDeCriatura = [
  ('bestia', 'lorc-horse-head'),
  ('dragon', 'lorc-dragon-head'),
  ('humanoide', 'lorc-cowled'),
  ('monstruosidad', 'lorc-hydra'),
  ('infernal', 'delapouite-devil-mask'),
  ('muerto', 'delapouite-shambling-zombie'),
  ('elemental', 'lorc-tornado'),
  ('gigante', 'delapouite-giant'),
  ('automata', 'lorc-robot-golem'),
  ('constructo', 'lorc-robot-golem'),
  ('celestial', 'lorc-angel-wings'),
  ('planta', 'delapouite-carnivorous-plant'),
  ('feerico', 'lorc-fairy'),
  ('enjambre', 'delapouite-flying-beetle'),
  ('aberracion', 'delapouite-kraken-tentacle'),
  ('cieno', 'delapouite-slime'),
];

String dibujoDeCriatura(String nombre, String tipo) {
  final propio = _porNombre(nombre, _criaturas);
  if (propio != null) return propio;
  final t = paraBuscar(tipo);
  for (final (k, icono) in _tiposDeCriatura) {
    if (t.startsWith(k)) return icono;
  }
  return 'lorc-crystal-ball';
}

// --- Armas y armaduras -------------------------------------------------------

const _armas = [
  ('daga', 'lorc-plain-dagger'),
  ('garrote|clava', 'delapouite-wood-club'),
  ('baston', 'lorc-wizard-staff'),
  ('hacha de mano', 'lorc-battle-axe'),
  ('hacha', 'delapouite-war-axe'),
  ('hoz', 'delapouite-sickle'),
  ('jabalina|lanza|pica', 'lorc-spears'),
  ('martillo|pico de guerra', 'delapouite-warhammer'),
  ('maza|lucero del alba', 'lorc-spiked-mace'),
  ('ballesta', 'carl-olsen-crossbow'),
  ('arco', 'delapouite-bow-arrow'),
  ('dardo|cerbatana', 'delapouite-dart'),
  ('honda', 'delapouite-sling'),
  ('alabarda', 'lorc-halberd'),
  ('guja', 'delapouite-glaive'),
  ('espada|espadon|estoque|cimitarra|sable', 'lorc-broadsword'),
  ('latigo', 'lorc-whip'),
  ('mangual', 'delapouite-flail'),
  ('tridente', 'lorc-trident'),
  ('red', 'delapouite-bug-net'),
];

String dibujoDeArma(String nombre, {bool aDistancia = false}) =>
    _porNombre(nombre, _armas) ??
    (aDistancia ? 'lorc-high-shot' : 'lorc-broadsword');

const _armaduras = [
  ('escudo', 'lorc-checked-shield'),
  ('acolchada|cuero|pieles', 'lorc-leather-vest'),
  ('escamas', 'lorc-scale-mail'),
  ('malla|guarnecida', 'lorc-mail-shirt'),
];

String dibujoDeArmadura(String nombre) =>
    _porNombre(nombre, _armaduras) ?? 'lorc-breastplate';

// --- Objetos mágicos (y los de la mochila) ------------------------------------

const _objetos = [
  ('anillo', 'delapouite-ring'),
  ('aceite', 'lorc-bubbling-flask'),
  ('pocion|elixir|filtro', 'delapouite-magic-potion'),
  ('varita', 'lorc-crystal-wand'),
  ('vara|cetro', 'delapouite-winged-scepter'),
  ('baston', 'lorc-wizard-staff'),
  ('pergamino', 'lorc-tied-scroll'),
  ('tunica|ropaje', 'lorc-robe'),
  ('capa|manto', 'delapouite-cape'),
  ('botas|zapatillas', 'lorc-leather-boot'),
  ('guantes|guanteletes', 'delapouite-gauntlet'),
  ('yelmo|casco|diadema|sombrero', 'delapouite-black-knight-helm'),
  (
    'amuleto|collar|medallon|talisman|broche|colgante',
    'delapouite-intricate-necklace',
  ),
  ('cinturon|cinto|faja', 'lorc-belt-buckles'),
  ('bolsa|saco|mochila|agujero portatil|morral', 'lorc-knapsack'),
  ('orbe|esfera|bola de cristal|piedra ioun', 'lorc-crystal-ball'),
  ('libro|manual|tomo|grimorio', 'delapouite-spell-book'),
  ('escoba', 'delapouite-magic-broom'),
  ('cuerno', 'delapouite-mighty-horn'),
  ('lampara|linterna|farol', 'lorc-magic-lamp'),
  ('espejo', 'lorc-mirror-mirror'),
  ('cuerda', 'delapouite-rope-coil'),
  ('brazales|brazal', 'delapouite-bracer'),
  ('corona', 'delapouite-jewel-crown'),
  ('gema|piedra|joya|perla|diamante|rubi', 'lorc-gems'),
  ('pluma|plumas|abanico', 'lorc-feather'),
  ('polvo|polvos', 'lorc-dust-cloud'),
  ('lira|laud|arpa|mandolina|citola', 'lorc-lyre'),
  ('flauta|caramillo|instrumento', 'delapouite-pan-flute'),
  ('tambor', 'delapouite-drum'),
  ('vela', 'lorc-candle-flame'),
  ('ojo|ojos|lentes|gafas', 'delapouite-all-seeing-eye'),
  ('cubo', 'lorc-cubes'),
  ('jarra|botella|decantador|frasco|cantimplora', 'delapouite-jug'),
  ('flecha|virote|municion|carcaj', 'delapouite-quiver'),
  ('ganzuas|herramientas', 'delapouite-lockpicks'),
];

const _tiposDeObjetoMagico = {
  'Anillo': 'delapouite-ring',
  'Poción': 'delapouite-magic-potion',
  'Varita': 'lorc-crystal-wand',
  'Vara': 'delapouite-winged-scepter',
  'Bastón': 'lorc-wizard-staff',
  'Pergamino': 'lorc-tied-scroll',
};

/// El icono de un objeto mágico del Libro: por su nombre; si es un arma o
/// una armadura, la suya; si no, el de su tipo.
String dibujoDeObjetoMagico(String nombre, String tipo) {
  final propio = _porNombre(nombre, _objetos);
  if (propio != null) return propio;
  if (tipo == 'Arma') return dibujoDeArma(nombre);
  if (tipo == 'Armadura') return dibujoDeArmadura(nombre);
  return _tiposDeObjetoMagico[tipo] ?? 'lorc-crystal-ball';
}

/// El icono de un objeto de la mochila por su nombre (unas botas, una
/// daga, una armadura de cuero…), o null si el nombre no dice nada y vale
/// el de su tipo.
String? dibujoDeObjetoPorNombre(String nombre, String tipo) =>
    _porNombre(nombre, _objetos) ??
    (tipo == 'arma' ? _porNombre(nombre, _armas) : null) ??
    (tipo == 'armadura' || tipo == 'escudo'
        ? _porNombre(nombre, _armaduras)
        : null);
