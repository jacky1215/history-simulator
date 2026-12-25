$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$LogPath = Join-Path $ProjectRoot '.git\sync-watch.log'
Set-Location -LiteralPath $ProjectRoot

function Write-Log([string]$Message) {
    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $Message"
    Add-Content -LiteralPath $LogPath -Value $line -Encoding UTF8
}

function Get-ProjectSnapshot {
    $files = Get-ChildItem -LiteralPath $ProjectRoot -File -Recurse -Force |
        Where-Object { $_.FullName -notmatch '[\\/]\.git([\\/]|$)' } |
        Sort-Object FullName
    $parts = foreach ($file in $files) {
        $relative = $file.FullName.Substring($ProjectRoot.Length).TrimStart('\')
        $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        "$relative=$hash"
    }
    return ($parts -join "`n")
}

function Invoke-Git([string[]]$Arguments) {
    & git @Arguments 2>&1
    return $LASTEXITCODE
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Log 'ERROR: git was not found in PATH.'
    exit 1
}
if (-not (git remote get-url origin 2>$null)) {
    Write-Log 'ERROR: remote origin is not configured.'
    exit 1
}
if (-not (git config user.name)) {
    git config user.name 'jacky1215'
}
if (-not (git config user.email)) {
    git config user.email 'jacky1215@users.noreply.github.com'
}

$lastSnapshot = Get-ProjectSnapshot
$pendingSnapshot = $null
$stableCount = 0
$needsPush = $false
Write-Log 'Started monitoring project files.'

while ($true) {
    Start-Sleep -Seconds 2
    try {
        $currentSnapshot = Get-ProjectSnapshot
        if ($currentSnapshot -ne $lastSnapshot) {
            if ($currentSnapshot -ne $pendingSnapshot) {
                $pendingSnapshot = $currentSnapshot
                $stableCount = 0
            } else {
                $stableCount++
            }

            if ($stableCount -ge 2) {
                $stageCode = Invoke-Git @('add', '--all')
                if ($stageCode -ne 0) {
                    Write-Log 'ERROR: git add failed; will retry.'
                    Start-Sleep -Seconds 5
                    continue
                }
                & git diff --cached --quiet
                if ($LASTEXITCODE -eq 1) {
                    $message = 'Auto sync ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
                    $commitCode = Invoke-Git @('commit', '-m', $message)
                    if ($commitCode -ne 0) {
                        Write-Log 'ERROR: git commit failed; will retry.'
                        Start-Sleep -Seconds 5
                        continue
                    }
                    $needsPush = $true
                    Write-Log "Committed stable file changes: $message"
                } elseif ($LASTEXITCODE -eq 0) {
                    $lastSnapshot = $currentSnapshot
                    $pendingSnapshot = $null
                    $stableCount = 0
                } else {
                    Write-Log 'ERROR: git diff failed; will retry.'
                    Start-Sleep -Seconds 5
                    continue
                }
                if ($needsPush) {
                    $lastSnapshot = $currentSnapshot
                    $pendingSnapshot = $null
                    $stableCount = 0
                }
            }
        }

        if ($needsPush) {
            $pushCode = Invoke-Git @('push', 'origin', 'main')
            if ($pushCode -eq 0) {
                $needsPush = $false
                Write-Log 'Push completed.'
            } else {
                Write-Log 'ERROR: push failed; will retry.'
                Start-Sleep -Seconds 10
            }
        }
    } catch {
        Write-Log "ERROR: $($_.Exception.Message)"
        Start-Sleep -Seconds 5
    }
}
