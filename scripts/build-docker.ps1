#Requires -Version 5.1
[CmdletBinding()]
param([switch]$Plan)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$version = Select-String -LiteralPath "$root\go.mod" -Pattern '^go\s+(\d+\.\d+\.\d+)\s*$'
if (!$version -or $version.Matches[0].Groups[1].Value -ne '1.27.1') {
    throw 'Update the pinned Go image together with the go.mod toolchain.'
}
$image = 'golang@sha256:648f440f42a0958804efb24df176f806f9d353b41f1c0627f666428e40310f6b'
$output = 'V:\Development\go-ntpserver\artifacts\build\local'
if ($Plan) {
    "desktop-linux linux/amd64 $image -> $output\ntpserver"
    return
}

$guard = Join-Path $root '..\..\tooling\powershell\Assert-DockerVmm.ps1'
$docker = & $guard
if ($docker -isnot [string] -or !(Test-Path -LiteralPath $docker -PathType Leaf)) {
    throw 'The local Docker VMM check failed.'
}
function Invoke-NtpDocker {
    & $docker --context desktop-linux @args
    if ($LASTEXITCODE -ne 0) { throw "Docker $($args[0]) failed with exit $LASTEXITCODE" }
}

# Copy just the Go inputs. A fresh writable Linux layer keeps the Windows
# checkout, the Git directory and any previous binary outside the builder.
$command = 'set -eu; test $(go env GOVERSION) = go1.27.1; go test ./...; go vet ./...; go build -buildvcs=false -trimpath -ldflags=''-w -s'' -o /tmp/ntpserver ./cmd/ntpserver; go version -m /tmp/ntpserver'
$options = @(
    'create', '--pull=never', '--platform', 'linux/amd64', '--network', 'none',
    '--cpus', '2', '--memory', '2g', '--workdir', '/workspace',
    '--env', 'CGO_ENABLED=1', '--env', 'GOTOOLCHAIN=local', '--env', 'GOPROXY=off',
    '--env', 'GOMAXPROCS=2', '--env', 'GOCACHE=/tmp/gocache', $image, 'sh', '-c', $command
)
$id = Invoke-NtpDocker @options
if ($id -isnot [string] -or $id -cnotmatch '^[a-f0-9]{64}$') { throw 'Unexpected container ID' }
try {
    foreach ($inputName in 'go.mod', 'cmd', 'pkg', 'examples') {
        Invoke-NtpDocker cp "$root\$inputName" "${id}:/workspace/"
    }
    Invoke-NtpDocker start --attach $id
    if ((Invoke-NtpDocker inspect --format '{{.State.ExitCode}}' $id) -ne '0') { throw 'Build failed' }
    [IO.Directory]::CreateDirectory($output) | Out-Null
    $stage = Join-Path $output "ntpserver-$id.partial"
    if (Test-Path -LiteralPath $stage) { throw 'Staging file already exists' }
    Invoke-NtpDocker cp "${id}:/tmp/ntpserver" $stage
    if ((Get-Item -LiteralPath $stage).Length -eq 0) { throw 'Empty Linux binary' }
    $binary = Join-Path $output 'ntpserver'
    # Windows PowerShell 5.1 needs an explicit backup path for File.Replace.
    if ([IO.File]::Exists($binary)) {
        $previous = "$stage.previous"
        if (Test-Path -LiteralPath $previous) { throw 'Backup file already exists' }
        [IO.File]::Replace($stage, $binary, $previous)
        [IO.File]::Delete($previous)
    }
    else { [IO.File]::Move($stage, $binary) }
    Write-Host "Built $binary"
} finally {
    Invoke-NtpDocker rm --volumes $id | Out-Null
}
