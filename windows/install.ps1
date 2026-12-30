<#
.SYNOPSIS
  Windows stand-in for `stow` (GNU Stow is not available natively).
  Links the stow packages in this repo to where Windows expects them.
  Run from powershell.exe AND pwsh so both profile hosts are covered.
#>
$repo = Split-Path $PSScriptRoot
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

function Install-Link($From, $To) {
    $parent = Split-Path $To
    if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Force $parent | Out-Null }
    $item = Get-Item $To -Force -ErrorAction SilentlyContinue
    if ($item) {
        if ($item.LinkType -and ($item.Target -contains $From)) { Write-Host "ok      $To"; return }
        Move-Item $To "$To.bak-$stamp"
        Write-Host "backup  $To -> $To.bak-$stamp"
    }
    try {
        New-Item -ItemType SymbolicLink -Path $To -Target $From -ErrorAction Stop | Out-Null
        Write-Host "link    $To"
    } catch {
        Copy-Item $From $To -Recurse -Force
        Write-Host "copy    $To  (symlink unavailable; enable Developer Mode)"
    }
}

# nvim lives in %LOCALAPPDATA% on Windows, not ~/.config
Install-Link "$repo\nvim\.config\nvim" (Join-Path $env:LOCALAPPDATA 'nvim')

# shared profile goes to ~/.config/powershell, same as stow does elsewhere
Install-Link "$repo\powershell\.config\powershell\shared-profile.ps1" (Join-Path $HOME '.config\powershell\shared-profile.ps1')
# the stub must sit where this host looks for its profile (OneDrive-redirected Documents is common)
Install-Link "$repo\powershell\.config\powershell\profile.ps1" $PROFILE.CurrentUserAllHosts

Install-Link "$repo\starship\.config\starship.toml" (Join-Path $HOME '.config\starship.toml')
Install-Link "$repo\wezterm\.wezterm.lua" (Join-Path $HOME '.wezterm.lua')
