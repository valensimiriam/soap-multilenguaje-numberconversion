// =============================================================================
// V3 – Aplicación web: número a letras en español
// Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
//
// Uso:     node v3_webapp.js
// Acceso:  http://localhost:3000/<numero>
// Ejemplo: http://localhost:3000/4259
//
// Dependencias:
//   npm install express soap
//
// Flujo:
//   1. El número llega en la URL (ej: /4259)
//   2. Se consulta el servicio SOAP → resultado en inglés
//   3. Se convierte al español con lógica propia en JavaScript
//   4. Se muestra una página HTML con ambos resultados
// =============================================================================

const express = require('express');
const soap    = require('soap');

const app      = express();
const PORT     = 3000;
const WSDL_URL = 'https://www.dataaccess.com/webservicesserver/NumberConversion.wso?WSDL';

// ── SOAP: NumberToWords ──────────────────────────────────────────────────────
async function numberToWordsEn(number) {
  const client  = await soap.createClientAsync(WSDL_URL);
  const [result] = await client.NumberToWordsAsync({ ubiNum: number });
  return result.NumberToWordsResult;
}

// ── Conversión a español (lógica propia en JavaScript) ───────────────────────
const UNIDADES = [
  'cero','uno','dos','tres','cuatro','cinco','seis','siete','ocho','nueve',
  'diez','once','doce','trece','catorce','quince','dieciséis','diecisiete',
  'dieciocho','diecinueve'
];

const DECENAS = [
  '','','veinte','treinta','cuarenta','cincuenta',
  'sesenta','setenta','ochenta','noventa'
];

const CENTENAS = [
  '','ciento','doscientos','trescientos','cuatrocientos','quinientos',
  'seiscientos','setecientos','ochocientos','novecientos'
];

function menosDeMil(n) {
  if (n < 20) return UNIDADES[n];
  if (n < 30) return n === 20 ? 'veinte' : 'veinti' + UNIDADES[n - 20];
  if (n < 100) {
    const dec  = DECENAS[Math.floor(n / 10)];
    const unit = n % 10;
    return unit === 0 ? dec : `${dec} y ${UNIDADES[unit]}`;
  }
  const c    = Math.floor(n / 100);
  const rest = n % 100;
  const base = c === 1 && rest === 0 ? 'cien' : CENTENAS[c];
  return rest === 0 ? base : `${base} ${menosDeMil(rest)}`;
}

function numeroALetras(n) {
  n = parseInt(n);
  if (n === 0) return 'cero';

  const partes = [];

  if (n >= 1_000_000_000_000) {
    const b = Math.floor(n / 1_000_000_000_000);
    n %= 1_000_000_000_000;
    partes.push(b === 1 ? 'un billón' : `${numeroALetras(b)} billones`);
  }
  if (n >= 1_000_000) {
    const m = Math.floor(n / 1_000_000);
    n %= 1_000_000;
    partes.push(m === 1 ? 'un millón' : `${numeroALetras(m)} millones`);
  }
  if (n >= 1_000) {
    const k = Math.floor(n / 1_000);
    n %= 1_000;
    partes.push(k === 1 ? 'mil' : `${numeroALetras(k)} mil`);
  }
  if (n > 0) partes.push(menosDeMil(n));

  return partes.join(' ');
}

