$ErrorActionPreference = "Stop"
$p = "lib/services/api_client.dart"
$t = [IO.File]::ReadAllText($p)
if ($t -match "clearSession") { Write-Host "SKIP: already present"; exit 0 }

$m = [regex]::Match($t, "(?m)^[ \t]*static\s+Future<String\?>\s+getToken\s*\(")
if (-not $m.Success) { Write-Host "ANCHOR2 NOT FOUND"; exit 1 }

$block = "  static Future<void> clearSession() async {`n    token = null;`n    await _storage.delete(key: 'access_token');`n    await _storage.delete(key: 'auth_token');`n    await _storage.delete(key: 'refresh_token');`n  }`n`n"
$t = $t.Insert($m.Index, $block)
[IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "OK: clearSession added"
