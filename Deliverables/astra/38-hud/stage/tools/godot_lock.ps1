# Shared by godot.ps1 and run_autotest.ps1 (dot-source it): only one Godot runs at a time on this PC.
#
# The lock is an open handle on Hakuyo-wt\.godot.lock, so it goes away with the process that holds it:
# there is no stale lock to clear. Godot started without it (the editor's own Play, a double click)
# is seen as a running process and waited for too.
# $env:HAKUYO_GODOT_WAIT: seconds to wait before giving up (default 1200).

function Get-GodotPath {
    $found = @($env:GODOT_PATH, 'C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe') |
        Where-Object { $_ -and (Test-Path $_ -PathType Leaf) } | Select-Object -First 1
    if ($found) { return $found }
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

# Pack 38 uses the same handle as the repo, read-only and exclusive.
function Get-GodotLockFile {
    param([string]$Project)
    if ($env:HAKUYO_GODOT_LOCK) { return $env:HAKUYO_GODOT_LOCK }
    return 'C:\AI PROJECTS 2027\Hakuyo-wt\.godot.lock'
}
# Waits for the lock and returns its handle (give it to Exit-GodotLock). Returns $null when this
# process already runs under the lock. Throws after the wait runs out.
function Enter-GodotLock {
    param([string]$Project, [string]$What)
    
    $file = Get-GodotLockFile -Project $Project
    $wait = 1200
    if ($env:HAKUYO_GODOT_WAIT) { $wait = [int]$env:HAKUYO_GODOT_WAIT }
    $deadline = (Get-Date).AddSeconds($wait)
    $said = ''
    while ($true) {
        $stream = $null
        try { $stream = [System.IO.File]::Open($file, 'Open', 'Read', 'None') } catch { }
        if ($stream) {
            $others = @(Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue)
            if ($others.Count -eq 0) {
                # No owner text is written by this read-only preview.
                return $stream
            }
            $stream.Dispose()
            $busy = "Godot is already running (PID $(($others | ForEach-Object Id) -join ', '))"
        }
        else {
            $owner = ''
            try {
                $read = [System.IO.File]::Open($file, 'Open', 'Read', 'ReadWrite')
                $owner = (New-Object System.IO.StreamReader($read)).ReadToEnd()
                $read.Dispose()
            }
            catch { }
            $busy = "Godot is locked by $owner"
        }
        if ((Get-Date) -ge $deadline) { throw "$busy. Gave up after $wait s." }
        if ($busy -ne $said) { Write-Host "[godot] $busy. Waiting (Ctrl+C to stop)..."; $said = $busy }
        Start-Sleep -Seconds 2
    }
}

function Exit-GodotLock {
    param($Lock)
    if ($Lock) {
        $Lock.Dispose()
        Remove-Item Env:\HAKUYO_GODOT_HELD -ErrorAction SilentlyContinue
    }
}

function Update-SeededImport { param([string]$Godot,[string]$Project) }
