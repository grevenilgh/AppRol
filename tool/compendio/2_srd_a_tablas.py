"""Pasa el texto del SRD 5.1 oficial en español a tablas (JSON).

Uso: python srd_a_tablas.py plano.txt salida.json
"""
import json
import re
import sys
import unicodedata

FUENTE = 'SRD 5.1'

texto = open(sys.argv[1], encoding='utf-8').read()

# Fuera las cabeceras de página.
lineas = []
for l in texto.split('\n'):
    s = l.rstrip()
    if s.startswith('=====PAGINA') or 'Documento de referencia del sistema 5.1.' in s:
        continue
    if s.startswith('Prohibida la reventa') or s.startswith('o fotocopiar este documento'):
        continue
    lineas.append(s.strip())


def sin_acentos(s):
    return ''.join(c for c in unicodedata.normalize('NFD', s) if unicodedata.category(c) != 'Mn').lower()


def busca(desde, patron):
    for i in range(desde, len(lineas)):
        if re.match(patron, lineas[i]):
            return i
    raise ValueError(patron)


# ---------------------------------------------------------------- ARMAS
armas = []
i = busca(0, r'^Nombre Precio Daño Peso Propiedades')
categoria = None
while True:
    i += 1
    l = lineas[i]
    if l.startswith('Equipo de aventureros'):
        break
    m = re.match(r'^Armas (cuerpo a cuerpo|a distancia) (sencillas|marciales)', l)
    if m:
        categoria = ('Cuerpo a cuerpo' if m[1] == 'cuerpo a cuerpo' else 'A distancia',
                     'Sencilla' if m[2] == 'sencillas' else 'Marcial')
        continue
    if not l or l.startswith('Nombre Precio') or categoria is None:
        continue
    m = re.match(r'^(.+?) (\d+ (?:pc|pp|po)) (\S+(?: \S+)?) (\S+ kg|\d+ g|—) ?(.*)$', l)
    if not m:
        # una línea que sigue a la anterior (propiedades partidas)
        if armas:
            armas[-1]['Propiedades'] += ' ' + l
        continue
    nombre, precio, dano, peso, props = m.groups()
    d = re.match(r'^(\d+d\d+|\d+) (\w+)$', dano)
    if dano == '—' or not d:
        # «Red 1 po — 1,5 kg …»
        dd, tipo = '', ''
        if dano.startswith('—'):
            resto = (dano + ' ' + peso + ' ' + props).split(' ', 1)[1]
            mm = re.match(r'^(\S+ kg|\d+ g) ?(.*)$', resto)
            peso, props = (mm[1], mm[2]) if mm else (peso, props)
    else:
        dd, tipo = d[1], d[2]
    vers = re.search(r'ers[áa]til \((\d+d\d+)\)', props)
    alc = re.search(r'alcance ([\d,]+/[\d,]+)', props)
    armas.append({
        'Nombre': nombre, 'Categoría': categoria[1], 'Tipo': categoria[0],
        'Daño': dd, 'TipoDaño': tipo, 'Versátil': vers[1] if vers else '',
        'Alcance': (alc[1] + ' m') if alc else '',
        'Propiedades': '' if props == '—' else props,
        'Peso': '' if peso == '—' else peso, 'Precio': precio, 'Fuente': FUENTE,
    })

# ---------------------------------------------------------------- ARMADURAS
armaduras = []
i = busca(0, r'^Armadura Precio +Clase de Armadura')
cat = None
while True:
    i += 1
    l = lineas[i]
    if l.startswith('Ponerse y quitarse'):
        break
    m = re.match(r'^(Armaduras (ligeras|medias|pesadas)|Escudos)', l)
    if m:
        cat = {'ligeras': 'Ligera', 'medias': 'Media', 'pesadas': 'Pesada'}.get(m[2] or '', 'Escudo')
        continue
    m = re.match(r'^(.+?) (\d+ po) +(\+?\d+)( \+ modificador por Des(?: \(máx\. 2\))?)? (—|Fue \d+) (—|Desventaja) (\S+ kg)$', l)
    if not m:
        continue
    des = m[4] or ''
    armaduras.append({
        'Nombre': m[1], 'Categoría': cat, 'CA': m[3],
        'SumaDes': 'máx. 2' if 'máx' in des else ('sí' if des else 'no'),
        'FuerzaMínima': '' if m[5] == '—' else m[5].replace('Fue ', ''),
        'Sigilo': 'desventaja' if m[6] == 'Desventaja' else '',
        'Peso': m[7], 'Precio': m[2], 'Fuente': FUENTE,
    })

