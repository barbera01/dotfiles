oh-my-posh init pwsh --config 'https://github.com/JanDeDobbeleer/oh-my-posh/blob/main/themes/cloud-native-azure.omp.json' | Invoke-Expression 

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

    for ($i = 0; $i -lt $subs.Count; $i++) # Catppuccin Mocha — Azure / cloud-native powerline theme
# Powerline style; requires a Nerd Font.
# Separator glyphs use \u escapes so they can't be stripped by editors.
#   \ue0b0 =   \ue0b2 =   \ue0b4 =   \ue0b6 = 

"$schema" = 'https://starship.rs/config-schema.json'

palette = "catppuccin_mocha"

format = """
$kubernetes\
$azure\
$line_break\
[\ue0b6](mauve)\
$username\
$hostname\
[\ue0b0](fg:mauve bg:peach)\
$directory\
[\ue0b0](fg:peach bg:green)\
$git_branch\
$git_status\
[\ue0b0](fg:green bg:surface1)\
$status\
[\ue0b4](surface1)\
$fill\
$time\
$line_break\
$character"""

add_newline = true

# ─── Palette ──────────────────────────────────────────────────────────
[palettes.catppuccin_mocha]
rosewater = "#f5e0dc"
flamingo  = "#f2cdcd"
pink      = "#f5c2e7"
mauve     = "#cba6f7"
red       = "#f38ba8"
maroon    = "#eba0ac"
peach     = "#fab387"
yellow    = "#f9e2af"
green     = "#a6e3a1"
teal      = "#94e2d5"
sky       = "#89dceb"
sapphire  = "#74c7ec"
blue      = "#89b4fa"
lavender  = "#b4befe"
text      = "#cdd6f4"
subtext1  = "#bac2de"
overlay0  = "#6c7086"
surface1  = "#45475a"
surface0  = "#313244"
base      = "#1e1e2e"
crust     = "#11111b"

# ─── Session: user@host ───────────────────────────────────────────────
[username]
show_always = true
style_user = "fg:crust bg:mauve"
style_root = "fg:crust bg:mauve"
format = "[ $user](\u0024style)"

[hostname]
ssh_only = false
style = "fg:crust bg:mauve"
format = "[$ssh_symbol@$hostname ](\u0024style)"
ssh_symbol = "\U000F08C0 "

# ─── Path ─────────────────────────────────────────────────────────────
[directory]
style = "fg:crust bg:peach"
format = "[  $path ](\u0024style)"
truncation_length = 3
truncation_symbol = "…/"
read_only = " \uf023 "
read_only_style = "fg:crust bg:peach"

# ─── Git ──────────────────────────────────────────────────────────────
[git_branch]
symbol = "\ue725 "
style = "fg:crust bg:green"
format = "[ $symbol$branch ](\u0024style)"

[git_status]
style = "fg:crust bg:green"
format = "[($all_status$ahead_behind )](\u0024style)"
conflicted = "\u2694 "
ahead = "\u21e1${count} "
behind = "\u21e3${count} "
diverged = "\u21d5\u21e1${ahead_count}\u21e3${behind_count} "
untracked = "?${count} "
stashed = "\ueb4b ${count} "
modified = "\uf044 ${count} "
staged = "\uf046 ${count} "
renamed = "\u00bb${count} "
deleted = "\uf014 ${count} "

# ─── Status (exit code) ───────────────────────────────────────────────
[status]
style = "fg:text bg:surface1"
format = "[ $symbol ](\u0024style)"
symbol = "[\uf00d](fg:red bg:surface1) "
success_symbol = "[\uf42e](fg:green bg:surface1)"
not_executable_symbol = "[\uf05e](fg:peach bg:surface1) "
not_found_symbol = "[\uf128](fg:peach bg:surface1) "
sigint_symbol = "[\uf04d](fg:red bg:surface1) "
signal_symbol = "[\u26a1](fg:yellow bg:surface1) "
map_symbol = true
disabled = false

# ─── Right-aligned filler + clock ─────────────────────────────────────
[fill]
symbol = " "

[time]
disabled = false
time_format = "%H:%M:%S"
format = "[\ue0b2](surface0)[ \ue641 $time ](fg:subtext1 bg:surface0)[\ue0b4](surface0)"

# ─── Top line: Kubernetes + Azure ─────────────────────────────────────
[kubernetes]
disabled = false
symbol = "\U000F0830 "
style = "fg:crust bg:sapphire"
format = "[\ue0b6](sapphire)[ $symbol $context( - $namespace) ](\u0024style)[\ue0b0](fg:sapphire bg:blue)"

[azure]
disabled = false
symbol = "\U000F0805 "
style = "fg:crust bg:blue"
format = "[ $symbol $subscription ](\u0024style)[\ue0b0](blue)"

# ─── Prompt character (third line) ────────────────────────────────────
[character]
success_symbol = "[\u276f](bold green)"
error_symbol = "[\u276f](bold red)"{
        $marker = if ($subs[$i].isDefault) { "*" } else { " " }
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
    Write-Host "✅ Active subscription: $($selected.name)" -ForegroundColor Green
}


function Select-AzureContext {
    if ($env:AZURE_CONFIG_DIR) {
        return
    }

    Write-Host "Select Azure CLI context:" -ForegroundColor Cyan

    $contexts = @(
        @{ Name = "SOR-Default"; Azure = "$HOME\.azure-sor-default"; Kube = "$HOME\.kube\config-sor-default" }
        @{ Name = "SOR-COM";     Azure = "$HOME\.azure-sor-com";     Kube = "$HOME\.kube\config-sor-com" }
        @{ Name = "ABA";         Azure = "$HOME\.azure-aba";         Kube = "$HOME\.kube\config-aba" }
        @{ Name = "ABA-DEV";     Azure = "$HOME\.azure-aba-dev";     Kube = "$HOME\.kube\config-aba-dev" }
        @{ Name = "none";        Azure = $null;                      Kube = $null }
    )

    for ($i = 0; $i -lt $contexts.Count; $i++) {
        Write-Host "$($i + 1)) $($contexts[$i].Name)"
    }

    $choice = Read-Host "#?"

    if (-not ($choice -match '^\d+$') -or
        $choice -lt 1 -or
        $choice -gt $contexts.Count) {
        Write-Host "Invalid selection" -ForegroundColor Red
        return
    }

    $ctx = $contexts[$choice - 1]

    if ($ctx.Name -eq "none") {
        Remove-Item Env:AZURE_CONFIG_DIR -ErrorAction SilentlyContinue
        Remove-Item Env:KUBECONFIG -ErrorAction SilentlyContinue
        Write-Host "Azure & Kubernetes context not set"
        return
    }

    # 🔒 Isolation
    $env:AZURE_CONFIG_DIR = $ctx.Azure
    $env:KUBECONFIG = $ctx.Kube

    if (-not (Test-Path $env:KUBECONFIG)) {
        New-Item -ItemType File -Path $env:KUBECONFIG | Out-Null
    }

    # 🔐 Correct login check (EXIT CODE BASED)
    az account show --only-show-errors | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "🔐 Azure login required – using device code" -ForegroundColor Yellow
        az login --use-device-code --only-show-errors
    }

    Write-Host "✅ Azure config: $env:AZURE_CONFIG_DIR"
    Write-Host "✅ Kube config:  $env:KUBECONFIG"
}

function freelens {
    cmd /c start "" "$env:LOCALAPPDATA\Programs\Freelens\Freelens.exe"
}

Select-AzureContext

