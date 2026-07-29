# cclaude installer - Run once in PowerShell: .\install.ps1
$ErrorActionPreference = "Stop"

$InstallDir = "$env:USERPROFILE\.cclaude"
$ScriptDest = "$InstallDir\cclaude.sh"
$ProvidersDir = "$env:USERPROFILE\.claude-providers"

Write-Host "=== cclaude setup ===" -ForegroundColor Cyan
Write-Host ""

# --- 1. Check Python ---
Write-Host "[1/6] Checking Python..." -NoNewline
$PythonCmd = $null
foreach ($cmd in @("py", "python", "python3")) {
    try {
        $null = & $cmd -c "import sqlite3" 2>$null
        if ($LASTEXITCODE -eq 0) { $PythonCmd = $cmd; break }
    } catch {}
}
if (-not $PythonCmd) {
    Write-Host " NOT FOUND" -ForegroundColor Red
    Write-Host "  Please install Python from https://python.org and retry." -ForegroundColor Red
    exit 1
}
Write-Host " OK ($PythonCmd)" -ForegroundColor Green

# --- 2. Check Git Bash ---
Write-Host "[2/6] Checking Git Bash..." -NoNewline
$BashPath = $null
# Try PATH first
try { $BashPath = (Get-Command bash -ErrorAction Stop).Source } catch {}
# Try common Git for Windows locations
if (-not $BashPath) {
    foreach ($p in @(
        "$env:ProgramFiles\Git\bin\bash.exe",
        "${env:ProgramFiles(x86)}\Git\bin\bash.exe",
        "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe",
        "$env:USERPROFILE\scoop\apps\git\current\bin\bash.exe"
    )) {
        if (Test-Path $p) { $BashPath = $p; break }
    }
}
if (-not $BashPath) {
    Write-Host " NOT FOUND" -ForegroundColor Red
    Write-Host "  Please install Git from https://git-scm.com and retry." -ForegroundColor Red
    exit 1
}
Write-Host " OK ($BashPath)" -ForegroundColor Green

# --- 3. Check Claude Code ---
Write-Host "[3/6] Checking Claude Code CLI..." -NoNewline
try {
    $null = Get-Command claude -ErrorAction Stop
    Write-Host " OK" -ForegroundColor Green
} catch {
    Write-Host " NOT FOUND" -ForegroundColor Red
    Write-Host "  Install with: npm install -g @anthropic-ai/claude-code" -ForegroundColor Red
    exit 1
}

# --- 4. Check cc-switch ---
Write-Host "[4/6] Checking cc-switch database..." -NoNewline
$DbPath = "$env:USERPROFILE\.cc-switch\cc-switch.db"
if (Test-Path $DbPath) {
    Write-Host " OK" -ForegroundColor Green
} else {
    Write-Host " NOT FOUND" -ForegroundColor Red
    Write-Host "  Please install and configure cc-switch first." -ForegroundColor Red
    exit 1
}

# --- 5. Install script ---
Write-Host "[5/6] Installing script..." -NoNewline
$ScriptSource = Join-Path $PSScriptRoot "cclaude.sh"
if (-not (Test-Path $ScriptSource)) {
    Write-Host " FAILED" -ForegroundColor Red
    Write-Host "  cclaude.sh not found next to install.ps1. Make sure both files are in the same folder." -ForegroundColor Red
    exit 1
}

$NeedCopy = $true
$SkipReason = ""
if (Test-Path $ScriptDest) {
    $Existing = Get-FileHash $ScriptDest -Algorithm SHA256
    $Source = Get-FileHash $ScriptSource -Algorithm SHA256
    if ($Existing.Hash -eq $Source.Hash) {
        $NeedCopy = $false
        $SkipReason = " (identical hash: $($Existing.Hash.Substring(0,8))...)"
    }
}