# ---------------------------------------------------------------- CLASES DE CADA CONJURO
clases_de = {}
i = busca(0, r'^Listas de conjuros')
fin_listas = busca(i, r'^Descripciones de conjuros')
clase = None
for l in lineas[i + 1:fin_listas]:
    m = re.match(r'^Conjuros de (\w+)', l)
    if m:
        clase = m[1].capitalize()
        continue
    if not l or re.match(r'^(Trucos|Nivel \d)', l):
        continue
    clases_de.setdefault(sin_acentos(l), []).append(clase)

# ---------------------------------------------------------------- CONJUROS
ESCUELAS = 'Abjuración|Adivinación|Conjuración|Encantamiento|Evocación|Ilusionismo|Ilusión|Nigromancia|Transmutación'
conjuros = []
i = fin_listas + 1
inicio_monstruos = busca(i, r'^Monstruos$')
bloques = []
for j in range(i, inicio_monstruos):
    if lineas[j].startswith('Tiempo de lanzamiento:'):
        bloques.append(j)
CARACT = 'Fuerza|Destreza|Constitución|Inteligencia|Sabiduría|Carisma'
for k, t in enumerate(bloques):
    nombre = lineas[t - 2]
    nivel_l = lineas[t - 1]
    m = re.match(rf'^({ESCUELAS})(?: nivel (\d)| \(truco\))( \(ritual\))?', nivel_l)
    if not m:
        print('CONJURO RARO', nombre, '|', nivel_l, file=sys.stderr)
        continue
    escuela = m[1]
    nivel = int(m[2]) if m[2] else 0
    ritual = bool(m[3])
    campos = {}
    j = t
    while j < len(lineas) and re.match(r'^(Tiempo de lanzamiento|Alcance|Componentes|Duración):', lineas[j]):
        clave, valor = lineas[j].split(':', 1)
        campos[clave] = valor.strip()
        j += 1
        # componentes partidos en dos líneas
        while clave == 'Componentes' and campos[clave].count('(') > campos[clave].count(')'):
            campos[clave] += ' ' + lineas[j]
            j += 1
    fin = (bloques[k + 1] - 2) if k + 1 < len(bloques) else inicio_monstruos
    cuerpo = []
    for l in lineas[j:fin]:
        if not l:
            continue
        if cuerpo and not cuerpo[-1].endswith(('.', ':')) and not l[0].isupper():
            cuerpo[-1] += ' ' + l
        elif cuerpo and not re.search(r'[.:]$', cuerpo[-1]):
            cuerpo[-1] += ' ' + l
        else:
            cuerpo.append(l)
    desc = '\n'.join(cuerpo).replace('- ', '-').strip()
    comp = campos.get('Componentes', '')
    mat = re.search(r'M \((.*)\)', comp)
    dur = campos.get('Duración', '')
    dado = re.search(r'(\d+d\d+(?: ?\+ ?\d+)?) (?:puntos )?de daño (?:de )?(\w+)', desc)
    salva = re.search(rf'tirada de salvación de ({CARACT})', desc)
    ataque = re.search(r'ataque de conjuro (cuerpo a cuerpo|a distancia)', desc)
    area = re.search(r'(cubo|cono|esfera|cilindro|línea|radio) de (\d+(?:,\d+)? m)', desc)
    escalado = re.search(r'A niveles superiores\.(.*)$', desc, re.S)
    conjuros.append({
        'Nombre': nombre, 'Nivel': nivel, 'Escuela': escuela,
        'Tiempo': campos.get('Tiempo de lanzamiento', ''), 'Alcance': campos.get('Alcance', ''),
        'Componentes': re.sub(r' \(.*\)', '', comp) if mat else comp,
        'Duracion': dur, 'Concentracion': dur.startswith('Concentración'), 'Ritual': ritual,
        'Descripcion': desc,
        'AtaqueSalvar': (f'Ataque {ataque[1]}' if ataque else (f'Salvación de {salva[1]}' if salva else '')),
        'TipoDano': dado[2] if dado else '', 'Dado': dado[1].replace(' ', '') if dado else '',
        'Area': f'{area[1]} de {area[2]}' if area else '',
        'MaterialNota': mat[1] if mat else '',
        'Escalado': escalado[1].strip() if escalado else '',
        'Clases': ', '.join(clases_de.get(sin_acentos(nombre), [])),
        'Fuente': FUENTE,
    })

