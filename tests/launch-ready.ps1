# Standalone Luau test. Keep production polling and state transitions intact.
param([string] $Luau = "$PSScriptRoot/../.tools/luau/luau.exe")
$ErrorActionPreference = 'Stop'
$file = Join-Path $PSScriptRoot '../src/client/Launch.luau'
$module = [IO.File]::ReadAllText($file)
$module = $module.Substring($module.IndexOf('local Launch = {}'))
$test = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'launch-ready.luau'))
$path = Join-Path ([IO.Path]::GetTempPath()) ("plein-axe-launch-{0}.luau" -f [Guid]::NewGuid())
$source = @"
local workspace, Content, Opening = {}, {none = false}, { mark = function() end }
local function launchModule()
$module
end
local function launchTests()
$test
end
launchTests()(launchModule(), workspace, Opening)
"@
try {
    [IO.File]::WriteAllText($path, $source, [Text.UTF8Encoding]::new($false))
    & $Luau $path
    if ($LASTEXITCODE -ne 0) { throw 'Launch readiness regression' }
} finally {
    if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
}
