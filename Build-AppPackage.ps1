[CmdletBinding()]
param(
    [string]$OutputPath
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = "Stop"

function Assert-IExpressPath {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $true)]
        [string]$Label
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        throw "$Label is empty."
    }
    if ($Path -match '%') {
        throw "$Label contains '%', which IExpress treats as a SED variable: $Path"
    }
    if ($Path -match '[\r\n]') {
        throw "$Label contains a line break, which cannot be stored in an IExpress SED file: $Path"
    }

    foreach ($char in $Path.ToCharArray()) {
        if ([int]$char -gt 127) {
            throw "$Label contains non-ASCII characters. Build from an ASCII path so IExpress can read the SED file: $Path"
        }
    }
}

if (-not $OutputPath) {
    $OutputPath = Join-Path $PSScriptRoot "dist\AirPodsAutoSwitchApp.exe"
}

$iexpress = Join-Path $env:WINDIR "System32\iexpress.exe"
if (-not (Test-Path -LiteralPath $iexpress)) {
    throw "IExpress was not found at $iexpress"
}

$csc = Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path -LiteralPath $csc)) {
    $csc = Join-Path $env:WINDIR "Microsoft.NET\Framework\v4.0.30319\csc.exe"
}
if (-not (Test-Path -LiteralPath $csc)) {
    throw "The .NET Framework C# compiler was not found."
}

$outputDirectory = Split-Path -Parent $OutputPath
if ($outputDirectory -and -not (Test-Path -LiteralPath $outputDirectory)) {
    [void](New-Item -Path $outputDirectory -ItemType Directory -Force)
}

$buildDirectory = Join-Path $PSScriptRoot "build"
if (-not (Test-Path -LiteralPath $buildDirectory)) {
    [void](New-Item -Path $buildDirectory -ItemType Directory -Force)
}

$packageDirectory = Join-Path $buildDirectory "package"
if (-not (Test-Path -LiteralPath $packageDirectory)) {
    [void](New-Item -Path $packageDirectory -ItemType Directory -Force)
}

$absoluteOutput = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)
Assert-IExpressPath -Path $absoluteOutput -Label "Output path"
Assert-IExpressPath -Path $packageDirectory -Label "Package directory"

$launcherSource = Join-Path $PSScriptRoot "AirPodsAutoSwitchLauncher.cs"
$launcherOutput = Join-Path $packageDirectory "AirPodsAutoSwitchLauncher.exe"
& $csc /nologo /target:winexe /out:$launcherOutput /reference:System.Windows.Forms.dll $launcherSource
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $launcherOutput)) {
    throw "Failed to compile launcher."
}

$sourceFiles = @(
    "AirPodsAutoSwitchLauncher.exe",
    "AirPodsAutoSwitch.ps1",
    "AirPodsAutoSwitchApp.ps1",
    "Start-AirPodsAutoSwitchApp.cmd",
    "README.md"
)

foreach ($file in $sourceFiles | Where-Object { $_ -ne "AirPodsAutoSwitchLauncher.exe" }) {
    $sourcePath = Join-Path $PSScriptRoot $file
    $destinationPath = Join-Path $packageDirectory $file
    if (-not (Test-Path -LiteralPath $sourcePath)) {
        throw "Missing package file: $sourcePath"
    }
    Copy-Item -LiteralPath $sourcePath -Destination $destinationPath -Force
}

$sedPath = Join-Path $buildDirectory "AirPodsAutoSwitchApp.sed"
$legacySedPath = Join-Path $PSScriptRoot "AirPodsAutoSwitchApp.sed"

$fileStrings = New-Object System.Collections.Generic.List[string]
$sourceEntries = New-Object System.Collections.Generic.List[string]
for ($i = 0; $i -lt $sourceFiles.Count; $i++) {
    $fileStrings.Add(("FILE{0}={1}" -f $i, $sourceFiles[$i]))
    $sourceEntries.Add(("%FILE{0}%=" -f $i))
}

$sed = @"
[Version]
Class=IEXPRESS
SEDVersion=3

[Options]
PackagePurpose=InstallApp
ShowInstallProgramWindow=0
HideExtractAnimation=1
UseLongFileName=1
InsideCompressed=0
CAB_FixedSize=0
CAB_ResvCodeSigning=0
RebootMode=N
InstallPrompt=%InstallPrompt%
DisplayLicense=%DisplayLicense%
FinishMessage=%FinishMessage%
TargetName=%TargetName%
FriendlyName=%FriendlyName%
AppLaunched=%AppLaunched%
PostInstallCmd=%PostInstallCmd%
AdminQuietInstCmd=%AdminQuietInstCmd%
UserQuietInstCmd=%UserQuietInstCmd%
SourceFiles=SourceFiles

[Strings]
InstallPrompt=
DisplayLicense=
FinishMessage=
TargetName=$absoluteOutput
FriendlyName=AirPods Auto Switch
AppLaunched=AirPodsAutoSwitchLauncher.exe
PostInstallCmd=<None>
AdminQuietInstCmd=
UserQuietInstCmd=
$($fileStrings -join "`r`n")

[SourceFiles]
SourceFiles0=$packageDirectory\

[SourceFiles0]
$($sourceEntries -join "`r`n")
"@

Set-Content -LiteralPath $sedPath -Value $sed -Encoding ASCII
if (Test-Path -LiteralPath $legacySedPath) {
    Remove-Item -LiteralPath $legacySedPath -Force
}

if (Test-Path -LiteralPath $absoluteOutput) {
    Remove-Item -LiteralPath $absoluteOutput -Force
}

& $iexpress /N /Q $sedPath
if ($null -ne $LASTEXITCODE -and $LASTEXITCODE -ne 0) {
    throw "IExpress failed with exit code $LASTEXITCODE"
}

if (-not (Test-Path -LiteralPath $absoluteOutput)) {
    throw "Package was not created: $absoluteOutput"
}

Get-Item -LiteralPath $absoluteOutput
