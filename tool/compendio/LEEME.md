# El compendio: armas, armaduras, conjuros, criaturas y objetos mágicos del SRD 5.1

Sale del **SRD 5.1 oficial en español** de Wizards (reglas de 2014, licencia CC-BY-4.0):
<https://media.wizards.com/2023/downloads/dnd/SRD_CC_v5.1_ES.pdf>. Los números se comprueban
contra la base de datos inglesa de 2014 de 5e-bits
(<https://github.com/5e-bits/5e-database>, `src/2014/en/`).

El resultado es `datos/compendio/Grimorio-compendio-SRD5.1.xlsx`, que el usuario sube a su
Google Drive como hoja pública (y donde añade lo suyo con otra «Fuente»).

## Rehacerlo

Con Python y `pip install pypdf openpyxl` (mejor en un entorno aparte), con el PDF del SRD y
los tres JSON de 5e-bits (`5e-SRD-Monsters.json`, `5e-SRD-Spells.json`,
`5e-SRD-Equipment.json`) en una carpeta `bits/`:

```bash
python 1_volcar_pdf.py SRD_CC_v5.1_ES.pdf plano.txt
python 2_srd_a_tablas.py plano.txt tablas.json
python 3_cruzar.py tablas.json bits cruzado.json informe.txt
python 5_objetos_magicos.py plano.txt objetos.json
python 4_a_excel.py cruzado.json Grimorio-compendio-SRD5.1.xlsx objetos.json
python 6_a_app.py cruzado.json objetos.json ../../assets/compendio/srd51.json
```

`5_objetos_magicos.py` saca los 240 objetos mágicos (el capítulo «de la A a la Z» y el Orbe
de los Dragones): tipo, rareza, sintonización y descripción. No hay base inglesa con la que
cruzarlos; sus dudas las imprime con «REVISAR». `6_a_app.py` monta los datos que lleva la app.

`3_cruzar.py` escribe en `informe.txt` lo que no cuadra con la base inglesa (2026-12-10: 294
de 308 criaturas cuadran del todo; las 9 «sin pareja» son formas con números idénticos, como
los licántropos). `4_a_excel.py` lo copia en la pestaña REVISAR del Excel.

## Por qué el 5.1 y no el 5.2.1

**Decidido con el usuario (2026-12-10): solo el 5.1.** El 5.2/5.2.1 son las reglas de 2024
(reescriben conjuros, criaturas y objetos, y añaden maestrías de armas, dotes, especies…);
mezclarlo daría dos versiones de lo mismo. Si el grupo pasa a 2024, sería una segunda edición
del Libro con un interruptor, no una mezcla.

### Detalle

La partida del usuario va con las reglas de 2014. En las de 2024 (SRD 5.2.1, del que sí hay
extracciones en español ya hechas, p. ej. gonzalorf/dnd-srd) «Conjurar animales» ya no trae
bestias con su ficha, que es justo lo que el usuario quiere tener («invocaciones»).