// ── HTML helper ──────────────────────────────────────────────────────────────
function renderPage({ numero, enIngles, enEspanol, error } = {}) {
  const numDisplay = numero
    ? `<div class="numero-display">${numero}</div>` : '';
  const errBlock = error
    ? `<div class="error">&#9888; ${error}</div>` : '';
  const enBlock = enIngles
    ? `<div class="resultado">
         <div class="label">Resultado SOAP (inglés)</div>
         <div class="valor">${enIngles}</div>
       </div>` : '';
  const esBlock = enEspanol
    ? `<div class="resultado es">
         <div class="label">En español (generado por Node.js)</div>
         <div class="valor">${enEspanol}</div>
       </div>` : '';

  return `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Número a Letras – Node.js V3</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body { font-family: 'Segoe UI', Arial, sans-serif; background: #f0f4f8;
           min-height: 100vh; display: flex; align-items: center;
           justify-content: center; padding: 2rem; }
    .card { background: white; border-radius: 12px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.1);
            padding: 2.5rem; max-width: 620px; width: 100%; }
    .badge { display: inline-block; background: #215732; color: white;
             font-size: 0.75rem; font-weight: bold; padding: 0.25rem 0.75rem;
             border-radius: 20px; margin-bottom: 1rem; letter-spacing: 0.05em; }
    h1 { font-size: 1.5rem; color: #1a1a2e; margin-bottom: 0.4rem; }
    .subtitle { color: #666; font-size: 0.9rem; margin-bottom: 2rem; }
    .numero-display { font-size: 3.5rem; font-weight: 900; color: #215732;
                      text-align: center; margin: 1.5rem 0; }
    .resultado { background: #f8f9fa; border-left: 4px solid #215732;
                 border-radius: 0 8px 8px 0; padding: 1rem 1.25rem; margin: 0.75rem 0; }
    .resultado .label { font-size: 0.72rem; text-transform: uppercase;
                        letter-spacing: 0.1em; color: #888; margin-bottom: 0.3rem; }
    .resultado .valor { font-size: 1.1rem; color: #1a1a2e; font-weight: 500; }
    .resultado.es .valor { font-size: 1.25rem; font-weight: 700; color: #215732; }
    .error { background: #fff3f3; border: 1px solid #ffcccc;
             border-radius: 8px; padding: 1rem; color: #cc0000; margin-top: 1rem; }
    .form-section { margin-top: 2rem; padding-top: 1.5rem; border-top: 1px solid #eee; }
    .form-section label { font-size: 0.85rem; color: #555; display: block; margin-bottom: 0.5rem; }
    .input-row { display: flex; gap: 0.5rem; }
    input[type=number] { flex: 1; padding: 0.6rem 1rem; border: 2px solid #ddd;
                         border-radius: 8px; font-size: 1rem; outline: none; }
    input[type=number]:focus { border-color: #215732; }
    button { background: #215732; color: white; border: none; border-radius: 8px;
             padding: 0.6rem 1.5rem; font-size: 1rem; cursor: pointer; font-weight: 600; }
    button:hover { background: #163d22; }
    .footer { margin-top: 1.5rem; font-size: 0.75rem; color: #aaa; text-align: center; }
    .footer a { color: #215732; text-decoration: none; }
  </style>
</head>
<body>
  <div class="card">
    <span class="badge">Node.js V3 · SOAP + Español</span>
    <h1>Número a Letras</h1>
    <p class="subtitle">Consulta el servicio SOAP y muestra el resultado en español</p>
    ${numDisplay}
    ${errBlock}
    ${enBlock}
    ${esBlock}
    <div class="form-section">
      <label>Ingresa otro número:</label>
      <div class="input-row">
        <input type="number" id="num" placeholder="Ej: 4259" min="0">
        <button onclick="ir()">Convertir</button>
      </div>
    </div>
    <p class="footer">
      Servicio: <a href="https://www.dataaccess.com/webservicesserver/NumberConversion.wso?WSDL" target="_blank">NumberConversion WSDL</a>
    </p>
  </div>
  <script>
    function ir() {
      const v = document.getElementById('num').value.trim();
      if (v) window.location.href = '/' + v;
    }
    document.getElementById('num').addEventListener('keydown', e => {
      if (e.key === 'Enter') ir();
    });
  </script>
</body>
</html>`;
}

// ── Rutas ─────────────────────────────────────────────────────────────────────
app.get('/', (req, res) => {
  res.send(renderPage());
});

app.get('/:numero', async (req, res) => {
  const { numero } = req.params;

  if (!/^\d+$/.test(numero)) {
    return res.send(renderPage({
      numero,
      error: `'${numero}' no es un entero positivo válido.`
    }));
  }

  try {
    const enIngles   = await numberToWordsEn(numero);
    const enEspanol  = numeroALetras(numero);
    res.send(renderPage({ numero, enIngles, enEspanol }));
  } catch (err) {
    res.send(renderPage({
      numero,
      error: `Error al consultar el servicio SOAP: ${err.message}`
    }));
  }
});

// ── Inicio del servidor ───────────────────────────────────────────────────────
app.listen(PORT, () => {
  console.log('='.repeat(55));
  console.log(' Servidor Node.js V3 – Número a Letras');
  console.log('='.repeat(55));
  console.log(` Puerto  : ${PORT}`);
  console.log(` Acceso  : http://localhost:${PORT}/<numero>`);
  console.log(` Ejemplo : http://localhost:${PORT}/4259`);
  console.log('-'.repeat(55));
  console.log(' Presiona Ctrl+C para detener el servidor.');
  console.log('='.repeat(55));
});
