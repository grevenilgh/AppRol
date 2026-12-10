"""Comprueba las tablas sacadas del SRD en español contra los datos ingleses
de 2014 (5e-bits) y añade los nombres en inglés y «InvocableCon».

Uso: python cruzar.py tablas.json bits/ salida.json informe.txt
"""
import json
import re
import sys
from collections import Counter
from fractions import Fraction

tablas = json.load(open(sys.argv[1], encoding='utf-8'))
bits = sys.argv[2]
mon = json.load(open(f'{bits}/5e-SRD-Monsters.json', encoding='utf-8'))
spells = json.load(open(f'{bits}/5e-SRD-Spells.json', encoding='utf-8'))
inf = []


def clave_m(c):
    return (c.get('FUE'), c.get('DES'), c.get('CON'), c.get('INT'), c.get('SAB'), c.get('CAR'), str(c.get('PG')))


ingleses = {}
for m in mon:
    k = (m['strength'], m['dexterity'], m['constitution'], m['intelligence'], m['wisdom'], m['charisma'],
         str(m['hit_points']))
    ingleses.setdefault(k, []).append(m)

bien = mal = sin = 0
acc_por = {}
for a in tablas['ACCIONES']:
    acc_por.setdefault(a['Criatura'], []).append(a)

for c in tablas['CRIATURAS']:
    cand = ingleses.get(clave_m(c), [])
    if len(cand) != 1:
        sin += 1
        inf.append(f'SIN PAREJA ({len(cand)}): {c["Nombre"]}')
        continue
    m = cand[0]
    c['NombreEN'] = m['name']
    problemas = []
    cas = [str(x['value']) for x in m.get('armor_class', [])]
    if str(c['CA']) not in cas:
        problemas.append(f'CA {c["CA"]} vs {cas}')
    if m.get('hit_points_roll', '').replace(' ', '') != c['DadosPG']:
        problemas.append(f'PG {c["DadosPG"]} vs {m.get("hit_points_roll")}')
    cr = Fraction(str(m['challenge_rating']))
    try:
        cr_es = Fraction(c['Desafío'])
    except Exception:
        cr_es = None
    if cr_es != cr:
        problemas.append(f'Desafío {c["Desafío"]} vs {m["challenge_rating"]}')
    # ataques: bonificadores y dados
    en_bon = Counter(str(a['attack_bonus']) for a in m.get('actions', []) if 'attack_bonus' in a)
    es_bon = Counter(a['Bonificador'].lstrip('+') for a in acc_por.get(c['Nombre'], [])
                     if a['Bonificador'] and a['Sección'] == 'Acción')
    if en_bon != es_bon:
        problemas.append(f'bonificadores {dict(es_bon)} vs {dict(en_bon)}')
    en_dados = Counter()
    for a in m.get('actions', []):
        for d in a.get('damage', []) or []:
            if 'damage_dice' in d:
                en_dados[d['damage_dice'].replace(' ', '')] += 1
    es_dados = Counter()
    for a in acc_por.get(c['Nombre'], []):
        if a['Sección'] != 'Acción':
            continue
        if a['Daño']:
            es_dados[a['Daño']] += 1
        if a['DañoExtra']:
            es_dados[a['DañoExtra'].split()[0]] += 1
    faltan = en_dados - es_dados
    if faltan:
        problemas.append(f'dados que no salen {dict(faltan)}')
    if problemas:
        mal += 1
        inf.append(f'{c["Nombre"]} / {m["name"]}: ' + '; '.join(problemas))
    else:
        bien += 1

inf.insert(0, f'CRIATURAS: {bien} cuadran, {mal} con diferencias, {sin} sin pareja '
              f'(de {len(tablas["CRIATURAS"])}; inglés {len(mon)})')

# ------------------------------------------------------------- Invocables
# Con las reglas de 2014 (SRD 5.1): qué conjuro trae a cada criatura.
FAMILIAR = {'Bat', 'Cat', 'Crab', 'Frog', 'Hawk', 'Lizard', 'Octopus', 'Owl', 'Poisonous Snake',
            'Quipper', 'Rat', 'Raven', 'Sea Horse', 'Spider', 'Weasel'}