if ($NeedCopy) {
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    Copy-Item $ScriptSource $ScriptDest -Force
    if (Test-Path $ScriptDest) {
        Write-Host " Installed" -ForegroundColor Green
    } else {
        Write-Host " FAILED" -ForegroundColor Red
        Write-Host "  Could not copy to $ScriptDest. Check permissions and retry." -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host " Already up-to-date (skipped)" -ForegroundColor Yellow
    Write-Host "  Source: $ScriptSource" -ForegroundColor DarkGray
    Write-Host "  Dest:   $ScriptDest$SkipReason" -ForegroundColor DarkGray
}

# --- 6. Register PowerShell function (pwsh 7 + PowerShell 5.1) ---
Write-Host "[6/6] Registering PowerShell function..." -NoNewline

# Convert to Windows path with forward slashes for bash
$BashScriptPath = ($ScriptDest -replace '\\', '/')
$QuotedBashPath = "'" + ($BashPath -replace "'", "''") + "'"
$QuotedScriptPath = "'" + ($BashScriptPath -replace "'", "''") + "'"
# PowerShell 7 launches native executables differently from Windows PowerShell
# 5.1. A login shell reliably initializes Git Bash's /usr/bin tools in both.
$FuncLine = "function cclaude { & $QuotedBashPath --login $QuotedScriptPath @args }"
$ProfileStartMarker = "# >>> cclaude installer >>>"
$ProfileEndMarker = "# <<< cclaude installer <<<"
$ProfileBlock = "$ProfileStartMarker`r`n$FuncLine`r`n$ProfileEndMarker"

function Get-CclaudeProfilePaths {
    $Paths = @($PROFILE.CurrentUserCurrentHost)

    # PowerShell 5.1 and PowerShell 7 use separate profile directories. Ask
    # each installed shell for its actual path so redirected Documents folders
    # and other platform-specific path rules are respected.
    foreach ($ShellName in @("powershell.exe", "pwsh.exe")) {
        $Shell = Get-Command $ShellName -ErrorAction SilentlyContinue
        if (-not $Shell) { continue }

        try {
            $DetectedPath = & $Shell.Source -NoLogo -NoProfile -NonInteractive -Command '$PROFILE.CurrentUserCurrentHost' 2>$null |
                Select-Object -Last 1
            if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($DetectedPath)) {
                $Paths += $DetectedPath.Trim()
            }
        } catch {}
    }

    return @($Paths | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique)
}

function Set-CclaudeProfileBlock {
    param([Parameter(Mandatory = $true)][string]$Path)

    $ProfileDir = Split-Path $Path -Parent
    if (-not (Test-Path $ProfileDir)) {
        New-Item -ItemType Directory -Path $ProfileDir -Force | Out-Null
    }

    if (Test-Path $Path) {
        $Content = [System.IO.File]::ReadAllText($Path)
    } else {
        $Content = ""
    }

    $MarkerPattern = "(?ms)^" + [regex]::Escape($ProfileStartMarker) +
        ".*?^" + [regex]::Escape($ProfileEndMarker) + "[ `t]*(?:`r?`n)?"

    if ([regex]::IsMatch($Content, $MarkerPattern)) {
        $NewContent = [regex]::Replace($Content, $MarkerPattern, "$ProfileBlock`r`n")
    } else {
        # Migrate the one-line function written by older cclaude installers.
        $LegacyPattern = "(?im)^[ `t]*function\s+(?:global:)?cclaude\s*\{[^`r`n{}]*[\\/]\.cclaude[\\/]cclaude\.sh[^`r`n{}]*\}[ `t]*(?:`r?`n)?"
        $Content = [regex]::Replace($Content, $LegacyPattern, "")

        if ([string]::IsNullOrWhiteSpace($Content)) {
            $NewContent = "$ProfileBlock`r`n"
        } else {
            $NewContent = $Content.TrimEnd() + "`r`n`r`n$ProfileBlock`r`n"
        }
    }

    if ($NewContent -cne $Content) {
        # UTF-8 with BOM is read consistently by both Windows PowerShell 5.1
        # and modern PowerShell, including profiles containing non-ASCII text.
        $Utf8WithBom = New-Object System.Text.UTF8Encoding($true)
        [System.IO.File]::WriteAllText($Path, $NewContent, $Utf8WithBom)
    }
}

$ProfilePaths = Get-CclaudeProfilePaths
foreach ($ProfilePath in $ProfilePaths) {
    Set-CclaudeProfileBlock -Path $ProfilePath
}

Write-Host " OK" -ForegroundColor Green
foreach ($ProfilePath in $ProfilePaths) {
    Write-Host "  Registered: $ProfilePath" -ForegroundColor Cyan
}

# --- Initial sync ---
Write-Host ""
Write-Host "Running initial sync..." -ForegroundColor Cyan
& $BashPath --login $ScriptDest --sync
if ($LASTEXITCODE -ne 0) {
    Write-Host "Initial sync failed (exit code $LASTEXITCODE)." -ForegroundColor Red
    exit $LASTEXITCODE
}

Write-Host ""
Write-Host "=== Setup complete ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Usage:" -ForegroundColor White
Write-Host "  cclaude              # Interactive selection"
Write-Host "  cclaude deepseek     # Quick launch"
Write-Host "  cclaude -l           # List providers"
Write-Host "  cclaude -s           # Re-sync after adding providers in cc-switch"
Write-Host ""
if ($host.Name -eq "ConsoleHost") {
    Write-Host "Run this to activate in current window:" -ForegroundColor Yellow
    Write-Host "  . `$PROFILE" -ForegroundColor White
} else {
    Write-Host "Open a new PowerShell window to start using cclaude." -ForegroundColor Yellow
}
