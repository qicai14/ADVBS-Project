<#
verify.ps1 - rebuild the GSHG database and run every member's tests (Windows twin of verify.sh).
Exit 0 only if every script ran without an error and no test printed FAIL.

Windows login, default (tries localhost, then .\SQLEXPRESS):   .\scripts\verify.ps1
Pick the server/instance yourself:                            .\scripts\verify.ps1 -Server "localhost\SQLEXPRESS"
SQL login instead of Windows login:                           .\scripts\verify.ps1 -SqlAuth -User sa   (asks for the password, or set $env:SQLCMDPASSWORD)
SQL Server in Docker (gshg-sql container, used by CI):        .\scripts\verify.ps1 -Container gshg-sql

Needs sqlcmd on PATH for local mode. If missing:  winget install sqlcmd   (or install "Microsoft ODBC Driver 18" + "Command Line Utilities for SQL Server").
If PowerShell blocks the script: powershell -ExecutionPolicy Bypass -File scripts\verify.ps1
#>
param(
    [string]$Server = "",
    [string]$Container = "",
    [switch]$SqlAuth,
    [string]$User = "sa"
)
# Continue: Windows PowerShell 5.1 treats sqlcmd stderr as a terminating error under Stop.
$ErrorActionPreference = "Continue"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
$LogDir = Join-Path ([IO.Path]::GetTempPath()) "gshg-verify"
$RunDir = Join-Path $LogDir "run"
New-Item -ItemType Directory -Force -Path $LogDir, $RunDir | Out-Null

function Fail($msg) { Write-Host "VERIFY FAILED: $msg"; exit 1 }

# ---- 1. Static checks --------------------------------------------------------
# SQL files are read as UTF-8; a leading BOM (SSMS / VS Code on Windows) is allowed and stripped.
$Utf8 = New-Object System.Text.UTF8Encoding($false)
function Read-SqlText([string]$File) {
    $bytes = [IO.File]::ReadAllBytes($File)
    $start = 0
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { $start = 3 }
    if ($bytes.Length -ge 2 -and (($bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) -or ($bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF))) {
        Fail "$File is saved as UTF-16; re-save it as UTF-8 (SSMS: File > Save As > Save with Encoding)"
    }
    return $Utf8.GetString($bytes, $start, $bytes.Length - $start)
}

