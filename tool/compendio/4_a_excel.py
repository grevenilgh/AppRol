"""Monta el Excel del compendio (para subirlo a Google Drive como hoja).

Uso: python 4_a_excel.py cruzado.json salida.xlsx [objetos.json]

Con objetos.json (de 5_objetos_magicos.py) añade la pestaña OBJETOS_MAGICOS.
"""
import json
import sys

from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter

d = json.load(open(sys.argv[1], encoding='utf-8'))
if len(sys.argv) > 3:
    d['OBJETOS_MAGICOS'] = json.load(open(sys.argv[3], encoding='utf-8'))

COLUMNAS = {
    'ARMAS': ['Nombre', 'Categoría', 'Tipo', 'Daño', 'TipoDaño', 'Versátil', 'Alcance',
              'Propiedades', 'Peso', 'Precio', 'Fuente'],
    'ARMADURAS': ['Nombre', 'Categoría', 'CA', 'SumaDes', 'FuerzaMínima', 'Sigilo', 'Peso',
                  'Precio', 'Fuente'],
    # Las mismas columnas que la pestaña CATALOGO de la app web (la
    # biblioteca de conjuros), más «Escalado».
    'CONJUROS': ['Nombre', 'NombreEN', 'Nivel', 'Escuela', 'Tiempo', 'Alcance', 'Componentes',
                 'Duracion', 'Concentracion', 'Ritual', 'AtaqueSalvar', 'TipoDano', 'Dado',
                 'Area', 'Escalado', 'MaterialNota', 'Clases', 'Descripcion', 'Fuente'],
    'CRIATURAS': ['Nombre', 'NombreEN', 'Tipo', 'Tamaño', 'Alineamiento', 'Desafío', 'PX', 'CA',
                  'CANota', 'PG', 'DadosPG', 'Velocidad', 'FUE', 'DES', 'CON', 'INT', 'SAB', 'CAR',
                  'Salvaciones', 'Habilidades', 'Vulnerabilidades', 'Resistencias', 'Inmunidades',
                  'InmuneEstados', 'Sentidos', 'Idiomas', 'InvocableCon', 'Rasgos', 'Fuente'],
    'ACCIONES': ['Criatura', 'Sección', 'Nombre', 'Ataque', 'Bonificador', 'Alcance', 'Daño',
                 'DañoMedio', 'TipoDaño', 'DañoExtra', 'Salvación', 'CD', 'Recarga', 'Texto',
                 'Fuente'],
    'OBJETOS_MAGICOS': ['Nombre', 'Tipo', 'Subtipo', 'Rareza', 'Sintonizacion',
                        'CondicionSintonia', 'Descripcion', 'Fuente'],
}
ANCHAS = {'Descripcion': 70, 'Rasgos': 70, 'Texto': 70, 'Propiedades': 40, 'Escalado': 40,
          'InvocableCon': 34, 'Sentidos': 30, 'Idiomas': 26, 'Velocidad': 22}

LEEME = [
    ('Compendio de Grimorio (D&D 5e, reglas de 2014)', True),
    ('', False),
    ('Qué es', True),
    ('Armas, armaduras, conjuros y criaturas del Documento de referencia del sistema 5.1 (SRD 5.1) '
     'oficial en español, más sus objetos mágicos, ordenados para que la app Grimorio pueda '
     'leerlos y tirar los dados.', False),
    ('', False),
    ('Cómo añadir cosas tuyas', True),
    ('Añade filas al final de cada pestaña y pon en «Fuente» lo que quieras (por ejemplo «Casero» '
     'o el nombre del libro). Las filas con Fuente «SRD 5.1» son las oficiales: si un día se '
     'vuelven a cargar, solo se cambian esas y lo tuyo se queda.', False),
    ('Los ataques de cada criatura van en ACCIONES, uno por fila, con la columna «Criatura» igual '
     'que su nombre en CRIATURAS. Escribe los dados como 2d6+3 para que la app los pueda tirar.', False),
    ('No metas en una hoja PÚBLICA cosas de libros que no son libres (Xanathar, Tasha…): '
     'solo lo del SRD y lo que sea tuyo.', False),
    ('', False),
    ('Columnas que entiende la app', True),
    ('ARMAS: Daño (1d8), TipoDaño, Versátil (1d10), Alcance (24/96 m).', False),
    ('CONJUROS: las mismas columnas que la biblioteca de la app; Dado y TipoDano son el daño '
     'principal; AtaqueSalvar dice si es ataque o salvación y de qué característica.', False),
    ('CRIATURAS: PG con sus dados (DadosPG), los seis atributos, y en InvocableCon qué conjuro '
     'la puede traer (Conjurar animales, Encontrar familiar…).', False),
    ('ACCIONES: Bonificador (+4) para el d20, Daño (2d4+2), DañoExtra, Salvación y CD.', False),
    ('OBJETOS_MAGICOS: Tipo (Objeto maravilloso, Anillo, Arma…), Rareza, y Sintonizacion «sí» '
     'si requiere sintonización (con su condición, si la tiene, en CondicionSintonia).', False),
    ('', False),
    ('Comprobación', True),
    ('Los números de las criaturas se han comparado con la base de datos inglesa del SRD 2014 '
     '(5e-bits): 294 de 308 cuadran del todo; las demás tienen alguna diferencia menor que '
     'conviene revisar (ver la pestaña REVISAR).', False),
    ('', False),
    ('Licencia', True),
    ('Esta obra incluye materiales extraídos del Documento de referencia del sistema 5.1 '
     '(“SRD 5.1”) de Wizards of the Coast LLC, que está disponible en '
     'https://dnd.wizards.com/es/resources/systems-reference-document. El SRD 5.1 tiene la '
     'licencia Creative Commons Atribución/Reconocimiento 4.0 Licencia Pública Internacional, '
     'que está disponible en https://creativecommons.org/licenses/by/4.0/legalcode.es.', False),
]

wb = Workbook()
ws = wb.active
ws.title = 'LEEME'
ws.column_dimensions['A'].width = 110
for i, (t, negrita) in enumerate(LEEME, 1):
    c = ws.cell(row=i, column=1, value=t)
    c.alignment = Alignment(wrap_text=True, vertical='top')
    if negrita:
        c.font = Font(bold=True, size=13 if i == 1 else 11)

cabecera = PatternFill('solid', fgColor='8C1C13')
for hoja, cols in COLUMNAS.items():
    if hoja not in d:
        continue
    ws = wb.create_sheet(hoja)
    ws.append(cols)
    for fila in d[hoja]:
        ws.append([
            ('sí' if fila.get(c) is True else ('' if fila.get(c) is False else fila.get(c, '')))
            for c in cols
        ])
    for j, c in enumerate(cols, 1):
        cel = ws.cell(row=1, column=j)
        cel.font = Font(bold=True, color='FFFFFF')
        cel.fill = cabecera
        ws.column_dimensions[get_column_letter(j)].width = ANCHAS.get(c, max(10, len(c) + 4))
    ws.freeze_panes = 'B2'
    ws.auto_filter.ref = ws.dimensions

# Lo que no cuadra con la base inglesa, para revisarlo.
ws = wb.create_sheet('REVISAR')
ws.append(['Qué no cuadra con la base de datos inglesa (5e-bits)'])
ws.cell(row=1, column=1).font = Font(bold=True)
ws.column_dimensions['A'].width = 120
for l in open(sys.argv[1].replace('cruzado.json', 'informe.txt'), encoding='utf-8'):
    ws.append([l.rstrip()])

wb.save(sys.argv[2])
print('ok', {h: len(d[h]) for h in COLUMNAS if h in d})
