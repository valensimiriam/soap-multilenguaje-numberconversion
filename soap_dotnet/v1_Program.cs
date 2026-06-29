// =============================================================================
// V1 – Cliente SOAP puro para NumberConversion
// Servicio: https://www.dataaccess.com/webservicesserver/NumberConversion.wso
//
// Uso:     dotnet run <numero>
// Ejemplo: dotnet run 4259
//
// Dependencias:
//   dotnet add package System.ServiceModel.Http
// =============================================================================

using System;
using System.Net.Http;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Xml;

class Program
{
    // ── Constantes del servicio ──────────────────────────────────────────────
    const string Endpoint  = "https://www.dataaccess.com/webservicesserver/NumberConversion.wso";
    const string Namespace = "http://www.dataaccess.com/webservicesserver/";

    // ── Construcción del envelope SOAP 1.1 ──────────────────────────────────
    static string BuildEnvelope(string operation, string paramName, string value) => $"""
        <?xml version="1.0" encoding="utf-8"?>
        <soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">
          <soap:Body>
            <{operation} xmlns="{Namespace}">
              <{paramName}>{value}</{paramName}>
            </{operation}>
          </soap:Body>
        </soap:Envelope>
        """;

    // ── Envío de la petición SOAP ────────────────────────────────────────────
    static async Task<string> CallSoapAsync(string operation, string paramName, string value)
    {
        using var client = new HttpClient();
        client.DefaultRequestHeaders.Add("SOAPAction", $"\"{Namespace}{operation}\"");
        client.DefaultRequestHeaders.Add("User-Agent", "DotNet-SOAP-Client/1.0");
        client.Timeout = TimeSpan.FromSeconds(15);

        var body    = BuildEnvelope(operation, paramName, value);
        var content = new StringContent(body, Encoding.UTF8, "text/xml");

        var response = await client.PostAsync(Endpoint, content);
        response.EnsureSuccessStatusCode();

        return await response.Content.ReadAsStringAsync();
    }

    // ── Extracción del resultado ─────────────────────────────────────────────
    static string ParseResult(string xml, string resultTag)
    {
        var doc = new XmlDocument();
        doc.LoadXml(xml);

        var mgr  = new XmlNamespaceManager(doc.NameTable);
        mgr.AddNamespace("ns", Namespace);

        var node = doc.SelectSingleNode($"//ns:{resultTag}", mgr)
                ?? doc.SelectSingleNode($"//*[local-name()='{resultTag}']");

        if (node == null)
            throw new Exception($"Tag <{resultTag}> no encontrado en la respuesta.");

        return node.InnerText.Trim();
    }

    // ── NumberToWords ────────────────────────────────────────────────────────
    static async Task<string> NumberToWordsAsync(string number)
    {
        var xml = await CallSoapAsync("NumberToWords", "ubiNum", number);
        return ParseResult(xml, "NumberToWordsResult");
    }

    // ── NumberToDollars ──────────────────────────────────────────────────────
    static async Task<string> NumberToDollarsAsync(string number)
    {
        var xml = await CallSoapAsync("NumberToDollars", "dNum", number);
        return ParseResult(xml, "NumberToDollarsResult");
    }

    // ── Punto de entrada ─────────────────────────────────────────────────────
    static async Task Main(string[] args)
    {
        if (args.Length == 0)
        {
            Console.Error.WriteLine("Uso:     dotnet run <numero>");
            Console.Error.WriteLine("Ejemplo: dotnet run 4259");
            Environment.Exit(1);
        }

        string number = args[0];

        if (!Regex.IsMatch(number, @"^\d+$"))
        {
            Console.Error.WriteLine($"Error: '{number}' no es un entero positivo válido.");
            Environment.Exit(1);
        }

        Console.WriteLine(new string('=', 55));
        Console.WriteLine(" Cliente SOAP – NumberConversion (.NET 10 V1)");
        Console.WriteLine(new string('=', 55));
        Console.WriteLine($" Número   : {number}");
        Console.WriteLine($" Endpoint : {Endpoint}");
        Console.WriteLine(new string('-', 55));

        try
        {
            string words   = await NumberToWordsAsync(number);
            string dollars = await NumberToDollarsAsync(number);

            Console.WriteLine($" NumberToWords   → {words}");
            Console.WriteLine($" NumberToDollars → {dollars}");
            Console.WriteLine(new string('=', 55));
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"Error al consumir el servicio SOAP: {ex.Message}");
            Environment.Exit(1);
        }
    }
}
