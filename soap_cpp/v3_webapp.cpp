// =============================================================================
// V3 – Aplicación web: número a letras en español
// Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
//
// Compilar: g++ -o v3_webapp v3_webapp.cpp -LC:\msys64\ucrt64\lib -lcurl -IC:\msys64\ucrt64\include -std=c++17 -lws2_32
// Uso:      v3_webapp.exe
// Acceso:   http://localhost:9000/<numero>
// Ejemplo:  http://localhost:9000/4259
//
// Dependencias:
//   libcurl  → peticiones SOAP
//   winsock2 → servidor HTTP (incluido en Windows)
// =============================================================================

#include <iostream>
#include <string>
#include <regex>
#include <vector>
#include <sstream>
#include <stdexcept>
#include <winsock2.h>
#include <ws2tcpip.h>
#include <curl/curl.h>

#pragma comment(lib, "ws2_32.lib")

// ── Constantes ────────────────────────────────────────────────────────────────
const std::string ENDPOINT  = "https://www.dataaccess.com/webservicesserver/NumberConversion.wso";
const std::string NAMESPACE = "http://www.dataaccess.com/webservicesserver/";
const std::string CA_BUNDLE = "C:\\Users\\valen\\soap_cpp\\ca-bundle.crt";
const int         PORT      = 9000;

// ── Callback curl ─────────────────────────────────────────────────────────────
static size_t writeCallback(void* contents, size_t size, size_t nmemb, std::string* output) {
    output->append((char*)contents, size * nmemb);
    return size * nmemb;
}

// ── HTTP POST SOAP ────────────────────────────────────────────────────────────
std::string httpPost(const std::string& url, const std::string& body, const std::string& action) {
    CURL* curl = curl_easy_init();
    if (!curl) throw std::runtime_error("No se pudo inicializar curl.");

    std::string response;
    struct curl_slist* headers = nullptr;
    headers = curl_slist_append(headers, "Content-Type: text/xml; charset=utf-8");
    headers = curl_slist_append(headers, ("SOAPAction: " + action).c_str());
    headers = curl_slist_append(headers, "User-Agent: CPP-SOAP-Client/3.0");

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
        throw std::runtime_error(std::string("Error curl: ") + curl_easy_strerror(res));
    return response;
}

// ── SOAP helpers ──────────────────────────────────────────────────────────────
std::string buildEnvelope(const std::string& op, const std::string& param, const std::string& val) {
    return "<?xml version=\"1.0\" encoding=\"utf-8\"?>"
           "<soap:Envelope xmlns:soap=\"http://schemas.xmlsoap.org/soap/envelope/\">"
           "<soap:Body><" + op + " xmlns=\"" + NAMESPACE + "\">"
           "<" + param + ">" + val + "</" + param + ">"
           "</" + op + "></soap:Body></soap:Envelope>";
}

std::string parseXml(const std::string& xml, const std::string& tag) {
    std::regex pattern("<(?:[^:>]+:)?" + tag + "[^>]*>(.*?)</(?:[^:>]+:)?" + tag + ">");
    std::smatch match;
    if (std::regex_search(xml, match, pattern)) return match[1].str();
    throw std::runtime_error("Tag <" + tag + "> no encontrado.");
}

std::string numberToWordsEn(const std::string& number) {
    std::string body   = buildEnvelope("NumberToWords", "ubiNum", number);
    std::string action = "\"" + NAMESPACE + "NumberToWords\"";
    return parseXml(httpPost(ENDPOINT, body, action), "NumberToWordsResult");
}

// ── Conversión a español ──────────────────────────────────────────────────────
const std::vector<std::string> UNIDADES = {
    "cero","uno","dos","tres","cuatro","cinco","seis","siete","ocho","nueve",
    "diez","once","doce","trece","catorce","quince",
    "dieciseis","diecisiete","dieciocho","diecinueve"
};
const std::vector<std::string> DECENAS  = {
    "","","veinte","treinta","cuarenta","cincuenta",
    "sesenta","setenta","ochenta","noventa"
};
const std::vector<std::string> CENTENAS = {
    "","ciento","doscientos","trescientos","cuatrocientos","quinientos",
    "seiscientos","setecientos","ochocientos","novecientos"
};

