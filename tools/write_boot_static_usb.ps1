$ErrorActionPreference = 'Stop'
$path = '\\.\F:'
$img = 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07\images\boot.img.tcp'
$lba = 0x11F000
$off = [int64]$lba * 512

$data = [System.IO.File]::ReadAllBytes($img)
"IMG size: $($data.Length) bytes = $([math]::Round($data.Length/1MB,2)) MB"
"IMG blocks(512): $($data.Length/512) = 0x$('{0:X}' -f ($data.Length/512))"

# sanity check magic
$magic = [System.Text.Encoding]::ASCII.GetString($data, 0, 8)
"IMG magic: '$magic'"
if ($magic -ne 'ANDROID!') { throw "bad image magic" }

# write with Write handle
$w = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Write, [System.IO.FileShare]::ReadWrite)
$w.Seek($off, [System.IO.SeekOrigin]::Begin) | Out-Null
$w.Write($data, 0, $data.Length)
$w.Flush()
$w.Close()
"WROTE boot.img.tcp @ LBA 0x$('{0:X}' -f $lba)"

# read back header + kernel_size word to verify
$r = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
$r.Seek($off, [System.IO.SeekOrigin]::Begin) | Out-Null
$head = New-Object byte[] 64
[void]$r.Read($head, 0, 64)
$r.Close()
$rbMagic = [System.Text.Encoding]::ASCII.GetString($head, 0, 8)
$ks = [BitConverter]::ToUInt32($head, 8)
$rs = [BitConverter]::ToUInt32($head, 16)
"READBACK magic: '$rbMagic'  kernel_size=0x$('{0:X}' -f $ks)  ramdisk_size=0x$('{0:X}' -f $rs)"
"MAGIC_OK=$($rbMagic -eq 'ANDROID!')  KERNEL_OK=$($ks -eq 0x6B32B7)  RAMDISK_OK=$($rs -eq 0x1CE6ED)"
