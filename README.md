# go-ntpserver

A small, pure-Go NTPv4 (RFC 5905) UDP server library with a thin CLI.

This project intentionally starts as a simple SNTP-style responder (stateless, UDP, client-mode requests) while providing hooks for future improvements (rate limiting, policy, Kiss-o'-Death, extension fields, NTS).

## Install

```bash
go get github.com/marcuoli/go-ntpserver
```

## Quick start (library)

```go
srv := ntpserver.New(ntpserver.Config{ListenAddr: "0.0.0.0:123"})
if err := srv.Start(context.Background()); err != nil {
    panic(err)
}
defer srv.Stop()
```

## CLI

```bash
go run ./cmd/ntpserver -listen 0.0.0.0:123
```

## Build with Docker Desktop on Windows

Run `make build` or `powershell.exe -NoProfile -File scripts/build-docker.ps1`.
The Windows wrapper uses the shared `tooling/powershell/Assert-DockerVmm.ps1`
in the development tree, Docker VMM with 64 GiB, and the local
`desktop-linux` context. Run the wrapper with `-Plan` to see the required
Go 1.27.1 Bookworm image digest and output path offline. Load that exact
image before building. The wrapper tests, vets and compiles for Linux amd64
with CGO enabled and networking disabled in a disposable Linux filesystem.

The Windows build writes `V:\Development\go-ntpserver\artifacts\build\local\ntpserver`.
The legacy `build-wslc` target and wrapper both delegate to this Docker build.
On Linux, `make build` continues to use native Go and writes `bin/ntpserver`.

## Protocol

- Core protocol: RFC 5905 (NTPv4)
- This server implements a minimal, working subset (SNTP-style responder).

Note: There is no RFC for a "multithreaded" NTP server; concurrency is an implementation detail.

## Versioning

This library uses semantic versioning.

- Default bump for routine changes (tests, bugfixes, small improvements): increment **patch** ($0.3.x \rightarrow 0.3.(x+1)$)
- Increment **minor** only when adding backwards-compatible features that materially change behavior or public API
- Increment **major** only for breaking changes

The source of truth lives in `pkg/ntpserver/version.go`.