nombres = {c['Nombre'] for c in tablas['CONJUROS']}


def conj(*candidatos):
    for n in candidatos:
        if n in nombres:
            return n
    return candidatos[0]


C_ANIMALES = conj('Conjurar animales')
C_FAMILIAR = conj('Encontrar familiar')
C_ELEM_MEN = conj('Conjurar elementales menores')
C_BOSQUE = conj('Conjurar seres del bosque')
C_CELESTIAL = conj('Conjurar celestial')
C_ELEMENTAL = conj('Conjurar elemental')
C_FEERICO = conj('Conjurar feérico', 'Conjurar fata', 'Conjurar ser feérico')
inf.append('Conjuros de invocar: ' + ', '.join(
    f'{n} ({"sí" if n in nombres else "NO ESTÁ"})'
    for n in [C_ANIMALES, C_FAMILIAR, C_ELEM_MEN, C_BOSQUE, C_ELEMENTAL, C_FEERICO, C_CELESTIAL]))

for c in tablas['CRIATURAS']:
    try:
        cr = Fraction(c['Desafío'])
    except Exception:
        continue
    t = c['Tipo'].lower()
    inv = []
    if t.startswith('bestia') and cr <= 2:
        inv.append(f'{C_ANIMALES} (ND {c["Desafío"]})')
    if c.get('NombreEN') in FAMILIAR:
        inv.append(C_FAMILIAR)
    if t.startswith('elemental') and cr <= 2:
        inv.append(C_ELEM_MEN)
    if t.startswith('elemental') and cr <= 5:
        inv.append(C_ELEMENTAL)
    if t.startswith('fe') and cr <= 2:
        inv.append(C_BOSQUE)
    if (t.startswith('fe') or t.startswith('bestia')) and cr <= 6:
        inv.append(C_FEERICO)
    if t.startswith('celestial') and cr <= 4:
        inv.append(C_CELESTIAL)
    c['InvocableCon'] = '; '.join(inv)

inf.append('Invocables: ' + str(sum(1 for c in tablas['CRIATURAS'] if c['InvocableCon'])))

# ------------------------------------------------------------- Conjuros: nombre inglés
# Se empareja por nivel + escuela + componentes + tiempo y se desempata por
# el dado de daño. Los que no quedan claros se dejan sin nombre inglés.
ESC = {'Abjuration': 'Abjuración', 'Divination': 'Adivinación', 'Conjuration': 'Conjuración',
       'Enchantment': 'Encantamiento', 'Evocation': 'Evocación', 'Illusion': 'Ilusionismo',
       'Necromancy': 'Nigromancia', 'Transmutation': 'Transmutación'}
porclave = {}
for s in spells:
    k = (s['level'], ESC[s['school']['name']], ''.join(sorted(s.get('components', []))),
         s.get('ritual', False), s.get('concentration', False))
    porclave.setdefault(k, []).append(s)
emp = 0
for c in tablas['CONJUROS']:
    comp = ''.join(sorted(x for x in ('V', 'S', 'M') if re.search(rf'\b{x}\b', c['Componentes'] + (' M' if c['MaterialNota'] else ''))))
    k = (c['Nivel'], c['Escuela'], comp, c['Ritual'], c['Concentracion'])
    cand = porclave.get(k, [])
    if len(cand) > 1 and c['Dado']:
        d = c['Dado'].split('+')[0]
        cand2 = [s for s in cand if d in json.dumps(s.get('damage', {}))]
        if cand2:
            cand = cand2
    if len(cand) == 1:
        c['NombreEN'] = cand[0]['name']
        emp += 1
    else:
        c['NombreEN'] = ''
inf.append(f'CONJUROS: {emp} de {len(tablas["CONJUROS"])} con nombre inglés seguro (inglés {len(spells)})')

json.dump(tablas, open(sys.argv[3], 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
open(sys.argv[4], 'w', encoding='utf-8').write('\n'.join(inf))
print('\n'.join(inf[:3] + inf[-3:]))
