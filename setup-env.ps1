#Requires -Version 5.1

<#
.SYNOPSIS
  Setup environment variables and configuration for OpenCode MCP servers.
.DESCRIPTION
  Reads credentials from credentials.ps1, sets User-level environment variables,
  installs global npm packages, and configures OpenCode.
  Supports interactive mode and non-interactive parameters for AI / scripting.
#>

param(
  [string]$AddMongoURI,
  [string]$MongoURIValue,
  [string]$RemoveMongoURI,
  [switch]$ListMongoURIs
)

# ============================================================
# LOAD CREDENTIALS
# ============================================================

$credsPath = Join-Path $PSScriptRoot "credentials.ps1"
if (-not (Test-Path $credsPath)) {
  Write-Host "ERROR: credentials.ps1 not found at $credsPath" -ForegroundColor Red
  Write-Host "Create it with your own values. See SETUP_NUEVA_PC.md for instructions." -ForegroundColor Yellow
  exit 1
}
. $credsPath

# Build variables array from credentials.ps1 values
$vars = @(
  @{ Name = "GITHUB_PERSONAL_ACCESS_TOKEN"; Value = $GITHUB_PERSONAL_ACCESS_TOKEN }
  @{ Name = "MDB_MCP_API_CLIENT_ID";        Value = $MDB_MCP_API_CLIENT_ID }
  @{ Name = "MDB_MCP_API_CLIENT_SECRET";    Value = $MDB_MCP_API_CLIENT_SECRET }
  @{ Name = "CONTEXT7_API_KEY";             Value = $CONTEXT7_API_KEY }
  @{ Name = "TRELLO_API_KEY";               Value = $TRELLO_API_KEY }
  @{ Name = "TRELLO_TOKEN";                 Value = $TRELLO_TOKEN }
  @{ Name = "SLACK_BOT_TOKEN";              Value = $SLACK_BOT_TOKEN }
  @{ Name = "SLACK_TEAM_ID";                Value = $SLACK_TEAM_ID }
  @{ Name = "TAIGA_API_URL";                Value = $TAIGA_API_URL }
  @{ Name = "TAIGA_USERNAME";               Value = $TAIGA_USERNAME }
  @{ Name = "TAIGA_PASSWORD";               Value = $TAIGA_PASSWORD }
  @{ Name = "FIGMA_TOKEN";                Value = $FIGMA_TOKEN }
)

# ============================================================
# FUNCTIONS
# ============================================================

function Show-MainMenu {
  Clear-Host
  Write-Host "============================================" -ForegroundColor Cyan
  Write-Host "   OpenCode - Environment Setup             " -ForegroundColor Cyan
  Write-Host "============================================" -ForegroundColor Cyan
  Write-Host ""
  Write-Host "  What do you want to do?" -ForegroundColor White
  Write-Host ""
  Write-Host "    [S]  SET ALL       Create/update environment variables" -ForegroundColor Green
  Write-Host "    [M]  MANAGE DB     Manage MongoDB connection strings" -ForegroundColor Cyan
  Write-Host "    [B]  DELETE ALL    Remove all environment variables" -ForegroundColor Red
  Write-Host "    [C]  CANCEL        Exit without changes" -ForegroundColor Gray
  Write-Host ""
}

function Set-Variables {
  Write-Host "`nSetting environment variables (scope: User + current session)..." -ForegroundColor Yellow
  $ok = $true
  foreach ($v in $vars) {
    try {
      [Environment]::SetEnvironmentVariable($v.Name, $v.Value, "User")
      Set-Item -Path "Env:$($v.Name)" -Value $v.Value -ErrorAction SilentlyContinue
      $msg = $v.Name
      if ($v.Value -eq "") { $msg += " (empty)" } else { $msg += " [OK]" }
      Write-Host "  $msg" -ForegroundColor Green
    } catch {
      Write-Host "  $($v.Name) [ERROR] $_" -ForegroundColor Red
      $ok = $false
    }
  }
  if ($ok) { Write-Host "`nAll variables set successfully." -ForegroundColor Green }
  else { Write-Host "`nSome variables had errors." -ForegroundColor Yellow }
}

function Remove-Variables {
  Write-Host "`nDeleting environment variables (scope: User)..." -ForegroundColor Yellow
  $ok = $true
  foreach ($v in $vars) {
    try {
      [Environment]::SetEnvironmentVariable($v.Name, $null, "User")
      Write-Host "  $($v.Name) deleted" -ForegroundColor Red
    } catch {
      Write-Host "  $($v.Name) [ERROR] $_" -ForegroundColor Red
      $ok = $false
    }
  }
  if ($ok) { Write-Host "`nAll variables deleted successfully." -ForegroundColor Green }
  else { Write-Host "`nSome variables had errors." -ForegroundColor Yellow }
}

