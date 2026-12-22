$ErrorActionPreference = 'Continue'
$path = '\\.\F:'
$fs = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)

function ReadAt($fs, $lba, $len) {
  $buf = New-Object byte[] $len
  $fs.Seek([int64]$lba * 512, [System.IO.SeekOrigin]::Begin) | Out-Null
  $n = $fs.Read($buf, 0, $len)
  return ,$buf
}

# boot partition at LBA 0x11F000: boot.img magic 'ANDROID!' at offset 0
$b = ReadAt $fs 0x11F000 64
"BOOT@0x11F000: [$([System.Text.Encoding]::ASCII.GetString($b[0..15]))] hex=$([BitConverter]::ToString($b[0..15]))"

# system partition at LBA 0x12D000: ext4 superblock magic 53EF at +0x438
$s = ReadAt $fs 0x12D000 0x440
"SYSTEM@0x12D000+0x438: hex=$([BitConverter]::ToString($s[0x438..0x439]))"

# MBR at LBA 0
$m = ReadAt $fs 0 512
"MBR sig @0x1FE: hex=$([BitConverter]::ToString($m[0x1FE..0x1FF]))"

# try F: volume offset 0 with different assumption: maybe volume starts at some LBA
# scan first 8 bytes at several candidate offsets
foreach ($lba in @(0, 0x1000, 0x100000, 0x11F000, 0x12D000)) {
  $x = ReadAt $fs $lba 8
  "LBA 0x$('{0:X}' -f $lba): $($x -join ',')"
}

$fs.Close()
