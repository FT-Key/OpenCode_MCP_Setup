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