$sqlFiles = @(Get-ChildItem sql/*.sql) + @(Get-ChildItem sql/opt/*.sql -ErrorAction SilentlyContinue) + @(Get-ChildItem -Path . -Directory -Filter "M*_*" | ForEach-Object { Get-ChildItem $_.FullName -Filter *.sql })
$bad = @()
foreach ($f in $sqlFiles) {
    $n = 0
    foreach ($line in ((Read-SqlText $f.FullName) -split "`r?`n")) {
        $n++
        if ($line -match '[^\x00-\x7F]') { $bad += "$($f.Name):${n}: $line" }
    }
}
if ($bad) { Fail ("non-ASCII characters (docs/sql-conventions.md):`n  " + (($bad | Select-Object -First 10) -join "`n  ")) }

# ---- 2. How to reach SQL Server ----------------------------------------------
if (-not $Container) {
    if (-not (Get-Command sqlcmd -ErrorAction SilentlyContinue)) {
        Fail "sqlcmd not found on PATH. Install it with:  winget install sqlcmd   (or the ODBC Driver 18 + Command Line Utilities for SQL Server), then open a NEW terminal."
    }
    if ($SqlAuth -and -not $env:SQLCMDPASSWORD) {
        $sec = Read-Host "SQL login password for $User" -AsSecureString
        $env:SQLCMDPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
    }
}

# Write a BOM-free UTF-8 copy so sqlcmd (-f 65001) never sees a BOM.
function Get-CleanCopy([string]$File) {
    $dest = Join-Path $RunDir ($File -replace '[:\\/]+', '__')
    [IO.File]::WriteAllText($dest, (Read-SqlText $File), $Utf8)
    return $dest
}

function Get-AuthArgs { if ($SqlAuth) { @("-U", $User) } else { @("-E") } }

function Invoke-Sql([string]$File, [string]$Srv = $script:Server, [int]$Timeout = 0) {
    $clean = Get-CleanCopy $File
    if ($Container) {
        $cmd = 'SQLCMDPASSWORD="$MSSQL_SA_PASSWORD" exec /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C -b -I -h -1 -f 65001 -i /dev/stdin'
        Get-Content -Raw $clean | docker exec -i $Container bash -c $cmd 2>&1 | Out-String
    } else {
        $a = @("-S", $Srv) + (Get-AuthArgs) + @("-C", "-b", "-I", "-h", "-1", "-f", "65001")
        if ($Timeout -gt 0) { $a += @("-l", "$Timeout") }
        $a += @("-i", $clean)
        & sqlcmd @a 2>&1 | Out-String
    }
}

$probe = Join-Path $LogDir "probe.sql"
[IO.File]::WriteAllText($probe, "SELECT 1", $Utf8)
$ready = $false
if ($Container) {
    for ($i = 0; $i -lt 60; $i++) {
        Invoke-Sql $probe | Out-Null
        if ($LASTEXITCODE -eq 0) { $ready = $true; break }
        Start-Sleep -Seconds 3
    }
    if (-not $ready) { Fail "cannot connect to SQL Server in container $Container" }
} else {
    $candidates0 = if ($Server) { @($Server) } else { @("localhost", ".\SQLEXPRESS") }
    $lastOut = ""
    foreach ($cand in $candidates0) {
        for ($i = 0; $i -lt 2; $i++) {
            $lastOut = Invoke-Sql $probe $cand 5
            if ($LASTEXITCODE -eq 0) { $ready = $true; break }
            Start-Sleep -Seconds 1
        }
        if ($ready) { $Server = $cand; break }
    }
    if (-not $ready) {
        Fail ("cannot connect to SQL Server (tried: $($candidates0 -join ', ')). Last sqlcmd output:`n$lastOut`nTry -Server `".\SQLEXPRESS`" or -Server `"localhost,1433`", check the SQL Server service is running, or use -SqlAuth.")
    }
    Write-Host "connected to $Server ($(if ($SqlAuth) { "SQL login $User" } else { 'Windows login' }))"
}

# ---- 3. Run the scripts in order ---------------------------------------------
# A member file that holds only comments, USE and GO is a stub and is skipped.
function Test-Stub([string]$File) {
    $t = Read-SqlText $File
    $t = [regex]::Replace($t, '(?s)/\*.*?\*/', '')
    $t = [regex]::Replace($t, '--[^\r\n]*', '')
    $t = [regex]::Replace($t, '(?i)\bUSE\s+\w+\s*;?', '')
    $t = [regex]::Replace($t, '(?im)^\s*GO\s*$', '')
    return -not ($t -match '\S')
}

# Order: base GSHG (01, 02); then GSHG_OPT (D13), copied from that fresh base
# before any member object, its volume data and each member's optimisation;
# then member objects, base tests and member tests on GSHG.
# Starter tests named M#_tests.todo.sql do not match *_tests.sql, so they never run.
$files = @("sql/01_tables.sql", "sql/02_data.sql")
$candidates = @()
if (Test-Path sql/opt/00_create_opt_db.sql) {
    $candidates += @(Get-ChildItem -Path sql/opt/*.sql | Where-Object { $_.Name -match '^\d\d_' } | Sort-Object Name) +
                   @(Get-ChildItem -Path M*_*/M*_optimisation.sql -ErrorAction SilentlyContinue | Sort-Object FullName)
}
$candidates += @(Get-ChildItem -Path M1_*/M1_objects.sql) +
              @(Get-ChildItem -Path M*_*/M*_objects.sql | Where-Object { $_.Name -ne "M1_objects.sql" } | Sort-Object FullName) +
              @(Get-ChildItem -Path sql/04_base_tests.sql -ErrorAction SilentlyContinue) +
              @(Get-ChildItem -Path M*_*/M*_tests.sql | Sort-Object FullName)
