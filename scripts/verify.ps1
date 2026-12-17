<#
verify.ps1 - rebuild the GSHG database and run every member's tests (Windows twin of verify.sh).
Exit 0 only if every script ran without an error and no test printed FAIL.

Local SQL Server (default, Windows login):   .\scripts\verify.ps1
Named instance:                              .\scripts\verify.ps1 -Server "localhost\SQLEXPRESS"
SQL Server in Docker (gshg-sql container):   .\scripts\verify.ps1 -Container gshg-sql

Needs sqlcmd on PATH for local mode (installed with SSMS / SQL Server tools).
If PowerShell blocks the script: powershell -ExecutionPolicy Bypass -File scripts\verify.ps1
#>
param(
    [string]$Server = "localhost",
    [string]$Container = ""
)
# Continue: Windows PowerShell 5.1 treats sqlcmd stderr as a terminating error under Stop.
$ErrorActionPreference = "Continue"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
$LogDir = Join-Path ([IO.Path]::GetTempPath()) "gshg-verify"
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

function Fail($msg) { Write-Host "VERIFY FAILED: $msg"; exit 1 }

# ---- 1. Static checks --------------------------------------------------------
$sqlFiles = @(Get-ChildItem sql/*.sql) + @(Get-ChildItem sql/opt/*.sql -ErrorAction SilentlyContinue) + @(Get-ChildItem -Path . -Directory -Filter "M*_*" | ForEach-Object { Get-ChildItem $_.FullName -Filter *.sql })
$nonAscii = $sqlFiles | Where-Object { [IO.File]::ReadAllBytes($_.FullName) | Where-Object { $_ -gt 127 } | Select-Object -First 1 }
if ($nonAscii) { Fail "non-ASCII characters in: $($nonAscii.Name -join ', ') (docs/sql-conventions.md)" }

# ---- 2. How to reach SQL Server ----------------------------------------------
function Invoke-Sql([string]$File) {
    if ($Container) {
        $cmd = 'SQLCMDPASSWORD="$MSSQL_SA_PASSWORD" exec /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C -b -I -h -1 -i /dev/stdin'
        Get-Content -Raw $File | docker exec -i $Container bash -c $cmd 2>&1 | Out-String
    } else {
        & sqlcmd -S $Server -E -C -b -I -h -1 -i $File 2>&1 | Out-String
    }
}

$ready = $false
for ($i = 0; $i -lt 60; $i++) {
    $probe = Join-Path $LogDir "probe.sql"
    Set-Content -Path $probe -Value "SELECT 1"
    Invoke-Sql $probe | Out-Null
    if ($LASTEXITCODE -eq 0) { $ready = $true; break }
    Start-Sleep -Seconds 3
}
if (-not $ready) { Fail "cannot connect to SQL Server ($(if ($Container) { "container $Container" } else { $Server }))" }

# ---- 3. Run the scripts in order ---------------------------------------------
# A member file that holds only comments, USE and GO is a stub and is skipped.
function Test-Stub([string]$File) {
    $t = Get-Content -Raw $File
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
    $fail = @($lines | Where-Object { $_ -match '^FAIL' }).Count
    $errs = @($lines | Where-Object { $_ -match '^Msg \d+, Level (1[1-9]|2[0-5])' }).Count
    $status = "ok"
    if ($rc -ne 0 -or $fail -gt 0 -or $errs -gt 0) { $status = "FAILED" }
    if ($f -like "*_tests.sql" -and $pass -eq 0) { $status = "FAILED (no PASS lines)" }
    Write-Host ("{0,-8} {1,-50} PASS={2} FAIL={3} errors={4}" -f $status, $f, $pass, $fail, $errs)
    if ($status -ne "ok") {
        $failed = $true
        $lines | Where-Object { $_ -match '^(FAIL|Msg |Sqlcmd: Error)' } | Select-Object -First 10 | ForEach-Object { Write-Host "    $_" }
    }
}

if ($failed) { Fail "see the lines above; full logs in $LogDir" }
Write-Host "VERIFY OK: $($files.Count) scripts ran clean."
exit 0