# ---------------------------------------------------------------- CRIATURAS
criaturas, acciones = [], []
inicios = [j for j in range(inicio_monstruos, len(lineas)) if lineas[j].startswith('Clase de Armadura:')]
ULTIMA = len(lineas)
SECCIONES = {'Acciones': 'Acción', 'Reacciones': 'Reacción', 'Acciones legendarias': 'Acción legendaria'}


def entradas(lns):
    """Parte un trozo en entradas «Nombre. Texto…»."""
    r = []
    for l in lns:
        if not l:
            continue
        m = re.match(r'^([A-ZÁÉÍÓÚÑ¡¿][^.]{0,70}?(?: \([^)]*\))?)\. (.*)$', l)
        nuevo = m and (not r or r[-1][1].rstrip().endswith(('.', ')')))
        if nuevo:
            r.append([m[1], m[2]])
        elif r:
            r[-1][1] += ' ' + l
        else:
            r.append(['', l])
    for e in r:
        e[1] = re.sub(r'(\w)- (\w)', r'\1\2', e[1]).strip()
    return r


TIPOS = r'^(Aberración|Bestia|Celestial|Constructo|Dragón|Elemental|Feérico|Fata|Infernal|Gigante|Humanoide|Monstruosidad|Cieno|Planta|Muerto viviente|Enjambre|Limo|Fey)\b'


def cabecera(ca):
    # La línea del tipo puede ocupar dos renglones: se busca hacia arriba la
    # que empieza por un tipo de criatura; el nombre va justo encima.
    for atras in (1, 2, 3):
        if re.match(TIPOS, lineas[ca - atras]):
            return ca - atras - 1, ' '.join(lineas[ca - atras:ca])
    return ca - 2, lineas[ca - 1]