function Install-OpencodeSetup {
  Write-Host "`nInstalling OpenCode configuration with timeouts..." -ForegroundColor Yellow

  # --- 1. opencode.json ---
  $opencodeDir = "$env:USERPROFILE\.config\opencode"
  New-Item -ItemType Directory -Path $opencodeDir -Force | Out-Null
  $opencodeJson = @"
{
  "`$schema": "https://opencode.ai/config.json",
  "experimental": {
    "mcp_timeout": 300000
  },
  "mcp": {
    "github": {
      "type": "local",
      "command": ["npx", "-y", "@modelcontextprotocol/server-github"],
      "timeout": 300000,
      "env": {
        "GITHUB_PERSONAL_ACCESS_TOKEN": "env:GITHUB_PERSONAL_ACCESS_TOKEN"
      }
    },
    "playwright": {
      "type": "local",
      "command": ["npx", "-y", "@playwright/mcp"],
      "timeout": 300000,
      "enabled": true
    },
    "MongoDB": {
      "type": "local",
      "command": ["npx", "-y", "mongodb-mcp-server"],
      "timeout": 300000,
      "env": {
        "MDB_MCP_API_CLIENT_ID": "env:MDB_MCP_API_CLIENT_ID",
        "MDB_MCP_API_CLIENT_SECRET": "env:MDB_MCP_API_CLIENT_SECRET"
      },
      "enabled": true
    },
    "context7": {
      "type": "remote",
      "url": "https://mcp.context7.com/mcp",
      "headers": { "CONTEXT7_API_KEY": "{env:CONTEXT7_API_KEY}" },
      "enabled": true
    },
    "sentry": {
      "type": "remote",
      "url": "https://mcp.sentry.dev/mcp",
      "oauth": {},
      "enabled": false
    },
    "trello": {
      "type": "local",
      "command": ["npx", "-y", "@delorenj/mcp-server-trello"],
      "timeout": 300000,
      "env": {
        "TRELLO_API_KEY": "env:TRELLO_API_KEY",
        "TRELLO_TOKEN": "env:TRELLO_TOKEN"
      },
      "enabled": true
    },
    "slack": {
      "type": "local",
      "command": ["npx", "-y", "@modelcontextprotocol/server-slack"],
      "env": {
        "SLACK_BOT_TOKEN": "env:SLACK_BOT_TOKEN",
        "SLACK_TEAM_ID": "env:SLACK_TEAM_ID"
      },
      "enabled": false
    },
    "taiga": {
      "type": "local",
      "command": ["npx", "-y", "taiga-mcp-server"],
      "timeout": 300000,
      "env": {
        "TAIGA_API_URL": "env:TAIGA_API_URL",
        "TAIGA_USERNAME": "env:TAIGA_USERNAME",
        "TAIGA_PASSWORD": "env:TAIGA_PASSWORD"
      },
      "enabled": true
    },
    "figma": {
      "type": "local",
      "command": ["npx", "-y", "figma-developer-mcp", "--stdio"],
      "timeout": 300000,
      "env": {
        "FIGMA_API_KEY": "env:FIGMA_TOKEN"
      },
      "enabled": true
    }
  }
}
"@
  $opencodeJson | Set-Content -Path "$opencodeDir\opencode.json" -NoNewline
  Write-Host "  ~\.config\opencode\opencode.json [OK]" -ForegroundColor Green

  # --- 2. start-opencode.ps1 ---
  $scriptDir = "$env:USERPROFILE"
  $scriptContent = @'
$pkgs = @(
  "@modelcontextprotocol/server-github",
  "@playwright/mcp",
  "mongodb-mcp-server",
  "@delorenj/mcp-server-trello",
  "taiga-mcp-server",
  "figma-developer-mcp"
)

Write-Host "=== Pre-heating MCP servers ===" -ForegroundColor Cyan

foreach ($pkg in $pkgs) {
  Write-Host "  $pkg ... " -NoNewline
  npm cache add $pkg 2>$null
  Write-Host "OK" -ForegroundColor Green
}

Write-Host ""
Write-Host "Starting opencode..." -ForegroundColor Cyan
opencode
'@
  $scriptContent | Set-Content -Path "$scriptDir\start-opencode.ps1" -NoNewline
  Write-Host "  $scriptDir\start-opencode.ps1 [OK]" -ForegroundColor Green

  # --- 3. VSCode keybindings.json ---
  $vscodeUserDir = "$env:APPDATA\Code\User"
  New-Item -ItemType Directory -Path $vscodeUserDir -Force | Out-Null
  $keybindings = @'
[
  {
    "key": "ctrl+p",
    "command": "-workbench.action.quickOpen"
  },
  {
    "key": "ctrl+p",
    "command": "workbench.action.quickOpen",
    "when": "!terminalFocus"
  }
]
'@
  $keybindingsPath = "$vscodeUserDir\keybindings.json"
  if (-not (Test-Path $keybindingsPath)) {
    $keybindings | Set-Content -Path $keybindingsPath -NoNewline
    Write-Host "  VSCode keybindings.json [OK]" -ForegroundColor Green
  } else {
    Write-Host "  VSCode keybindings.json [ALREADY EXISTS, check it]" -ForegroundColor Yellow
  }

  # --- 4. Pre-cache npm packages ---
  Write-Host "`nPre-caching npm packages for MCPs..." -ForegroundColor Yellow
  $pkgs = @(
    "@modelcontextprotocol/server-github",
    "@playwright/mcp",
    "mongodb-mcp-server",
    "@delorenj/mcp-server-trello",
    "taiga-mcp-server",
    "figma-developer-mcp"
  )
  foreach ($pkg in $pkgs) {
    npm cache add $pkg 2>&1 | Out-Null
  }
  Write-Host "  npm cache [OK]" -ForegroundColor Green

  # --- 5. Add %USERPROFILE% to PATH (make start-opencode.ps1 global) ---
  Add-UserProfileToPath
}

