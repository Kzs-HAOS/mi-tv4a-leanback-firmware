#!/usr/bin/env python3
"""Inspect gateway WiFi ACL / client list / wireless config after login."""
import requests, re
BASE='http://192.168.1.1'
s=requests.Session(); s.headers.update({'User-Agent':'Mozilla/5.0'})
s.get(BASE+'/cgi-bin/luci',timeout=8)
r=s.post(BASE+'/cgi-bin/luci',data={'username':'useradmin','psd':'<WIFI_PASSWORD>'},timeout=8,allow_redirects=True)
print('logged in, len',len(r.text),'login_page',('login_form' in r.text))

def get(path):
    try:
        x=s.get(BASE+path,timeout=10)
        return x.status_code,x.text
    except Exception as e:
        return None,repr(e)

# Try common LuCI/telecom pages
paths=[
 '/cgi-bin/luci/',
 '/cgi-bin/luci/admin/network/wireless',
 '/cgi-bin/luci/admin/status/wireless',
 '/cgi-bin/luci/admin/network/wireless/macfilter',
 '/cgi-bin/luci/admin/status/associated',
]
for p in paths:
    st,t=get(p)
    print(f'--- {p} status={st} len={len(t) if t else 0}')
    if t:
        # show MAC-ish and ACL keywords
        for kw in ['macfilter','MacFilter','blacklist','whitelist','10:d0:7a','ACL','filter','SSID','kzs1']:
            if kw.lower() in t.lower():
                print(f'   contains {kw}')
        print('   title:',re.findall(r'<title>([^<]+)',t)[:1])
# Dump main page links
st,t=get('/cgi-bin/luci/')
links=re.findall(r'href=["\']([^"\']+)',t)
print('LINKS:',[l for l in links if 'luci' in l][:40])
