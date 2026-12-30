# Shared profile for Windows PowerShell 5.1 and PowerShell 7+.
# Dot-sourced from each host's profile.ps1. Keep syntax 5.1-compatible.

# UTF-8 so eza icons and starship glyphs render
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# --- PSReadLine: bash/zsh-like editing and completion ---
if (Get-Module -ListAvailable PSReadLine) {
    Import-Module PSReadLine
    $psrl = (Get-Module PSReadLine).Version

    Set-PSReadLineOption -EditMode Emacs
    Set-PSReadLineOption -BellStyle None
    Set-PSReadLineOption -HistoryNoDuplicates
    Set-PSReadLineOption -HistorySearchCursorMovesToEnd
    Set-PSReadLineOption -MaximumHistoryCount 20000

    # Tab shows a navigable menu (zsh-style); Shift+Tab goes back
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    Set-PSReadLineKeyHandler -Key Shift+Tab -Function TabCompletePrevious

    # Up/Down search history by what is already typed
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward

    # Ctrl+d exits on an empty line, deletes a char otherwise; Ctrl+l clears
    Set-PSReadLineKeyHandler -Key Ctrl+d -Function DeleteCharOrExit
    Set-PSReadLineKeyHandler -Key Ctrl+l -Function ClearScreen
    Set-PSReadLineKeyHandler -Key Ctrl+w -Function BackwardKillWord
    Set-PSReadLineKeyHandler -Key Ctrl+r -Function ReverseSearchHistory

    # Fish-style inline suggestions need PSReadLine 2.1+ (pwsh 7; not the 2.0.0 shipped with 5.1)
    if ($psrl -ge [version]'2.1.0') {
        try {
            Set-PSReadLineOption -PredictionSource History -ErrorAction Stop
            Set-PSReadLineOption -PredictionViewStyle InlineView
        } catch { }  # host without VT support (redirected, ISE)
        Set-PSReadLineKeyHandler -Key Ctrl+f -Function ForwardWord
        Set-PSReadLineKeyHandler -Key RightArrow -Function ForwardChar
    }
}

# --- eza as ls ---
if (Get-Command eza -ErrorAction SilentlyContinue) {
    if (Test-Path Alias:ls) { Remove-Item Alias:ls -Force }
    # Default dir blue (1;34) is unreadable on dark Windows consoles; use light blue.
    # ow/tw/st: Windows reports dirs as world-writable, which would otherwise add a background.
    $env:EZA_COLORS = 'di=1;38;5;75:ow=1;38;5;75:tw=1;38;5;75:st=1;38;5;75:ln=38;5;87:ex=1;38;5;120'
    $script:ezaBase =@('--icons', '--group-directories-first', '--color=auto')
    function ls   { eza @script:ezaBase @args }
    function ll   { eza @script:ezaBase -l --git --header @args }
    function la   { eza @script:ezaBase -la --git --header @args }
    function lt   { eza @script:ezaBase --tree --level=2 @args }
    function tree { eza @script:ezaBase --tree @args }
}

# --- Linux-style helpers ---
function .. { Set-Location .. }
function ... { Set-Location ..\.. }
function which { param([Parameter(Mandatory)][string]$Name) (Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1).Source }
function touch {
    param([Parameter(Mandatory, ValueFromRemainingArguments)][string[]]$Path)
    foreach ($p in $Path) {
        if (Test-Path -LiteralPath $p) { (Get-Item -LiteralPath $p).LastWriteTime = Get-Date }
        else { New-Item -ItemType File -Path $p | Out-Null }
    }
}
function grep { $input | Select-String @args }
function export { param([string]$Pair) $k, $v = $Pair -split '=', 2; Set-Item -Path "Env:$k" -Value $v }

# Turn off terminal mouse reporting left on by a crashed TUI
function Reset-Mouse {
    $e = [char]27
    [Console]::Write("$e[?1000l$e[?1002l$e[?1003l$e[?1006l$e[?1015l")
}

# --- Azure subscription picker ---
if (Get-Command az -ErrorAction SilentlyContinue) {
function Select-AzureSubscription {
  Write-Host "Select Azure subscription:" -ForegroundColor Cyan
  $subs = @(
    az account list --only-show-errors |
      ConvertFrom-Json |
      Sort-Object name
  )

  if ($subs.Count -eq 0) {
    Write-Host "No subscriptions found (are you logged in?)" -ForegroundColor Red
    return
  }

  for ($i = 0; $i -lt $subs.Count; $i++) {
    $marker = if ($subs[$i].isDefault) {
      "*" 
    } else {
      " " 
    }
    Write-Host ("{0,2}) [{1}] {2}" -f ($i + 1), $marker, $subs[$i].name)
  }

  $choiceRaw = Read-Host "#?"
  $choice = 0

  if (-not [int]::TryParse($choiceRaw.Trim(), [ref]$choice)) {
    Write-Host "Invalid selection" -ForegroundColor Red
    return
  }

  if ($choice -lt 1 -or $choice -gt $subs.Count) {
    Write-Host "Invalid selection" -ForegroundColor Red
    return
  }

  $selected = $subs[$choice - 1]
  az account set --subscription $selected.id --only-show-errors

  Write-Host "Active subscription: $($selected.name)" -ForegroundColor Green
}
}

# --- Prompt ---
if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (& starship init powershell --print-full-init | Out-String)
}
