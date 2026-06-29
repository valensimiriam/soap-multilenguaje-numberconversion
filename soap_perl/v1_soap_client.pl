#!/usr/bin/perl
# =============================================================================
# V1 – Cliente SOAP puro para NumberConversion
# Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
#
# Uso:     perl v1_soap_client.pl <numero>
# Ejemplo: perl v1_soap_client.pl 4259
#
# Dependencias:
#   cpan LWP::UserAgent   (o usa HTTP::Tiny incluido en Perl 5.14+)
#   En Strawberry Perl, LWP::UserAgent ya viene incluido.
# =============================================================================

use strict;
use warnings;
use utf8;
use LWP::UserAgent;
use HTTP::Request;

# ── Constantes del servicio ──────────────────────────────────────────────────
my $ENDPOINT  = 'https://www.dataaccess.com/webservicesserver/NumberConversion.wso';
my $NAMESPACE = 'http://www.dataaccess.com/webservicesserver/';

# ── Construcción del envelope SOAP 1.1 ──────────────────────────────────────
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

# ── Envío de la petición SOAP ────────────────────────────────────────────────
sub call_soap {
    my ($operation, $param_name, $value) = @_;

    my $envelope = build_envelope($operation, $param_name, $value);

    my $ua = LWP::UserAgent->new(
        timeout  => 15,
        ssl_opts => { verify_hostname => 1 }
    );
    $ua->agent('Perl-SOAP-Client/1.0');

    my $req = HTTP::Request->new(POST => $ENDPOINT);
    $req->header('Content-Type' => 'text/xml; charset=utf-8');
    $req->header('SOAPAction'   => "\"$NAMESPACE$operation\"");
    $req->content($envelope);

    my $res = $ua->request($req);
    die "Error HTTP " . $res->status_line . "\n" unless $res->is_success;

    return $res->decoded_content;
}

# ── Extracción del resultado ─────────────────────────────────────────────────
sub parse_result {
    my ($xml, $result_tag) = @_;

    if ($xml =~ /<(?:[^:>]+:)?$result_tag[^>]*>(.*?)<\/(?:[^:>]+:)?$result_tag>/s) {
        my $result = $1;
        $result =~ s/^\s+|\s+$//g;
        return $result;
    }

    die "Tag <$result_tag> no encontrado en la respuesta.\n";
}

# ── NumberToWords ────────────────────────────────────────────────────────────
sub number_to_words {
    my ($number) = @_;
    my $xml = call_soap('NumberToWords', 'ubiNum', $number);
    return parse_result($xml, 'NumberToWordsResult');
}

# ── NumberToDollars ──────────────────────────────────────────────────────────
sub number_to_dollars {
    my ($number) = @_;
    my $xml = call_soap('NumberToDollars', 'dNum', $number);
    return parse_result($xml, 'NumberToDollarsResult');
}

# ── Punto de entrada ─────────────────────────────────────────────────────────
if (@ARGV == 0) {
    print "Uso:     perl v1_soap_client.pl <numero>\n";
    print "Ejemplo: perl v1_soap_client.pl 4259\n";
    exit 1;
}

my $number = $ARGV[0];

unless ($number =~ /^\d+$/) {
    print "Error: '$number' no es un entero positivo valido.\n";
    exit 1;
}

print "=" x 55 . "\n";
print " Cliente SOAP - NumberConversion (Perl V1)\n";
print "=" x 55 . "\n";
print " Numero   : $number\n";
print " Endpoint : $ENDPOINT\n";
print "-" x 55 . "\n";

eval {
    my $words   = number_to_words($number);
    my $dollars = number_to_dollars($number);

    print " NumberToWords   -> $words\n";
    print " NumberToDollars -> $dollars\n";
    print "=" x 55 . "\n";
};

if ($@) {
    print "Error al consumir el servicio SOAP: $@\n";
    exit 1;
}
