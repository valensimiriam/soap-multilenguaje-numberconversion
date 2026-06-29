#!/usr/bin/env ruby
# =============================================================================
# V2 – Cliente SOAP + Traducción inglés → español
# Servicio SOAP: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
#
# Uso:     ruby v2_translate.rb <numero>
# Ejemplo: ruby v2_translate.rb 4259
#
# Dependencias:
#   gem install httparty
#
# La traducción se realiza con MyMemory (https://mymemory.translated.net)
# API pública y gratuita, sin necesidad de API key para uso básico.
# Límite: 5,000 palabras/día en uso anónimo.
# =============================================================================

require 'net/http'
require 'uri'
require 'rexml/document'
require 'httparty'
require 'json'

# ── Constantes del servicio SOAP ─────────────────────────────────────────────
ENDPOINT  = 'https://www.dataaccess.com/webservicesserver/NumberConversion.wso'
NAMESPACE = 'http://www.dataaccess.com/webservicesserver/'

# ── Constantes de la API de traducción ──────────────────────────────────────
TRANSLATE_URL = 'https://api.mymemory.translated.net/get'

# ── SOAP: construcción del envelope ─────────────────────────────────────────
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

# ── SOAP: envío de petición ──────────────────────────────────────────────────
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
  req['User-Agent']     = 'Ruby-SOAP-Client/2.0'
  req['Content-Length'] = body.bytesize.to_s
  req.body              = body

  res = http.request(req)
  raise "HTTP #{res.code} – #{res.message}" unless res.is_a?(Net::HTTPSuccess)

  res.body
end

# ── SOAP: extracción del resultado ───────────────────────────────────────────
def parse_result(xml_body, result_tag)
  doc  = REXML::Document.new(xml_body)
  node = doc.elements["//*[local-name()='#{result_tag}']"]
  raise "Tag <#{result_tag}> no encontrado en la respuesta." if node.nil?
  node.text.to_s.strip
end

# ── SOAP: NumberToWords ──────────────────────────────────────────────────────
def number_to_words(number)
  xml = call_soap('NumberToWords', 'ubiNum', number)
  parse_result(xml, 'NumberToWordsResult')
end

# ── Traducción con MyMemory API ──────────────────────────────────────────────
def translate_to_spanish(text)
  response = HTTParty.get(
    TRANSLATE_URL,
    query: {
      q:    text,
      langpair: 'en|es'
    },
    timeout: 10,
    headers: { 'User-Agent' => 'Ruby-SOAP-Client/2.0' }
  )

  raise "Error de red en traducción: #{response.code}" unless response.success?

  data = JSON.parse(response.body)

  # MyMemory devuelve responseStatus 200 cuando la traducción es exitosa
  unless data['responseStatus'] == 200
    raise "Error de traducción: #{data['responseDetails']}"
  end

  data.dig('responseData', 'translatedText').to_s.strip
end

# ── Punto de entrada ─────────────────────────────────────────────────────────
if __FILE__ == $PROGRAM_NAME
  if ARGV.empty?
    warn "Uso:     ruby v2_translate.rb <numero>"
    warn "Ejemplo: ruby v2_translate.rb 4259"
    exit 1
  end

  number = ARGV[0]

  unless number.match?(/^\d+$/)
    warn "Error: '#{number}' no es un entero positivo válido."
    exit 1
  end

  puts "=" * 55
  puts " Cliente SOAP + Traducción (Ruby V2)"
  puts "=" * 55
  puts " Número   : #{number}"
  puts "-" * 55

  begin
    # Paso 1: consumir el servicio SOAP
    print " [1/2] Consultando servicio SOAP... "
    words_en = number_to_words(number)
    puts "OK"
    puts "       En inglés  → #{words_en}"
    puts

    # Paso 2: traducir el resultado al español
    print " [2/2] Traduciendo al español...    "
    words_es = translate_to_spanish(words_en)
    puts "OK"
    puts "       En español → #{words_es}"
    puts "=" * 55

  rescue => e
    warn "\nError: #{e.message}"
    exit 1
  end
end
