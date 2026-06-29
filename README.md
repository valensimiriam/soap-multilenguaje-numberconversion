# SOAP Multilenguaje – NumberConversion

Clientes del servicio web SOAP público **NumberConversion** implementados en 8 lenguajes de programación del lado del servidor.

**Servicio:** https://www.dataaccess.com/webservicesserver/NumberConversion.wso?WSDL

## Versiones por lenguaje

Cada lenguaje contiene 3 versiones:

| Versión | Descripción |
|---|---|
| **V1** | Cliente SOAP puro — consume el servicio y muestra el resultado en inglés |
| **V2** | Cliente SOAP + traducción — traduce el resultado al español con MyMemory API |
| **V3** | Aplicación web — servidor HTTP que convierte número a letras en español vía URL |

## Lenguajes

| Lenguaje | Carpeta | V3 Puerto |
|---|---|---|
| Ruby | `ruby/` | :4567 |
| Perl | `perl/` | :3000 |
| Node.js | `nodejs/` | :3000 |
| .NET 10 | `dotnet/` | :5000 |
| Golang | `golang/` | :8080 |
| Java | `java/` | :8000 |
| C++ | `cpp/` | :9000 |
| Rust | `rust/` | :7000 |

## Uso rápido

### Ruby
```bash
ruby ruby/v1_soap_client.rb 4259
ruby ruby/v2_translate.rb 4259
ruby ruby/v3_webapp.rb  # → http://localhost:4567/4259
```

### Perl
```bash
perl perl/v1_soap_client.pl 4259
perl perl/v2_translate.pl 4259
perl perl/v3_webapp.pl daemon  # → http://localhost:3000/4259
```

### Node.js
```bash
node nodejs/v1_soap_client.js 4259
node nodejs/v2_translate.js 4259
node nodejs/v3_webapp.js  # → http://localhost:3000/4259
```

### .NET 10
```bash
cd dotnet/v1_soap_client && dotnet run 4259
cd dotnet/v2_translate   && dotnet run 4259
cd dotnet/v3_webapp      && dotnet run  # → http://localhost:5000/4259
```

### Golang
```bash
go run golang/v1_soap_client.go 4259
go run golang/v2_translate.go 4259
go run golang/v3_webapp.go  # → http://localhost:8080/4259
```

### Java
```bash
cd java/v1_soap_client && mvn compile exec:java -Dexec.args="4259"
cd java/v2_translate   && mvn compile exec:java -Dexec.args="4259"
cd java/v3_webapp      && mvn compile exec:java  # → http://localhost:8000/4259
```

### C++
```bash
# Compilar primero:
g++ -o cpp/v1_soap_client cpp/v1_soap_client.cpp -lcurl -std=c++17
g++ -o cpp/v2_translate   cpp/v2_translate.cpp   -lcurl -std=c++17
g++ -o cpp/v3_webapp      cpp/v3_webapp.cpp       -lcurl -lws2_32 -std=c++17

cpp/v1_soap_client 4259
cpp/v2_translate 4259
cpp/v3_webapp  # → http://localhost:9000/4259
```

### Rust
```bash
cd rust/v1_soap_client && cargo run -- 4259
cd rust/v2_translate   && cargo run -- 4259
cd rust/v3_webapp      && cargo run  # → http://localhost:7000/4259
```

## Estructura del repositorio

```
soap-multilenguaje-numberconversion/
├── ruby/
│   ├── v1_soap_client.rb
│   ├── v2_translate.rb
│   └── v3_webapp.rb
├── perl/
│   ├── v1_soap_client.pl
│   ├── v2_translate.pl
│   └── v3_webapp.pl
├── nodejs/
│   ├── v1_soap_client.js
│   ├── v2_translate.js
│   ├── v3_webapp.js
│   └── package.json
├── dotnet/
│   ├── v1_soap_client/
│   ├── v2_translate/
│   └── v3_webapp/
├── golang/
│   ├── v1_soap_client.go
│   ├── v2_translate.go
│   └── v3_webapp.go
├── java/
│   ├── v1_soap_client/
│   ├── v2_translate/
│   └── v3_webapp/
├── cpp/
│   ├── v1_soap_client.cpp
│   ├── v2_translate.cpp
│   └── v3_webapp.cpp
├── rust/
│   ├── v1_soap_client/
│   ├── v2_translate/
│   └── v3_webapp/
├── .gitignore
└── README.md
```

## Tecnologías

- **SOAP:** Servicio NumberConversion de DataAccess
- **Traducción:** MyMemory API (gratuita, sin API key)
- **Conversión a español:** Lógica propia implementada en cada lenguaje