for k, ca in enumerate(inicios):
    pos_nombre, meta = cabecera(ca)
    nombre = lineas[pos_nombre]
    fin = cabecera(inicios[k + 1])[0] if k + 1 < len(inicios) else ULTIMA
    # Hasta la siguiente cabecera de apéndice o de grupo si la hubiera.
    trozo = lineas[ca:fin]
    datos = {}
    j = 0
    while j < len(trozo):
        l = trozo[j]
        m = re.match(r'^(Clase de Armadura|Puntos de golpe|Velocidad|Tiradas de salvación|Habilidades|Vulnerabilidades al daño|Vulnerabilidad a daño|Vulnerabilidad al daño|Resistencias al daño|Resistencia a daño|Resistencia al daño|Inmunidades al daño|Inmunidad a daño|Inmunidad al daño|Inmunidades a estados|Inmunidad a estados|Sentidos|Idiomas|Desafío):\s*(.*)$', l)
        if m:
            datos[m[1]] = m[2].strip()
            j += 1
            continue
        if re.match(r'^FUE DES CON INT SAB CAR', l):
            nums = re.findall(r'(\d+) \(([+−-]?\d+)\)', trozo[j + 1])
            datos['atributos'] = nums
            j += 2
            continue
        if 'Desafío' in datos:
            break
        # línea que sigue a la anterior (p. ej. idiomas partidos)
        if datos:
            ultima = list(datos)[-1]
            if isinstance(datos[ultima], str):
                datos[ultima] += ' ' + l
        j += 1
    resto = trozo[j:]
    # Rasgos hasta «Acciones», luego cada sección.
    partes, actual, nombre_sec = {}, [], 'Rasgos'
    for l in resto:
        if l in SECCIONES:
            partes[nombre_sec] = actual
            actual, nombre_sec = [], l
        else:
            actual.append(l)
    partes[nombre_sec] = actual
    m = re.match(r'^(.+?) (Diminut[oa]|Pequeñ[oa]|Median[oa]|Grande|Enorme|Gargantuesc[oa])(?: \(([^)]*)\))?, (.+)$', meta)
    tipo, tam, alin = (m[1], m[2], m[4]) if m else (meta, '', '')
    pg = re.match(r'^(\d+)(?: \((.+)\))?', datos.get('Puntos de golpe', ''))
    cam = re.match(r'^(\d+)(?: \((.+)\))?', datos.get('Clase de Armadura', ''))
    des = re.match(r'^([\d/]+) \(([\d\s.,]+) PX\)', datos.get('Desafío', ''))
    at = datos.get('atributos', [])
    fila = {
        'Nombre': nombre, 'Tipo': tipo, 'Tamaño': tam, 'Alineamiento': alin,
        'CA': cam[1] if cam else datos.get('Clase de Armadura', ''),
        'CANota': cam[2] if cam and cam[2] else '',
        'PG': pg[1] if pg else '', 'DadosPG': (pg[2] or '').replace(' ', '').replace('−', '-') if pg else '',
        'Velocidad': datos.get('Velocidad', ''),
    }
    for (abrev, (pun, mod)) in zip(['FUE', 'DES', 'CON', 'INT', 'SAB', 'CAR'], at):
        fila[abrev] = int(pun)
    fila.update({
        'Salvaciones': datos.get('Tiradas de salvación', ''),
        'Habilidades': datos.get('Habilidades', ''),
        'Vulnerabilidades': datos.get('Vulnerabilidades al daño', datos.get('Vulnerabilidad a daño', datos.get('Vulnerabilidad al daño', ''))),
        'Resistencias': datos.get('Resistencias al daño', datos.get('Resistencia a daño', datos.get('Resistencia al daño', ''))),
        'Inmunidades': datos.get('Inmunidades al daño', datos.get('Inmunidad a daño', datos.get('Inmunidad al daño', ''))),
        'InmuneEstados': datos.get('Inmunidades a estados', datos.get('Inmunidad a estados', '')),
        'Sentidos': datos.get('Sentidos', ''), 'Idiomas': datos.get('Idiomas', ''),
        'Desafío': des[1] if des else datos.get('Desafío', ''), 'PX': re.sub(r'\s', '', des[2]) if des else '',
        'Rasgos': '\n'.join(f'{n}. {t}' if n else t for n, t in entradas(partes.get('Rasgos', []))),
        'InvocableCon': '', 'Fuente': FUENTE,
    })
    criaturas.append(fila)
    for sec, tipo_acc in SECCIONES.items():
        for n, t in entradas(partes.get(sec, [])):
            if not n:
                continue
            a = re.search(r'Ataque (?:con|de) (?:arma|conjuro) (cuerpo a cuerpo o a distancia|cuerpo a cuerpo|a distancia): ([+−-]\d+) a impactar(?: \([^)]*\))?,? (?:alcance|distancia) ([\d,/]+ m)', t)
            imp = re.search(r'Impacto: (\d+) \((\d+d\d+(?: ?[+−-] ?\d+)?)\) de daño (\w+)', t)
            mas = re.search(r'más (\d+) \((\d+d\d+(?: ?[+−-] ?\d+)?)\) de daño (?:de )?(\w+)', t)
            sal = re.search(rf'tirada de salvación de ({CARACT}) con CD (\d+)', t)
            rec = re.search(r'\(Recarga ([\d–-]+)\)', n)
            dan2 = None
            if not imp:
                dan2 = re.search(r'(\d+) \((\d+d\d+(?: ?[+−-] ?\d+)?)\) de daño (?:de )?(\w+)', t)
            if not imp and not dan2:
                fijo = re.search(r'Impacto: (\d+) de daño (?:de )?(\w+)', t)
                if fijo:
                    dan2 = [None, fijo[1], fijo[1], fijo[2]]
            acciones.append({
                'Criatura': nombre, 'Sección': tipo_acc,
                'Nombre': re.sub(r' \(Recarga [^)]*\)', '', n),
                'Ataque': a[1] if a else '', 'Bonificador': (a[2].replace('−', '-') if a else ''),
                'Alcance': a[3] if a else '',
                'Daño': (imp[2] if imp else (dan2[2] if dan2 else '')).replace(' ', '').replace('−', '-'),
                'DañoMedio': imp[1] if imp else (dan2[1] if dan2 else ''),
                'TipoDaño': imp[3] if imp else (dan2[3] if dan2 else ''),
                'DañoExtra': f'{mas[2].replace(" ", "").replace("−", "-")} {mas[3]}' if mas else '',
                'Salvación': sal[1] if sal else '', 'CD': sal[2] if sal else '',
                'Recarga': rec[1] if rec else '', 'Texto': t, 'Fuente': FUENTE,
            })

json.dump({'ARMAS': armas, 'ARMADURAS': armaduras, 'CONJUROS': conjuros,
           'CRIATURAS': criaturas, 'ACCIONES': acciones},
          open(sys.argv[2], 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print({k: len(v) for k, v in [('ARMAS', armas), ('ARMADURAS', armaduras), ('CONJUROS', conjuros),
                               ('CRIATURAS', criaturas), ('ACCIONES', acciones)]})
