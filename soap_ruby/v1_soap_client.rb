#!/usr/bin/env ruby
# =============================================================================
# V1 – Cliente SOAP puro para NumberConversion
# Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
#
# Uso:  ruby v1_soap_client.rb <numero>
# Ej:   ruby v1_soap_client.rb 4259
#
# Sin dependencias externas: solo librerías estándar de Ruby.
#   net/http     → cliente HTTP
#   uri          → manejo de URIs
#   rexml/document → parsing XML de la respuesta SOAP
# =============================================================================

require 'net/http'
require 'uri'
require 'rexml/document'

# ── Constantes del servicio ──────────────────────────────────────────────────
ENDPOINT  = 'https://www.dataaccess.com/webservicesserver/NumberConversion.wso'
NAMESPACE = 'http://www.dataaccess.com/webservicesserver/'

# ── Construcción del envelope SOAP 1.1 ──────────────────────────────────────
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

# ── Envío de la petición SOAP ────────────────────────────────────────────────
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
  req['User-Agent']     = 'Ruby-SOAP-Client/1.0'
  req['Content-Length'] = body.bytesize.to_s
  req.body              = body

  res = http.request(req)
  raise "HTTP #{res.code} – #{res.message}" unless res.is_a?(Net::HTTPSuccess)

  res.body
end

# ── Extracción del resultado ─────────────────────────────────────────────────
def parse_result(xml_body, result_tag)
  doc    = REXML::Document.new(xml_body)
  node   = doc.elements["//*[local-name()='#{result_tag}']"]
  raise "Tag <#{result_tag}> no encontrado en la respuesta." if node.nil?
  node.text.to_s.strip
end

# ── NumberToWords ────────────────────────────────────────────────────────────
def number_to_words(number)
  xml = call_soap('NumberToWords', 'ubiNum', number)
  parse_result(xml, 'NumberToWordsResult')
end

# ── NumberToDollars ──────────────────────────────────────────────────────────
def number_to_dollars(number)
  xml = call_soap('NumberToDollars', 'dNum', number)
  parse_result(xml, 'NumberToDollarsResult')
end

# ── Punto de entrada ─────────────────────────────────────────────────────────
if __FILE__ == $PROGRAM_NAME
  if ARGV.empty?
    warn "Uso:    ruby v1_soap_client.rb <numero>"
    warn "Ejemplo: ruby v1_soap_client.rb 4259"
    exit 1
  end

  number = ARGV[0]

  unless number.match?(/^\d+$/)
    warn "Error: '#{number}' no es un entero positivo válido."
    exit 1
  end

  puts "=" * 55
  puts " Cliente SOAP – NumberConversion (Ruby V1)"
  puts "=" * 55
  puts " Número   : #{number}"
  puts " Endpoint : #{ENDPOINT}"
  puts "-" * 55

  begin
    words   = number_to_words(number)
    dollars = number_to_dollars(number)

    puts " NumberToWords   → #{words}"
    puts " NumberToDollars → #{dollars}"
    puts "=" * 55
  rescue => e
    warn "Error al consumir el servicio SOAP: #{e.message}"
    exit 1
  end
end
