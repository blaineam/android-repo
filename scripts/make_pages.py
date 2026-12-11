#!/usr/bin/env python3
"""Generate static install pages (one per app + index) from an fdroidserver repo.
usage: make_pages.py <repo-work dir> <base url, e.g. http://localhost:8000> <out dir>
Reads repo/index-v2.json. No network. Palette is blue/slate only (no yellow/gold)."""
import json, sys, html, io, base64, hashlib, subprocess, pathlib, urllib.parse
import qrcode, qrcode.image.svg

work, base, out = pathlib.Path(sys.argv[1]), sys.argv[2].rstrip('/'), pathlib.Path(sys.argv[3])
idx = json.loads((work/'repo/index-v2.json').read_text())
out.mkdir(parents=True, exist_ok=True)

def repo_fingerprint():
    # fdroid prints the signing cert SHA-256 of the index; derive it from the jar's cert
    cert = subprocess.run(['keytool','-printcert','-jarfile',str(work/'repo/index-v1.jar')],
                          capture_output=True, text=True).stdout
    for l in cert.splitlines():
        if 'SHA256:' in l: return l.split('SHA256:')[1].strip().replace(':','')
    return ''
FP = repo_fingerprint()
REPO = f'{base}/repo'
fdroid_link = f'{REPO}?fingerprint={FP}'

def qr_svg(data):
    img = qrcode.make(data, image_factory=qrcode.image.svg.SvgPathImage, box_size=10, border=2)
    b = io.BytesIO(); img.save(b); return b.getvalue().decode().split('?>',1)[-1]

CSS = """body{font:16px/1.5 -apple-system,system-ui,sans-serif;margin:0;background:#f4f6fa;color:#1c2433}
main{max-width:640px;margin:0 auto;padding:24px}h1{margin:.2em 0}
.card{background:#fff;border-radius:16px;padding:20px;margin:16px 0;box-shadow:0 1px 4px #0001}
a.btn{display:block;text-align:center;background:#2563eb;color:#fff;border-radius:12px;padding:14px;font-weight:600;text-decoration:none}
a.sec{color:#2563eb}code{background:#eef1f7;padding:2px 6px;border-radius:6px;word-break:break-all}
.qr{width:200px;margin:auto}small{color:#5b6579}details{margin:8px 0}"""

def page(title, body): 
    return f'<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>{html.escape(title)}</title><style>{CSS}</style><main>{body}</main>'

apps = []
for pkg, p in idx['packages'].items():
    vs = sorted(p['versions'].values(), key=lambda v: v['manifest']['versionCode'], reverse=True)
    v = vs[0]; name = p['metadata'].get('name',{}).get('en-US', pkg)
    apk = f"{REPO}{v['file']['name']}"
    sha = v['file']['sha256']; size = v['file']['size']/1e6
    short = pkg.split('.')[-1] if not pkg.endswith('.direct') else pkg.split('.')[-2]
    page_url = f'{base}/{short}/'
    obt = 'obtainium://add/' + urllib.parse.quote(page_url.rstrip('/'), safe='')  # Obtainium: add by source URL
    body = f"""<h1>{html.escape(name)}</h1><small>Version {html.escape(v['manifest']['versionName'])} · {size:.0f} MB · Android {v['manifest']['usesSdk']['minSdkVersion']}+ (API)</small>
<div class=card><a class=btn href="{apk}">Download and install</a>
<p><small>Your phone will ask once to allow installs from your browser. That is normal for apps outside Google Play.</small></p></div>
<div class=card><b>Scan to open on your phone</b><div class=qr>{qr_svg(page_url)}</div></div>
<div class=card><b>Automatic updates (optional)</b>
<details><summary>Obtainium</summary><p><a class=sec href="{obt}">Add to Obtainium</a> (the app must be installed). Source URL: <code>{page_url}</code></p></details>
<details><summary>F-Droid client / Neo Store</summary><p>Add this repository: <code>{fdroid_link}</code></p><div class=qr>{qr_svg(fdroid_link)}</div></details></div>
<div class=card><b>Check the file</b><p><small>APK SHA-256:<br><code>{sha}</code><br>Signing key SHA-256:<br><code>{v['manifest']['signer']['sha256'][0]}</code></small></p></div>
<p><small>Package <code>{pkg}</code></small></p>"""
    d = out/short; d.mkdir(exist_ok=True); (d/'index.html').write_text(page(name, body))
    apps.append((short, name))
links = ''.join(f'<li><a class=sec href="{s}/">{html.escape(n)}</a></li>' for s,n in apps)
(out/'index.html').write_text(page('Apps', f'<h1>Apps</h1><div class=card><ul>{links}</ul></div><div class=card><small>Repository: <code>{fdroid_link}</code></small></div>'))
print('pages:', [s for s,_ in apps], 'repo fp', FP)
