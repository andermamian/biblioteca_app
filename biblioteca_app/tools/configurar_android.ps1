# Agrega al AndroidManifest.xml los permisos que necesita la Fase 4.
# Uso (desde la carpeta del proyecto):  powershell -ExecutionPolicy Bypass -File tools\configurar_android.ps1
$ruta = "android\app\src\main\AndroidManifest.xml"
if (-not (Test-Path $ruta)) { Write-Host "No se encontro $ruta. Ejecuta el script desde la carpeta del proyecto."; exit 1 }

$texto = Get-Content $ruta -Raw -Encoding UTF8
$permisos = @(
  '<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>',
  '<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>',
  '<uses-permission android:name="android.permission.CAMERA"/>'
)
$nuevos = @()
foreach ($p in $permisos) {
  $nombre = [regex]::Match($p, 'android:name="([^"]+)"').Groups[1].Value
  if ($texto -notmatch [regex]::Escape($nombre)) { $nuevos += "    $p" }
}
if ($nuevos.Count -eq 0) { Write-Host "El manifiesto ya tiene los permisos."; exit 0 }

$bloque = ($nuevos -join "`r`n") + "`r`n`r`n    <application"
$texto = $texto -replace '(?m)^\s*<application', $bloque
[System.IO.File]::WriteAllText((Resolve-Path $ruta), $texto, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Permisos agregados: $($nuevos.Count)"
