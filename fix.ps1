$ErrorActionPreference = "Stop"
$enc = New-Object System.Text.UTF8Encoding($false)

function Patch([string]$path, [string]$old, [string]$new) {
  $t = [IO.File]::ReadAllText($path)
  $t = $t.Replace("`r`n", "`n")
  if (-not $t.Contains($old)) { Write-Host "SKIP: $path"; return }
  $t = $t.Replace($old, $new)
  [IO.File]::WriteAllText($path, $t, $enc)
  Write-Host "OK: $path"
}

# 1) ApiClientInstance -> ApiClient in every dart file
Get-ChildItem -Path lib -Recurse -Filter *.dart | ForEach-Object {
  $t = [IO.File]::ReadAllText($_.FullName)
  if ($t.Contains("ApiClientInstance")) {
    $t = $t.Replace("ApiClientInstance", "ApiClient")
    [IO.File]::WriteAllText($_.FullName, $t, $enc)
    Write-Host "OK(instance):" $_.FullName
  }
}

# 2) corrupted Persian class name in home_screen.dart
$hs = "lib/screens/home_screen.dart"
$t = [IO.File]::ReadAllText($hs)
$t = [regex]::Replace($t, "const [\u0600-\u06FF\u200c]+Screen\(\)", "const MediaScreen()")
[IO.File]::WriteAllText($hs, $t, $enc)
Write-Host "OK: home_screen identifier"

# 3) drop unsupported bannerSlot argument
$ps = "lib/screens/profile_screen.dart"
$t = [IO.File]::ReadAllText($ps)
$t = [regex]::Replace($t, "(?m)^\s*bannerSlot: 'rectangle_1',\n?", "")
[IO.File]::WriteAllText($ps, $t, $enc)
Write-Host "OK: profile_screen bannerSlot"

# 4) api_client.dart: uploadMultipart accepts files map
$api = "lib/services/api_client.dart"
Patch $api @'
    File? file,
    String fileFieldKey = 'file',
  }) async {
'@ @'
    File? file,
    String fileFieldKey = 'file',
    Map<String, String>? files,
  }) async {
'@

Patch $api @'
    if (file != null && await file.exists()) {
      req.files
          .add(await http.MultipartFile.fromPath(fileFieldKey, file.path));
    }
'@ @'
    if (file != null && await file.exists()) {
      req.files
          .add(await http.MultipartFile.fromPath(fileFieldKey, file.path));
    }
    if (files != null) {
      for (final MapEntry<String, String> e in files.entries) {
        final File f = File(e.value);
        if (await f.exists()) {
          req.files.add(await http.MultipartFile.fromPath(e.key, f.path));
        }
      }
    }
'@

# 5) api_client.dart: submitSubscriptionRequest optional fields
Patch $api @'
    required String schoolName,
    required String kind,
  }) async {
'@ @'
    required String schoolName,
    required String kind,
    String? description,
    String? scope,
    String? province,
    String? city,
    String? address,
    String? phone,
    String? email,
    String? notes,
    Map<String, dynamic>? extra,
  }) async {
'@

Patch $api @'
          'school_name': schoolName,
          'kind': kind,
        },
'@ @'
          'school_name': schoolName,
          'kind': kind,
          if (description != null) 'description': description,
          if (scope != null) 'scope': scope,
          if (province != null) 'province': province,
          if (city != null) 'city': city,
          if (address != null) 'address': address,
          if (phone != null) 'phone': phone,
          if (email != null) 'email': email,
          if (notes != null) 'notes': notes,
          if (extra != null) ...extra,
        },
'@

# 6) api_client.dart: add schoolSkin
Patch $api @'
  static Future<bool> submitSubscriptionRequest({
'@ @'
  static Future<dynamic> schoolSkin(String schoolCode) async {
    try {
      return await get('/api/v1/tenants/schools/$schoolCode/skin/', auth: false);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> submitSubscriptionRequest({
'@

Write-Host "DONE"
