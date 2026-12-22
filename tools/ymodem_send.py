#!/usr/bin/env python3
"""Send a file to Amlogic U-Boot loady (Ymodem-CRC) over COM15."""
import sys, os, time, serial

PORT = 'COM15'
BAUD = 115200
BLOCK_1K = 1024
SECTOR = 0x200000          # 2 MiB boundary: 0x1080000 -> 0x1280000
STX, SOH, EOT, ACK, NAK, CAN, SUB, CRCREQ = 0x02, 0x01, 0x04, 0x06, 0x15, 0x18, 0x1A, ord('C')


def crc16_xmodem(data):
    crc = 0
    for b in data:
        crc ^= b << 8
        for _ in range(8):
            crc = ((crc << 1) ^ 0x1021) & 0xFFFF if crc & 0x8000 else (crc << 1) & 0xFFFF
    return crc & 0xFFFF


def build_packet(seq, payload, one_k):
    if one_k:
        assert len(payload) == BLOCK_1K
        head = bytes([STX, seq & 0xFF, (~seq) & 0xFF])
    else:
        payload = payload + bytes([SUB]) * (128 - len(payload))
        head = bytes([SOH, seq & 0xFF, (~seq) & 0xFF])
    crc = crc16_xmodem(payload)
    return head + payload + bytes([(crc >> 8) & 0xFF, crc & 0xFF])


def main():
    path = sys.argv[1]
    data = open(path, 'rb').read()
    size = len(data)
    name = os.path.basename(path).encode()
    print(f'FILE {path} size={size}', flush=True)

    ser = serial.Serial(PORT, BAUD, timeout=0.25, write_timeout=30)
    ser.reset_input_buffer()

    if '--no-cmd' in sys.argv:
        print('SKIP loady command (receiver already waiting)', flush=True)
    else:
        # Wake U-Boot and issue loady
        ser.write(b'\r')
        time.sleep(0.3)
        ser.reset_input_buffer()
        cmd = f'loady {SECTOR:#x}\r'.encode()
        for ch in cmd:
            ser.write(bytes([ch]))
            time.sleep(0.008)
        print(f'ISSUED: loady {SECTOR:#x}', flush=True)

    def read_byte(timeout=60, allow_c=False):
        """Read one control byte. After the initial handshake, ignore stray 'C'."""
        end = time.time() + timeout
        buf = b''
        while time.time() < end:
            d = ser.read(4096)
            if d:
                buf += d
                if allow_c and CRCREQ in buf:
                    return CRCREQ
                if ACK in buf:
                    return ACK
                if NAK in buf:
                    return NAK
                if CAN in buf:
                    return CAN
            time.sleep(0.02)
        return None

    # Wait for receiver 'C'
    r = read_byte(60, allow_c=True)
    if r not in (CRCREQ, NAK):
        print(f'NO_C: got {r!r}', flush=True)
        ser.close()
        sys.exit(2)
    print(f'GOT {r!r}, starting Ymodem', flush=True)
    # Clear any additional CRC-request bytes buffered by the receiver.
    ser.reset_input_buffer()

    # Block 0: filename + size + mtime
    hdr = name + b'\0' + str(size).encode() + b'\0'
    if not ser.write(build_packet(0, hdr, False)):
        pass
    r = read_byte(30)
    if r != ACK:
        print(f'HEADER ACK FAIL: {r!r}', flush=True)
        ser.close()
        sys.exit(3)
    print('HEADER ACK', flush=True)

    # Send 1 KiB blocks
    total = (size + BLOCK_1K - 1) // BLOCK_1K
    # pad final block to 1024
    padded = data + b'\0' * (total * BLOCK_1K - size)
    sent = 0
    t0 = time.time()
    for i in range(total):
        seq = (i + 1) & 0xFF
        pkt = build_packet(seq, padded[i * BLOCK_1K:(i + 1) * BLOCK_1K], True)
        r = None
        for attempt in range(5):
            if attempt:
                ser.reset_input_buffer()
            ser.write(pkt)
            r = read_byte(5)
            if r == ACK:
                break
            print(f'BLOCK {i + 1}/{total} retry {attempt + 1}: {r!r}', flush=True)
        if r != ACK:
            print(f'BLOCK {i + 1}/{total} ACK FAIL: {r!r}', flush=True)
            ser.close()
            sys.exit(4)
        time.sleep(0.12)
        sent += 1
        if sent % 100 == 0 or sent == total:
            el = time.time() - t0
            print(f'BLOCK {sent}/{total} elapsed={el:.0f}s rate={sent*BLOCK_1K/max(el,1)/1024:.0f}KiB/s', flush=True)

    # End of file (two EOT, each ACKed)
    for _ in range(2):
        ser.write(bytes([EOT]))
        r = read_byte(30)
        if r != ACK:
            print(f'EOT ACK FAIL: {r!r}', flush=True)
            ser.close()
            sys.exit(5)
    print(f'DONE in {time.time()-t0:.0f}s', flush=True)
    ser.close()


if __name__ == '__main__':
    main()
