# Compatibility entry point for existing Windows build jobs.
[CmdletBinding()]
param([switch]$Plan)

& "$PSScriptRoot\build-docker.ps1" -Plan:$Plan
