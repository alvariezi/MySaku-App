$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Flutter SDK belum ada di PATH. Jalankan flutter doctor setelah instalasi.' }
# Generate Android configuration using installed SDK in a temporary folder, never overwrite application source.
if (-not (Test-Path 'android/app')) {
  $temp = Join-Path ([System.IO.Path]::GetTempPath()) ('fintrack_' + [guid]::NewGuid().ToString('N'))
  try {
    flutter create --platforms=android --org com.example --project-name fintrack --no-pub $temp
    if ($LASTEXITCODE -ne 0) { throw 'flutter create gagal.' }
    Copy-Item (Join-Path $temp 'android') -Destination . -Recurse
    foreach ($name in @('.metadata', '.gitignore')) { $src = Join-Path $temp $name; if (Test-Path $src) { Copy-Item $src -Destination . } }
  } finally { if (Test-Path $temp) { Remove-Item $temp -Recurse -Force } }
}
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get gagal.' }
Write-Host 'Setup selesai. Jalankan flutter analyze, flutter test, dan flutter run.'
