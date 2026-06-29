// =============================================================================
// V2 – Cliente SOAP + Traducción inglés → español
// Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
//
// Uso:     go run v2_translate.go <numero>
// Ejemplo: go run v2_translate.go 4259
//
// Sin dependencias externas: solo librería estándar de Go.
// Traducción: MyMemory API (https://mymemory.translated.net)
// API pública y gratuita, sin API key. Límite: 5,000 palabras/día.
// =============================================================================

package main

import (
	"bytes"
	"encoding/json"
	"encoding/xml"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"regexp"
	"strings"
	"time"
)

// ── Constantes ────────────────────────────────────────────────────────────────
const (
	endpoint     = "https://www.dataaccess.com/webservicesserver/NumberConversion.wso"
	namespace    = "http://www.dataaccess.com/webservicesserver/"
	translateURL = "https://api.mymemory.translated.net/get"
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

// ── Estructura JSON de MyMemory ───────────────────────────────────────────────
type MyMemoryResponse struct {
	ResponseData struct {
		TranslatedText string `json:"translatedText"`
	} `json:"responseData"`
	ResponseStatus int    `json:"responseStatus"`
	ResponseDetails string `json:"responseDetails"`
}

// ── SOAP: construcción del envelope ──────────────────────────────────────────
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

// ── SOAP: envío de petición ───────────────────────────────────────────────────
func callSoap(operation, paramName, value string) ([]byte, error) {
	body := buildEnvelope(operation, paramName, value)

	req, err := http.NewRequest("POST", endpoint, bytes.NewBufferString(body))
	if err != nil {
		return nil, err
	}

	req.Header.Set("Content-Type", "text/xml; charset=utf-8")
	req.Header.Set("SOAPAction", fmt.Sprintf(`"%s%s"`, namespace, operation))
	req.Header.Set("User-Agent", "Go-SOAP-Client/2.0")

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

// ── SOAP: NumberToWords ───────────────────────────────────────────────────────
func numberToWords(number string) (string, error) {
	data, err := callSoap("NumberToWords", "ubiNum", number)
	if err != nil {
		return "", err
	}

	var env SoapEnvelope
	if err := xml.Unmarshal(data, &env); err != nil {
		return "", fmt.Errorf("error parseando XML: %w", err)
	}

	if env.Body.NumberToWordsResponse == nil {
		return "", fmt.Errorf("respuesta NumberToWords no encontrada")
	}

	return strings.TrimSpace(env.Body.NumberToWordsResponse.Result), nil
}

// ── Traducción con MyMemory API ───────────────────────────────────────────────
func translateToSpanish(text string) (string, error) {
	params := url.Values{}
	params.Set("q", text)
	params.Set("langpair", "en|es")

	reqURL := translateURL + "?" + params.Encode()

	req, err := http.NewRequest("GET", reqURL, nil)
	if err != nil {
		return "", err
	}
	req.Header.Set("User-Agent", "Go-SOAP-Client/2.0")

	resp, err := httpClient.Do(req)
	if err != nil {
		return "", fmt.Errorf("error de red en traducción: %w", err)
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(resp.Body)
	if err != nil {
		return "", err
	}

	var result MyMemoryResponse
	if err := json.Unmarshal(body, &result); err != nil {
		return "", fmt.Errorf("error parseando respuesta de traducción: %w", err)
	}

	if result.ResponseStatus != 200 {
		return "", fmt.Errorf("error de traducción: %s", result.ResponseDetails)
	}

	return strings.TrimSpace(result.ResponseData.TranslatedText), nil
}

// ── Punto de entrada ──────────────────────────────────────────────────────────
func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "Uso:     go run v2_translate.go <numero>")
		fmt.Fprintln(os.Stderr, "Ejemplo: go run v2_translate.go 4259")
		os.Exit(1)
	}

	number := os.Args[1]

	matched, _ := regexp.MatchString(`^\d+$`, number)
	if !matched {
		fmt.Fprintf(os.Stderr, "Error: '%s' no es un entero positivo válido.\n", number)
		os.Exit(1)
	}

	sep  := strings.Repeat("=", 55)
	dash := strings.Repeat("-", 55)

	fmt.Println(sep)
	fmt.Println(" Cliente SOAP + Traducción (Go V2)")
	fmt.Println(sep)
	fmt.Printf(" Número   : %s\n", number)
	fmt.Println(dash)

	fmt.Print(" [1/2] Consultando servicio SOAP... ")
	wordsEn, err := numberToWords(number)
	if err != nil {
		fmt.Fprintf(os.Stderr, "\nError: %v\n", err)
		os.Exit(1)
	}
	fmt.Println("OK")
	fmt.Printf("       En inglés  → %s\n\n", wordsEn)

	fmt.Print(" [2/2] Traduciendo al español...    ")
	wordsEs, err := translateToSpanish(wordsEn)
	if err != nil {
		fmt.Fprintf(os.Stderr, "\nError: %v\n", err)
		os.Exit(1)
	}
	fmt.Println("OK")
	fmt.Printf("       En español → %s\n", wordsEs)
	fmt.Println(sep)
}
