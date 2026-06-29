// =============================================================================
// V3 – Aplicación web: número a letras en español
// Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
//
// Uso:     go run v3_webapp.go
// Acceso:  http://localhost:8080/<numero>
// Ejemplo: http://localhost:8080/4259
//
// Sin dependencias externas: solo librería estándar de Go.
//   net/http     → servidor web
//   encoding/xml → parsing SOAP
// =============================================================================

package main

import (
	"bytes"
	"encoding/xml"
	"fmt"
	"io"
	"net/http"
	"os"
	"regexp"
	"strconv"
	"strings"
	"time"
)

// ── Constantes ────────────────────────────────────────────────────────────────
const (
	endpoint  = "https://www.dataaccess.com/webservicesserver/NumberConversion.wso"
	namespace = "http://www.dataaccess.com/webservicesserver/"
	port      = ":8080"
)

var httpClient = &http.Client{Timeout: 60 * time.Second}

// ── Estructuras XML ───────────────────────────────────────────────────────────
type SoapEnvelope struct {
	Body SoapBody `xml:"Body"`
}

type SoapBody struct {
	NumberToWordsResponse *NumberToWordsResponse `xml:"NumberToWordsResponse"`
}

type NumberToWordsResponse struct {
	Result string `xml:"NumberToWordsResult"`
}

// ── SOAP helpers ──────────────────────────────────────────────────────────────
func buildEnvelope(operation, paramName, value string) string {
	return fmt.Sprintf(`<?xml version="1.0" encoding="utf-8"?>
<soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">
  <soap:Body>
    <%s xmlns="%s">
      <%s>%s</%s>
    </%s>
  </soap:Body>
</soap:Envelope>`, operation, namespace, paramName, value, paramName, operation)
}

func callSoap(operation, paramName, value string) ([]byte, error) {
	body := buildEnvelope(operation, paramName, value)
	req, err := http.NewRequest("POST", endpoint, bytes.NewBufferString(body))
	if err != nil {
		return nil, err
	}
	req.Header.Set("Content-Type", "text/xml; charset=utf-8")
	req.Header.Set("SOAPAction", fmt.Sprintf(`"%s%s"`, namespace, operation))
	req.Header.Set("User-Agent", "Go-SOAP-Client/3.0")

	resp, err := httpClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("HTTP %d: %s", resp.StatusCode, resp.Status)
	}
	return io.ReadAll(resp.Body)
}

func numberToWordsEn(number string) (string, error) {
	data, err := callSoap("NumberToWords", "ubiNum", number)
	if err != nil {
		return "", err
	}
	var env SoapEnvelope
	if err := xml.Unmarshal(data, &env); err != nil {
		return "", err
	}
	if env.Body.NumberToWordsResponse == nil {
		return "", fmt.Errorf("respuesta no encontrada")
	}
	return strings.TrimSpace(env.Body.NumberToWordsResponse.Result), nil
}

// ── Conversión a español (lógica propia en Go) ────────────────────────────────
var unidades = []string{
	"cero", "uno", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve",
	"diez", "once", "doce", "trece", "catorce", "quince",
	"dieciséis", "diecisiete", "dieciocho", "diecinueve",
}

var decenas = []string{
	"", "", "veinte", "treinta", "cuarenta", "cincuenta",
	"sesenta", "setenta", "ochenta", "noventa",
}

var centenas = []string{
	"", "ciento", "doscientos", "trescientos", "cuatrocientos", "quinientos",
	"seiscientos", "setecientos", "ochocientos", "novecientos",
}

func menosDeMil(n int64) string {
	if n < 20 {
		return unidades[n]
	}
	if n == 20 {
		return "veinte"
	}
	if n < 30 {
		return "veinti" + unidades[n-20]
	}
	if n < 100 {
		dec := decenas[n/10]
		unit := n % 10
		if unit == 0 {
			return dec
		}
		return dec + " y " + unidades[unit]
	}
	c := n / 100
	rest := n % 100
	base := centenas[c]
	if c == 1 && rest == 0 {
		base = "cien"
	}
	if rest == 0 {
		return base
	}
	return base + " " + menosDeMil(rest)
}

func numeroALetras(n int64) string {
	if n == 0 {
		return "cero"
	}
	var partes []string

	if n >= 1_000_000_000_000 {
		b := n / 1_000_000_000_000
		n %= 1_000_000_000_000
		if b == 1 {
			partes = append(partes, "un billón")
		} else {
			partes = append(partes, numeroALetras(b)+" billones")
		}
	}
	if n >= 1_000_000 {
		m := n / 1_000_000
		n %= 1_000_000
		if m == 1 {
			partes = append(partes, "un millón")
		} else {
			partes = append(partes, numeroALetras(m)+" millones")
		}
	}
	if n >= 1_000 {
		k := n / 1_000
		n %= 1_000
		if k == 1 {
			partes = append(partes, "mil")
		} else {
			partes = append(partes, numeroALetras(k)+" mil")
		}
	}
	if n > 0 {
		partes = append(partes, menosDeMil(n))
	}
	return strings.Join(partes, " ")
}

