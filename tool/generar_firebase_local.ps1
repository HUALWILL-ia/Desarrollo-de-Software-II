# Genera firebase.local.json a partir del google-services.json descargado de
# la consola de Firebase. Así nadie copia claves a mano ni las pega en un chat.
#
# Uso (desde la raíz del proyecto):
#   powershell -ExecutionPolicy Bypass -File tool\generar_firebase_local.ps1 "$env:USERPROFILE\Downloads\google-services.json"
#
# firebase.local.json está en .gitignore. Compártelo con el equipo por un canal
# privado; nunca lo subas al repositorio.
param(
  [Parameter(Mandatory = $true)][string]$GoogleServices,
  [string]$Package = 'pe.edu.unsaac.llankay'
)
$ErrorActionPreference = 'Stop'
$json = Get-Content -Raw -Encoding UTF8 $GoogleServices | ConvertFrom-Json
$client = $json.client | Where-Object {
  $_.client_info.android_client_info.package_name -eq $Package
} | Select-Object -First 1
if (-not $client) {
  throw "google-services.json no tiene una app Android con el paquete $Package."
}
$bucket = $json.project_info.storage_bucket
$config = [ordered]@{
  FIREBASE_ENABLED        = $true
  FIREBASE_API_KEY        = $client.api_key[0].current_key
  FIREBASE_APP_ID         = $client.client_info.mobilesdk_app_id
  FIREBASE_SENDER_ID      = $json.project_info.project_number
  FIREBASE_PROJECT_ID     = $json.project_info.project_id
  FIREBASE_STORAGE_BUCKET = $(if ($bucket) { $bucket } else { '' })
}
$out = Join-Path (Get-Location) 'firebase.local.json'
[IO.File]::WriteAllText($out, ($config | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
Write-Host "Creado $out para el proyecto $($config.FIREBASE_PROJECT_ID)."
Write-Host 'Ejecuta: flutter run --dart-define-from-file=firebase.local.json'
