// Sirve build/web en http://localhost:8770 para ver la app en el navegador.
// Uso: flutter build web --release  y luego  node tool/servir.js
const http = require('http');
const fs = require('fs');
const path = require('path');

const raiz = path.join(__dirname, '..', 'build', 'web');
const tipos = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.mjs': 'text/javascript',
  '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png',
  '.otf': 'font/otf', '.ttf': 'font/ttf', '.ico': 'image/x-icon', '.css': 'text/css', '.svg': 'image/svg+xml'
};

http.createServer((req, res) => {
  let ruta = decodeURIComponent(req.url.split('?')[0]);
  if (ruta === '/') ruta = '/index.html';
  // La partida real del usuario (no se sube): solo para probar en local.
  const fichero = ruta === '/partida.json'
    ? path.join(__dirname, '..', 'datos-reales', 'partida.json')
    : path.normalize(path.join(raiz, ruta));
  if (ruta !== '/partida.json' && !fichero.startsWith(raiz)) { res.writeHead(403); return res.end(); }
  fs.readFile(fichero, (err, datos) => {
    if (err) { res.writeHead(404); return res.end('No existe'); }
    res.writeHead(200, {
      'Content-Type': tipos[path.extname(fichero)] || 'application/octet-stream',
      'Cache-Control': 'no-store'
    });
    res.end(datos);
  });
}).listen(8770, () => console.log('http://localhost:8770'));
