"""Saca los objetos mágicos del SRD 5.1 en español a una tabla.

Uso: python 5_objetos_magicos.py plano.txt objetos.json

Lee el capítulo «Objetos mágicos de la A a la Z» (hasta «Objetos mágicos
conscientes») y el único artefacto del SRD, el Orbe de los Dragones. Cada
objeto empieza por su nombre y, en la línea de debajo, su categoría y rareza:

    Capa de protección
    Objeto maravilloso, infrecuente (requiere sintonización)

De ahí salen las columnas Nombre, Tipo, Subtipo, Rareza, Sintonizacion,
CondicionSintonia, Descripcion y Fuente. Las tablas de dentro de algunos
objetos (la bolsa de trucos, la baraja de las ilusiones…) quedan como texto.
"""
import json
import re
import sys

TIPOS = ('Objeto maravilloso', 'Arma', 'Armadura', 'Anillo', 'Varita', 'Vara',
         'Bastón', 'Poción', 'Pergamino')
RAREZA = re.compile(
    r'(rareza variable|rareza según[^,(]*|muy rar[oa]|infrecuente|común|'
    r'rar[oa]|legendari[oa]|artefacto)', re.I)
CABECERA = re.compile(r'^(' + '|'.join(TIPOS) + r')\b(\s*\(([^)]*)\))?\s*,\s*(.+)$')


def lineas_limpias(texto):
    """Las líneas sin las cabeceras de página. Marca con '¶' las que
    empiezan párrafo (en el PDF van sangradas con un espacio)."""
    r = []
    for l in texto.split('\n'):
        s = l.rstrip()
        if s.startswith('=====PAGINA') or 'Documento de referencia del sistema 5.1.' in s:
            continue
        if s.startswith('Prohibida la reventa') or s.startswith('o fotocopiar este documento'):
            continue
        sangrada = s.startswith(' ') and s.strip() != ''
        s = s.strip()
        r.append(('¶' if sangrada else '') + s)
    return r


def rareza_de(t):
    m = RAREZA.search(t)
    if not m:
        return ''
    # «infrecuente (+1), rara (+2) o muy rara (+3)»: depende del objeto.
    if len(RAREZA.findall(t)) > 1:
        return 'Variable'
    x = m.group(1).lower()
    if x.startswith('rareza'):
        return 'Variable'
    if x.startswith('muy'):
        return 'Muy raro'
    return {'infrecuente': 'Infrecuente', 'común': 'Común', 'artefacto': 'Artefacto'}.get(
        x, 'Legendario' if x.startswith('legend') else 'Raro')


def es_cabecera(lns, i):
    """Si la línea i (con las que la sigan, si el paréntesis no se cierra)
    es la de categoría y rareza. Devuelve (texto, líneas que ocupa)."""
    t = lns[i].lstrip('¶')
    if not CABECERA.match(t) and not any(t.startswith(x) and t.endswith(('(', ',')) for x in TIPOS):
        return None
    n = 1
    while (t.count('(') > t.count(')') or t.endswith(',')) and i + n < len(lns) and n < 4:
        t += ' ' + lns[i + n].lstrip('¶')
        n += 1
    m = CABECERA.match(t)
    if not m or not RAREZA.search(m.group(4)):
        return None
    return t, n


def parrafos(lns):
    texto = ''
    for l in lns:
        if not l:
            continue
        nuevo = l.startswith('¶') or l.startswith('•')
        l = l.lstrip('¶')
        if not texto:
            texto = l
        elif nuevo:
            texto += '\n' + l
        elif texto.endswith('-') and not texto.endswith(' -'):
            texto = texto[:-1] + l
        else:
            texto += ' ' + l
    return re.sub(r'[ \t]+', ' ', texto).strip()


def objetos(lns):
    # Las cabeceras de objeto, con el nombre en la línea de antes.
    marcas = []
    for i in range(1, len(lns)):
        c = es_cabecera(lns, i)
        if c:
            j = i - 1
            while j > 0 and not lns[j]:
                j -= 1
            marcas.append((j, i, c))
    r = []
    for k, (j, i, (cab, n)) in enumerate(marcas):
        fin = marcas[k + 1][0] if k + 1 < len(marcas) else len(lns)
        m = CABECERA.match(cab)
        resto = m.group(4)
        sint = re.search(r'\(requiere sintonización([^)]*)\)', resto)
        nombre = lns[j].lstrip('¶').strip()
        # Nombres partidos en dos líneas: «Piedra de la buena fortuna (piedra
        # / de la suerte)».
        if j > 0 and (nombre[:1].islower() or nombre.count(')') > nombre.count('(')):
            nombre = lns[j - 1].lstrip('¶').strip() + ' ' + nombre
        r.append({
            'Nombre': nombre,
            'Tipo': m.group(1),
            'Subtipo': (m.group(3) or '').strip(),
            'Rareza': rareza_de(resto),
            'Sintonizacion': 'sí' if sint else '',
            'CondicionSintonia': (sint.group(1).strip() if sint else ''),
            'Descripcion': parrafos(lns[i + n:fin]),
            'Fuente': 'SRD 5.1',
        })
    return r


def main(entrada, salida):
    lns = lineas_limpias(open(entrada, encoding='utf-8').read())
    ini = lns.index('Objetos mágicos de la A a la Z')
    fin = next(i for i in range(ini, len(lns))
               if lns[i] == 'Objetos mágicos' and lns[i + 1].lstrip('¶') == 'conscientes')
    lista = objetos(lns[ini + 1:fin])
    # El artefacto: desde su nombre hasta los monstruos.
    a = lns.index('Orbe de los Dragones')
    b = next(i for i in range(a, len(lns)) if lns[i] == 'Monstruos')
    lista += objetos(lns[a:b])
    json.dump(lista, open(salida, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    # Lo dudoso, para revisarlo a mano.
    for o in lista:
        nombre = o['Nombre']
        if (not nombre[:1].isupper() or nombre.endswith((' de', ' del', ' y', ',', '.'))
                or len(nombre) > 45 or not o['Descripcion'] or not o['Rareza']):
            print('REVISAR:', nombre, '|', o['Tipo'], '|', o['Rareza'])
    print(len(lista), 'objetos')


if __name__ == '__main__':
    main(*sys.argv[1:3])