foreach ($c in $candidates) {
    $rel = (Resolve-Path -Relative $c.FullName) -replace "^\.[\\/]", "" -replace "\\", "/"
    if (Test-Stub $c.FullName) { Write-Host "skip  $rel (stub)" } else { $files += $rel }
}

$failed = $false
foreach ($f in $files) {
    $out = Invoke-Sql $f
    $rc = $LASTEXITCODE
    $lines = $out -split "`r?`n"
    Set-Content -Path (Join-Path $LogDir ([IO.Path]::GetFileNameWithoutExtension($f) + ".log")) -Value $out
    $pass = @($lines | Where-Object { $_ -match '^PASS' }).Count
    $fail = @($lines | Where-Object { $_ -match '^\s*FAIL' }).Count
    $errs = @($lines | Where-Object { $_ -match '(^\s*Msg \d+, Level (1[1-9]|2[0-5])|Sqlcmd: Error|^\s*(sqlcmd|Error): )' }).Count
    $status = "ok"
    if ($rc -ne 0 -or $fail -gt 0 -or $errs -gt 0) { $status = "FAILED" }
    if ($f -like "*_tests.sql" -and $pass -eq 0) { $status = "FAILED (no PASS lines)" }
    Write-Host ("{0,-8} {1,-50} PASS={2} FAIL={3} errors={4}" -f $status, $f, $pass, $fail, $errs)
    if ($status -ne "ok") {
        $failed = $true
        $lines | Where-Object { $_ -match '^\s*(FAIL|Msg |Sqlcmd: Error)' } | Select-Object -First 10 | ForEach-Object { Write-Host "    $_" }
    }
}

# Every query returns rows: each query in M#_queries.sql sits between
# "-- region: qN" and "-- endregion: qN" (same regions as capture-results.sh).
$totalQ = 0
foreach ($qf in @(Get-ChildItem -Path M*_*/M*_queries.sql -ErrorAction SilentlyContinue | Sort-Object FullName)) {
    $rel = (Resolve-Path -Relative $qf.FullName) -replace "^\.[\\/]", "" -replace "\\", "/"
    if (Test-Stub $qf.FullName) { Write-Host "skip  $rel (stub)"; continue }
    $text = Read-SqlText $qf.FullName
    $ms = [regex]::Matches($text, '(?ms)^--\s*region:\s*(q\d+)\s*$(.*?)^--\s*endregion:\s*\1\s*$')
    if ($ms.Count -eq 0) { Write-Host "FAILED   $rel: no '-- region: qN' markers"; $failed = $true; continue }
    $empty = @()
    foreach ($m in $ms) {
        $q = $m.Groups[1].Value
        $tmp = Join-Path $LogDir "query-$q.sql"
        [IO.File]::WriteAllText($tmp, "USE GSHG;`nSET NOCOUNT OFF;`n" + $m.Groups[2].Value + "`n", $Utf8)
        $out = Invoke-Sql $tmp
        $rows = @(($out -split "`r?`n") | ForEach-Object { if ($_ -match '^\((\d+) rows? affected\)$') { [int]$Matches[1] } })
        if ($LASTEXITCODE -ne 0 -or $rows.Count -eq 0 -or $rows[-1] -eq 0) { $empty += $q }
    }
    $totalQ += $ms.Count
    if ($empty.Count -gt 0) { Write-Host ("{0,-8} {1,-50} queries={2} empty or failed: {3}" -f "FAILED", $rel, $ms.Count, ($empty -join " ")); $failed = $true }
    else { Write-Host ("{0,-8} {1,-50} queries={2} all return rows" -f "ok", $rel, $ms.Count) }
}
Write-Host "Queries checked: $totalQ"

if ($files.Count -eq 0) { Fail "no SQL scripts were run" }
if ($failed) { Fail "see the lines above; full logs in $LogDir" }
Write-Host "VERIFY OK: $($files.Count) scripts ran clean, $totalQ queries return rows."
exit 0
