// =============================================================================
// V2 – Cliente SOAP + Traducción inglés → español
// Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
//
// Compilar: g++ -o v2_translate v2_translate.cpp -LC:\msys64\ucrt64\lib -lcurl -IC:\msys64\ucrt64\include -std=c++17
// Uso:      v2_translate.exe <numero>
// Ejemplo:  v2_translate.exe 4259
//
// Traducción: MyMemory API (https://mymemory.translated.net)
// API pública y gratuita, sin API key. Límite: 5,000 palabras/día.
// =============================================================================

#include <iostream>
#include <string>
#include <regex>
#include <stdexcept>
#include <curl/curl.h>

// ── Constantes ────────────────────────────────────────────────────────────────
const std::string ENDPOINT      = "https://www.dataaccess.com/webservicesserver/NumberConversion.wso";
const std::string NAMESPACE     = "http://www.dataaccess.com/webservicesserver/";
const std::string TRANSLATE_URL = "https://api.mymemory.translated.net/get";
//const std::string CA_BUNDLE     = "C:\\msys64\\ucrt64\\ssl\\certs\\ca-bundle.crt";
const std::string CA_BUNDLE = "C:\\Users\\valen\\soap_cpp\\ca-bundle.crt";

// ── Callback curl ─────────────────────────────────────────────────────────────
static size_t writeCallback(void* contents, size_t size, size_t nmemb, std::string* output) {
    output->append((char*)contents, size * nmemb);
    return size * nmemb;
}

// ── HTTP GET helper ───────────────────────────────────────────────────────────
std::string httpGet(const std::string& url) {
    CURL* curl = curl_easy_init();
    if (!curl) throw std::runtime_error("No se pudo inicializar curl.");

    std::string response;

    curl_easy_setopt(curl, CURLOPT_URL,           url.c_str());
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, writeCallback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA,     &response);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT,       30L);
    curl_easy_setopt(curl, CURLOPT_SSL_VERIFYPEER,1L);
    curl_easy_setopt(curl, CURLOPT_SSL_VERIFYHOST,2L);
    curl_easy_setopt(curl, CURLOPT_CAINFO,        CA_BUNDLE.c_str());
    curl_easy_setopt(curl, CURLOPT_USERAGENT,     "CPP-SOAP-Client/2.0");

    CURLcode res = curl_easy_perform(curl);
    curl_easy_cleanup(curl);

    if (res != CURLE_OK)
        throw std::runtime_error(std::string("Error curl GET: ") + curl_easy_strerror(res));

    return response;
}

// ── HTTP POST SOAP helper ─────────────────────────────────────────────────────
std::string httpPost(const std::string& url, const std::string& body, const std::string& soapAction) {
    CURL* curl = curl_easy_init();
    if (!curl) throw std::runtime_error("No se pudo inicializar curl.");

    std::string response;

    struct curl_slist* headers = nullptr;
    headers = curl_slist_append(headers, "Content-Type: text/xml; charset=utf-8");
    headers = curl_slist_append(headers, ("SOAPAction: " + soapAction).c_str());
    headers = curl_slist_append(headers, "User-Agent: CPP-SOAP-Client/2.0");

    curl_easy_setopt(curl, CURLOPT_URL,           url.c_str());
    curl_easy_setopt(curl, CURLOPT_POST,           1L);
    curl_easy_setopt(curl, CURLOPT_POSTFIELDS,     body.c_str());
    curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE,  (long)body.size());
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER,     headers);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION,  writeCallback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA,      &response);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT,        60L);
    curl_easy_setopt(curl, CURLOPT_SSL_VERIFYPEER, 1L);
    curl_easy_setopt(curl, CURLOPT_SSL_VERIFYHOST, 2L);
    curl_easy_setopt(curl, CURLOPT_CAINFO,         CA_BUNDLE.c_str());
    

    CURLcode res = curl_easy_perform(curl);
    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);

    if (res != CURLE_OK)
        throw std::runtime_error(std::string("Error curl POST: ") + curl_easy_strerror(res));

    return response;
}

// ── SOAP: construcción del envelope ──────────────────────────────────────────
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

