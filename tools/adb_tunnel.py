#!/usr/bin/env python3
"""本地端口转发：127.0.0.1:15555 -> OpenWrt(SSH) -> 电视 10.0.0.171:5555
绕开电脑到电视的坏 ARP 缓存。ADB 连 127.0.0.1:15555。
"""
import socket, threading, paramiko, sys

GW = '10.0.0.1'
GW_USER = 'root'
GW_PASS = '<GATEWAY_PASSWORD>'
TV = '10.0.0.171'
TV_PORT = 5555
LOCAL_PORT = 15555

def handle(conn, client_addr):
    try:
        c = paramiko.SSHClient()
        c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
        c.connect(GW, username=GW_USER, password=GW_PASS, timeout=10,
                  allow_agent=False, look_for_keys=False)
        # 通过 OpenWrt 的 nc 连电视端口，走 exec 通道
        chan = c.get_transport().open_session()
        chan.exec_command(f'nc {TV} {TV_PORT}')
        print(f'[tunnel] {client_addr} -> connected', flush=True)
        def pump(src, dst, tag):
            try:
                while True:
                    data = src.recv(65536) if isinstance(src, socket.socket) else src.recv(65536)
                    if not data:
                        break
                    dst.sendall(data)
            except Exception:
                pass
            try:
                if isinstance(dst, socket.socket):
                    dst.shutdown(socket.SHUT_WR)
                else:
                    dst.close()
            except Exception:
                pass
        t1 = threading.Thread(target=pump, args=(conn, chan, 'c2s'), daemon=True)
        t2 = threading.Thread(target=pump, args=(chan, conn, 's2c'), daemon=True)
        t1.start(); t2.start()
        t1.join(); t2.join()
    except Exception as e:
        print(f'[tunnel] error: {e}', flush=True)
    finally:
        try: conn.close()
        except Exception: pass

def main():
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(('127.0.0.1', LOCAL_PORT))
    srv.listen(5)
    print(f'[tunnel] listening 127.0.0.1:{LOCAL_PORT} -> {TV}:{TV_PORT} via {GW}', flush=True)
    while True:
        conn, addr = srv.accept()
        threading.Thread(target=handle, args=(conn, addr), daemon=True).start()

if __name__ == '__main__':
    main()
