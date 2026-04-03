<#
.SYNOPSIS
    Watch agent-skills for new folders and auto-create symlinks in .copilot\skills.
.DESCRIPTION
    Mode 1 (default): Run as a background file watcher — monitors agent-skills
    for new subdirectories and creates symlinks automatically.
    Mode 2 (-Sync): One-shot sync — creates missing symlinks and exits.
.EXAMPLE
    # Background watcher
    powershell -NoProfile -WindowStyle Hidden -File sync-skills.ps1
    # One-shot sync
    powershell -NoProfile -File sync-skills.ps1 -Sync
#>
param(
    [string]$SourceDir = "$env:USERPROFILE\agent-skills",
    [string[]]$TargetDirs = @(
        "$env:USERPROFILE\.copilot\skills",
        "$env:USERPROFILE\.claude\skills"
    ),
    [switch]$Sync
)

function New-SkillLink([string]$Name, [string]$Source, [string]$TargetDir) {
    $linkPath = Join-Path $TargetDir $Name
    if (Test-Path $linkPath) { return $false }
    cmd /c mklink /D $linkPath $Source | Out-Null
    return $true
}

foreach ($dir in $TargetDirs) {
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
}

# --- One-shot sync mode ---
if ($Sync) {
    foreach ($targetDir in $TargetDirs) {
        Write-Host "Target: $targetDir" -ForegroundColor Cyan
        $count = 0
        Get-ChildItem -Path $SourceDir -Directory | Where-Object { $_.Name -notmatch '^\.' } | ForEach-Object {
            if (New-SkillLink $_.Name $_.FullName $targetDir) {
                Write-Host "  + $($_.Name)" -ForegroundColor Green
                $count++
            }
        }
        if ($count -eq 0) { Write-Host "  All skills already linked." -ForegroundColor Cyan }
    }
    exit
}

# --- Watcher mode ---
Write-Host "Watching $SourceDir for new skill folders..." -ForegroundColor Cyan
Write-Host "PID: $PID  |  Stop with: Stop-Process -Id $PID" -ForegroundColor DarkGray

# Initial sync
Get-ChildItem -Path $SourceDir -Directory | Where-Object { $_.Name -notmatch '^\.' } | ForEach-Object {
    foreach ($targetDir in $TargetDirs) {
        if (New-SkillLink $_.Name $_.FullName $targetDir) {
            Write-Host "  + $($_.Name) -> $targetDir" -ForegroundColor Green
        }
    }
}

$watcher = [IO.FileSystemWatcher]::new($SourceDir)
$watcher.IncludeSubdirectories = $false
$watcher.NotifyFilter = [IO.NotifyFilters]::DirectoryName

Register-ObjectEvent $watcher 'Created' -SourceIdentifier 'SkillCreated' | Out-Null
$watcher.EnableRaisingEvents = $true

try {
    while ($true) {
        $ev = Wait-Event -SourceIdentifier 'SkillCreated' -Timeout 60
        if ($ev) {
            $name = $ev.SourceEventArgs.Name
            Remove-Event -EventIdentifier $ev.EventIdentifier
            if ($name -match '^\.' ) { continue }
            $source = $ev.SourceEventArgs.FullPath
            Start-Sleep -Seconds 1
            foreach ($targetDir in $TargetDirs) {
                $linkPath = Join-Path $targetDir $name
                if (-not (Test-Path $linkPath)) {
                    cmd /c mklink /D $linkPath $source | Out-Null
                    Write-Host "[$(Get-Date -f 'HH:mm:ss')] + $name -> $targetDir" -ForegroundColor Green
                }
            }
        }
    }
} finally { $watcher.Dispose() }
