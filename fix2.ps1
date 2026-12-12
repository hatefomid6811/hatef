$ErrorActionPreference = "Stop"
$enc = New-Object System.Text.UTF8Encoding($false)
function ReadT($p) { ([IO.File]::ReadAllText($p)) -replace "`r`n", "`n" }
function WriteT($p, $t) { [IO.File]::WriteAllText($p, $t, $enc) }

# 1) ApiClientInstance -> ApiClient
Get-ChildItem -Path lib -Recurse -Filter *.dart | ForEach-Object {
  $t = ReadT $_.FullName
  if ($t.Contains("ApiClientInstance")) {
    WriteT $_.FullName ($t.Replace("ApiClientInstance", "ApiClient"))
    Write-Host "OK instance:" $_.Name
  }
}

# 2) Persian identifiers that got corrupted (e.g. const رسانهScreen())
Get-ChildItem -Path lib -Recurse -Filter *.dart | ForEach-Object {
  $t = ReadT $_.FullName
  $n = [regex]::Replace($t, "const [\u0600-\u06FF\u200c]+Screen\(\)", "const MediaScreen()")
  if ($n -ne $t) { WriteT $_.FullName $n; Write-Host "OK persian-id:" $_.Name }
}

# 3) profile_screen: bannerSlot -> bottomBannerSlot
$ps = "lib/screens/profile_screen.dart"
if (Test-Path $ps) {
  $t = ReadT $ps
  if ($t -match "(?m)^\s*bannerSlot:") {
    WriteT $ps ($t -replace "(?m)^(\s*)bannerSlot:", "`$1bottomBannerSlot:")
    Write-Host "OK bannerSlot"
  } else { Write-Host "SKIP bannerSlot (already ok)" }
}

# 4) api_client.dart
$api = "lib/services/api_client.dart"
$t = ReadT $api

if ($t -notmatch "Map<String, dynamic>\? files") {
  $t = $t -replace "(?m)^(\s*)String fileFieldKey = 'file',\n", "`$1String fileFieldKey = 'file',`n`$1Map<String, dynamic>? files,`n"
  $anchor = "    final http.StreamedResponse streamed = await req.send();"
  if ($t.Contains($anchor) -and $t -notmatch "files != null") {
    $block = "    if (files != null) {`n      for (final MapEntry<String, dynamic> e in files.entries) {`n        final File f = e.value is File ? e.value as File : File(e.value.toString());`n        if (await f.exists()) {`n          req.files.add(await http.MultipartFile.fromPath(e.key, f.path));`n        }`n      }`n    }`n"
    $t = $t.Replace($anchor, $block + $anchor)
  }
  Write-Host "OK uploadMultipart.files"
} else { Write-Host "SKIP uploadMultipart.files (already ok)" }

if ($t -notmatch "String\? description") {
  $t = $t -replace "(?m)^(\s*)required String kind,\n", "`$1required String kind,`n`$1String? description,`n`$1String? scope,`n`$1String? province,`n`$1String? city,`n`$1String? address,`n`$1String? phone,`n`$1String? email,`n`$1String? notes,`n`$1Map<String, dynamic>? extra,`n"
  $t = $t -replace "(?m)^(\s*)'kind': kind,\n", "`$1'kind': kind,`n`$1if (description != null) 'description': description,`n`$1if (scope != null) 'scope': scope,`n`$1if (province != null) 'province': province,`n`$1if (city != null) 'city': city,`n`$1if (address != null) 'address': address,`n`$1if (phone != null) 'phone': phone,`n`$1if (email != null) 'email': email,`n`$1if (notes != null) 'notes': notes,`n`$1if (extra != null) ...extra,`n"
  Write-Host "OK submitSubscriptionRequest extras"
} else { Write-Host "SKIP submitSubscriptionRequest (already ok)" }

if ($t -notmatch "schoolSkin") {
  $block2 = "  static Future<dynamic> schoolSkin(String schoolCode) async {`n    try {`n      return await get('/api/v1/tenants/schools/`$schoolCode/skin/', auth: false);`n    } catch (_) {`n      return null;`n    }`n  }`n`n"
  $t = $t.Replace("  static Future<bool> submitSubscriptionRequest({", $block2 + "  static Future<bool> submitSubscriptionRequest({")
  Write-Host "OK schoolSkin"
} else { Write-Host "SKIP schoolSkin (already ok)" }

WriteT $api $t
Write-Host "DONE"
