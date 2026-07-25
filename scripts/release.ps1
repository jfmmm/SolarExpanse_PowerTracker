param([string]$Version)
$ErrorActionPreference = "Stop"
$name = "PowerTracker"

if (-not $Version) {
    $raw = (Select-String -Path "CHANGELOG.md" -Pattern '## \[(\d+\.\d+\.\d+)\]' |
        Select-Object -First 1).Matches.Groups[1].Value
    $Version = "v$raw"
}

$numericVersion = $Version.TrimStart('v')
Write-Host "Releasing $name $Version..."

& "$PSScriptRoot/package.ps1"

$zip = "dist/${name}_${Version}.zip"

# -Encoding UTF8 is required: Windows PowerShell 5.1 decodes BOM-less files as ANSI,
# which turns every non-ASCII char in the changelog into mojibake in the release notes.
$notes = [System.Collections.Generic.List[string]]::new()
$inSection = $false
foreach ($line in (Get-Content "CHANGELOG.md" -Encoding UTF8)) {
    if ($line -match "^## \[$([regex]::Escape($numericVersion))\]") { $inSection = $true; continue }
    if ($inSection -and $line -match "^## ") { break }
    if ($inSection) { $notes.Add($line) }
}

# Hand the notes to gh via a UTF-8 file rather than --notes: arguments to a native exe
# go through the console codepage, which mangles non-ASCII a second time.
$notesFile = Join-Path $env:TEMP "$name-$Version-notes.md"
[IO.File]::WriteAllText($notesFile, ($notes -join "`n"), (New-Object Text.UTF8Encoding $false))

gh release create $Version $zip --title "$name $Version" --notes-file $notesFile --target main
Remove-Item $notesFile -ErrorAction SilentlyContinue
Write-Host "Done: https://github.com/jfmmm/SolarExpanse_PowerTracker/releases/tag/$Version"
