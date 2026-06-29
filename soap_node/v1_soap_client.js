// =============================================================================
// V1 – Cliente SOAP puro para NumberConversion
// Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
//
// Uso:     node v1_soap_client.js <numero>
// Ejemplo: node v1_soap_client.js 4259
//
// Dependencias:
//   npm install soap
// =============================================================================

const soap = require('soap');

// ── Constantes del servicio ──────────────────────────────────────────────────
const WSDL_URL = 'https://www.dataaccess.com/webservicesserver/NumberConversion.wso?WSDL';

// ── Función principal ────────────────────────────────────────────────────────
async function main() {
  const args = process.argv.slice(2);

  if (args.length === 0) {
    console.error('Uso:     node v1_soap_client.js <numero>');
    console.error('Ejemplo: node v1_soap_client.js 4259');
    process.exit(1);
  }

  const number = args[0];

  if (!/^\d+$/.test(number)) {
    console.error(`Error: '${number}' no es un entero positivo válido.`);
    process.exit(1);
  }

  console.log('='.repeat(55));
  console.log(' Cliente SOAP – NumberConversion (Node.js V1)');
  console.log('='.repeat(55));
  console.log(` Número   : ${number}`);
  console.log(` WSDL     : ${WSDL_URL}`);
  console.log('-'.repeat(55));

  try {
    // Crear cliente SOAP a partir del WSDL
    const client = await soap.createClientAsync(WSDL_URL);

    // NumberToWords
    const [wordsResult] = await client.NumberToWordsAsync({ ubiNum: number });
    const words = wordsResult.NumberToWordsResult;

    // NumberToDollars
    const [dollarsResult] = await client.NumberToDollarsAsync({ dNum: number });
    const dollars = dollarsResult.NumberToDollarsResult;

    console.log(` NumberToWords   → ${words}`);
    console.log(` NumberToDollars → ${dollars}`);
    console.log('='.repeat(55));

  } catch (err) {
    console.error(`Error al consumir el servicio SOAP: ${err.message}`);
    process.exit(1);
  }
}

main();
