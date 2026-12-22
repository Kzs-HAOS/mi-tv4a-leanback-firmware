#!/usr/bin/env python3
"""多线程分块下载器，用于加速 GitHub release。"""
import requests, sys, threading, os

URL = sys.argv[1] if len(sys.argv) > 1 else ''
OUT = sys.argv[2] if len(sys.argv) > 2 else 'out.bin'
N = int(sys.argv[3]) if len(sys.argv) > 3 else 16

H = {'User-Agent': 'Mozilla/5.0'}
r = requests.head(URL, allow_redirects=True, timeout=30, headers=H)
REAL = r.url
SIZE = int(r.headers['Content-Length'])
print(f'[dl] size={SIZE} threads={N} url={REAL[:80]}...', flush=True)

chunk = SIZE // N
parts = []
for i in range(N):
    start = i * chunk
    end = (SIZE - 1) if i == N - 1 else (start + chunk - 1)
    parts.append((i, start, end))

buf = [None] * N
done = [0] * N
lock = threading.Lock()

def fetch(i, start, end):
    for attempt in range(10):
        try:
            hdr = dict(H); hdr['Range'] = f'bytes={start}-{end}'
            rr = requests.get(REAL, headers=hdr, timeout=60)
            if rr.status_code in (200, 206) and len(rr.content) == end - start + 1:
                buf[i] = rr.content
                with lock:
                    done[i] = 1
                    print(f'[dl] part {i}/{N} OK ({len(rr.content)}B) total_done={sum(done)}', flush=True)
                return
        except Exception as e:
            print(f'[dl] part {i} attempt {attempt} err {e}', flush=True)

ts = [threading.Thread(target=fetch, args=p) for p in parts]
for t in ts: t.start()
for t in ts: t.join()

if any(x is None for x in buf):
    print('[dl] FAILED: some parts missing', [i for i,x in enumerate(buf) if x is None], flush=True)
    sys.exit(1)

with open(OUT, 'wb') as f:
    for i in range(N):
        f.write(buf[i])
print(f'[dl] WROTE {OUT} size={os.path.getsize(OUT)}', flush=True)
