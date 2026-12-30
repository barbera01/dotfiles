$shared = Join-Path $HOME '.config/powershell/shared-profile.ps1'
if (Test-Path $shared) { . $shared }

# Per-machine overrides (not tracked): work contexts, local paths, etc.
$local = Join-Path $HOME '.config/powershell/local.ps1'
if (Test-Path $local) { . $local }
