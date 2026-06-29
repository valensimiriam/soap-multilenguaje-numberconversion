// =============================================================================
// V2 – Cliente SOAP + Traducción inglés → español
// Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
//
// Uso:     node v2_translate.js <numero>
// Ejemplo: node v2_translate.js 4259
//
// Dependencias:
//   npm install soap axios
//
// Traducción: MyMemory API (https://mymemory.translated.net)
// API pública y gratuita, sin API key. Límite: 5,000 palabras/día.
// =============================================================================

const soap  = require('soap');
const axios = require('axios');

// ── Constantes ───────────────────────────────────────────────────────────────
const WSDL_URL      = 'https://www.dataaccess.com/webservicesserver/NumberConversion.wso?WSDL';
const TRANSLATE_URL = 'https://api.mymemory.translated.net/get';

// ── SOAP: NumberToWords ──────────────────────────────────────────────────────
async function numberToWords(number) {
  const client = await soap.createClientAsync(WSDL_URL);
  const [result] = await client.NumberToWordsAsync({ ubiNum: number });
  return result.NumberToWordsResult;
}

// ── Traducción con MyMemory API ──────────────────────────────────────────────
async function translateToSpanish(text) {
  const response = await axios.get(TRANSLATE_URL, {
    params: { q: text, langpair: 'en|es' },
    timeout: 10000
  });

  if (response.data.responseStatus !== 200) {
    throw new Error(`Error de traducción: ${response.data.responseDetails}`);
  }

  return response.data.responseData.translatedText;
}

// ── Función principal ────────────────────────────────────────────────────────
async function main() {
  const args = process.argv.slice(2);

  if (args.length === 0) {
    console.error('Uso:     node v2_translate.js <numero>');
    console.error('Ejemplo: node v2_translate.js 4259');
    process.exit(1);
  }

  const number = args[0];

  if (!/^\d+$/.test(number)) {
    console.error(`Error: '${number}' no es un entero positivo válido.`);
    process.exit(1);
  }

  console.log('='.repeat(55));
  console.log(' Cliente SOAP + Traducción (Node.js V2)');
  console.log('='.repeat(55));
  console.log(` Número   : ${number}`);
  console.log('-'.repeat(55));

  try {
    // Paso 1: consumir el servicio SOAP
    process.stdout.write(' [1/2] Consultando servicio SOAP... ');
    const wordsEn = await numberToWords(number);
    console.log('OK');
    console.log(`       En inglés  → ${wordsEn}\n`);

    // Paso 2: traducir al español
    process.stdout.write(' [2/2] Traduciendo al español...    ');
    const wordsEs = await translateToSpanish(wordsEn);
    console.log('OK');
    console.log(`       En español → ${wordsEs}`);
    console.log('='.repeat(55));

  } catch (err) {
    console.error(`\nError: ${err.message}`);
    process.exit(1);
  }
}

main();
