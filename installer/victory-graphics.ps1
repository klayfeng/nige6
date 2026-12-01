# Sets the title's own graphics quality (its settings.xml) before a launch.
#   victory-graphics.ps1 -Preset low|medium|console|high [-DataDir <path>] [-MotionBlur default|off|on] [-Anisotropic default|4|8|16]
# The first run keeps a copy of the original file next to it (settings.xml.orig);
# "console" puts the console's own values back.
param(
    [ValidateSet('low', 'medium', 'console', 'high')][string]$Preset = 'console',
    [string]$DataDir = '',
    [ValidateSet('default', 'off', 'on')][string]$MotionBlur = 'default',
    [ValidateSet('default', '4', '8', '16')][string]$Anisotropic = 'default'
)
$ErrorActionPreference = 'Stop'
if (-not $DataDir) {
    $DataDir = if ($env:VICTORY_DATA_DIR) { $env:VICTORY_DATA_DIR } else { Join-Path $env:LOCALAPPDATA 'victory\data' }
}
if (-not (Test-Path -LiteralPath $DataDir)) {
    Write-Host "  [graphics] data directory not created yet ($DataDir): console quality"
    exit 0
}
$file = Get-ChildItem -LiteralPath $DataDir -Filter settings.xml -Recurse -ErrorAction SilentlyContinue |
    Where-Object { $_.Directory.Name -eq 'settings' } | Select-Object -First 1
if (-not $file) { Write-Host "  [graphics] no settings file yet (first start): console quality"; exit 0 }
$orig = "$($file.FullName).orig"
if (-not (Test-Path -LiteralPath $orig)) { Copy-Item -LiteralPath $file.FullName -Destination $orig }

# Values per preset; anything not listed keeps the console's value (from the .orig copy).
$presets = @{
    low     = @{ lodScale = '0.700000'; grassLod = '0.500000'; motionBlur = 'false'; anisotropicFiltering = '8'
                 ssroSampleCount = '1'; waterReflectionResX = '256'; waterReflectionResY = '128'; waterReflectionSSR = 'false'
                 shadowParticleShadows = 'false'; shadowAlphaTintedShadows = 'false'; vehicleHDCount = '1'
                 decorationResolutionShift = '1'; maxTexUpgradesPerFrame = '8' }
    medium  = @{ lodScale = '0.850000'; grassLod = '0.750000'; motionBlur = 'false'; anisotropicFiltering = '16'
                 ssroSampleCount = '1'; waterReflectionResX = '384'; waterReflectionResY = '192'; maxTexUpgradesPerFrame = '8' }
    console = @{}
    high    = @{ lodScale = '1.250000'; grassLod = '1.250000'; anisotropicFiltering = '16'
                 waterReflectionResX = '1024'; waterReflectionResY = '512'; vehicleHDCount = '4'
                 shadowLongShadows = 'true'; maxTexUpgradesPerFrame = '12' }
}

$values = @{}
foreach ($k in $presets[$Preset].Keys) { $values[$k] = $presets[$Preset][$k] }
if ($MotionBlur -eq 'off') { $values['motionBlur'] = 'false' }
elseif ($MotionBlur -eq 'on') { $values['motionBlur'] = 'true' }
if ($Anisotropic -ne 'default') { $values['anisotropicFiltering'] = $Anisotropic }

# Plain text replacement: everything else stays byte for byte as the title wrote it.
$text = [IO.File]::ReadAllText($orig)
foreach ($k in $values.Keys) {
    $text = [regex]::Replace($text, "(<$k value="")[^""]*("" />)", "`${1}$($values[$k])`${2}")
}
[IO.File]::WriteAllText($file.FullName, $text, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "  [graphics] $Preset quality (motionBlur=$MotionBlur, af=$Anisotropic)"
