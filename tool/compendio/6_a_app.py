"""Monta los datos que lleva la app (assets/compendio/srd51.json).

Uso: python 6_a_app.py cruzado.json objetos.json srd51.json

Son las mismas filas que el Excel (cruzado.json, más los objetos mágicos de
5_objetos_magicos.py en OBJETOS_MAGICOS), sin los campos vacíos para que
pese menos.
"""
import json
import sys


def sin_vacios(f):
    return {k: v for k, v in f.items() if v not in ('', None, False, [])}


d = json.load(open(sys.argv[1], encoding='utf-8'))
d['OBJETOS_MAGICOS'] = json.load(open(sys.argv[2], encoding='utf-8'))
app = {k: [sin_vacios(f) for f in v] for k, v in d.items()}
json.dump(app, open(sys.argv[3], 'w', encoding='utf-8'), ensure_ascii=False,
          separators=(',', ':'))
print('ok', {k: len(v) for k, v in app.items()})
