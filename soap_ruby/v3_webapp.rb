#!/usr/bin/env ruby
# =============================================================================
# V3 – Aplicación web: número a letras en español
# Servicio SOAP: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
#
# Uso:     ruby v3_webapp.rb
# Acceso:  http://localhost:4567/<numero>
# Ejemplo: http://localhost:4567/4259
#
# Dependencias:
#   gem install sinatra
#
# Flujo:
#   1. El número llega en la URL (ej: /4259)
#   2. Se consulta el servicio SOAP → resultado en inglés
#   3. Se convierte el resultado al español con lógica propia en Ruby
#   4. Se muestra una página HTML con ambos resultados
# =============================================================================

require 'sinatra'
require 'net/http'
require 'uri'
require 'rexml/document'

# ── Configuración del servidor ───────────────────────────────────────────────
set :port, 4567
set :bind, '0.0.0.0'

# ── Constantes del servicio SOAP ─────────────────────────────────────────────
ENDPOINT  = 'https://www.dataaccess.com/webservicesserver/NumberConversion.wso'
NAMESPACE = 'http://www.dataaccess.com/webservicesserver/'

# ── SOAP helpers (idénticos a V1 y V2) ──────────────────────────────────────
def build_envelope(operation, param_name, value)
  <<~XML
    <?xml version="1.0" encoding="utf-8"?>
    <soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">
      <soap:Body>
        <#{operation} xmlns="#{NAMESPACE}">
          <#{param_name}>#{value}</#{param_name}>
        </#{operation}>
      </soap:Body>
    </soap:Envelope>
  XML
end

def call_soap(operation, param_name, value)
  uri  = URI.parse(ENDPOINT)
  body = build_envelope(operation, param_name, value)

  http              = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl      = true
  http.read_timeout = 15
  http.open_timeout = 10

  req = Net::HTTP::Post.new(uri.path.empty? ? '/' : uri.path)
  req['Content-Type']   = 'text/xml; charset=utf-8'
  req['SOAPAction']     = "\"#{NAMESPACE}#{operation}\""
  req['User-Agent']     = 'Ruby-SOAP-Client/3.0'
  req['Content-Length'] = body.bytesize.to_s
  req.body              = body

  res = http.request(req)
  raise "HTTP #{res.code} – #{res.message}" unless res.is_a?(Net::HTTPSuccess)
  res.body
end

def parse_result(xml_body, result_tag)
  doc  = REXML::Document.new(xml_body)
  node = doc.elements["//*[local-name()='#{result_tag}']"]
  raise "Tag <#{result_tag}> no encontrado." if node.nil?
  node.text.to_s.strip
end

def number_to_words_en(number)
  xml = call_soap('NumberToWords', 'ubiNum', number)
  parse_result(xml, 'NumberToWordsResult')
end

# ── Conversión a español (lógica propia en Ruby) ─────────────────────────────
UNIDADES = %w[cero uno dos tres cuatro cinco seis siete ocho nueve
              diez once doce trece catorce quince dieciséis diecisiete
              dieciocho diecinueve].freeze

DECENAS  = %w[_ _ veinte treinta cuarenta cincuenta
              sesenta setenta ochenta noventa].freeze

CENTENAS = %w[_ ciento doscientos trescientos cuatrocientos quinientos
              seiscientos setecientos ochocientos novecientos].freeze

def menos_de_mil(n)
  return UNIDADES[n] if n < 20
  return "veinti#{UNIDADES[n - 20]}" if n < 30 && n > 20
  return 'veinte' if n == 20

  if n < 100
    dec  = DECENAS[n / 10]
    unit = n % 10
    unit.zero? ? dec : "#{dec} y #{UNIDADES[unit]}"
  else
    c    = n / 100
    rest = n % 100
    base = c == 1 && rest.zero? ? 'cien' : CENTENAS[c]
    rest.zero? ? base : "#{base} #{menos_de_mil(rest)}"
  end
end

def numero_a_letras(n)
  n = n.to_i
  return 'cero' if n.zero?

  partes = []

  if n >= 1_000_000_000_000
    billones = n / 1_000_000_000_000
    n        = n % 1_000_000_000_000
    partes << (billones == 1 ? 'un billón' : "#{numero_a_letras(billones)} billones")
  end

  if n >= 1_000_000
    millones = n / 1_000_000
    n        = n % 1_000_000
    partes << (millones == 1 ? 'un millón' : "#{numero_a_letras(millones)} millones")
  end

  if n >= 1_000
    miles = n / 1_000
    n     = n % 1_000
    partes << (miles == 1 ? 'mil' : "#{numero_a_letras(miles)} mil")
  end

  partes << menos_de_mil(n) if n.positive?

  partes.join(' ')
end

