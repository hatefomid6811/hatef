# -*- coding: utf-8 -*-
import io, os, re, sys

P = os.path.join('lib', 'services', 'api_client.dart')
if not os.path.exists(P):
    print('MISSING', P); sys.exit(1)

src = io.open(P, encoding='utf-8').read()
orig = src

has_static_post = bool(re.search(r'static\s+Future<dynamic>\s+post\s*\(', src))
call = 'post(' if has_static_post else 'ApiClient.instance.post('

# --- locate method block ---
m = re.search(r'\n([ \t]*)(static\s+)?Future<bool>\s+submitSubscriptionRequest\s*\(', src)
if not m:
    print('METHOD NOT FOUND'); sys.exit(2)

indent = m.group(1)
start = m.start() + 1

# find end of parameter list, then the body brace
k = m.end()
pdepth = 1
while k < len(src):
    if src[k] == '(':
        pdepth += 1
    elif src[k] == ')':
        pdepth -= 1
        if pdepth == 0:
            break
    k += 1
i = src.index('{', k)
depth = 0
j = i
while j < len(src):
    c = src[j]
    if c == '{':
        depth += 1
    elif c == '}':
        depth -= 1
        if depth == 0:
            break
    j += 1
end = j + 1

new = (
    indent + 'static Future<bool> submitSubscriptionRequest({\n'
    + indent + '    required String applicantName,\n'
    + indent + '    required String nationalId,\n'
    + indent + '    String? mobile,\n'
    + indent + '    String? phone,\n'
    + indent + '    required String schoolName,\n'
    + indent + '    required String kind,\n'
    + indent + '  }) async {\n'
    + indent + '    final String _m = (mobile ?? phone ?? "").trim();\n'
    + indent + '    final result = await ' + call + '\n'
    + indent + '      "/api/v1/subscription-requests/",\n'
    + indent + '      {\n'
    + indent + '        "applicant_name": applicantName,\n'
    + indent + '        "national_id": nationalId,\n'
    + indent + '        "mobile": _m,\n'
    + indent + '        "school_name": schoolName,\n'
    + indent + '        "kind": kind,\n'
    + indent + '      },\n'
    + indent + '      auth: false,\n'
    + indent + '    );\n'
    + indent + '    if (result is Map && result.containsKey("error")) return false;\n'
    + indent + '    return true;\n'
    + indent + '  }'
)

src = src[:start] + new + src[end:]

if src != orig:
    io.open(P, 'w', encoding='utf-8', newline='\n').write(src)
    print('PATCHED', P)
else:
    print('NO CHANGE', P)

txt = io.open(P, encoding='utf-8').read()
print('CHECK static:', 'static Future<bool> submitSubscriptionRequest' in txt)
print('CHECK mobile param:', 'String? mobile,' in txt)
print('CHECK phone param:', 'String? phone,' in txt)
print('CHECK endpoint:', '/api/v1/subscription-requests/' in txt)
print('CHECK post call:', call)
print('LINES', len(txt.splitlines()))
print('DONE')
