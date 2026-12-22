$ErrorActionPreference = 'Stop'
$path = '\\.\F:'
$fs = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Write, [System.IO.FileShare]::ReadWrite)

function WriteImage($fs, $lba, $src, $label) {
  $data = [System.IO.File]::ReadAllBytes($src)
  $fs.Seek([int64]$lba * 512, [System.IO.SeekOrigin]::Begin) | Out-Null
  $fs.Write($data, 0, $data.Length)
  $fs.Flush()
  "WROTE $label : $($data.Length) bytes @ LBA 0x$('{0:X}' -f $lba)"
}

WriteImage $fs 0x11F000 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07\images\boot.img' 'boot'
WriteImage $fs 0x12D000 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07\images\system.img' 'system'

$fs.Close()
"WRITE_BACK_DONE"
