// =============================================================================
// V1 – Cliente SOAP puro para NumberConversion
// Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
//
// Compilar: g++ -o v1_soap_client v1_soap_client.cpp -lcurl
// Uso:      v1_soap_client.exe <numero>
// Ejemplo:  v1_soap_client.exe 4259
//
// Dependencias:
//   libcurl (incluido en Windows 10/11 y con MinGW-W64)
// =============================================================================

#include <iostream>
#include <string>
#include <regex>
#include <stdexcept>
#include <curl/curl.h>

// ── Constantes del servicio ───────────────────────────────────────────────────
const std::string ENDPOINT  = "https://www.dataaccess.com/webservicesserver/NumberConversion.wso";
const std::string NAMESPACE = "http://www.dataaccess.com/webservicesserver/";

// ── Callback para recibir la respuesta de curl ────────────────────────────────
static size_t writeCallback(void* contents, size_t size, size_t nmemb, std::string* output) {
    output->append((char*)contents, size * nmemb);
    return size * nmemb;
}

// ── Construcción del envelope SOAP 1.1 ───────────────────────────────────────
std::string buildEnvelope(const std::string& operation,
                          const std::string& paramName,
                          const std::string& value) {
    return "<?xml version=\"1.0\" encoding=\"utf-8\"?>"
           "<soap:Envelope xmlns:soap=\"http://schemas.xmlsoap.org/soap/envelope/\">"
           "<soap:Body>"
           "<" + operation + " xmlns=\"" + NAMESPACE + "\">"
           "<" + paramName + ">" + value + "</" + paramName + ">"
           "</" + operation + ">"
           "</soap:Body>"
           "</soap:Envelope>";
}

// ── Envío de la petición SOAP con libcurl ─────────────────────────────────────
std::string callSoap(const std::string& operation,
                     const std::string& paramName,
                     const std::string& value) {
    CURL* curl = curl_easy_init();
    if (!curl) throw std::runtime_error("No se pudo inicializar curl.");

    std::string response;
    std::string body    = buildEnvelope(operation, paramName, value);
    std::string action  = "\"" + NAMESPACE + operation + "\"";

    struct curl_slist* headers = nullptr;
    headers = curl_slist_append(headers, "Content-Type: text/xml; charset=utf-8");
    headers = curl_slist_append(headers, ("SOAPAction: " + action).c_str());
    headers = curl_slist_append(headers, "User-Agent: CPP-SOAP-Client/1.0");

    curl_easy_setopt(curl, CURLOPT_URL,            ENDPOINT.c_str());
    curl_easy_setopt(curl, CURLOPT_POST,            1L);
    curl_easy_setopt(curl, CURLOPT_POSTFIELDS,      body.c_str());
    curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE,   (long)body.size());
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER,      headers);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION,   writeCallback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA,       &response);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT,         60L);
    curl_easy_setopt(curl, CURLOPT_SSL_VERIFYPEER,  0L);
    curl_easy_setopt(curl, CURLOPT_SSL_VERIFYHOST,  0L);

    CURLcode res = curl_easy_perform(curl);

    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);

    if (res != CURLE_OK)
        throw std::runtime_error(std::string("Error curl: ") + curl_easy_strerror(res));

    return response;
}

// ── Extracción del resultado con regex ───────────────────────────────────────
std::string parseResult(const std::string& xml, const std::string& tag) {
    std::regex pattern("<(?:[^:>]+:)?" + tag + "[^>]*>(.*?)</(?:[^:>]+:)?" + tag + ">");
    std::smatch match;
    if (std::regex_search(xml, match, pattern))
        return match[1].str();
    throw std::runtime_error("Tag <" + tag + "> no encontrado en la respuesta.");
}

// ── NumberToWords ─────────────────────────────────────────────────────────────
std::string numberToWords(const std::string& number) {
    std::string xml = callSoap("NumberToWords", "ubiNum", number);
    return parseResult(xml, "NumberToWordsResult");
}

// ── NumberToDollars ───────────────────────────────────────────────────────────
std::string numberToDollars(const std::string& number) {
    std::string xml = callSoap("NumberToDollars", "dNum", number);
    return parseResult(xml, "NumberToDollarsResult");
}

// ── Punto de entrada ──────────────────────────────────────────────────────────
int main(int argc, char* argv[]) {
    if (argc < 2) {
        std::cerr << "Uso:     v1_soap_client.exe <numero>" << std::endl;
        std::cerr << "Ejemplo: v1_soap_client.exe 4259"     << std::endl;
        return 1;
    }

    std::string number = argv[1];

    if (!std::regex_match(number, std::regex("^\\d+$"))) {
        std::cerr << "Error: '" << number << "' no es un entero positivo válido." << std::endl;
        return 1;
    }

    std::string sep  = std::string(55, '=');
    std::string dash = std::string(55, '-');

    std::cout << sep  << std::endl;
    std::cout << " Cliente SOAP - NumberConversion (C++ V1)" << std::endl;
    std::cout << sep  << std::endl;
    std::cout << " Numero   : " << number   << std::endl;
    std::cout << " Endpoint : " << ENDPOINT << std::endl;
    std::cout << dash << std::endl;

    try {
        std::string words   = numberToWords(number);
        std::string dollars = numberToDollars(number);

        std::cout << " NumberToWords   -> " << words   << std::endl;
        std::cout << " NumberToDollars -> " << dollars << std::endl;
        std::cout << sep << std::endl;
    } catch (const std::exception& e) {
        std::cerr << "Error al consumir el servicio SOAP: " << e.what() << std::endl;
        return 1;
    }

    return 0;
}
