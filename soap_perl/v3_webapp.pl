#!/usr/bin/perl
# =============================================================================
# V3 – Aplicación web: número a letras en español
# Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
#
# Uso:     perl v3_webapp.pl daemon
# Acceso:  http://localhost:3000/<numero>
# Ejemplo: http://localhost:3000/4259
#
# Dependencias:
#   cpan Mojolicious
#   LWP::UserAgent (incluido en Strawberry Perl)
#
# Flujo:
#   1. El número llega en la URL (ej: /4259)
#   2. Se consulta el servicio SOAP → resultado en inglés
#   3. Se convierte al español con lógica propia en Perl
#   4. Se muestra una página HTML con ambos resultados
# =============================================================================

use strict;
use warnings;
use utf8;
use Mojolicious::Lite -signatures;
use LWP::UserAgent;
use HTTP::Request;

# ── Constantes del servicio SOAP ─────────────────────────────────────────────
my $ENDPOINT  = 'https://www.dataaccess.com/webservicesserver/NumberConversion.wso';
my $NAMESPACE = 'http://www.dataaccess.com/webservicesserver/';

# ── SOAP helpers ─────────────────────────────────────────────────────────────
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

sub call_soap {
    my ($operation, $param_name, $value) = @_;
    my $envelope = build_envelope($operation, $param_name, $value);

    my $ua = LWP::UserAgent->new(timeout => 15, ssl_opts => { verify_hostname => 1 });
    $ua->agent('Perl-SOAP-Client/3.0');

    my $req = HTTP::Request->new(POST => $ENDPOINT);
    $req->header('Content-Type' => 'text/xml; charset=utf-8');
    $req->header('SOAPAction'   => "\"$NAMESPACE$operation\"");
    $req->content($envelope);

    my $res = $ua->request($req);
    die "Error HTTP " . $res->status_line unless $res->is_success;
    return $res->decoded_content;
}

sub parse_result {
    my ($xml, $result_tag) = @_;
    if ($xml =~ /<(?:[^:>]+:)?$result_tag[^>]*>(.*?)<\/(?:[^:>]+:)?$result_tag>/s) {
        my $r = $1; $r =~ s/^\s+|\s+$//g; return $r;
    }
    die "Tag <$result_tag> no encontrado.";
}

sub number_to_words_en {
    my ($number) = @_;
    my $xml = call_soap('NumberToWords', 'ubiNum', $number);
    return parse_result($xml, 'NumberToWordsResult');
}

# ── Conversión a español (lógica propia en Perl) ─────────────────────────────
my @UNIDADES = qw(cero uno dos tres cuatro cinco seis siete ocho nueve
                  diez once doce trece catorce quince);
push @UNIDADES, ("dieciséis", "diecisiete", "dieciocho", "diecinueve");

my @DECENAS  = ('', '', 'veinte', 'treinta', 'cuarenta', 'cincuenta',
                'sesenta', 'setenta', 'ochenta', 'noventa');

my @CENTENAS = ('', 'ciento', 'doscientos', 'trescientos', 'cuatrocientos',
                'quinientos', 'seiscientos', 'setecientos', 'ochocientos', 'novecientos');

sub menos_de_mil {
    my ($n) = @_;
    return $UNIDADES[$n] if $n < 20;
    if ($n < 30) {
        return 'veinte' if $n == 20;
        return 'veinti' . $UNIDADES[$n - 20];
    }
    if ($n < 100) {
        my $dec  = $DECENAS[int($n / 10)];
        my $unit = $n % 10;
        return $unit == 0 ? $dec : "$dec y $UNIDADES[$unit]";
    }
    my $c    = int($n / 100);
    my $rest = $n % 100;
    my $base = ($c == 1 && $rest == 0) ? 'cien' : $CENTENAS[$c];
    return $rest == 0 ? $base : "$base " . menos_de_mil($rest);
}

sub numero_a_letras {
    my ($n) = @_;
    return 'cero' if $n == 0;

    my @partes;

    if ($n >= 1_000_000_000_000) {
        my $b = int($n / 1_000_000_000_000);
        $n   %= 1_000_000_000_000;
        push @partes, ($b == 1 ? 'un billón' : numero_a_letras($b) . ' billones');
    }

    if ($n >= 1_000_000) {
        my $m = int($n / 1_000_000);
        $n   %= 1_000_000;
        push @partes, ($m == 1 ? 'un millón' : numero_a_letras($m) . ' millones');
    }

    if ($n >= 1_000) {
        my $k = int($n / 1_000);
        $n   %= 1_000;
        push @partes, ($k == 1 ? 'mil' : numero_a_letras($k) . ' mil');
    }

    push @partes, menos_de_mil($n) if $n > 0;

    return join(' ', @partes);
}

