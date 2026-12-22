#!/usr/bin/env python3
"""Probe China Telecom gateway LuCI auth + client/ACL status. Read-only."""
import requests, re, sys
s=requests.Session()
s.headers.update({'User-Agent':'Mozilla/5.0'})
BASE='http://192.168.1.1'

# get login page
r=s.get(BASE+'/cgi-bin/luci',timeout=8)
print('LOGIN PAGE status',r.status_code,'len',len(r.text))
# Look for password field / token / crypto
for kw in ['password','token','crypt','sha256','md5','username','login']:
    hits=[l.strip()[:180] for l in r.text.splitlines() if kw.lower() in l.lower()]
    if hits:
        print(f'-- {kw} --')
        for h in hits[:6]: print('  ',h)
print('FORMS:',re.findall(r'<form[^>]*>',r.text)[:5])
print('SCRIPTS:',re.findall(r'src=["\']([^"\']+)',r.text)[:10])
