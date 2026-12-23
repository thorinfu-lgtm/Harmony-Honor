$ErrorActionPreference = "Continue"

Set-Location "D:\Harmony_FlClash"
Write-Host "Working directory: $(Get-Location)" -ForegroundColor Cyan

if (-not (Test-Path ".git")) {
    throw "Error: .git folder not found in D:\Harmony_FlClash"
}

$curName = git config user.name
if ([string]::IsNullOrWhiteSpace($curName)) {
    git config user.name "thorinfu-lgtm"
}
$curEmail = git config user.email
if ([string]::IsNullOrWhiteSpace($curEmail)) {
    git config user.email "thorinfu-lgtm@users.noreply.github.com"
}

$repoUrl = (Read-Host "Paste your EMPTY GitHub repo URL (.git)").Trim()
if ([string]::IsNullOrWhiteSpace($repoUrl)) {
    throw "Error: GitHub repo URL cannot be empty."
}

git remote set-url origin $repoUrl
if ($LASTEXITCODE -ne 0) {
    git remote add origin $repoUrl
}

$tmpBranch = "harmony-flclash-" + (Get-Date -Format "yyyyMMddHHmmss")
git checkout --orphan $tmpBranch
if ($LASTEXITCODE -ne 0) { throw "git checkout --orphan failed!" }

git add -A
git commit -m "feat: Harmony FlClash Honor MagicOS (5 dynamic icons + keep-alive + arm64 CI)"
if ($LASTEXITCODE -ne 0) { throw "git commit failed!" }

git branch -M $tmpBranch main

Write-Host "Pushing clean snapshot to $repoUrl ..." -ForegroundColor Cyan
git push -u origin main --force
if ($LASTEXITCODE -ne 0) { throw "git push failed!" }

Write-Host "DONE! Open GitHub Actions -> Build Harmony Honor APK (FlClash arm64-v8a)." -ForegroundColor Green
