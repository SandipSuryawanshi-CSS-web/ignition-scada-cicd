# Creates TLS certificates for the DEV gateway (localhost only), as PEM files that Ignition 8.3's
# "Setup SSL / TLS" wizard accepts. Ignition rejects a self-signed server certificate, so this makes
# a small private chain, as an organisation's internal CA would:
#   dryer-dev-root-ca.crt  (root CA, signs the server cert; its private key is never written to disk)
#   localhost.key / localhost.crt  (server key and certificate, signed by the root CA)
# Uses only .NET (no openssl). Run in an elevated PowerShell on the VM. Output: C:\IgnitionCerts
# Dev only: production gateways use a certificate signed by the organisation's real CA.
$ErrorActionPreference = 'Stop'
$dir = 'C:\IgnitionCerts'
New-Item -ItemType Directory -Force $dir | Out-Null
$X = 'System.Security.Cryptography.X509Certificates'
$sha256 = [System.Security.Cryptography.HashAlgorithmName]::SHA256
$pkcs1 = [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
$now = [DateTimeOffset]::UtcNow

# 1. Root CA (key lives in memory only).
$caKey = New-Object System.Security.Cryptography.RSACryptoServiceProvider 3072
$caReq = New-Object "$X.CertificateRequest"('CN=dryer-dev-root-ca, O=Dryer SCADA Dev', $caKey, $sha256, $pkcs1)
$caReq.CertificateExtensions.Add((New-Object "$X.X509BasicConstraintsExtension"($true, $true, 0, $true)))
$caReq.CertificateExtensions.Add((New-Object "$X.X509KeyUsageExtension"(([System.Security.Cryptography.X509Certificates.X509KeyUsageFlags]'KeyCertSign, CrlSign'), $true)))
$caReq.CertificateExtensions.Add((New-Object "$X.X509SubjectKeyIdentifierExtension"($caReq.PublicKey, $false)))
$ca = $caReq.CreateSelfSigned($now.AddDays(-1), $now.AddYears(5))

# 2. Server certificate for localhost, signed by the root CA.
$rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider 2048
$req = New-Object "$X.CertificateRequest"('CN=localhost', $rsa, $sha256, $pkcs1)
$san = New-Object "$X.SubjectAlternativeNameBuilder"
$san.AddDnsName('localhost'); $san.AddIpAddress([System.Net.IPAddress]::Loopback)
$req.CertificateExtensions.Add($san.Build())
$req.CertificateExtensions.Add((New-Object "$X.X509BasicConstraintsExtension"($false, $false, 0, $true)))
$req.CertificateExtensions.Add((New-Object "$X.X509KeyUsageExtension"(([System.Security.Cryptography.X509Certificates.X509KeyUsageFlags]'DigitalSignature, KeyEncipherment'), $true)))
$eku = New-Object System.Security.Cryptography.OidCollection
[void]$eku.Add((New-Object System.Security.Cryptography.Oid '1.3.6.1.5.5.7.3.1'))   # Server Authentication
$req.CertificateExtensions.Add((New-Object "$X.X509EnhancedKeyUsageExtension"($eku, $false)))
$req.CertificateExtensions.Add((New-Object "$X.X509SubjectKeyIdentifierExtension"($req.PublicKey, $false)))
$serial = New-Object byte[] 16
[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($serial); $serial[0] = $serial[0] -band 0x7F
$cert = $req.Create($ca, $now.AddDays(-1), $now.AddYears(2), $serial)

# DER helpers to write the key in PKCS#1 ("SSLeay", BEGIN RSA PRIVATE KEY) format.
function Get-DerLength([int]$n) {
    if ($n -lt 128) { return , [byte[]]@($n) }
    if ($n -lt 256) { return , [byte[]]@(0x81, $n) }
    return , [byte[]]@(0x82, ($n -shr 8), ($n -band 255))
}
function Get-DerInteger([byte[]]$b) {
    $i = 0; while ($i -lt $b.Length - 1 -and $b[$i] -eq 0) { $i++ }
    $v = [byte[]]$b[$i..($b.Length - 1)]
    if ($v[0] -ge 0x80) { $v = [byte[]](@([byte]0) + $v) }
    return , [byte[]](@([byte]2) + (Get-DerLength $v.Length) + $v)
}
$p = $rsa.ExportParameters($true)
$body = New-Object System.Collections.Generic.List[byte]
foreach ($x in @([byte[]]@(0), $p.Modulus, $p.Exponent, $p.D, $p.P, $p.Q, $p.DP, $p.DQ, $p.InverseQ)) {
    $body.AddRange((Get-DerInteger $x))
}
$key = [byte[]](@([byte]0x30) + (Get-DerLength $body.Count) + $body.ToArray())

function ConvertTo-Pem($type, [byte[]]$der) {
    "-----BEGIN $type-----`r`n" + [Convert]::ToBase64String($der, 'InsertLineBreaks') + "`r`n-----END $type-----`r`n"
}
Set-Content "$dir\localhost.key" (ConvertTo-Pem 'RSA PRIVATE KEY' $key) -NoNewline -Encoding ascii
Set-Content "$dir\localhost.crt" (ConvertTo-Pem 'CERTIFICATE' $cert.RawData) -NoNewline -Encoding ascii
Set-Content "$dir\dryer-dev-root-ca.crt" (ConvertTo-Pem 'CERTIFICATE' $ca.RawData) -NoNewline -Encoding ascii

# Only Administrators and SYSTEM may read the folder (it holds the server private key).
icacls $dir /inheritance:r /grant:r "Administrators:(OI)(CI)F" "SYSTEM:(OI)(CI)F" | Out-Null
Get-ChildItem $dir | Select-Object Name, Length
"Server cert expires: $($cert.NotAfter)   Root CA expires: $($ca.NotAfter)"
