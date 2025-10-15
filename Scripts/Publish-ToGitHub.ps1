<#
.SYNOPSIS
  One-shot publisher: creates (or reuses) a GitHub repo, pushes master and tags, and creates a GitHub Release with asset.

.DESCRIPTION
  Automates shipping CompRemed to GitHub. It supports both GitHub CLI (gh) and pure git+REST via PAT.

.PARAMETER Owner
  GitHub account/organization (e.g., FEARless-V)

.PARAMETER Repo
  Repository name (e.g., 365-CompRemed)

.PARAMETER Token
  Personal Access Token (PAT) with repo permissions. If omitted and gh is authenticated, gh is used instead.

.PARAMETER Release
  Switch to also create a GitHub Release from existing tag (default v1.0.0) and upload the zip artifact.

.PARAMETER Tag
  Tag to use for the release (default v1.0.0)

.EXAMPLE
  # Using gh (logged in already)
  .\Scripts\Publish-ToGitHub.ps1 -Owner FEARless-V -Repo 365-CompRemed -Release

.EXAMPLE
  # Using PAT (no gh)
  .\Scripts\Publish-ToGitHub.ps1 -Owner FEARless-V -Repo 365-CompRemed -Token $env:GITHUB_TOKEN -Release
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory)][string]$Owner,
  [Parameter(Mandatory)][string]$Repo,
  [string]$Token,
  [switch]$Release,
  [string]$Tag = 'v1.0.0'
)

function Test-GhAvailable { Get-Command gh -ErrorAction SilentlyContinue }

function Ensure-Remote {
  param([string]$Url)
  $remotes = git remote -v 2>$null
  if (-not $remotes) {
    git remote add origin $Url | Out-Null
  }
}

function Git-PushAll {
  git push -u origin master
  git push origin --tags
}

function Invoke-GitHubApi {
  param(
    [Parameter(Mandatory)][string]$Method,
    [Parameter(Mandatory)][string]$Path,
    [Parameter()][hashtable]$Body
  )
  if (-not $env:GITHUB_TOKEN -and -not $Token) { throw 'Provide -Token or set $env:GITHUB_TOKEN.' }
  $t = if ($Token) { $Token } else { $env:GITHUB_TOKEN }
  $uri = "https://api.github.com$Path"
  $headers = @{ Authorization = "Bearer $t"; 'User-Agent' = 'CompRemed-Publisher' }
  $json = if ($Body) { $Body | ConvertTo-Json -Depth 10 } else { $null }
  if ($json) {
    Invoke-RestMethod -Method $Method -Uri $uri -Headers $headers -ContentType 'application/json' -Body $json
  } else {
    Invoke-RestMethod -Method $Method -Uri $uri -Headers $headers
  }
}

# 1) Create repo if needed
$repoUrl = "https://github.com/$Owner/$Repo.git"
if (Test-GhAvailable) {
  $ghAuth = gh auth status 2>$null
  if ($LASTEXITCODE -eq 0) {
    # create if not exists
    gh repo view "$Owner/$Repo" 2>$null
    if ($LASTEXITCODE -ne 0) {
      gh repo create "$Owner/$Repo" --public --source . --remote origin --push
    } else {
      Ensure-Remote -Url $repoUrl
      Git-PushAll
    }
  } else {
    Write-Host 'gh not authenticated; falling back to Token mode if provided.' -ForegroundColor Yellow
  }
}

if (-not (Test-GhAvailable) -or $LASTEXITCODE -ne 0) {
  if (-not $Token -and -not $env:GITHUB_TOKEN) { throw 'GitHub CLI not available/authenticated. Provide -Token or set $env:GITHUB_TOKEN.' }
  # Create repo via API if not exists
  try {
    $repo = Invoke-GitHubApi -Method GET -Path "/repos/$Owner/$Repo"
  } catch {
    # create
    $repo = Invoke-GitHubApi -Method POST -Path "/user/repos" -Body @{ name = $Repo; @private = $false }
  }
  Ensure-Remote -Url $repoUrl
  Git-PushAll
}

if ($Release) {
  $zip = Join-Path $PSScriptRoot '..' 'Releases' 'CompRemed-1.0.0.zip'
  if (-not (Test-Path $zip)) { $zip = Join-Path $PSScriptRoot '..' 'Releases' 'CompRemed-v1.0.0.zip' }
  if (-not (Test-Path $zip)) { throw "Release zip not found in Releases/." }

  if (Test-GhAvailable -and (gh auth status 2>$null; $LASTEXITCODE -eq 0)) {
    gh release view $Tag --repo "$Owner/$Repo" 2>$null
    if ($LASTEXITCODE -ne 0) {
      gh release create $Tag -R "$Owner/$Repo" -t "CompRemed $Tag" -n "See CHANGELOG for details." "$zip"
    } else {
      gh release upload $Tag "$zip" -R "$Owner/$Repo" --clobber
    }
  } else {
    # Create release via API
    try {
      $rel = Invoke-GitHubApi -Method GET -Path "/repos/$Owner/$Repo/releases/tags/$Tag"
    } catch {
      $rel = Invoke-GitHubApi -Method POST -Path "/repos/$Owner/$Repo/releases" -Body @{ tag_name=$Tag; name="CompRemed $Tag"; body="See CHANGELOG for details."; draft=$false; prerelease=$false }
    }
    # Upload asset
    $uploadUrl = $rel.upload_url -replace '{.*}', ''
    $fileName = [IO.Path]::GetFileName($zip)
    $bytes = [IO.File]::ReadAllBytes($zip)
    $headers = @{ Authorization = "Bearer $(if ($Token){$Token}else{$env:GITHUB_TOKEN})"; 'Content-Type' = 'application/zip' }
    $uri = "$uploadUrl?name=$fileName"
    Invoke-RestMethod -Method POST -Uri $uri -Headers $headers -Body $bytes | Out-Null
  }
  Write-Host "Release $Tag published with asset." -ForegroundColor Green
}

Write-Host "Publishing complete: $Owner/$Repo" -ForegroundColor Green
