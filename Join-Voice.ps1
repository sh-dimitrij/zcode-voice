[CmdletBinding()]
param([string]$Destination = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
$target = Join-Path $Destination 'Voice-Setup'
if (Test-Path -LiteralPath $target) { throw "Already exists: $target" }
$parts = foreach ($number in 1..12) {
    $file = Join-Path $PSScriptRoot ('Voice-Setup.part{0:00}' -f $number)
    $item = Get-Item -LiteralPath $file
    $expectedLength = if ($number -eq 12) { 21882055 } else { 24000000 }
    if ($item.Length -ne $expectedLength) { throw "Incorrect file size: $file" }
    $item.FullName
}
$stage = Join-Path $Destination ('Voice-Setup-' + [guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($stage) | Out-Null
$zip = Join-Path $stage 'package.zip'
$stream = [IO.File]::Open($zip, [IO.FileMode]::CreateNew)
try {
    foreach ($part in $parts) {
        $inputStream = [IO.File]::OpenRead($part)
        try { $inputStream.CopyTo($stream) } finally { $inputStream.Dispose() }
    }
} finally { $stream.Dispose() }
$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
if ($hash -ne '757F7AC02F64B4A5853702CFD465AB7B29E824E6BB82003AD8BAFEABF37CDECD') {
    throw 'SHA-256 mismatch. Check the downloaded parts.'
}
Expand-Archive -LiteralPath $zip -DestinationPath $stage
[IO.Directory]::Move((Join-Path $stage 'Voice-Setup'), $target)
[IO.File]::Delete($zip)
[IO.Directory]::Delete($stage)
Write-Host "Verified and extracted: $target"
Write-Host "Read: $(Join-Path $target 'START-HERE.md')"
