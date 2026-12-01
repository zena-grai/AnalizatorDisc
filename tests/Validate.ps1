param(
    [string]$Path = (Join-Path $PSScriptRoot '..\DiskAnalyzer.bat')
)

$ErrorActionPreference = 'Stop'
$resolved = (Resolve-Path -LiteralPath $Path).Path
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($resolved, [ref]$tokens, [ref]$errors)

if ($errors.Count -gt 0) {
    $details = ($errors | ForEach-Object { "Line $($_.Extent.StartLineNumber): $($_.Message)" }) -join [Environment]::NewLine
    throw "PowerShell syntax validation failed: $details"
}

$source = [IO.File]::ReadAllText($resolved)
if ($source -notmatch '(?m)^\$AppVersion\s*=\s*''\d+\.\d+\.\d+''\s*
    throw 'AppVersion must use a three-part numeric version.'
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

if ($source -notmatch '\[IO\.File\]::Replace\(\$tempPath,\s*\$path') {
    throw 'Updater must replace the running script from a verified temporary file.'
}
if ($source -notmatch '\$enumerated\s+%\s+500') {
    throw 'Scanner must check cancellation while enumerating large directories.'
}

Write-Host "Validated $resolved"
Write-Host "PowerShell syntax: OK"
Write-Host "Required functions: OK"
Write-Host "Updater safety checks: OK"
Write-Host "Large-directory cancellation check: OK"
) {
    throw 'AppVersion must use a three-part numeric version.'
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

if ($source -notmatch '\[IO\.File\]::Replace\(\$tempPath,\s*\$path') {
    throw 'Updater must replace the running script from a verified temporary file.'
}
if ($source -notmatch '\$enumerated\s+%\s+500') {
    throw 'Scanner must check cancellation while enumerating large directories.'
}

Write-Host "Validated $resolved"
Write-Host "PowerShell syntax: OK"
Write-Host "Required functions: OK"
Write-Host "Updater safety checks: OK"
Write-Host "Large-directory cancellation check: OK"
