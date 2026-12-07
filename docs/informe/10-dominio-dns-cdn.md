# 10. Dominio, DNS y CDN

Especificación del cambio a dominio propio:
[`specs/017-dominio-dns-cdn`](../../specs/017-dominio-dns-cdn/spec.md)
(borrador, se ejecuta en la demostración).

## 10.1 Las cuatro piezas

| Pieza | Qué es | En Sinchi hoy |
|---|---|---|
| **Dominio** | El nombre que escribe el usuario | `sinchi-165c8.web.app`, subdominio de `web.app` (dominio de Google para Firebase Hosting) |
| **DNS** | La «guía telefónica» que convierte el nombre en una IP | Servidores de nombres de Google; responden con la IP de Firebase Hosting |
| **SSL/TLS** | El candado: la conexión va cifrada y el certificado prueba que es el sitio real | Certificado emitido y renovado por Firebase, sin intervención |
| **CDN** | Copias del sitio en servidores cerca del usuario | Red global de Firebase Hosting; en Perú responde un nodo en Lima |

La app ya es pública en todo el mundo con esta dirección. Un dominio propio
(§10.5) cambia el **nombre**, no la infraestructura: la IP, el certificado
automático y la CDN siguen siendo los de Firebase.

## 10.2 Qué pasa cuando un alumno abre Sinchi

```mermaid
sequenceDiagram
  autonumber
  participant N as Navegador del alumno
  participant R as Router de casa<br/>(DNS 192.168.0.1)
  participant D as DNS de Google<br/>(zona web.app)
  participant C as Nodo CDN en Lima<br/>(cache-lim-…)
  participant O as Origen<br/>Firebase Hosting
  N->>R: ¿IP de sinchi-165c8.web.app?
  R->>D: consulta recursiva
  D-->>R: 199.36.158.100 · 2620:0:890::100
  R-->>N: IP (queda en caché del router y del sistema)
  N->>C: HTTPS (TLS) GET /app/
  alt el nodo tiene copia vigente
    C-->>N: 200 · X-Cache: HIT
  else no tiene, o el archivo es no-cache
    C->>O: pide el archivo
    O-->>C: archivo + Cache-Control
    C-->>N: 200 · X-Cache: MISS
  end
```

## 10.3 Evidencia (7 dic 2026, desde Ayacucho)

**DNS:**

```text
PS> nslookup sinchi-165c8.web.app
Servidor:  UnKnown
Address:  192.168.0.1

Nombre:  sinchi-165c8.web.app
Addresses:  2620:0:890::100
          199.36.158.100
```

- `192.168.0.1` es el router de la casa, que hace la consulta por nosotros.
- `199.36.158.100` (IPv4) y `2620:0:890::100` (IPv6) son las IP de
  Firebase Hosting. Son las mismas que Firebase pide poner en el registro
  **A**/**AAAA** al conectar un dominio propio (§10.5).
- Tiene dirección IPv4 e IPv6: responde a redes de cualquiera de los dos
  tipos.

**HTTPS y CDN:**

```text
PS> curl.exe -sI https://sinchi-165c8.web.app/ | findstr /i "HTTP server x-served-by x-cache strict-transport"
HTTP/1.1 200 OK
Strict-Transport-Security: max-age=31556926; includeSubDomains; preload
X-Served-By: cache-lim-spjc1280028-LIM
X-Cache: MISS
X-Cache-Hits: 0
```

| Cabecera | Qué demuestra |
|---|---|
| `HTTP/1.1 200 OK` por `https://` | El sitio responde con TLS válido (curl rechaza certificados inválidos) |
| `Strict-Transport-Security … preload` | HSTS: durante 1 año (31 556 926 s) el navegador solo usa HTTPS, también en subdominios. Además el dominio de nivel superior `.app` está en la lista de precarga HSTS de los navegadores: ninguna página `.app` puede abrirse por HTTP |
| `X-Served-By: cache-lim-…-LIM` | Respondió un nodo de la CDN **en Lima** (`LIM`), no un servidor en EE. UU. |
| `X-Cache: MISS` | La portada se pide al origen cada vez porque es `no-cache` a propósito (cap. 11): así el alumno siempre recibe la última versión publicada. Los archivos pesados (imágenes, `main.dart.js`) sí se guardan en la CDN y en el navegador |

## 10.4 Por qué esto sirve al alumno

- **Latencia:** el alumno descarga desde un nodo en Lima y no desde otro
  continente. En las pruebas de k6, con 50 usuarios a la vez, el p95 de
  Hosting estuvo entre 23 y 94 ms según la configuración de caché (caps. 11
  y 13).
- **Escala sin servidores propios:** la CDN absorbe los picos (150 y 200
  usuarios virtuales sin fallos, cap. 13) y el origen solo atiende lo que no
  está en caché.
- **Seguridad por defecto:** HTTPS obligatorio, certificado que se renueva
  solo, HSTS.

## 10.5 Cambio a dominio propio (spec 017)

El cambio está especificado y se hace en la demostración en vivo. Pasos, en
el orden en que se ejecutan:

```mermaid
flowchart LR
  A[Comprar dominio<br/>ej. NIC.pe] --> B[Firebase Hosting:<br/>Agregar dominio personalizado]
  B --> C[Registrador: TXT de verificación]
  C --> D[Registrador: A 199.36.158.100<br/>AAAA 2620:0:890::100]
  D --> E[Firebase emite el certificado SSL<br/>minutos a horas]
  E --> F[Auth: dominio autorizado<br/>OAuth: origen web]
  F --> G[Culqi y CORS de Storage:<br/>nuevo origen]
  G --> H[Prueba: nslookup + curl -sI<br/>+ iniciar sesión con Google]
```

| Paso | Requisito de la spec | Cómo se verifica |
|---|---|---|
| Registros TXT y A/AAAA | RF-017-1 | `nslookup [dominio]` devuelve `199.36.158.100` |
| Certificado | RNF-017-1 | `curl.exe -sI https://[dominio]/` → `200` y HSTS |
| Iniciar sesión con Google en el dominio nuevo | RF-017-2, RF-017-3 | CA-1.4: vuelve al mismo dominio sin error |
| `www` redirige al principal | CA-1.3 | `curl.exe -sI https://www.[dominio]/` → `301` |
| CDN | RNF-017-2 | `X-Served-By: cache-lim-…` igual que hoy |

`sinchi-165c8.web.app` sigue funcionando después del cambio: Firebase sirve
el mismo sitio en las dos direcciones.

## 10.6 Cómo reproducirlo

```powershell
nslookup sinchi-165c8.web.app
curl.exe -sI https://sinchi-165c8.web.app/ | findstr /i "HTTP x-served-by x-cache strict-transport"
curl.exe -sI https://sinchi-165c8.web.app/img/puma.webp | findstr /i "cache-control x-cache"
```
