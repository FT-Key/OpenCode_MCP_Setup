# Setup Guide for a New PC — OpenCode + MCP Servers

> **IMPORTANT**: This directory contains real credentials in `credentials.ps1`.
> Do NOT commit or share it. The file is meant to be edited by each user
> with their own values before running the script.

---

## 1. OpenCode Global Configuration

Create `~\.config\opencode\opencode.json` with the following content:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "experimental": {
    "mcp_timeout": 300000
  },
  "mcp": {
    "github": {
      "type": "local",
      "command": ["npx", "-y", "@modelcontextprotocol/server-github"],
      "timeout": 300000,
      "environment": {
        "GITHUB_PERSONAL_ACCESS_TOKEN": "{env:GITHUB_PERSONAL_ACCESS_TOKEN}"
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
      "environment": {
        "MDB_MCP_API_CLIENT_ID": "{env:MDB_MCP_API_CLIENT_ID}",
        "MDB_MCP_API_CLIENT_SECRET": "{env:MDB_MCP_API_CLIENT_SECRET}"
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
      "environment": {
        "TRELLO_API_KEY": "{env:TRELLO_API_KEY}",
        "TRELLO_TOKEN": "{env:TRELLO_TOKEN}"
      },
      "enabled": true
    },
    "slack": {
      "type": "local",
      "command": ["npx", "-y", "@modelcontextprotocol/server-slack"],
      "environment": {
        "SLACK_BOT_TOKEN": "{env:SLACK_BOT_TOKEN}",
        "SLACK_TEAM_ID": "{env:SLACK_TEAM_ID}"
      },
      "enabled": false
    },
    "taiga": {
      "type": "local",
      "command": ["npx", "-y", "taiga-mcp-server"],
      "timeout": 300000,
      "environment": {
        "TAIGA_API_URL": "{env:TAIGA_API_URL}",
        "TAIGA_USERNAME": "{env:TAIGA_USERNAME}",
        "TAIGA_PASSWORD": "{env:TAIGA_PASSWORD}"
      },
      "enabled": true
    },
    "figma": {
      "type": "local",
      "command": ["npx", "-y", "figma-developer-mcp", "--stdio"],
      "timeout": 300000,
      "environment": {
        "FIGMA_API_KEY": "{env:FIGMA_TOKEN}"
      },
      "enabled": true
    }
  }
}
```

To create it directly:

```powershell
New-Item -ItemType Directory -Path "$env:USERPROFILE\.config\opencode" -Force
# Then paste the JSON above into:
#   $env:USERPROFILE\.config\opencode\opencode.json
```

The `[S] SET ALL` option in `setup-env.ps1` does this automatically.

---

## 2. Environment Variables — Setup Script

This directory contains two files:

| File | Purpose |
|------|---------|
| `credentials.ps1` | **Your secrets** — API keys, tokens, passwords. Edit this file with your own values. |
| `setup-env.ps1` | The script that reads `credentials.ps1` and sets everything up. |

### How to use

1. **Edit `credentials.ps1`** — replace the placeholder values with your own:
   - GitHub Personal Access Token
   - MongoDB Atlas API client ID + secret
   - Context7 API key
   - Trello API key + token
   - Slack tokens (optional)
   - Taiga URL, username, and password
   - Google Drive Client ID + Client Secret (del JSON de OAuth, ver sección 10)
   - Figma Personal Access Token (`FIGMA_TOKEN`, ver sección 11)

2. **Run the script:**

```powershell
.\setup-env.ps1
```

3. **Choose `[S] SET ALL`** from the menu. The script will:
   - Set all environment variables (scope: User)
   - Create `~\.config\opencode\opencode.json` with timeouts
   - Create `~\start-opencode.ps1` startup script
   - Configure VSCode keybindings (Ctrl+P passthrough)
   - Pre-cache npm MCP packages

4. **Close and reopen** your terminal for the changes to take effect.

> ⚠️ **Important — VSCode users:** If you use the "⚡ Opencode" terminal profile inside VSCode, you must **close and reopen VSCode entirely** after setting/changing environment variables. VSCode caches environment variables when it starts, and terminal profiles inherit that cached snapshot. Closing just the terminal tab is not enough. See [5.1 — Terminal Profile](#51-terminal-profile--opencode-in-vscode) and [8.2 — VSCode cachea variables de entorno](#82-vscode-cachea-variables-de-entorno).

> **For a new user**: just edit `credentials.ps1` with your own API keys
> and run the script. Everything else is automatic.

---

## 3. MongoDB Connection Strings — Multiple Databases

The MCP `mongodb-mcp-server` uses **Atlas API credentials** (`MDB_MCP_API_CLIENT_ID` / `MDB_MCP_API_CLIENT_SECRET`) for cluster management (listing projects, creating resources, etc.).

To **query data** from a specific database, you need a connection string (e.g., `mongodb+srv://user:pass@cluster.mongodb.net`). These are stored as **separate environment variables** using the convention:

```
MDB_URI_YOURNAME=mongodb+srv://user:pass@cluster.mongodb.net
```

### Adding connection strings

**Option A — Interactive menu:**

Run `.\setup-env.ps1` and select `[M] MANAGE DB`:

```
[M] MANAGE DB   →  [L] LIST all
                    [A] ADD new
                    [D] DELETE one
                    [B] BACK
```

**Option B — Via AI assistant:**

Simply tell the AI:
> "Add the connection string for my RollingVet database"

The AI will execute:
```powershell
.\setup-env.ps1 -AddMongoURI "ROLLINGVET" "mongodb+srv://user:pass@cluster.mongodb.net"
```

You can also use the parameters directly:
```powershell
.\setup-env.ps1 -AddMongoURI "ROLLINGVET" "mongodb+srv://user:pass@..."
.\setup-env.ps1 -RemoveMongoURI "ROLLINGVET"
.\setup-env.ps1 -ListMongoURIs
```

### How the AI discovers databases

When you say "Connect to the RollingVet database", the AI:

1. Runs `Get-ChildItem Env:MDB_URI_ROLLINGVET`
2. Gets the connection string value
3. Calls `MongoDB_connect("connection_string")`
4. You're connected — no manual search, no `.env` file hunting

### No changes needed in opencode.json

The `MDB_URI_*` variables are **not** listed in `opencode.json`. They are discovered dynamically at runtime by the AI. This means you can add, remove, or rename databases without ever touching the configuration file.

---

## 4. Taiga Authentication

### The issue

You have `TAIGA_USERNAME` and `TAIGA_PASSWORD` set as environment variables,
and they are passed to the `taiga-mcp-server` process. However, **the server
still asks for authentication** when you try to use Taiga.

### Why this happens

The `taiga-mcp-server` package receives the credentials via environment
variables but **does not automatically log in** when it starts. Instead, it
exposes a `taiga_authenticate` tool that must be called explicitly to create
a session token.

### The fix

When you want to work with Taiga, simply tell the AI:

> "Authenticate me on Taiga"

The AI will call `taiga_authenticate(username, password)` using the
credentials from the environment variables. Once authenticated,
all Taiga operations (issues, user stories, sprints, etc.) will work
for the rest of the session.

### Note

This is **not a misconfiguration** — it is a design limitation of the
`taiga-mcp-server` package. The environment variables are still necessary;
they just don't trigger an automatic login on server startup.

---

## 5. Hotload System — Bootstrap Flow

The hotload system ensures MCP servers connect **reliably every time**, without timeouts. It works by pre-loading everything (npm packages, environment variables) **before** OpenCode launches, so when OpenCode spawns the MCP child processes, they are ready instantly.

### 5.1. Terminal Profile "⚡ Opencode" in VSCode

In `%APPDATA%\Code\User\settings.json`, add a terminal profile that runs the hotload bootstrap script:

```json
{
  "terminal.integrated.profiles.windows": {
    "⚡ Opencode": {
      "path": "powershell.exe",
      "args": ["-NoExit", "-ExecutionPolicy", "Bypass", "-File", "C:\\Users\\sandr\\start-opencode.ps1"],
      "icon": "zap"
    }
  }
}
```

| Setting | What it does |
|---------|-------------|
| `path: powershell.exe` | Uses PowerShell as the shell |
| `-NoExit` | Keeps terminal open after the script ends |
| `-ExecutionPolicy Bypass` | **Bypass** — allows the script to run even if PowerShell's execution policy would block it |
| `-File start-opencode.ps1` | Runs the hotload bootstrap script |

> ⚠️ **VSCode cachea las variables de entorno** al iniciar su proceso. Los terminales que lanza (incluyendo este profile) heredan ese snapshot congelado. Si agregas o cambias una variable de entorno con `[S] SET ALL`, los cambios **no** se reflejarán en el profile "⚡ Opencode" hasta que **cierres y vuelvas a abrir VSCode por completo**. No basta con cerrar la pestaña del terminal.

### 5.2. Free Ctrl+P for OpenCode

VSCode intercepts `Ctrl+P` (Go to File) before it reaches the terminal. To let OpenCode use it:

Create or edit `%APPDATA%\Code\User\keybindings.json`:

```json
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
```

This removes the default `Ctrl+P` binding and re-adds it only when you are **not** focused on the terminal. OpenCode can then receive it without interference.

### 5.3. How the Hotload Works

```
┌─────────────────────────────────────────────────────────┐
│  VSCode Terminal ("⚡ Opencode" profile)                │
│  powershell -ExecutionPolicy Bypass start-opencode.ps1  │
└────────────────────┬────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────┐
│  start-opencode.ps1:                                    │
│                                                         │
│  1. Pre-caches all npm MCP packages into local cache    │
│     → npm cache add @modelcontextprotocol/server-github │
│     → npm cache add @playwright/mcp                     │
│     → npm cache add mongodb-mcp-server                  │
│     → npm cache add @delorenj/mcp-server-trello         │
│     → npm cache add taiga-mcp-server                    │
│                                                         │
│  2. Launches: opencode                                  │
└────────────────────┬────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────┐
│  opencode CLI                                           │
│  Reads opencode.json → spawns MCP servers via npx -y    │
│  Passes env vars to each child process:                 │
│    "environment": { "VAR": "{env:VAR}" }                │
└────────────────────┬────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────┐
│  MCP Servers (child processes)                          │
│  • Already cached → start instantly (ms, not seconds)   │
│  • Receive all env vars from parent process             │
│  • No timeout, no download delay                        │
└─────────────────────────────────────────────────────────┘
```

**Why this fixes intermittent MCP connections:**

| Problem | How the hotload fixes it |
|---------|------------------------|
| `npx -y` downloads packages at startup → timeout | Packages pre-cached by `npm cache add` before opencode starts |
| Execution policy blocks `npx` | `-ExecutionPolicy Bypass` allows everything |
| Env vars not available to MCP child processes | `opencode.json` passes them via `"environment": { "VAR": "{env:VAR}" }` |
| Terminal closes on error | `-NoExit` keeps it open to see error messages |

### 5.4. The Bootstrap File: `start-opencode.ps1`

Located at `C:\Users\sandr\start-opencode.ps1`:

```powershell
$pkgs = @(
  "@modelcontextprotocol/server-github",
  "@playwright/mcp",
  "mongodb-mcp-server",
  "@delorenj/mcp-server-trello",
  "taiga-mcp-server"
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
```

**What each part does:**

| Line(s) | Purpose |
|---------|---------|
| `$pkgs = @(...)` | Lists all MCP npm packages to pre-cache |
| `npm cache add $pkg` | Downloads each package into npm's local cache **now**, so `npx -y` later loads instantly |
| `2>$null` | Suppresses npm warnings (keeps output clean) |
| `opencode` | Launches the OpenCode CLI after pre-heating |

---

## 6. Verification

Open OpenCode from VSCode using the "⚡ Opencode" profile, or directly:

```powershell
.\start-opencode.ps1
```

Inside OpenCode, verify that the MCP servers are active by asking the assistant to run a tool from any of the configured servers (GitHub, Trello, MongoDB, etc.).

---

## 7. Troubleshooting — MCP

### 7.1. Error "npm error ECOMPROMISED" (Lock compromised)

If a local MCP fails with this error, the npm cache is corrupted. Clean both cache folders:

```powershell
Remove-Item -Path "$env:LOCALAPPDATA\npm-cache\*" -Recurse -Force
```

### 7.2. GitHub error: "Cannot find package 'node-domexception'"

The `_npx` cache was downloaded incompletely. Clean it specifically:

```powershell
Remove-Item -Path "$env:LOCALAPPDATA\npm-cache\_npx" -Recurse -Force
```

Then restart OpenCode. With global installation (already done by `setup-env.ps1`), this should not recur.

### 7.3. Taiga / MCP timeout: "Operation timed out after 30000ms"

MCP servers take time to start with `npx -y` because npm needs to download and compile each package. Solutions:

**Solution 1 — Extended timeout in `opencode.json` (recommended):**
```json
{
  "experimental": { "mcp_timeout": 300000 },
  "mcp": {
    "taiga": {
      "type": "local",
      "command": ["npx", "-y", "taiga-mcp-server"],
      "timeout": 300000,
      ...
    }
  }
}
```

**Solution 2 — Pre-cache with `start-opencode.ps1`:**
The script runs `npm cache add` for each package before launching opencode.

**Solution 3 — Global installation** (already done by `setup-env.ps1`):
```powershell
npm install -g taiga-mcp-server
```

### 7.4. Execution policy blocks npx

PowerShell restricts script execution. Allow npm/npx:

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
Get-ExecutionPolicy
```

### 7.5. MCP conecta pero Figma da "Connection closed" (código -32000)

**Causa:** VSCode cachea las variables de entorno al iniciar. Si `FIGMA_TOKEN` se agregó o cambió después de abrir VSCode, el terminal "⚡ Opencode" hereda el valor antiguo o vacío.

**Solución — cerrar VSCode por completo y volver a abrirlo.** No basta con cerrar la pestaña del terminal ni con abrir un nuevo terminal — VSCode es un solo proceso que congela las variables al arrancar.

**Verificación rápida** (dentro del terminal "⚡ Opencode"):
```powershell
Get-ChildItem Env:FIGMA_TOKEN
```
Si no aparece, el problema es ese.

**Alternativa sin reiniciar VSCode:** Agregar la variable directamente en el `args` del profile de terminal en `settings.json`:
```json
{
  "terminal.integrated.profiles.windows": {
    "⚡ Opencode": {
      "path": "powershell.exe",
      "args": [
        "-NoExit", "-ExecutionPolicy", "Bypass",
        "-Command", "$env:FIGMA_TOKEN='figd_tu_token_aqui'; & 'C:\\Users\\sandr\\start-opencode.ps1'"
      ],
      "icon": "zap"
    }
  }
}
```

---

## 8. Maintenance

- If a key expires or changes, update it in `credentials.ps1` and re-run `.\setup-env.ps1`.
- To sync between PCs securely, use a password manager (Bitwarden, 1Password) instead of manually copying `credentials.ps1`.
- If sharing setup with someone else, **never** include `credentials.ps1` — give them a blank template.
- `credentials.ps1` should be in `.gitignore` if this directory is version-controlled.

---

## 9. Workflow with the AI Assistant

Here are common tasks and how the AI handles them:

| You say | The AI does |
|---------|------------|
| "Authenticate me on Taiga" | Calls `taiga_authenticate(username, password)` using env vars |
| "Authenticate me on Google Drive" | Runs `opencode mcp auth google-drive` to start OAuth flow |
| "Show my Google Drive files" | Uses `google-drive` MCP tools to list/search files |
| "Connect to my RollingVet database" | Finds `MDB_URI_ROLLINGVET` env var and calls `MongoDB_connect(uri)` |
| "Connect to my Ravello database" | Finds `MDB_URI_RAVELLO` env var and connects |
| "Add the connection string for my new project" | Runs `.\setup-env.ps1 -AddMongoURI "PROJECT" "uri..."` |
| "List all available databases" | Runs `Get-ChildItem Env:MDB_URI_*` and shows them |
| "Remove the X database connection" | Runs `.\setup-env.ps1 -RemoveMongoURI "X"` |
| "Show me all environment variables" | Lists all relevant MCP-related env vars |

### Quick reference — Non-interactive script parameters

```powershell
# Add or update a MongoDB connection string
.\setup-env.ps1 -AddMongoURI "NAME" "mongodb+srv://..."

# Remove a connection string
.\setup-env.ps1 -RemoveMongoURI "NAME"

# List all stored connection strings
.\setup-env.ps1 -ListMongoURIs
```

---

## 10. Google Drive MCP

The Google Drive MCP server lets you browse, search, read, create, and delete files on Google Drive directly from OpenCode.

### How it works

Unlike local MCPs (GitHub, MongoDB, etc.), Google Drive is a **remote** MCP that uses **OAuth 2.0** for authentication. OpenCode handles the OAuth flow automatically — you just need to authorize once in your browser.

### 10.1. Prerequisites (Google Cloud Console)

You need an **OAuth 2.0 Client ID** (type: Desktop app) from Google Cloud Console.

**Step 1 — Create a project:**
- Go to https://console.cloud.google.com/
- Create a new project (e.g. `opencode-drive-mcp`)

**Step 2 — Enable the required APIs:**
```powershell
gcloud services enable drive.googleapis.com --project=TU_PROYECTO_ID
gcloud services enable drivemcp.googleapis.com --project=TU_PROYECTO_ID
```

**Step 3 — Configure OAuth consent screen:**
- In Google Cloud Console, go to **Google Auth Platform > Branding**
- App name: `OpenCode Drive MCP`
- User type: **External** (for personal accounts)
- Fill in required fields (support email, contact email)
- Go to **Data Access > Add or Remove Scopes** and add:
  - `https://www.googleapis.com/auth/drive` (full access — recommended)
  - *Alternativa restrictiva:* `https://www.googleapis.com/auth/drive.file` (solo archivos creados por la app)
- Go to **Audience > Test users** and add your Google email

**Step 4 — Create OAuth client:**
- Go to **Google Auth Platform > Clients > Create Client**
- Application type: **Desktop app**
- Name: `OpenCode Drive MCP`
- Click **Create**
- **Download the JSON** or copy the **Client ID** and **Client Secret** immediately

**Step 5 — Add credentials to `credentials.ps1`:**
Add these lines to `credentials.ps1`:
```powershell
# --- Google Drive (OAuth Desktop App) ---
$GOOGLE_CLIENT_ID            = "EL_CLIENT_ID_DEL_JSON"
$GOOGLE_CLIENT_SECRET        = "EL_CLIENT_SECRET_DEL_JSON"
```

Then run `.\setup-env.ps1` and choose `[S] SET ALL` to save them as environment variables.

### 10.2. Configuration in `opencode.json`

Add this entry inside the `"mcp"` block:

```json
"google-drive": {
  "type": "remote",
  "url": "https://drivemcp.googleapis.com/mcp/v1",
  "oauth": {
    "clientId": "{env:GOOGLE_CLIENT_ID}",
    "clientSecret": "{env:GOOGLE_CLIENT_SECRET}",
    "scope": "https://www.googleapis.com/auth/drive"
  },
  "enabled": true
}
```

> **Note:** `clientId` y `clientSecret` referencian variables de entorno con la sintaxis `{env:...}` (opencode las sustituye al cargar el config). Los valores `$GOOGLE_CLIENT_ID` y `$GOOGLE_CLIENT_SECRET` se guardan en `credentials.ps1`. Este bloque solo se agrega automáticamente por `[S] SET ALL` cuando `$GOOGLE_CLIENT_ID` no está vacío.

The `[S] SET ALL` option in `setup-env.ps1` adds this automatically.

### 10.3. Authentication

Make sure the environment variables are set (they are loaded from `credentials.ps1` by `setup-env.ps1`):

```powershell
# Verify they're set
Get-ChildItem Env:GOOGLE_CLIENT_ID, Env:GOOGLE_CLIENT_SECRET
```

Then run this command in your terminal **once** (or whenever the token expires):

```powershell
opencode mcp auth google-drive
```

This will:
1. Open your browser
2. Ask you to sign in to Google
3. Request the Drive permissions you configured
4. Redirect to localhost with an auth code
5. OpenCode captures the code and saves the token

After this, the MCP is ready to use.

### 10.4. Verification

```powershell
opencode mcp list
```

You should see `google-drive` in the list with status `connected`.

### 10.5. Available tools

Once authenticated, the AI can use these tools:

| Tool | Purpose |
|------|---------|
| `search_files` | Search files in Google Drive |
| `read_file_content` | Read content of a file |
| `create_file` | Create a new file |
| `update_file` | Update an existing file |
| `delete_file` | Delete a file |
| `list_files` | List files in a folder |

### 10.6. Troubleshooting

**Problem:** `opencode mcp auth google-drive` fails or browser doesn't open.

**Solution:** Make sure the OAuth client is type **Desktop app**. Web application clients require a public redirect URI which OpenCode cannot provide.

**Problem:** Token expired or revoked.

**Solution:** Re-run `opencode mcp auth google-drive` to re-authenticate.

---

## 11. Figma MCP Server (Framelink — Personal Access Token)

Este MCP permite que OpenCode acceda a tus diseños de Figma para generar código preciso, consultar capas, estilos y assets directamente desde el archivo de diseño. Usa la API REST de Figma con un **Personal Access Token** (PAT), funciona con cuentas gratuitas y no necesita Dev Mode.

### 11.1. Cómo obtener el Personal Access Token (PAT)

<details>
<summary><strong>Guía paso a paso — expandir</strong></summary>

1. Abre [Figma](https://www.figma.com) e inicia sesión
2. Haz click en tu foto de perfil (esquina superior izquierda) → **Settings**
3. Ve a la pestaña **Security**
4. Desplázate hasta **Personal access tokens**
5. Click en **Generate new token**
6. Ponle un nombre (ej: `opencode-mcp`)
7. Selecciona los alcances (scopes):
   - ✅ **File content** (necesario para leer diseños)
   - ✅ **Comments** (opcional, para leer/comentar)
8. Copia el token **inmediatamente** — empieza con `figd_` y solo se muestra una vez
9. Pégalo en `credentials.ps1` como valor de `$FIGMA_TOKEN`

![Figma Settings → Security → Personal access tokens](https://help.figma.com/hc/article_attachments/23525949822359)
</details>

### 11.2. Cómo funciona

| Aspecto | Detalle |
|---------|---------|
| Tipo | Local (stdio) |
| Comando | `npx figma-developer-mcp --stdio` |
| Auth | Personal Access Token (`FIGMA_TOKEN`) |
| Requisito | Cuenta Figma **gratuita** (no necesita Dev Mode) |
| npm package | `figma-developer-mcp` |

### 11.3. Configuración

**Paso 1 — `credentials.ps1`:**

Agrega tu token (generado arriba):

```powershell
# --- Figma (Personal Access Token) ---
# Generate at: Figma → Settings → Security → Personal access tokens → Generate new token
$FIGMA_TOKEN = "figd_tu_token_aqui"
```

**Paso 2 — `setup-env.ps1` lo aplica automáticamente con `[S] SET ALL`:**

- Setea `FIGMA_TOKEN` como variable de entorno de Windows (User scope)
- Agrega el MCP local a `opencode.json`
- Instala `figma-developer-mcp` globalmente con npm
- Lo incluye en el pre-cache de `start-opencode.ps1`

El bloque que se genera en `opencode.json` es:

```json
"figma": {
  "type": "local",
  "command": ["npx", "-y", "figma-developer-mcp", "--stdio"],
  "timeout": 300000,
  "environment": {
    "FIGMA_API_KEY": "{env:FIGMA_TOKEN}"
  },
  "enabled": true
}
```

> **Nota 1:** El flag `--stdio` es necesario para forzar el transporte stdio en lugar de SSE.
> **Nota 2:** La clave `"FIGMA_API_KEY"` (izquierda) es el nombre que el servidor MCP espera. El valor `"{env:FIGMA_TOKEN}"` (derecha) le dice a OpenCode que sustituya la variable de entorno del sistema llamada `FIGMA_TOKEN`. Así puedes llamarla `FIGMA_TOKEN` en tu sistema y el MCP sigue funcionando.

### 11.4. Verificación

Una vez ejecutado `[S] SET ALL` y reiniciado OpenCode:

```powershell
opencode mcp list
```

Deberías ver `figma` en la lista con estado `connected`.

### 11.5. Tools disponibles

Una vez conectado, el asistente puede usar estas herramientas:

| Tool | Descripción |
|------|-------------|
| `get_figma_data` | Obtener estructura completa de capas, estilos y props de un archivo Figma |
| `download_figma_images` | Descargar imágenes de nodos seleccionados |

### 11.6. Uso típico

Pega un link de un frame de Figma en la conversación (click derecho → Copy link to selection):

> "Ayúdame a implementar este diseño en React con Tailwind: [link de Figma]"

O simplemente:

> "Obtén los datos del archivo Figma con key abc123 y dime qué componentes tiene"

### 11.7. Troubleshooting

**Problema:** Error "401 Unauthorized" o "Invalid Personal Access Token".

**Solución:** El token expiró o es incorrecto. Genera uno nuevo en Figma → Settings → Security y actualiza `credentials.ps1`. Luego re-ejecuta `[S] SET ALL`.

**Problema:** Error 429 (rate limit).

**Solución:** Figma limita a ~200 requests/minuto con PAT. Si trabajas con archivos muy grandes, espacia las consultas. El límite se renueva cada minuto.

**Problema:** El MCP no aparece en la lista.

**Solución:** Verifica que `FIGMA_TOKEN` esté seteada como variable de entorno:

```powershell
Get-ChildItem Env:FIGMA_TOKEN
```

Si no aparece, re-ejecuta `[S] SET ALL`.

---

## 12. Global PATH — `start-opencode.psl` desde cualquier terminal

El `[S] SET ALL` también agrega `%USERPROFILE%` a las variables de entorno PATH del usuario. Esto permite ejecutar:

```powershell
start-opencode.ps1
```

Desde cualquier terminal, sin necesidad de navegar hasta `~` o escribir la ruta completa.

El script hace:
1. Pre-calienta los paquetes npm de los MCP locales
2. Lanza `opencode`

Para usar desde VSCode, configura el perfil de terminal "⚡ Opencode" (ver sección 5.1).
