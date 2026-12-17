# sync-skills.ps1 - copy .agents/skills (the source) into .claude/skills.
# Windows twin of sync-skills.sh. Real copies, no symlinks.
#   .\scripts\sync-skills.ps1          copy
#   .\scripts\sync-skills.ps1 -Check   exit 1 if the copies differ
param([switch]$Check)
$Root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $Root ".agents/skills"
$dst = Join-Path $Root ".claude/skills"
if ($Check) {
    function Get-Tree($dir) {
        Get-ChildItem -Recurse -File $dir | ForEach-Object {
            $_.FullName.Substring($dir.Length).Replace('\', '/') + " " + (Get-FileHash $_.FullName).Hash
        } | Sort-Object
    }
    $diff = Compare-Object (Get-Tree $src) (Get-Tree $dst)
    if ($diff) { $diff | Format-Table -AutoSize; Write-Host "SKILLS OUT OF SYNC: edit .agents/skills, then run scripts/sync-skills.ps1"; exit 1 }
    Write-Host "skills in sync"; exit 0
}
if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
Copy-Item -Recurse $src $dst
Write-Host "copied .agents/skills -> .claude/skills"
