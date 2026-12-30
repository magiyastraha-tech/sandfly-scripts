param([switch]$MarkSynced)

# SandFly API reference sync.
# Default: check freshness (3-day threshold), download the official
# docs/scripting.md, compare its SHA256 with the saved one.
# Exit codes: 0 = SKIP/FRESH/SYNCED, 10 = CHANGED (update the pack, then run
# with -MarkSynced), 2 = OFFLINE (nothing is changed).

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

$url = 'https://raw.githubusercontent.com/aaron-gh/SandFly/master/docs/scripting.md'
$state = Join-Path $env:LOCALAPPDATA 'sandfly-api'
$hashFile = Join-Path $state 'synced.sha256'
$dateFile = Join-Path $state 'last-check.txt'
$tmp = Join-Path ([IO.Path]::GetTempPath()) 'sandfly-scripting.md'
$today = Get-Date -Format 'yyyy-MM-dd'

New-Item -ItemType Directory -Force -Path $state | Out-Null

if (-not $MarkSynced -and (Test-Path $dateFile)) {
  $lastText = (Get-Content -Path $dateFile -Raw).Trim()
  $lastDate = [datetime]::MinValue
  if ([datetime]::TryParseExact($lastText, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$lastDate)) {
    if (((Get-Date).Date - $lastDate.Date).TotalDays -lt 3) {
      Write-Output "SKIP $lastText"
      exit 0
    }
  }
}

try {
  Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing -TimeoutSec 30
} catch {
  Write-Output "OFFLINE $($_.Exception.Message)"
  exit 2
}

$newHash = (Get-FileHash -Path $tmp -Algorithm SHA256).Hash.ToLower()
$oldHash = ''
if (Test-Path $hashFile) {
  $oldHash = (Get-Content -Path $hashFile -Raw).Trim().ToLower()
}

if ($MarkSynced) {
  Set-Content -Path $hashFile -Value $newHash -NoNewline -Encoding ascii
  Set-Content -Path $dateFile -Value $today -NoNewline -Encoding ascii
  Write-Output "SYNCED $newHash $today"
  exit 0
}

if ($newHash -eq $oldHash) {
  Set-Content -Path $dateFile -Value $today -NoNewline -Encoding ascii
  Write-Output "FRESH $newHash $today"
  exit 0
}

Write-Output "CHANGED old=$oldHash new=$newHash file=$tmp"
exit 10