// ── Extracción XML con regex ──────────────────────────────────────────────────
std::string parseXml(const std::string& xml, const std::string& tag) {
    std::regex pattern("<(?:[^:>]+:)?" + tag + "[^>]*>(.*?)</(?:[^:>]+:)?" + tag + ">");
    std::smatch match;
    if (std::regex_search(xml, match, pattern)) return match[1].str();
    throw std::runtime_error("Tag <" + tag + "> no encontrado.");
}

// ── Extracción JSON simple ────────────────────────────────────────────────────
std::string parseJson(const std::string& json, const std::string& key) {
    std::string search = "\"" + key + "\"";
    size_t idx = json.find(search);
    if (idx == std::string::npos) return "";
    idx += search.size();
    while (idx < json.size() && (json[idx] == ':' || json[idx] == ' ')) idx++;
    if (idx >= json.size()) return "";
    if (json[idx] == '"') {
        size_t start = idx + 1;
        size_t end   = json.find('"', start);
        return end == std::string::npos ? "" : json.substr(start, end - start);
    }
    size_t start = idx;
    size_t end   = json.find_first_of(",}", start);
    std::string val = json.substr(start, end - start);
    val.erase(0, val.find_first_not_of(" \t"));
    val.erase(val.find_last_not_of(" \t") + 1);
    return val;
}

// ── URL encode simple ─────────────────────────────────────────────────────────
std::string urlEncode(const std::string& str) {
    std::string encoded;
    for (char c : str) {
        if (isalnum(c) || c == '-' || c == '_' || c == '.' || c == '~') {
            encoded += c;
        } else if (c == ' ') {
            encoded += '+';
        } else {
            char buf[4];
            snprintf(buf, sizeof(buf), "%%%02X", (unsigned char)c);
            encoded += buf;
        }
    }
    return encoded;
}

// ── SOAP: NumberToWords ───────────────────────────────────────────────────────
std::string numberToWords(const std::string& number) {
    std::string body   = buildEnvelope("NumberToWords", "ubiNum", number);
    std::string action = "\"" + NAMESPACE + "NumberToWords\"";
    std::string xml    = httpPost(ENDPOINT, body, action);
    return parseXml(xml, "NumberToWordsResult");
}

// ── Traducción con MyMemory API ───────────────────────────────────────────────
std::string translateToSpanish(const std::string& text) {
    std::string url  = TRANSLATE_URL + "?q=" + urlEncode(text) + "&langpair=en|es";
    std::string json = httpGet(url);

    std::string status = parseJson(json, "responseStatus");
    if (status != "200")
        throw std::runtime_error("Error de traduccion: " + parseJson(json, "responseDetails"));

    return parseJson(json, "translatedText");
}

// ── Punto de entrada ──────────────────────────────────────────────────────────
int main(int argc, char* argv[]) {
    if (argc < 2) {
        std::cerr << "Uso:     v2_translate.exe <numero>" << std::endl;
        std::cerr << "Ejemplo: v2_translate.exe 4259"     << std::endl;
        return 1;
    }

    std::string number = argv[1];
    if (!std::regex_match(number, std::regex("^\\d+$"))) {
        std::cerr << "Error: '" << number << "' no es un entero positivo valido." << std::endl;
        return 1;
    }

    std::string sep  = std::string(55, '=');
    std::string dash = std::string(55, '-');

    std::cout << sep  << std::endl;
    std::cout << " Cliente SOAP + Traduccion (C++ V2)" << std::endl;
    std::cout << sep  << std::endl;
    std::cout << " Numero : " << number << std::endl;
    std::cout << dash << std::endl;

    try {
        std::cout << " [1/2] Consultando servicio SOAP... " << std::flush;
        std::string wordsEn = numberToWords(number);
        std::cout << "OK" << std::endl;
        std::cout << "       En ingles  -> " << wordsEn << std::endl << std::endl;

        std::cout << " [2/2] Traduciendo al espanol...    " << std::flush;
        std::string wordsEs = translateToSpanish(wordsEn);
        std::cout << "OK" << std::endl;
        std::cout << "       En espanol -> " << wordsEs << std::endl;
        std::cout << sep << std::endl;
    } catch (const std::exception& e) {
        std::cerr << "\nError: " << e.what() << std::endl;
        return 1;
    }

    return 0;
}