# ── HTML helper ──────────────────────────────────────────────────────────────
def render_html(numero, en_ingles, en_espanol, error: nil)
  <<~HTML
    <!DOCTYPE html>
    <html lang="es">
    <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>Número a Letras – Ruby V3</title>
      <style>
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body {
          font-family: 'Segoe UI', Arial, sans-serif;
          background: #f0f4f8;
          min-height: 100vh;
          display: flex;
          align-items: center;
          justify-content: center;
          padding: 2rem;
        }
        .card {
          background: white;
          border-radius: 12px;
          box-shadow: 0 4px 20px rgba(0,0,0,0.1);
          padding: 2.5rem;
          max-width: 620px;
          width: 100%;
        }
        .badge {
          display: inline-block;
          background: #cc0000;
          color: white;
          font-size: 0.75rem;
          font-weight: bold;
          padding: 0.25rem 0.75rem;
          border-radius: 20px;
          margin-bottom: 1rem;
          letter-spacing: 0.05em;
        }
        h1 { font-size: 1.5rem; color: #1a1a2e; margin-bottom: 0.4rem; }
        .subtitle { color: #666; font-size: 0.9rem; margin-bottom: 2rem; }
        .numero-display {
          font-size: 3.5rem;
          font-weight: 900;
          color: #cc0000;
          text-align: center;
          margin: 1.5rem 0;
          letter-spacing: -0.02em;
        }
        .resultado {
          background: #f8f9fa;
          border-left: 4px solid #cc0000;
          border-radius: 0 8px 8px 0;
          padding: 1rem 1.25rem;
          margin: 0.75rem 0;
        }
        .resultado .label {
          font-size: 0.72rem;
          text-transform: uppercase;
          letter-spacing: 0.1em;
          color: #888;
          margin-bottom: 0.3rem;
        }
        .resultado .valor {
          font-size: 1.1rem;
          color: #1a1a2e;
          font-weight: 500;
        }
        .resultado.es .valor {
          font-size: 1.25rem;
          font-weight: 700;
          color: #cc0000;
        }
        .error {
          background: #fff3f3;
          border: 1px solid #ffcccc;
          border-radius: 8px;
          padding: 1rem;
          color: #cc0000;
          margin-top: 1rem;
        }
        .form-section {
          margin-top: 2rem;
          padding-top: 1.5rem;
          border-top: 1px solid #eee;
        }
        .form-section label {
          font-size: 0.85rem;
          color: #555;
          display: block;
          margin-bottom: 0.5rem;
        }
        .input-row {
          display: flex;
          gap: 0.5rem;
        }
        input[type=number] {
          flex: 1;
          padding: 0.6rem 1rem;
          border: 2px solid #ddd;
          border-radius: 8px;
          font-size: 1rem;
          outline: none;
          transition: border-color 0.2s;
        }
        input[type=number]:focus { border-color: #cc0000; }
        button {
          background: #cc0000;
          color: white;
          border: none;
          border-radius: 8px;
          padding: 0.6rem 1.5rem;
          font-size: 1rem;
          cursor: pointer;
          font-weight: 600;
          transition: background 0.2s;
        }
        button:hover { background: #aa0000; }
        .footer {
          margin-top: 1.5rem;
          font-size: 0.75rem;
          color: #aaa;
          text-align: center;
        }
        .footer a { color: #cc0000; text-decoration: none; }
      </style>
    </head>
    <body>
      <div class="card">
        <span class="badge">Ruby V3 · SOAP + Español</span>
        <h1>Número a Letras</h1>
        <p class="subtitle">Consulta el servicio SOAP y muestra el resultado en español</p>

        #{numero ? "<div class='numero-display'>#{numero}</div>" : ''}

        #{error ? "<div class='error'>⚠ #{error}</div>" : ''}

        #{en_ingles ? "<div class='resultado'><div class='label'>Resultado SOAP (inglés)</div><div class='valor'>#{en_ingles}</div></div>" : ''}
        #{en_espanol ? "<div class='resultado es'><div class='label'>En español (generado por Ruby)</div><div class='valor'>#{en_espanol}</div></div>" : ''}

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
    </html>
  HTML
end

# ── Rutas ─────────────────────────────────────────────────────────────────────

# Página de inicio
get '/' do
  content_type 'text/html; charset=utf-8'
  render_html(nil, nil, nil)
end

# Ruta principal: /<numero>
get '/:numero' do
  content_type 'text/html; charset=utf-8'
  numero = params[:numero]

  unless numero.match?(/^\d+$/)
    return render_html(numero, nil, nil, error: "'#{numero}' no es un número entero positivo válido.")
  end

  begin
    en_ingles  = number_to_words_en(numero)
    en_espanol = numero_a_letras(numero.to_i)
    render_html(numero, en_ingles, en_espanol)
  rescue => e
    render_html(numero, nil, nil, error: "Error al consultar el servicio SOAP: #{e.message}")
  end
end
