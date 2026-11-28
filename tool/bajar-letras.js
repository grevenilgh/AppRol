// Baja las letras de la app a assets/fonts/ desde los servidores de Google
// Fonts, para que vayan DENTRO de la app y se vean sin conexión. Las
// direcciones salen del paquete google_fonts (cada fichero va por su huella
// SHA-256, que aquí se comprueba). Solo hace falta volver a ejecutarlo si se
// cambia de letras: `node tool/bajar-letras.js`.
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const os = require('os');

const paquete = path.join(
  os.homedir(), 'AppData', 'Local', 'Pub', 'Cache', 'hosted', 'pub.dev',
  'google_fonts-9.0.0', 'lib', 'src', 'google_fonts_parts',
);
const quiero = [
  // [función del paquete, parte, fichero base, [[peso, estilo], ...]]
  ['cinzel', 'part_c.dart', 'Cinzel', [[500, 'normal'], [700, 'normal'], [900, 'normal']]],
  ['cinzelDecorative', 'part_c.dart', 'CinzelDecorative', [[400, 'normal'], [700, 'normal'], [900, 'normal']]],
  ['ebGaramond', 'part_e.dart', 'EBGaramond', [[500, 'normal'], [700, 'normal'], [500, 'italic']]],
  ['cormorantGaramond', 'part_c.dart', 'CormorantGaramond', [[500, 'normal'], [700, 'normal'], [500, 'italic']]],
];

(async () => {
  const destino = path.join(__dirname, '..', 'assets', 'fonts');
  fs.mkdirSync(destino, { recursive: true });
  for (const [funcion, parte, base, variantes] of quiero) {
    const fuente = fs.readFileSync(path.join(paquete, parte), 'utf8');
    const i = fuente.indexOf(`static TextStyle ${funcion}({`);
    if (i < 0) throw new Error('No encuentro ' + funcion);
    const trozo = fuente.slice(i, i + 9000);
    const huellas = {};
    const re = /fontWeight: FontWeight\.w(\d+),\s*fontStyle: FontStyle\.(\w+),\s*\):\s*(?:const\s+)?GoogleFontsFile\(\s*'([0-9a-f]{64})'/g;
    for (const m of trozo.matchAll(re)) {
      const clave = m[1] + m[2];
      if (!(clave in huellas)) huellas[clave] = m[3];
    }
    for (const [peso, estilo] of variantes) {
      const huella = huellas[peso + estilo];
      if (!huella) throw new Error(`Sin huella: ${base} ${peso} ${estilo}`);
      const r = await fetch(`https://fonts.gstatic.com/s/a/${huella}.ttf`);
      if (!r.ok) throw new Error(`${base} ${peso}: ${r.status}`);
      const datos = Buffer.from(await r.arrayBuffer());
      const real = crypto.createHash('sha256').update(datos).digest('hex');
      if (real !== huella) throw new Error(`${base} ${peso}: la huella no coincide`);
      const nombre = `${base}-${peso}${estilo === 'italic' ? 'i' : ''}.ttf`;
      fs.writeFileSync(path.join(destino, nombre), datos);
      console.log(nombre, datos.length);
    }
  }
})();