# ============================================================
# PATH MANAGEMENT — Make start-opencode.ps1 accessible globally
# ============================================================

function Add-UserProfileToPath {
  $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
  $targetDir = $env:USERPROFILE
  if ($userPath -notlike "*$targetDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$userPath;$targetDir", "User")
    Write-Host "  %USERPROFILE% added to User PATH [OK]" -ForegroundColor Green
  } else {
    Write-Host "  %USERPROFILE% already in PATH [OK]" -ForegroundColor Green
  }
}

# ============================================================
# MONGODB CONNECTION STRING MANAGEMENT
# ============================================================

function Get-MongoURIs {
  $regProps = Get-ItemProperty -Path "HKCU:\Environment" -ErrorAction SilentlyContinue
  $uriNames = $regProps.PSObject.Properties |
    Where-Object { $_.Name -like 'MDB_URI_*' } |
    Select-Object -ExpandProperty Name

  if ($null -eq $uriNames -or $uriNames.Count -eq 0) {
    Write-Host "`nNo MongoDB connection strings found (MDB_URI_*)." -ForegroundColor Yellow
    return @()
  }
  Write-Host "`nCurrent MongoDB Connection Strings:" -ForegroundColor Cyan
  Write-Host ("{0,-30} {1}" -f "NAME", "URI") -ForegroundColor Gray
  Write-Host ("{0,-30} {1}" -f "----", "---") -ForegroundColor Gray
  $result = @()
  foreach ($varName in $uriNames) {
    $name = $varName -replace '^MDB_URI_', ''
    $value = $regProps.$varName
    Write-Host ("{0,-30} {1}" -f $name, $value) -ForegroundColor White
    $result += @{ Name = $name; Value = $value }
  }
  return $result
}

function Add-MongoURI {
  param([string]$name, [string]$uri)
  if ([string]::IsNullOrWhiteSpace($name)) {
    Write-Host "ERROR: Name cannot be empty." -ForegroundColor Red
    return
  }
  if ([string]::IsNullOrWhiteSpace($uri)) {
    Write-Host "ERROR: URI cannot be empty." -ForegroundColor Red
    return
  }
  $varName = "MDB_URI_$($name.ToUpper())"
  try {
    [Environment]::SetEnvironmentVariable($varName, $uri, "User")
    Set-Item -Path "Env:$varName" -Value $uri -ErrorAction SilentlyContinue
    Write-Host "  $varName [OK]" -ForegroundColor Green
  } catch {
    Write-Host "  $varName [ERROR] $_" -ForegroundColor Red
  }
}

function Remove-MongoURI {
  param([string]$name)
  $varName = "MDB_URI_$($name.ToUpper())"
  try {
    [Environment]::SetEnvironmentVariable($varName, $null, "User")
    Remove-Item -Path "Env:$varName" -ErrorAction SilentlyContinue
    Write-Host "  $varName deleted" -ForegroundColor Red
  } catch {
    Write-Host "  $varName [ERROR] $_" -ForegroundColor Red
  }
}