// ── HTML helper ───────────────────────────────────────────────────────────────
func renderPage(numero, enIngles, enEspanol, errMsg string) string {
	numDisplay, errBlock, enBlock, esBlock := "", "", "", ""

	if numero != "" {
		numDisplay = "<div class='numero-display'>" + numero + "</div>"
	}
	if errMsg != "" {
		errBlock = "<div class='error'>&#9888; " + errMsg + "</div>"
	}
	if enIngles != "" {
		enBlock = "<div class='resultado'><div class='label'>Resultado SOAP (inglés)</div><div class='valor'>" + enIngles + "</div></div>"
	}
	if enEspanol != "" {
		esBlock = "<div class='resultado es'><div class='label'>En español (generado por Go)</div><div class='valor'>" + enEspanol + "</div></div>"
	}

	return `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Número a Letras – Go V3</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body { font-family: 'Segoe UI', Arial, sans-serif; background: #f0f4f8;
           min-height: 100vh; display: flex; align-items: center;
           justify-content: center; padding: 2rem; }
    .card { background: white; border-radius: 12px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.1);
            padding: 2.5rem; max-width: 620px; width: 100%; }
    .badge { display: inline-block; background: #00acd7; color: white;
             font-size: 0.75rem; font-weight: bold; padding: 0.25rem 0.75rem;
             border-radius: 20px; margin-bottom: 1rem; }
    h1 { font-size: 1.5rem; color: #1a1a2e; margin-bottom: 0.4rem; }
    .subtitle { color: #666; font-size: 0.9rem; margin-bottom: 2rem; }
    .numero-display { font-size: 3.5rem; font-weight: 900; color: #00acd7;
                      text-align: center; margin: 1.5rem 0; }
    .resultado { background: #f8f9fa; border-left: 4px solid #00acd7;
                 border-radius: 0 8px 8px 0; padding: 1rem 1.25rem; margin: 0.75rem 0; }
    .resultado .label { font-size: 0.72rem; text-transform: uppercase;
                        letter-spacing: 0.1em; color: #888; margin-bottom: 0.3rem; }
    .resultado .valor { font-size: 1.1rem; color: #1a1a2e; font-weight: 500; }
    .resultado.es .valor { font-size: 1.25rem; font-weight: 700; color: #00acd7; }
    .error { background: #fff3f3; border: 1px solid #ffcccc;
             border-radius: 8px; padding: 1rem; color: #cc0000; margin-top: 1rem; }
    .form-section { margin-top: 2rem; padding-top: 1.5rem; border-top: 1px solid #eee; }
    .form-section label { font-size: 0.85rem; color: #555; display: block; margin-bottom: 0.5rem; }
    .input-row { display: flex; gap: 0.5rem; }
    input[type=number] { flex: 1; padding: 0.6rem 1rem; border: 2px solid #ddd;
                         border-radius: 8px; font-size: 1rem; outline: none; }
    input[type=number]:focus { border-color: #00acd7; }
    button { background: #00acd7; color: white; border: none; border-radius: 8px;
             padding: 0.6rem 1.5rem; font-size: 1rem; cursor: pointer; font-weight: 600; }
    button:hover { background: #0090b8; }
    .footer { margin-top: 1.5rem; font-size: 0.75rem; color: #aaa; text-align: center; }
    .footer a { color: #00acd7; text-decoration: none; }
  </style>
</head>
<body>
  <div class="card">
    <span class="badge">Go V3 · SOAP + Español</span>
    <h1>Número a Letras</h1>
    <p class="subtitle">Consulta el servicio SOAP y muestra el resultado en español</p>
    ` + numDisplay + `
    ` + errBlock + `
    ` + enBlock + `
    ` + esBlock + `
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
</html>`
}

// ── Handlers ──────────────────────────────────────────────────────────────────
func homeHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	fmt.Fprint(w, renderPage("", "", "", ""))
}

func numberHandler(w http.ResponseWriter, r *http.Request) {
	numero := strings.TrimPrefix(r.URL.Path, "/")
	w.Header().Set("Content-Type", "text/html; charset=utf-8")

	matched, _ := regexp.MatchString(`^\d+$`, numero)
	if !matched {
		fmt.Fprint(w, renderPage(numero, "", "", "'"+numero+"' no es un entero positivo válido."))
		return
	}

	enIngles, err := numberToWordsEn(numero)
	if err != nil {
		fmt.Fprint(w, renderPage(numero, "", "", "Error SOAP: "+err.Error()))
		return
	}

	n, _ := strconv.ParseInt(numero, 10, 64)
	enEspanol := numeroALetras(n)

	fmt.Fprint(w, renderPage(numero, enIngles, enEspanol, ""))
}

// ── Punto de entrada ──────────────────────────────────────────────────────────
func main() {
	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/" {
			homeHandler(w, r)
		} else {
			numberHandler(w, r)
		}
	})

	fmt.Println(strings.Repeat("=", 55))
	fmt.Println(" Servidor Go V3 – Número a Letras")
	fmt.Println(strings.Repeat("=", 55))
	fmt.Printf(" Puerto  : %s\n", port)
	fmt.Printf(" Acceso  : http://localhost%s/<numero>\n", port)
	fmt.Printf(" Ejemplo : http://localhost%s/4259\n", port)
	fmt.Println(strings.Repeat("-", 55))
	fmt.Println(" Presiona Ctrl+C para detener el servidor.")
	fmt.Println(strings.Repeat("=", 55))

	if err := http.ListenAndServe(port, nil); err != nil {
		fmt.Fprintf(os.Stderr, "Error iniciando servidor: %v\n", err)
		os.Exit(1)
	}
}
