// =============================================================================
// V1 – Cliente SOAP puro para NumberConversion
// Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
//
// Uso:     go run v1_soap_client.go <numero>
// Ejemplo: go run v1_soap_client.go 4259
//
// Sin dependencias externas: solo librería estándar de Go.
//   net/http  → cliente HTTP
//   encoding/xml → parsing XML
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
	"strings"
	"time"
)

// ── Constantes del servicio ───────────────────────────────────────────────────
const (
	endpoint  = "https://www.dataaccess.com/webservicesserver/NumberConversion.wso"
	namespace = "http://www.dataaccess.com/webservicesserver/"
)

// ── Estructuras XML para parsear la respuesta SOAP ───────────────────────────
type SoapEnvelope struct {
	Body SoapBody `xml:"Body"`
}

type SoapBody struct {
	NumberToWordsResponse   *NumberToWordsResponse   `xml:"NumberToWordsResponse"`
	NumberToDollarsResponse *NumberToDollarsResponse `xml:"NumberToDollarsResponse"`
}

type NumberToWordsResponse struct {
	Result string `xml:"NumberToWordsResult"`
}

type NumberToDollarsResponse struct {
	Result string `xml:"NumberToDollarsResult"`
}

// ── Construcción del envelope SOAP 1.1 ───────────────────────────────────────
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

// ── Envío de la petición SOAP ─────────────────────────────────────────────────
func callSoap(operation, paramName, value string) ([]byte, error) {
	body := buildEnvelope(operation, paramName, value)

	client := &http.Client{Timeout: 60 * time.Second}

	req, err := http.NewRequest("POST", endpoint, bytes.NewBufferString(body))
	if err != nil {
		return nil, err
	}

	req.Header.Set("Content-Type", "text/xml; charset=utf-8")
	req.Header.Set("SOAPAction", fmt.Sprintf(`"%s%s"`, namespace, operation))
	req.Header.Set("User-Agent", "Go-SOAP-Client/1.0")

	resp, err := client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("HTTP %d: %s", resp.StatusCode, resp.Status)
	}

	return io.ReadAll(resp.Body)
}

// ── NumberToWords ─────────────────────────────────────────────────────────────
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

// ── NumberToDollars ───────────────────────────────────────────────────────────
func numberToDollars(number string) (string, error) {
	data, err := callSoap("NumberToDollars", "dNum", number)
	if err != nil {
		return "", err
	}

	var env SoapEnvelope
	if err := xml.Unmarshal(data, &env); err != nil {
		return "", fmt.Errorf("error parseando XML: %w", err)
	}

	if env.Body.NumberToDollarsResponse == nil {
		return "", fmt.Errorf("respuesta NumberToDollars no encontrada")
	}

	return strings.TrimSpace(env.Body.NumberToDollarsResponse.Result), nil
}

// ── Punto de entrada ──────────────────────────────────────────────────────────
func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "Uso:     go run v1_soap_client.go <numero>")
		fmt.Fprintln(os.Stderr, "Ejemplo: go run v1_soap_client.go 4259")
		os.Exit(1)
	}

	number := os.Args[1]

	matched, _ := regexp.MatchString(`^\d+$`, number)
	if !matched {
		fmt.Fprintf(os.Stderr, "Error: '%s' no es un entero positivo válido.\n", number)
		os.Exit(1)
	}

	sep := strings.Repeat("=", 55)
	fmt.Println(sep)
	fmt.Println(" Cliente SOAP – NumberConversion (Go V1)")
	fmt.Println(sep)
	fmt.Printf(" Número   : %s\n", number)
	fmt.Printf(" Endpoint : %s\n", endpoint)
	fmt.Println(strings.Repeat("-", 55))

	words, err := numberToWords(number)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error NumberToWords: %v\n", err)
		os.Exit(1)
	}

	dollars, err := numberToDollars(number)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error NumberToDollars: %v\n", err)
		os.Exit(1)
	}

	fmt.Printf(" NumberToWords   → %s\n", words)
	fmt.Printf(" NumberToDollars → %s\n", dollars)
	fmt.Println(sep)
}
