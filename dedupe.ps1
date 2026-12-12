$ErrorActionPreference = "Stop"
$path = "lib/services/api_client.dart"
$lines = [IO.File]::ReadAllLines($path)
Copy-Item $path "$path.bak" -Force

$classCount = ($lines | Where-Object { $_ -match '^class\s' }).Count
Write-Host "class declarations: $classCount"

$sig = '^  (?:static\s+)?[A-Za-z_][\w<>,\[\]\?\s]*?\s([A-Za-z_]\w*)\s*\('
$seen = @{}
$remove = New-Object System.Collections.Generic.HashSet[int]

for ($i = 0; $i -lt $lines.Count; $i++) {
  $m = [regex]::Match($lines[$i], $sig)
  if (-not $m.Success) { continue }
  $name = $m.Groups[1].Value
  if ($seen.ContainsKey($name)) {
    $depth = 0; $j = $i; $end = -1
    while ($j -lt $lines.Count) {
      $l = $lines[$j]
      $depth += ([regex]::Matches($l, '\{')).Count - ([regex]::Matches($l, '\}')).Count
      if ($depth -le 0 -and ($l.Trim() -eq '}' -or $l.TrimEnd().EndsWith(';'))) { $end = $j; break }
      $j++
    }
    if ($end -lt 0) { Write-Host "WARN no end for $name at line $($i+1)"; continue }
    for ($k = $i; $k -le $end; $k++) { [void]$remove.Add($k) }
    if ($end + 1 -lt $lines.Count -and $lines[$end + 1].Trim() -eq '') { [void]$remove.Add($end + 1) }
    Write-Host "DUP removed: $name  (lines $($i+1)-$($end+1))"
  } else { $seen[$name] = $i }
}

$out = for ($i = 0; $i -lt $lines.Count; $i++) { if (-not $remove.Contains($i)) { $lines[$i] } }
[IO.File]::WriteAllText($path, (($out -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "DONE"
