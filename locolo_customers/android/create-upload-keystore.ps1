# Creates android/app/upload-keystore.jks + android/key.properties for Play Store release signing.
# Run from repo:  powershell -ExecutionPolicy Bypass -File "android\create-upload-keystore.ps1"

$ErrorActionPreference = "Stop"
$androidDir = $PSScriptRoot
$keystorePath = Join-Path $androidDir "app\upload-keystore.jks"
$propsPath = Join-Path $androidDir "key.properties"

if (Test-Path $keystorePath) {
    Write-Host "Keystore already exists: $keystorePath"
    Write-Host "Delete it first if you want to regenerate (Play Store updates need the SAME key)."
    exit 1
}

$storePass = Read-Host "Enter store password (min 6 chars, save this forever)"
$keyPass = Read-Host "Enter key password (or same as store password)"
if ([string]::IsNullOrWhiteSpace($keyPass)) { $keyPass = $storePass }
if ($storePass.Length -lt 6) { throw "Store password must be at least 6 characters" }

Write-Host "Generating upload keystore..."
keytool -genkey -v `
  -keystore $keystorePath `
  -storetype JKS `
  -keyalg RSA `
  -keysize 2048 `
  -validity 10000 `
  -alias upload `
  -storepass $storePass `
  -keypass $keyPass `
  -dname "CN=Lane Cart, OU=Mobile, O=Lane Cart, L=Lucknow, ST=Uttar Pradesh, C=IN"

@"
storePassword=$storePass
keyPassword=$keyPass
keyAlias=upload
storeFile=app/upload-keystore.jks
"@ | Set-Content -Path $propsPath -Encoding ASCII

Write-Host ""
Write-Host "Done."
Write-Host "  Keystore: $keystorePath"
Write-Host "  Config:   $propsPath"
Write-Host "Backup both files + passwords somewhere safe (not in git)."
Write-Host "Build: flutter build appbundle"
