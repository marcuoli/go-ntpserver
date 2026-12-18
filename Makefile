.PHONY: build build-native build-docker build-wslc test vet

ifeq ($(OS),Windows_NT)
build: build-docker
else
build: build-native
endif

build-wslc: build-docker

build-docker:
	powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/build-docker.ps1

build-native:
	mkdir -p bin
	CGO_ENABLED=1 go build -buildvcs=false -trimpath -ldflags="-w -s" -o bin/ntpserver ./cmd/ntpserver

test:
	go test ./...

vet:
	go vet ./...
