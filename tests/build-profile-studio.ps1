param([string] $Output)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$place = if ($Output) { $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output) } else {
    Join-Path $root 'build/PleinAxe-profile-test.rbxlx'
}
& rojo build (Join-Path $root 'default.project.json') -o $place
if ($LASTEXITCODE -ne 0) { throw 'Rojo build failed.' }

$model = [xml](Get-Content -Raw -Encoding utf8 -LiteralPath $place)
$services = $model.DocumentElement
$serverFolder = $services.SelectSingleNode("Item[@class='ServerScriptService']/Item[Properties/string[@name='Name']='PleinAxeServer']")
$source = $serverFolder.SelectSingleNode("Item[@class='Script'][Properties/string[@name='Name']='Server']/Properties/string[@name='Source']")
$plain = 'local Profiles = require(script.Parent.Profiles)'
if (-not $source -or -not $source.InnerText.Contains($plain)) { throw 'Profile initializer missing in Rojo output.' }
$source.InnerText = $source.InnerText.Replace($plain, "$plain.new(require(script.Parent.ProfileTestStore))")

$module = $serverFolder.AppendChild($model.CreateElement('Item'))
$module.SetAttribute('class', 'ModuleScript')
$module.SetAttribute('referent', 'RBXProfileTestStore')
$moduleProperties = $module.AppendChild($model.CreateElement('Properties'))
$moduleName = $moduleProperties.AppendChild($model.CreateElement('string'))
$moduleName.SetAttribute('name', 'Name')
$moduleName.InnerText = 'ProfileTestStore'
$moduleSource = $moduleProperties.AppendChild($model.CreateElement('string'))
$moduleSource.SetAttribute('name', 'Source')
$moduleSource.InnerText = Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $PSScriptRoot 'ProfileTestStore.luau')

$httpService = $services.SelectSingleNode("Item[@class='HttpService']")
if (-not $httpService) {
    $httpService = $services.AppendChild($model.CreateElement('Item'))
    $httpService.SetAttribute('class', 'HttpService')
    $httpService.SetAttribute('referent', 'RBXProfileHttpService')
}
$properties = $httpService.SelectSingleNode('Properties')
if (-not $properties) { $properties = $httpService.AppendChild($model.CreateElement('Properties')) }
$enabled = $properties.SelectSingleNode("bool[@name='HttpEnabled']")
if (-not $enabled) {
    $enabled = $properties.AppendChild($model.CreateElement('bool'))
    $enabled.SetAttribute('name', 'HttpEnabled')
}
$enabled.InnerText = 'true'
$model.Save($place)
Write-Output $place