# ── HTML helper ──────────────────────────────────────────────────────────────
sub render_page {
    my ($numero, $en_ingles, $en_espanol, $error) = @_;
    my $num_display  = $numero   ? "<div class='numero-display'>$numero</div>"                                                        : '';
    my $err_block    = $error    ? "<div class='error'>&#9888; $error</div>"                                                          : '';
    my $en_block     = $en_ingles  ? "<div class='resultado'><div class='label'>Resultado SOAP (inglés)</div><div class='valor'>$en_ingles</div></div>"   : '';
    my $es_block     = $en_espanol ? "<div class='resultado es'><div class='label'>En español (generado por Perl)</div><div class='valor'>$en_espanol</div></div>" : '';

    return <<HTML;
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Número a Letras – Perl V3</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body { font-family: 'Segoe UI', Arial, sans-serif; background: #f0f4f8;
           min-height: 100vh; display: flex; align-items: center;
           justify-content: center; padding: 2rem; }
    .card { background: white; border-radius: 12px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.1);
            padding: 2.5rem; max-width: 620px; width: 100%; }
    .badge { display: inline-block; background: #003f87; color: white;
             font-size: 0.75rem; font-weight: bold; padding: 0.25rem 0.75rem;
             border-radius: 20px; margin-bottom: 1rem; letter-spacing: 0.05em; }
    h1 { font-size: 1.5rem; color: #1a1a2e; margin-bottom: 0.4rem; }
    .subtitle { color: #666; font-size: 0.9rem; margin-bottom: 2rem; }
    .numero-display { font-size: 3.5rem; font-weight: 900; color: #003f87;
                      text-align: center; margin: 1.5rem 0; }
    .resultado { background: #f8f9fa; border-left: 4px solid #003f87;
                 border-radius: 0 8px 8px 0; padding: 1rem 1.25rem; margin: 0.75rem 0; }
    .resultado .label { font-size: 0.72rem; text-transform: uppercase;
                        letter-spacing: 0.1em; color: #888; margin-bottom: 0.3rem; }
    .resultado .valor { font-size: 1.1rem; color: #1a1a2e; font-weight: 500; }
    .resultado.es .valor { font-size: 1.25rem; font-weight: 700; color: #003f87; }
    .error { background: #fff3f3; border: 1px solid #ffcccc;
             border-radius: 8px; padding: 1rem; color: #cc0000; margin-top: 1rem; }
    .form-section { margin-top: 2rem; padding-top: 1.5rem; border-top: 1px solid #eee; }
    .form-section label { font-size: 0.85rem; color: #555; display: block; margin-bottom: 0.5rem; }
    .input-row { display: flex; gap: 0.5rem; }
    input[type=number] { flex: 1; padding: 0.6rem 1rem; border: 2px solid #ddd;
                         border-radius: 8px; font-size: 1rem; outline: none; }
    input[type=number]:focus { border-color: #003f87; }
    button { background: #003f87; color: white; border: none; border-radius: 8px;
             padding: 0.6rem 1.5rem; font-size: 1rem; cursor: pointer; font-weight: 600; }
    button:hover { background: #002a5e; }
    .footer { margin-top: 1.5rem; font-size: 0.75rem; color: #aaa; text-align: center; }
    .footer a { color: #003f87; text-decoration: none; }
  </style>
</head>
<body>
  <div class="card">
    <span class="badge">Perl V3 · SOAP + Español</span>
    <h1>Número a Letras</h1>
    <p class="subtitle">Consulta el servicio SOAP y muestra el resultado en español</p>
    $num_display
    $err_block
    $en_block
    $es_block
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
}

# ── Rutas ─────────────────────────────────────────────────────────────────────
get '/' => sub ($c) {
    $c->render(text => render_page(undef, undef, undef, undef), format => 'html');
};

get '/:numero' => sub ($c) {
    my $numero = $c->param('numero');

    unless ($numero =~ /^\d+$/) {
        return $c->render(
            text   => render_page($numero, undef, undef, "'$numero' no es un entero positivo válido."),
            format => 'html'
        );
    }

    my ($en_ingles, $en_espanol, $error);

    eval {
        $en_ingles  = number_to_words_en($numero);
        $en_espanol = numero_a_letras(int($numero));
    };
    $error = $@ if $@;

    $c->render(
        text   => render_page($numero, $en_ingles, $en_espanol, $error),
        format => 'html'
    );
};

app->start;
