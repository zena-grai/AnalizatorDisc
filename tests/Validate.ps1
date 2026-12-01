param(
    [string]$Path = (Join-Path $PSScriptRoot '..\DiskAnalyzer.bat')
)

$ErrorActionPreference = 'Stop'
$resolved = (Resolve-Path -LiteralPath $Path).Path

# Read as UTF-8 explicitly: the application contains Russian text and the
# source file intentionally has no BOM to keep the BAT/PowerShell polyglot.
$source = [IO.File]::ReadAllText($resolved, [Text.Encoding]::UTF8)
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseInput($source, [ref]$tokens, [ref]$errors)

if ($errors.Count -gt 0) {
    $details = ($errors | ForEach-Object { "Line $($_.Extent.StartLineNumber): $($_.Message)" }) -join [Environment]::NewLine
    throw "PowerShell syntax validation failed: $details"
}

if (-not $source.Contains('$AppVersion = ''1.3.6''')) {
    throw 'Expected application version 1.3.6 was not found.'
}

$requiredFunctions = @('Start-Scan', 'Read-RemoteVersion', 'Apply-Update', 'Export-Report')
$functionNames = @($ast.FindAll({
    param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst]
}, $true) | ForEach-Object { $_.Name })

foreach ($name in $requiredFunctions) {
    if ($functionNames -notcontains $name) {
        throw "Required function is missing: $name"
    }
}

if (-not $source.Contains('[IO.File]::Replace($tempPath, $path')) {
    throw 'Updater must replace the running script from a verified temporary file.'
}
if (-not $source.Contains('$enumerated++') -or -not $source.Contains('$enumerated % 500')) {
    throw 'Scanner must check cancellation while enumerating large directories.'
}


if (-not $source.Contains('[PowerShell]::Create()') -or -not $source.Contains('.BeginInvoke()')) {
    throw 'Disk scanning must run asynchronously in a separate PowerShell runspace.'
}
if (-not $source.Contains('$script:scanTimer.Interval = 200') -or -not $source.Contains('EndInvoke($script:scanAsync)')) {
    throw 'The UI timer must poll and collect the completed background scan.'
}
if (-not $source.Contains('$script:scanShared.Cancel = $true')) {
    throw 'The background scan must receive cancellation requests.'
}


if (-not $source.Contains('public static string FileId(string path)') -or -not $source.Contains('GetFileInformationByHandle')) {
    throw 'NTFS file identity lookup is missing.'
}
if (-not $source.Contains('HashSet[string]') -or -not $source.Contains('$hardLinksSkipped++')) {
    throw 'Scanner must deduplicate repeated hard-link file IDs.'
}
if (-not $source.Contains('AnalizatorDisc\logs') -or -not $source.Contains('function Write-AppLog')) {
    throw 'Application error logging is missing.'
}

if (-not $source.Contains('function Paint-Treemap') -or -not $source.Contains('function Show-Treemap')) {
    throw 'Treemap visualization is missing.'
}
if (-not $source.Contains('function Fill-Duplicates') -or -not $source.Contains('SHA256]::Create()')) {
    throw 'SHA-256 duplicate detection is missing.'
}
if (-not $source.Contains('DuplicatesScanned') -or -not $source.Contains('Start-Scan $script:sel -FindDuplicates')) {
    throw 'Duplicate scan workflow is missing.'
}


# Compile the same embedded C# interop helpers used by the app.
$nativeMatch = [regex]::Match($source, "(?s)-TypeDefinition\s+@'(.*?)'@")
if (-not $nativeMatch.Success) { throw 'Embedded native helper source was not found.' }
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition $nativeMatch.Groups[1].Value
if (-not ('Native' -as [type])) { throw 'Native helper class did not compile.' }

# Verify that two NTFS hard links resolve to one file ID.
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('AnalizatorDisc-test-' + [Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($tempRoot)
try {
    $original = Join-Path $tempRoot 'original.bin'
    $link = Join-Path $tempRoot 'linked.bin'
    [IO.File]::WriteAllBytes($original, [byte[]](1, 2, 3, 4))
    $args = '/c mklink /H "' + $link + '" "' + $original + '"'
    $mklink = Start-Process -FilePath $env:ComSpec -ArgumentList $args -Wait -PassThru -WindowStyle Hidden
    if ($mklink.ExitCode -ne 0) { throw 'Could not create NTFS hard-link test fixture.' }
    $idOriginal = [Native]::FileId($original)
    $idLink = [Native]::FileId($link)
    if (-not $idOriginal -or $idOriginal -ne $idLink) {
        throw 'NTFS hard links did not produce the same file identity.'
    }
} finally {
    Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "Validated $resolved"
Write-Host "PowerShell syntax: OK"
Write-Host "Required functions: OK"
Write-Host "Updater safety checks: OK"
Write-Host "Large-directory cancellation check: OK"
Write-Host "NTFS hard-link identity: OK"
Write-Host "Native C# helper compilation: OK"
