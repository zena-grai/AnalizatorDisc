# Generate a 3072-bit RSA key pair for AnalizatorDisc update signing.
# Run locally in Windows PowerShell 5.1 or PowerShell 7.
# Keep the private XML file secret; never commit or send it to anyone.
param(
    [string]$PrivateKeyPath = (Join-Path $PSScriptRoot 'AnalizatorDisc.private.xml'),
    [string]$PublicKeyPath = (Join-Path $PSScriptRoot 'AnalizatorDisc.public.xml')
)
$ErrorActionPreference = 'Stop'
$rsa = [System.Security.Cryptography.RSA]::Create()
try {
    $rsa.KeySize = 3072
    $private = $rsa.ToXmlString($true)
    $public = $rsa.ToXmlString($false)
    [IO.File]::WriteAllText($PrivateKeyPath, $private, [Text.Encoding]::ASCII)
    [IO.File]::WriteAllText($PublicKeyPath, $public, [Text.Encoding]::ASCII)
    Write-Host "Private key: $PrivateKeyPath"
    Write-Host "Public key:  $PublicKeyPath"
    Write-Warning 'Add the full private XML as GitHub Actions secret RSA_PRIVATE_KEY_XML, then securely back it up and remove the local private file.'
    Write-Host 'The public XML is intended to be embedded in DiskAnalyzer.bat.'
} finally {
    $rsa.Dispose()
}
