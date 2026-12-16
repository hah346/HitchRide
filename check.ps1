$ErrorActionPreference = 'Stop'
$script = Get-Content (Join-Path $PSScriptRoot 'HitchRide.luau') -Raw -Encoding UTF8
$template = Get-Content (Join-Path $PSScriptRoot 'tests.luau') -Raw -Encoding UTF8
$test = Join-Path ([IO.Path]::GetTempPath()) ("HitchRide-" + [guid]::NewGuid() + ".luau")
Push-Location $PSScriptRoot
try {
    [IO.File]::WriteAllText($test, $template.Replace('-- INSERT SCRIPT', $script))
    & luau-compile --null HitchRide.luau
    if ($LASTEXITCODE) { throw 'Compile failed' }
    & luau $test
    if ($LASTEXITCODE) { throw 'Tests failed' }
    & luau-analyze $test
    if ($LASTEXITCODE) { throw 'Analysis failed' }
} finally {
    Pop-Location
    Remove-Item -LiteralPath $test -ErrorAction SilentlyContinue
}

