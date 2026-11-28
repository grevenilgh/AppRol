// Conjuros, espacios, notas y ficha de ejemplo. Salen de
// `inventario-app/local/ejemplo.js` de la app web: fichas abreviadas y
// escritas a mano, como las apuntaría un jugador. No son datos reales.
// Generado: no retocar a mano.
// dart format off
const ejemploDeLoDemas = <String, List<Map<String, dynamic>>>{
  "NOTAS": [
    {
      "Personaje": "GRUPO",
      "Fecha": "2026-11-19",
      "Titulo": "El castillo de la colina",
      "Texto": "Limpiamos el castillo. La recompensa (250 po) la guardamos en el baúl y luego repartimos 42 po y 5 pp a cada uno.\n\nQuedan dos cosas pendientes:\n- La capilla del ala este sigue cerrada. La llave la tenía el falso obispo.\n- Hay marcas de garras en el techo del salón. Nadie sabe de qué.",
      "Etiquetas": "misión, castillo",
      "Fijada": true
    },
    {
      "Personaje": "GRUPO",
      "Fecha": "2026-11-24",
      "Titulo": "Quién nos debe qué",
      "Texto": "El alcalde del puerto nos debe 50 po de la escolta.\nEl joyero ofreció 40 po por el ojo falso de oro.\nLe debemos un favor a la curandera del bosque.",
      "Etiquetas": "dinero, pnj",
      "Fijada": true
    },
    {
      "Personaje": "GRUPO",
      "Fecha": "2026-11-26",
      "Titulo": "El relojero y los pájaros",
      "Texto": "El relojero le dio a Iván tres pájaros mecánicos que giran al revés. Dijo \"sabréis cuándo\" y se murió esa misma noche. Su taller apareció vacío al día siguiente.",
      "Etiquetas": "misterio, pnj",
      "Fijada": false
    },
    {
      "Personaje": "Mamacita",
      "Fecha": "2026-11-19",
      "Titulo": "El amuleto del obispo",
      "Texto": "Con el amuleto puesto puedo bajar el tono de la voz. Lo he probado tres veces y siempre funciona, así que no parece que tenga cargas limitadas.\n\nProbar si sirve para imitar a alguien concreto o solo para sonar más grave.",
      "Etiquetas": "objeto",
      "Fijada": true
    },
    {
      "Personaje": "Mamacita",
      "Fecha": "2026-11-25",
      "Titulo": "Canciones que ya he usado",
      "Texto": "La balada del puente (taberna del puerto) — 6 pp.\nLa del dragón cobarde (plaza) — nos echaron.\nNo repetir la del dragón en esta ciudad.",
      "Etiquetas": "bardo",
      "Fijada": false
    },
    {
      "Personaje": "Irles",
      "Fecha": "2026-11-19",
      "Titulo": "La capa del sótano",
      "Texto": "La capa de protección estaba en un arcón con runas. No he conseguido leerlas. Habrá que buscar a alguien que sepa de escritura antigua.",
      "Etiquetas": "objeto",
      "Fijada": false
    }
  ],
  "CONJUROS": [
    {
      "Personaje": "Mamacita",
      "Nombre": "Burla cruel",
      "Nivel": 0,
      "Escuela": "encantamiento",
      "Tiempo": "1 acción",
      "Alcance": "60 pies",
      "Componentes": "V",
      "Duracion": "Instantáneo",
      "Concentracion": false,
      "Ritual": false,
      "Preparado": true,
      "Descripcion": "Le suelto un insulto mágico. TS de Sabiduría o 1d4 de daño psíquico y desventaja en su siguiente ataque.",
      "Etiquetas": "daño, favorito"
    },
    {
      "Personaje": "Mamacita",
      "Nombre": "Luz",
      "Nivel": 0,
      "Escuela": "evocacion",
      "Tiempo": "1 acción",
      "Alcance": "Toque",
      "Componentes": "V, M",
      "Duracion": "1 hora",
      "Concentracion": false,
      "Ritual": false,
      "Preparado": true,
      "Descripcion": "Un objeto que toco da luz brillante en 20 pies.",
      "Etiquetas": "utilidad"
    },
    {
      "Personaje": "Mamacita",
      "Nombre": "Palabra de curación",
      "Nivel": 1,
      "Escuela": "evocacion",
      "Tiempo": "1 acción adicional",
      "Alcance": "60 pies",
      "Componentes": "V",
      "Duracion": "Instantáneo",
      "Concentracion": false,
      "Ritual": false,
      "Preparado": true,
      "Descripcion": "Cura 1d4 + mi modificador a una criatura que pueda ver. Como acción adicional, así que ese turno todavía puedo atacar.",
      "Etiquetas": "curación, favorito"
    },
    {
      "Personaje": "Mamacita",
      "Nombre": "Hechizar persona",
      "Nivel": 1,
      "Escuela": "encantamiento",
      "Tiempo": "1 acción",
      "Alcance": "30 pies",
      "Componentes": "V, S",
      "Duracion": "1 hora",
      "Concentracion": false,
      "Ritual": false,
      "Preparado": true,
      "Descripcion": "TS de Sabiduría o queda hechizada y me ve como un conocido amistoso. Se rompe si le hago daño. OJO: se dan cuenta de que lo he intentado.",
      "Etiquetas": "social, coacción"
    },
    {
      "Personaje": "Mamacita",
      "Nombre": "Silencio",
      "Nivel": 2,
      "Escuela": "ilusion",
      "Tiempo": "1 acción (R)",
      "Alcance": "120 pies",
      "Componentes": "V, S",
      "Duracion": "Concentración 10 minutos",
      "Concentracion": true,
      "Ritual": true,
      "Preparado": false,
      "Descripcion": "Esfera de 20 pies sin ningún sonido: nadie puede lanzar conjuros con componente verbal dentro. Se puede lanzar como ritual, sin gastar ranura.",
      "Etiquetas": "control, negación"
    },
    {
      "Personaje": "Mamacita",
      "Nombre": "Invisibilidad",
      "Nivel": 2,
      "Escuela": "ilusion",
      "Tiempo": "1 acción",
      "Alcance": "Toque",
      "Componentes": "V, S, M",
      "Duracion": "Concentración 1 hora",
      "Concentracion": true,
      "Ritual": false,
      "Preparado": true,
      "Descripcion": "La criatura que toco se vuelve invisible. Se rompe si ataca o lanza un conjuro.",
      "Etiquetas": "engaño, exploración"
    },
    {
      "Personaje": "Irles",
      "Nombre": "Escudo",
      "Nivel": 1,
      "Escuela": "abjuracion",
      "Tiempo": "1 reacción",
      "Alcance": "Personal",
      "Componentes": "V, S",
      "Duracion": "1 ronda",
      "Concentracion": false,
      "Ritual": false,
      "Preparado": true,
      "Descripcion": "+5 a la CA hasta mi siguiente turno, como reacción cuando me atacan.",
      "Etiquetas": "protección, favorito"
    },
    {
      "Personaje": "Irles",
      "Nombre": "Bola de fuego",
      "Nivel": 3,
      "Escuela": "evocacion",
      "Tiempo": "1 acción",
      "Alcance": "150 pies",
      "Componentes": "V, S, M",
      "Duracion": "Instantáneo",
      "Concentracion": false,
      "Ritual": false,
      "Preparado": true,
      "Descripcion": "Esfera de 20 pies de radio. 8d6 de daño por fuego, mitad si superan la TS de Destreza. Cuidado con los nuestros.",
      "Etiquetas": "daño, favorito"
    }
  ],
  "RANURAS": [
    {
      "Personaje": "Mamacita",
      "Nivel": 1,
      "Total": 4,
      "Usadas": 1
    },
    {
      "Personaje": "Mamacita",
      "Nivel": 2,
      "Total": 3,
      "Usadas": 0
    },
    {
      "Personaje": "Mamacita",
      "Nivel": 3,
      "Total": 2,
      "Usadas": 1
    },
    {
      "Personaje": "Irles",
      "Nivel": 1,
      "Total": 4,
      "Usadas": 2
    },
    {
      "Personaje": "Irles",
      "Nivel": 2,
      "Total": 3,
      "Usadas": 0
    },
    {
      "Personaje": "Irles",
      "Nivel": 3,
      "Total": 2,
      "Usadas": 0
    }
  ],
  "FICHA": [
    {
      "Personaje": "Mamacita",
      "Bloque": "Identidad",
      "Campo": "Clase y nivel",
      "Valor": "Bardo Lvl. 7",
      "Orden": 1
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Identidad",
      "Campo": "Raza",
      "Valor": "Semielfo",
      "Orden": 2
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Identidad",
      "Campo": "Trasfondo",
      "Valor": "Noble",
      "Orden": 3
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Combate",
      "Campo": "Clase de armadura",
      "Valor": "15+1",
      "Orden": 4
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Combate",
      "Campo": "Puntos de golpe máximos",
      "Valor": "63",
      "Orden": 5
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Combate",
      "Campo": "Iniciativa",
      "Valor": "+3",
      "Orden": 6
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Combate",
      "Campo": "Velocidad",
      "Valor": "30",
      "Orden": 7
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Combate",
      "Campo": "Percepción pasiva",
      "Valor": "15",
      "Orden": 8
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Combate",
      "Campo": "Bonificador por competencia",
      "Valor": "+3",
      "Orden": 9
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Atributos",
      "Campo": "Fuerza",
      "Valor": "8 (-1)",
      "Orden": 10
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Atributos",
      "Campo": "Destreza",
      "Valor": "16 (+3)",
      "Orden": 11
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Atributos",
      "Campo": "Constitución",
      "Valor": "10 (+0)",
      "Orden": 12
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Atributos",
      "Campo": "Inteligencia",
      "Valor": "15 (+2)",
      "Orden": 13
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Atributos",
      "Campo": "Sabiduría",
      "Valor": "14 (+2)",
      "Orden": 14
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Atributos",
      "Campo": "Carisma",
      "Valor": "17 (+3)",
      "Orden": 15
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Tiradas de salvación",
      "Campo": "Destreza",
      "Valor": "+6 · competente · +1 capa",
      "Orden": 16,
      "Origen": "mano"
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Tiradas de salvación",
      "Campo": "Carisma",
      "Valor": "+6 · competente · +1 capa",
      "Orden": 17,
      "Origen": "mano"
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Habilidades",
      "Campo": "Persuasión (Car)",
      "Valor": "+6 · competente",
      "Orden": 18
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Habilidades",
      "Campo": "Percepción (Sab)",
      "Valor": "+5 · competente",
      "Orden": 19
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Habilidades",
      "Campo": "Sigilo (Des)",
      "Valor": "+6 · competente",
      "Orden": 20
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Conjuros",
      "Campo": "Clase lanzadora",
      "Valor": "Bardo",
      "Orden": 21
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Conjuros",
      "Campo": "Aptitud mágica",
      "Valor": "CAR",
      "Orden": 22
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Conjuros",
      "Campo": "CD de salvación de conjuros",
      "Valor": "14",
      "Orden": 23
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Rasgos y atributos",
      "Campo": "Inspiración bárdica",
      "Valor": "Con una acción adicional doy un d8 a un aliado que me oiga a menos de 60 pies.\nLo puede sumar a una prueba, un ataque o una salvación en los 10 minutos siguientes.\nUsos = mi modificador de Carisma; se recuperan al descanso breve (desde el nivel 5).",
      "Orden": 24
    },
    {
      "Personaje": "Mamacita",
      "Bloque": "Personalidad",
      "Campo": "Defectos",
      "Valor": "Tengo un deseo insaciable de placeres carnales.",
      "Orden": 25
    }
  ]
};
