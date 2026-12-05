param(
    [Parameter(Mandatory = $true)]
    [string] $ToolName,
    [hashtable] $Arguments = @{}
)

$mcpPath = Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) ".cursor\mcp.json"
if (-not (Test-Path $mcpPath)) {
    throw "Missing $mcpPath"
}

$cfg = Get-Content $mcpPath -Raw | ConvertFrom-Json
$server = $cfg.mcpServers.potassium
$url = $server.url
$token = $server.headers.Authorization

$headers = @{
    Authorization = $token
    Accept        = "application/json, text/event-stream"
}

$payload = @{
    jsonrpc = "2.0"
    id      = 1
    method  = "tools/call"
    params  = @{
        name      = $ToolName
        arguments = $Arguments
    }
} | ConvertTo-Json -Depth 10 -Compress

$response = Invoke-WebRequest -Uri $url -Method POST -Headers $headers -Body $payload -ContentType "application/json" -UseBasicParsing
$response.Content