function Show-MongoSubMenu {
  do {
    Clear-Host
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "   MongoDB Connection Strings               " -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "    [L]  LIST      Show all connection strings" -ForegroundColor Green
    Write-Host "    [A]  ADD       Add a new connection string" -ForegroundColor Cyan
    Write-Host "    [D]  DELETE    Remove a connection string" -ForegroundColor Red
    Write-Host "    [B]  BACK      Return to main menu" -ForegroundColor Gray
    Write-Host ""
    $input = Read-Host "Select option (L/A/D/B)"
    if ($null -eq $input) { Write-Host "`nNo terminal. Exiting..." -ForegroundColor Yellow; break }
    $choice = $input.ToUpper()

    switch ($choice) {
      'L' {
        Get-MongoURIs
        Write-Host "`nPress any key to continue..."
        $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        break
      }
      'A' {
        $dbName = Read-Host "Enter database name (e.g. RAVELLO_TURISMO)"
        $uri = Read-Host "Enter connection string (e.g. mongodb+srv://...)"
        if ([string]::IsNullOrWhiteSpace($dbName) -or [string]::IsNullOrWhiteSpace($uri)) {
          Write-Host "ERROR: Both name and URI are required." -ForegroundColor Red
        } else {
          Add-MongoURI -name $dbName -uri $uri
        }
        Write-Host "`nPress any key to continue..."
        $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        break
      }
      'D' {
        $uris = Get-MongoURIs
        if ($uris.Count -gt 0) {
          Write-Host ""
          for ($i = 0; $i -lt $uris.Count; $i++) {
            Write-Host ("  [{0}] {1}" -f ($i + 1), $uris[$i].Name)
          }
          Write-Host ""
          $idxStr = Read-Host "Enter number to delete"
          if ($idxStr -match '^\d+$') {
            $idx = [int]$idxStr - 1
            if ($idx -ge 0 -and $idx -lt $uris.Count) {
              Remove-MongoURI -name $uris[$idx].Name
            } else {
              Write-Host "Invalid number." -ForegroundColor Red
            }
          } else {
            Write-Host "Invalid input." -ForegroundColor Red
          }
        }
        Write-Host "`nPress any key to continue..."
        $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        break
      }
      'B' { break }
      default {
        Write-Host "Invalid option. Choose L, A, D, or B." -ForegroundColor Red
        Start-Sleep -Seconds 1
      }
    }
  } while ($choice -ne 'B')
}

# ============================================================
# NON-INTERACTIVE MODE (for AI / scripting)
# Skips pre-setup (npm install) for fast execution
# ============================================================

if ($ListMongoURIs) {
  Get-MongoURIs
  exit
}

if ($AddMongoURI -and $MongoURIValue) {
  Add-MongoURI -name $AddMongoURI -uri $MongoURIValue
  exit
}

if ($RemoveMongoURI) {
  Remove-MongoURI -name $RemoveMongoURI
  exit
}

# ============================================================
# PRE-SETUP: npm cache, global installs, execution policy
# Only runs in interactive mode (non-interactive exits above)
# ============================================================

Write-Host "Cleaning npm cache (prevents ECOMPROMISED errors)..." -ForegroundColor Yellow
Remove-Item -Path "$env:LOCALAPPDATA\npm-cache\*" -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "Installing MCP packages globally..." -ForegroundColor Yellow
npm install -g @playwright/mcp @delorenj/mcp-server-trello mongodb-mcp-server @modelcontextprotocol/server-github taiga-mcp-server figma-developer-mcp 2>&1 | Out-Null

Write-Host "Configuring ExecutionPolicy (prevents npx blocking)..." -ForegroundColor Yellow
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force

# ============================================================
# INTERACTIVE MODE
# ============================================================

do {
  Show-MainMenu
  $input = Read-Host "`nSelect option (S/M/B/C)"
  if ($null -eq $input) { Write-Host "`nNo interactive terminal. Exiting..." -ForegroundColor Yellow; break }
  $choice = $input.ToUpper()
  switch ($choice) {
    'S' { Set-Variables; Install-OpencodeSetup; break }
    'B' {
      $confirmInput = Read-Host "`nAre you sure you want to DELETE ALL variables? (Y/N)"
      if ($null -eq $confirmInput) { Write-Host "Operation cancelled." -ForegroundColor Gray; break }
      $confirm = $confirmInput.ToUpper()
      if ($confirm -eq 'Y') { Remove-Variables }
      else { Write-Host "Operation cancelled." -ForegroundColor Gray }
      break
    }
    'M' { Show-MongoSubMenu; break }
    'C' { Write-Host "`nNo changes. Exiting..." -ForegroundColor Gray; break }
    default {
      Write-Host "`nInvalid option. Choose S, M, B, or C." -ForegroundColor Red
      Start-Sleep -Seconds 1
    }
  }
} while ($choice -notin @('S', 'B', 'C'))
