[CmdletBinding()]
param()

Set-StrictMode -Version 2.0
$ErrorActionPreference = "Stop"

$root = $PSScriptRoot
$failed = $false

$required = @(
    "AirPodsAutoSwitch.ps1",
    "AirPodsAutoSwitchApp.ps1",
    "AirPodsAutoSwitchLauncher.cs",
    "Build-AppPackage.ps1",
    "Start-AirPodsAutoSwitchApp.cmd",
    "README.md",
    ".gitignore"
)

foreach ($name in $required) {
    $path = Join-Path $root $name
    if (-not (Test-Path -LiteralPath $path)) {
        Write-Host "MISSING $name"
        $failed = $true
    }
}

$scripts = @(
    "AirPodsAutoSwitch.ps1",
    "AirPodsAutoSwitchApp.ps1",
    "Build-AppPackage.ps1",
    "Test-ScriptSyntax.ps1"
)

foreach ($name in $scripts) {
    $path = Join-Path $root $name
    if (-not (Test-Path -LiteralPath $path)) {
        continue
    }

    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
    if ($errors -and $errors.Count -gt 0) {
        $failed = $true
        foreach ($parseError in $errors) {
            Write-Host ("PARSE {0}: {1}" -f $name, $parseError.ToString())
        }
    } else {
        Write-Host "OK $name"
    }
}

$gitignorePath = Join-Path $root ".gitignore"
if (Test-Path -LiteralPath $gitignorePath) {
    $ignored = @(Get-Content -LiteralPath $gitignorePath | ForEach-Object { $_.Trim() })
    if ($ignored -notcontains "dist/") {
        Write-Host "MISSING gitignore entry: dist/"
        $failed = $true
    } else {
        Write-Host "OK .gitignore ignores dist/"
    }
}

$attributesPath = Join-Path $root ".gitattributes"
if (Test-Path -LiteralPath $attributesPath) {
    $attributes = Get-Content -LiteralPath $attributesPath -Raw
    if ($attributes -notmatch '(?m)^\*\.cmd\s+text\s+eol=crlf\s*$') {
        Write-Host "MISSING .gitattributes rule: *.cmd text eol=crlf"
        $failed = $true
    } else {
        Write-Host "OK .gitattributes keeps *.cmd as CRLF"
    }
} else {
    Write-Host "MISSING .gitattributes"
    $failed = $true
}

$cmdPath = Join-Path $root "Start-AirPodsAutoSwitchApp.cmd"
if (Test-Path -LiteralPath $cmdPath) {
    $cmdBytes = [System.IO.File]::ReadAllBytes($cmdPath)
    $hasCrlf = $false
    for ($i = 0; $i -lt ($cmdBytes.Length - 1); $i++) {
        if ($cmdBytes[$i] -eq 13 -and $cmdBytes[$i + 1] -eq 10) {
            $hasCrlf = $true
            break
        }
    }
    if (-not $hasCrlf) {
        Write-Host "Start-AirPodsAutoSwitchApp.cmd must use CRLF line endings."
        $failed = $true
    } else {
        Write-Host "OK Start-AirPodsAutoSwitchApp.cmd uses CRLF"
    }
}

if (Get-Command git -ErrorAction SilentlyContinue) {
    $tracked = @(& git -C $root ls-files -- "dist/*")
    if ($tracked.Count -gt 0) {
        Write-Host ("TRACKED dist output: {0}" -f ($tracked -join ", "))
        $failed = $true
    } else {
        Write-Host "OK dist/ is not tracked"
    }
} else {
    Write-Host "SKIP tracked dist check; git is not on PATH"
}

if ($failed) {
    exit 1
}

exit 0