std::string menosDeMil(long long n) {
    if (n < 20) return UNIDADES[n];
    if (n == 20) return "veinte";
    if (n < 30) return "veinti" + UNIDADES[n - 20];
    if (n < 100) {
        std::string dec = DECENAS[n / 10];
        long long unit  = n % 10;
        return unit == 0 ? dec : dec + " y " + UNIDADES[unit];
    }
    long long c = n / 100, rest = n % 100;
    std::string base = (c == 1 && rest == 0) ? "cien" : CENTENAS[c];
    return rest == 0 ? base : base + " " + menosDeMil(rest);
}

std::string numeroALetras(long long n);
std::string numeroALetras(long long n) {
    if (n == 0) return "cero";
    std::string result;
    if (n >= 1000000000000LL) {
        long long b = n / 1000000000000LL; n %= 1000000000000LL;
        result += (b == 1 ? "un billon" : numeroALetras(b) + " billones") + " ";
    }
    if (n >= 1000000) {
        long long m = n / 1000000; n %= 1000000;
        result += (m == 1 ? "un millon" : numeroALetras(m) + " millones") + " ";
    }
    if (n >= 1000) {
        long long k = n / 1000; n %= 1000;
        result += (k == 1 ? "mil" : numeroALetras(k) + " mil") + " ";
    }
    if (n > 0) result += menosDeMil(n);
    while (!result.empty() && result.back() == ' ') result.pop_back();
    return result;
}

// ── HTML helper ───────────────────────────────────────────────────────────────
std::string renderPage(const std::string& numero, const std::string& enIngles,
                       const std::string& enEspanol, const std::string& error) {
    std::string numDisplay = numero.empty()    ? "" : "<div class='numero-display'>" + numero + "</div>";
    std::string errBlock   = error.empty()     ? "" : "<div class='error'>&#9888; " + error + "</div>";
    std::string enBlock    = enIngles.empty()  ? "" : "<div class='resultado'><div class='label'>Resultado SOAP (ingles)</div><div class='valor'>" + enIngles + "</div></div>";
    std::string esBlock    = enEspanol.empty() ? "" : "<div class='resultado es'><div class='label'>En espanol (generado por C++)</div><div class='valor'>" + enEspanol + "</div></div>";

    return "<!DOCTYPE html><html lang='es'><head>"
           "<meta charset='UTF-8'><meta name='viewport' content='width=device-width,initial-scale=1.0'>"
           "<title>Numero a Letras - C++ V3</title><style>"
           "* { box-sizing: border-box; margin: 0; padding: 0; }"
           "body { font-family: 'Segoe UI', Arial, sans-serif; background: #f0f4f8; min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 2rem; }"
           ".card { background: white; border-radius: 12px; box-shadow: 0 4px 20px rgba(0,0,0,0.1); padding: 2.5rem; max-width: 620px; width: 100%; }"
           ".badge { display: inline-block; background: #004482; color: white; font-size: 0.75rem; font-weight: bold; padding: 0.25rem 0.75rem; border-radius: 20px; margin-bottom: 1rem; }"
           "h1 { font-size: 1.5rem; color: #1a1a2e; margin-bottom: 0.4rem; }"
           ".subtitle { color: #666; font-size: 0.9rem; margin-bottom: 2rem; }"
           ".numero-display { font-size: 3.5rem; font-weight: 900; color: #004482; text-align: center; margin: 1.5rem 0; }"
           ".resultado { background: #f8f9fa; border-left: 4px solid #004482; border-radius: 0 8px 8px 0; padding: 1rem 1.25rem; margin: 0.75rem 0; }"
           ".resultado .label { font-size: 0.72rem; text-transform: uppercase; letter-spacing: 0.1em; color: #888; margin-bottom: 0.3rem; }"
           ".resultado .valor { font-size: 1.1rem; color: #1a1a2e; font-weight: 500; }"
           ".resultado.es .valor { font-size: 1.25rem; font-weight: 700; color: #004482; }"
           ".error { background: #fff3f3; border: 1px solid #ffcccc; border-radius: 8px; padding: 1rem; color: #cc0000; margin-top: 1rem; }"
           ".form-section { margin-top: 2rem; padding-top: 1.5rem; border-top: 1px solid #eee; }"
           ".form-section label { font-size: 0.85rem; color: #555; display: block; margin-bottom: 0.5rem; }"
           ".input-row { display: flex; gap: 0.5rem; }"
           "input[type=number] { flex: 1; padding: 0.6rem 1rem; border: 2px solid #ddd; border-radius: 8px; font-size: 1rem; outline: none; }"
           "input[type=number]:focus { border-color: #004482; }"
           "button { background: #004482; color: white; border: none; border-radius: 8px; padding: 0.6rem 1.5rem; font-size: 1rem; cursor: pointer; font-weight: 600; }"
           "button:hover { background: #003060; }"
           ".footer { margin-top: 1.5rem; font-size: 0.75rem; color: #aaa; text-align: center; }"
           ".footer a { color: #004482; text-decoration: none; }"
           "</style></head><body><div class='card'>"
           "<span class='badge'>C++ V3 · SOAP + Espanol</span>"
           "<h1>Numero a Letras</h1>"
           "<p class='subtitle'>Consulta el servicio SOAP y muestra el resultado en espanol</p>" +
           numDisplay + errBlock + enBlock + esBlock +
           "<div class='form-section'><label>Ingresa otro numero:</label>"
           "<div class='input-row'><input type='number' id='num' placeholder='Ej: 4259' min='0'>"
           "<button onclick='ir()'>Convertir</button></div></div>"
           "<p class='footer'>Servicio: <a href='https://www.dataaccess.com/webservicesserver/NumberConversion.wso?WSDL' target='_blank'>NumberConversion WSDL</a></p>"
           "</div><script>function ir(){const v=document.getElementById('num').value.trim();if(v)window.location.href='/'+v;}"
           "document.getElementById('num').addEventListener('keydown',e=>{if(e.key==='Enter')ir();});</script>"
           "</body></html>";
}

