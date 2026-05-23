# Fix-PhotoDates.ps1
# Sets CreationTime and LastWriteTime from filename patterns.
# Patterns supported (anchored at start of filename):
#   yyyyMMdd_HHmmss          e.g. 20250321_150347.heic
#   yyyy-MM-dd-HHmmssfff     e.g. 2025-03-22-170908178.mp4
# Anything after the timestamp (e.g. "_resized", " (1)") is ignored.

param(
    [string]$TargetPath = "D:\DCIM\Camera",   # <-- set this to the SD card folder
    [bool]  $Recurse    = $true
)

# Two regexes. Both anchored with ^ so we only match the LEAD of the filename.
$rxCompact = '^(?<y>\d{4})(?<mo>\d{2})(?<d>\d{2})_(?<h>\d{2})(?<mi>\d{2})(?<s>\d{2})'
$rxDashed  = '^(?<y>\d{4})-(?<mo>\d{2})-(?<d>\d{2})-(?<h>\d{2})(?<mi>\d{2})(?<s>\d{2})(?<ms>\d{3})?'

$files = Get-ChildItem -LiteralPath $TargetPath -File -Recurse:$Recurse

$matched   = 0
$skipped   = 0
$failed    = 0

foreach ($f in $files) {
    $name = $f.Name
    $m = [regex]::Match($name, $rxCompact)
    if (-not $m.Success) {
        $m = [regex]::Match($name, $rxDashed)
    }

    if (-not $m.Success) {
        Write-Host "SKIP   $name" -ForegroundColor DarkGray
        $skipped++
        continue
    }

    try {
        $dt = [datetime]::new(
            [int]$m.Groups['y'].Value,
            [int]$m.Groups['mo'].Value,
            [int]$m.Groups['d'].Value,
            [int]$m.Groups['h'].Value,
            [int]$m.Groups['mi'].Value,
            [int]$m.Groups['s'].Value
        )
        if ($m.Groups['ms'].Success) {
            $dt = $dt.AddMilliseconds([int]$m.Groups['ms'].Value)
        }
    } catch {
        Write-Host "BAD    $name  ($_)" -ForegroundColor Red
        $failed++
        continue
    }

    try {
        $f.CreationTime   = $dt
        $f.LastWriteTime  = $dt
        $f.LastAccessTime = $dt
        Write-Host ("SET    {0}  ->  {1:yyyy-MM-dd HH:mm:ss.fff}" -f $name, $dt) -ForegroundColor Green
    } catch {
        Write-Host "FAIL   $name  ($_)" -ForegroundColor Red
        $failed++
        continue
    }
    $matched++
}

Write-Host ""
Write-Host "----- Summary -----"
Write-Host ("Matched: {0}" -f $matched)
Write-Host ("Skipped: {0}" -f $skipped)
Write-Host ("Failed : {0}" -f $failed)
