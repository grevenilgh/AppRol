// Convierte los SVG de assets/iconos/ (de game-icons.net, CC BY 3.0) en
// lib/iconos_datos.dart: un mapa nombre → trazado. Así los iconos van dentro
// del código, se pintan al instante y del color que haga falta.
// Uso: node tool/generar-iconos.js
const fs = require('fs');
const path = require('path');

const origen = path.join(__dirname, '..', 'assets', 'iconos');
const lineas = [
  '// GENERADO por tool/generar-iconos.js: no editar a mano.',
  '// Iconos de game-icons.net (Lorc, Delapouite), licencia CC BY 3.0.',
  '// El lienzo de todos es de 512 x 512.',
  '',
  'const trazadosDeIconos = <String, String>{',
];
for (const f of fs.readdirSync(origen).filter((n) => n.endsWith('.svg')).sort()) {
  const svg = fs.readFileSync(path.join(origen, f), 'utf8');
  const d = [...svg.matchAll(/<path[^>]*\sd="([^"]+)"/g)]
    .map((m) => m[1])
    .filter((t) => t !== 'M0 0h512v512H0z')
    .join(' ');
  if (!d) throw new Error('Sin trazado: ' + f);
  lineas.push("  '" + f.replace('.svg', '') + "':", "      '" + d + "',");
}
lineas.push('};', '');
fs.writeFileSync(path.join(__dirname, '..', 'lib', 'iconos_datos.dart'), lineas.join('\n'));
console.log('ok');