// ── Servidor HTTP con Winsock2 ────────────────────────────────────────────────
void sendHttp(SOCKET client, const std::string& body) {
    std::string response =
        "HTTP/1.1 200 OK\r\n"
        "Content-Type: text/html; charset=utf-8\r\n"
        "Content-Length: " + std::to_string(body.size()) + "\r\n"
        "Connection: close\r\n\r\n" + body;
    send(client, response.c_str(), (int)response.size(), 0);
}

std::string extractPath(const std::string& request) {
    size_t start = request.find("GET ");
    if (start == std::string::npos) return "/";
    start += 4;
    size_t end = request.find(' ', start);
    return request.substr(start, end - start);
}

int main() {
    WSADATA wsa;
    WSAStartup(MAKEWORD(2, 2), &wsa);

    SOCKET server = socket(AF_INET, SOCK_STREAM, 0);
    sockaddr_in addr{};
    addr.sin_family      = AF_INET;
    addr.sin_port        = htons(PORT);
    addr.sin_addr.s_addr = INADDR_ANY;

    int opt = 1;
    setsockopt(server, SOL_SOCKET, SO_REUSEADDR, (char*)&opt, sizeof(opt));
    bind(server, (sockaddr*)&addr, sizeof(addr));
    listen(server, 10);

    std::string sep = std::string(55, '=');
    std::cout << sep << std::endl;
    std::cout << " Servidor C++ V3 - Numero a Letras" << std::endl;
    std::cout << sep << std::endl;
    std::cout << " Puerto  : " << PORT << std::endl;
    std::cout << " Acceso  : http://localhost:" << PORT << "/<numero>" << std::endl;
    std::cout << " Ejemplo : http://localhost:" << PORT << "/4259" << std::endl;
    std::cout << std::string(55, '-') << std::endl;
    std::cout << " Presiona Ctrl+C para detener el servidor." << std::endl;
    std::cout << sep << std::endl;

    while (true) {
        SOCKET client = accept(server, nullptr, nullptr);
        char buf[4096] = {};
        recv(client, buf, sizeof(buf) - 1, 0);

        std::string request(buf);
        std::string path = extractPath(request);

        // Quitar query string
        size_t qpos = path.find('?');
        if (qpos != std::string::npos) path = path.substr(0, qpos);

        std::string html;
        if (path == "/" || path.empty()) {
            html = renderPage("", "", "", "");
        } else {
            std::string numero = path.substr(1);
            if (!std::regex_match(numero, std::regex("^\\d+$"))) {
                html = renderPage(numero, "", "", "'" + numero + "' no es un entero positivo valido.");
            } else {
                try {
                    std::string enIngles  = numberToWordsEn(numero);
                    std::string enEspanol = numeroALetras(std::stoll(numero));
                    html = renderPage(numero, enIngles, enEspanol, "");
                } catch (const std::exception& e) {
                    html = renderPage(numero, "", "", std::string("Error SOAP: ") + e.what());
                }
            }
        }

        sendHttp(client, html);
        closesocket(client);
    }

    closesocket(server);
    WSACleanup();
    return 0;
}
