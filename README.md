# ShortLink

A URL shortening and click analytics system built directly on Java sockets. No frameworks, no third-party libraries, no Python.

Two socket servers share one link store:

- **TCP protocol server** (port 9090): a line-based protocol for creating, resolving and inspecting links from any TCP client.
- **HTTP gateway** (port 8080): an HTTP/1.1 server written on `ServerSocket`. It serves the dashboard, a JSON API, and the `/{code}` redirect that records every click.

```
 browser ──HTTP──▶ HttpGateway ─┐
                                ├──▶ LinkStore ──▶ data/shortlink.db
 telnet / client ─TCP─▶ TcpServer ┘      │
                                     Analytics (daily series, browsers, referrers, unique visitors)
```

## Requirements

JDK 17 or newer (`java -version`, `javac -version`).

## Quick start

```sh
./build.sh          # Windows: build.bat
./run.sh            # Windows: run.bat
```

Open http://localhost:8080. The TCP server listens on port 9090.

Options: `--http-port`, `--tcp-port`, `--data <dir>`, `--web <dir>`, `--base-url <url>` (use this when the server sits behind a domain or proxy, so short links show the public address).

Run the end-to-end test with `./test.sh` (Windows: `test.bat`). It starts both servers on free ports and checks TCP commands, redirects, the API, validation, persistence and path traversal.

## TCP protocol

One command per line, one reply per line. Replies start with `OK` or `ERR`. Try it with `telnet localhost 9090`, `nc localhost 9090`, or the bundled client (`./client.sh`).

| Command | Reply |
|---|---|
| `PING` | `PONG` |
| `SHORTEN <url> [alias]` | `OK {json}` with `code`, `shortUrl`, `url` |
| `RESOLVE <code>` | `OK <url>` (does not count a click) |
| `VISIT <code>` | `OK <url>` and records a click from the TCP client |
| `STATS <code>` | `OK {json}` with clicks, unique visitors, 14-day series, browsers, referrers, recent visits |
| `LIST` | `OK [json, ...]` |
| `SUMMARY` | `OK {json}` with totals and top links |
| `DELETE <code>` | `OK deleted` |
| `QUIT` | `OK bye` and the server closes the connection |

```
$ ./client.sh SHORTEN https://example.com/a/long/path docs
OK {"code":"docs","shortUrl":"http://localhost:8080/docs",...}
```

## HTTP API

| Method and path | Purpose |
|---|---|
| `GET /{code}` | 302 redirect to the destination, records the click (address, browser, referrer) |
| `POST /api/links` | Body `{"url": "...", "alias": "optional"}`. Returns 201 with the link |
| `GET /api/links` | All links, newest first |
| `GET /api/links/{code}` | Full analytics for one link |
| `DELETE /api/links/{code}` | Remove a link (204) |
| `GET /api/summary` | Totals, today's clicks, 14-day series, top links, server info |

Errors are JSON: `{"error": "message"}` with a fitting status (400, 404, 405, 409, 413, 429).

## How it works

- **Concurrency.** Each server has an acceptor thread and a fixed worker pool. Connections beyond the pool size are turned away instead of queued forever. Links live in a `ConcurrentHashMap`; codes are claimed with `putIfAbsent`, so two clients can never get the same code. Each link guards its own click history.
- **Codes.** Six random base-62 characters from `SecureRandom` (about 56 billion combinations), retried on collision. Custom aliases are 3 to 32 characters of letters, digits, `-` and `_`.
- **Persistence.** Changes mark the store dirty and a background task writes a snapshot every two seconds to a temp file, then renames it over `data/shortlink.db`, so a crash never leaves a half-written file. The server also saves on shutdown. The file is plain text and safe to inspect.
- **Safety limits.** Only `http` and `https` destinations (so `javascript:` links are refused), 2048-character URLs, capped line, header and body sizes, socket timeouts, 60 created links per minute per address, and a path check that keeps static files inside `web/`. Visitor addresses are masked in the dashboard.
- **Analytics.** Each click stores time, address, browser and referrer. Up to 20,000 recent clicks per link are kept; total counts are kept beyond that.

## Project layout

```
src/shortlink/   Main, TcpServer, HttpGateway, LinkStore, Analytics, ShortLinkClient, helpers
web/             index.html, assets/style.css, assets/app.js, favicon.svg
test/shortlink/  SmokeTest
build/run/test scripts for macOS, Linux and Windows
```

## Notes

- The dashboard loads two fonts (Cormorant Garamond and Manrope) from Google Fonts. Offline, it falls back to Georgia and system sans-serif.
- If you put the server behind HTTPS, pass `--base-url https://your.domain` so the short links use the right scheme.
