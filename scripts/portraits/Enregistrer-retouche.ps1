param([string]$Code, [switch]$SansCompilation)
$ErrorActionPreference = 'Stop'
if (-not $Code) { $Code = Read-Host "Collez le code de la galerie puis Entree" }
$change = ConvertFrom-Json -InputObject $Code
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
Push-Location -LiteralPath $root
try {
    $owners = Get-Content -Raw -LiteralPath src/shared/PortraitData/Owner.luau
    $owners += Get-Content -Raw -LiteralPath src/shared/RosterData/Extra.luau
    $keys = Get-Content -Raw -LiteralPath src/shared/PortraitData/Fields.luau
    $design = Get-Content -Raw -LiteralPath src/shared/PlayerDesign.luau
    $detail = [regex]::Match($design, '(?s)Design\.detail = \{(.*?)\r?\n\}')
    foreach ($match in [regex]::Matches($detail.Groups[1].Value, '\{\s*("[A-Za-z]+")\s*,')) {
        $keys += $match.Groups[1].Value
    }
    $file = 'scripts/portraits/edits.json'
    $edits = @{}
    if (Test-Path -LiteralPath $file) {
        $json = ConvertFrom-Json -InputObject (Get-Content -Raw -LiteralPath $file)
        foreach ($item in $json.PSObject.Properties) { $edits[$item.Name] = $item.Value }
    }
    function Confirm-PortraitId([string]$key) {
        if ($key -cnotmatch '^[JSR][0-9-]+$' -or -not $owners.Contains('["' + $key + '"]')) { throw 'Identifiant inconnu' }
    }
    Confirm-PortraitId $change.id
    if ($change.values -isnot [PSCustomObject]) { throw 'Retouche non reconnue' }
    $uid = [string]$change.id
    $patch = @{}
    if ($edits.ContainsKey($uid)) {
        foreach ($field in $edits[$uid].PSObject.Properties) { $patch[$field.Name] = $field.Value }
    }
    foreach ($field in $change.values.PSObject.Properties) { $patch[$field.Name] = $field.Value }
    $edits[$uid] = [pscustomobject]$patch
    $caps = @{cut=120;beard=4;stache=3;iris=6}
    $lines = @('-- Individual art corrections. Maintained by Enregistrer-retouche.ps1','return {')
    foreach ($id in ($edits.Keys | Sort-Object)) {
        Confirm-PortraitId $id
        $lines += ('    ["' + $id + '"] = {')
        foreach ($entry in ($edits[$id].PSObject.Properties | Sort-Object Name)) {
            $k = $entry.Name
            $val = $entry.Value
            if ($k -cin @('skin', 'hair')) {
                if ($val -isnot [string] -or $val -cnotmatch '^[0-9A-Fa-f]{6}$') { throw 'Couleur hexadecimale requise' }
                $lines += ('        ' + $k + ' = "' + $val + '",')
                continue
            }
            if ($k -cnotmatch '^[A-Za-z]+$' -or ($k -cnotin $caps.Keys -and -not $keys.Contains('"'+$k+'"'))) { throw 'Reglage inconnu' }
            $max = if ($caps.ContainsKey($k)) { $caps[$k] } else { 21 }
            if ($val -isnot [int] -and $val -isnot [long]) { throw 'Entier requis' }
            if ($val -lt 1 -or $val -gt $max) { throw 'Reglage hors limites' }
            $lines += "        $k = $val,"
        }
        $lines += "    },"
    }
    $lines += '}'
    [IO.File]::WriteAllLines((Join-Path $root 'src/shared/PortraitEdits.luau'), [string[]]$lines)
    [IO.File]::WriteAllText((Join-Path $root $file), (ConvertTo-Json -InputObject $edits -Depth 4))
    if (-not $SansCompilation) {
        rojo build tests/portraits.project.json -o build/Galerie-personnalisee.rbxl
        if ($LASTEXITCODE) {throw 'Fermez la galerie personnalisee puis relancez'}
        rojo build -o build/PleinAxe-personnalise.rbxl
        if ($LASTEXITCODE) {throw 'Fermez le jeu personnalise puis relancez'}
    }
    Write-Output "Retouche enregistree pour $uid"
} finally { Pop-Location }
