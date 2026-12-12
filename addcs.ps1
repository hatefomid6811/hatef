$ErrorActionPreference = "Stop"
$p = "lib/services/api_client.dart"
$t = [IO.File]::ReadAllText($p)
if ($t -match "clearSession") { Write-Host "SKIP: already present" }
else {
  $anchor = "  static Future<Map<String, String>> headers("
  if (-not $t.Contains($anchor)) { Write-Host "ANCHOR NOT FOUND"; exit 1 }
  $block = "  static Future<void> clearSession() async {`n    token = null;`n    await _storage.delete(key: 'access_token');`n    await _storage.delete(key: 'auth_token');`n    await _storage.delete(key: 'refresh_token');`n  }`n`n"
  $t = $t.Replace($anchor, $block + $anchor)
  [IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding($false)))
  Write-Host "OK: clearSession added"
}
