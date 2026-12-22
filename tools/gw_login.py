#!/usr/bin/env python3
"""Try to log into the China Telecom gateway LuCI with provided credentials."""
import requests, sys
BASE='http://192.168.1.1'
s=requests.Session(); s.headers.update({'User-Agent':'Mozilla/5.0'})
# get initial cookie
s.get(BASE+'/cgi-bin/luci',timeout=8)
cands=['<WIFI_PASSWORD>','<GATEWAY_PASSWORD>','telecomadmin','admin','<WIFI_PASSWORD><GATEWAY_PASSWORD>']
for pwd in cands:
    try:
        r=s.post(BASE+'/cgi-bin/luci',data={'username':'useradmin','psd':pwd},
                 timeout=8,allow_redirects=True)
        # If login ok, page won't be the login form
        is_login = 'login_form' in r.text
        print(f'pwd={pwd!r:20} status={r.status_code} len={len(r.text)} login_page={is_login} url={r.url}')
        if not is_login and len(r.text)>2000:
            print('  >>> POSSIBLE SUCCESS. cookies:',s.cookies.get_dict())
            open('gw_session.txt','w').write('\n'.join(f'{k}={v}' for k,v in s.cookies.get_dict().items()))
            break
    except Exception as e:
        print(f'pwd={pwd!r} ERR {e!r}')
