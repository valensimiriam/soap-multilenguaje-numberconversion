#!/usr/bin/perl
# =============================================================================
# V2 – Cliente SOAP + Traducción inglés → español
# Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
#
# Uso:     perl v2_translate.pl <numero>
# Ejemplo: perl v2_translate.pl 4259
#
# Dependencias:
#   cpan JSON
#   LWP::UserAgent  (incluido en Strawberry Perl)
#
# Traducción: MyMemory API (https://mymemory.translated.net)
# API pública y gratuita, sin API key. Límite: 5,000 palabras/día.
# =============================================================================

use strict;
use warnings;
use utf8;
use LWP::UserAgent;
use HTTP::Request;
use JSON;
use Encode qw(encode decode);

binmode(STDOUT, ':utf8');

# ── Constantes del servicio SOAP ─────────────────────────────────────────────
my $ENDPOINT      = 'https://www.dataaccess.com/webservicesserver/NumberConversion.wso';
my $NAMESPACE     = 'http://www.dataaccess.com/webservicesserver/';
my $TRANSLATE_URL = 'https://api.mymemory.translated.net/get';

# ── User Agent compartido ────────────────────────────────────────────────────
my $ua = LWP::UserAgent->new(
    timeout  => 15,
    ssl_opts => { verify_hostname => 1 }
);
$ua->agent('Perl-SOAP-Client/2.0');

# ── SOAP: construcción del envelope ─────────────────────────────────────────
sub build_envelope {
    my ($operation, $param_name, $value) = @_;
    return <<XML;
<?xml version="1.0" encoding="utf-8"?>
<soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">
  <soap:Body>
    <$operation xmlns="$NAMESPACE">
      <$param_name>$value</$param_name>
    </$operation>
  </soap:Body>
</soap:Envelope>
XML
}

# ── SOAP: envío de petición ──────────────────────────────────────────────────
sub call_soap {
    my ($operation, $param_name, $value) = @_;

    my $envelope = build_envelope($operation, $param_name, $value);

    my $req = HTTP::Request->new(POST => $ENDPOINT);
    $req->header('Content-Type' => 'text/xml; charset=utf-8');
    $req->header('SOAPAction'   => "\"$NAMESPACE$operation\"");
    $req->content($envelope);

    my $res = $ua->request($req);
    die "Error HTTP " . $res->status_line . "\n" unless $res->is_success;

    return $res->decoded_content;
}

# ── SOAP: extracción del resultado ───────────────────────────────────────────
sub parse_result {
    my ($xml, $result_tag) = @_;

    if ($xml =~ /<(?:[^:>]+:)?$result_tag[^>]*>(.*?)<\/(?:[^:>]+:)?$result_tag>/s) {
        my $result = $1;
        $result =~ s/^\s+|\s+$//g;
        return $result;
    }

    die "Tag <$result_tag> no encontrado en la respuesta.\n";
}

# ── SOAP: NumberToWords ──────────────────────────────────────────────────────
sub number_to_words {
    my ($number) = @_;
    my $xml = call_soap('NumberToWords', 'ubiNum', $number);
    return parse_result($xml, 'NumberToWordsResult');
}

# ── Traducción con MyMemory API ──────────────────────────────────────────────
sub translate_to_spanish {
    my ($text) = @_;

    my $url = $TRANSLATE_URL . '?q=' . URI::Escape::uri_escape($text) . '&langpair=en|es';

    my $req = HTTP::Request->new(GET => $url);
    my $res = $ua->request($req);

    die "Error de red en traduccion: " . $res->status_line . "\n" unless $res->is_success;

    my $data = decode_json($res->decoded_content);

    unless ($data->{responseStatus} == 200) {
        die "Error de traduccion: " . $data->{responseDetails} . "\n";
    }

    return $data->{responseData}{translatedText};
}

# ── Punto de entrada ─────────────────────────────────────────────────────────
if (@ARGV == 0) {
    print "Uso:     perl v2_translate.pl <numero>\n";
    print "Ejemplo: perl v2_translate.pl 4259\n";
    exit 1;
}

my $number = $ARGV[0];

unless ($number =~ /^\d+$/) {
    print "Error: '$number' no es un entero positivo valido.\n";
    exit 1;
}

print "=" x 55 . "\n";
print " Cliente SOAP + Traduccion (Perl V2)\n";
print "=" x 55 . "\n";
print " Numero   : $number\n";
print "-" x 55 . "\n";

eval {
    # Paso 1: consumir el servicio SOAP
    print " [1/2] Consultando servicio SOAP... ";
    my $words_en = number_to_words($number);
    print "OK\n";
    print "       En ingles  -> $words_en\n\n";

    # Paso 2: traducir al español
    print " [2/2] Traduciendo al espanol...    ";
    my $words_es = translate_to_spanish($words_en);
    print "OK\n";
    print "       En espanol -> $words_es\n";
    print "=" x 55 . "\n";
};

if ($@) {
    print "Error: $@\n";
    exit 1;
}
