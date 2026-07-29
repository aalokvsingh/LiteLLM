param(
  [string]$BaseUrl = "http://localhost:4000",
  [double]$MonthlyBudget = 10,
  [int]$RpmLimit = 30,
  [int]$TpmLimit = 30000,
  [int]$MaxParallelRequests = 5
)

$envFile = Join-Path $PSScriptRoot "..\.env"
if (-not (Test-Path -LiteralPath $envFile)) { throw "Missing .env. Copy .env.example first." }
$masterLine = Get-Content -LiteralPath $envFile | Where-Object { $_ -match '^LITELLM_MASTER_KEY=' } | Select-Object -First 1
if (-not $masterLine) { throw "LITELLM_MASTER_KEY is missing from .env." }
$masterKey = $masterLine.Substring($masterLine.IndexOf('=') + 1)

$body = @{
  key_alias = "local-app"
  models = @("chat-free", "gemma-26b-free", "gemma-31b-free", "openrouter-free")
  max_budget = $MonthlyBudget
  budget_duration = "30d"
  rpm_limit = $RpmLimit
  tpm_limit = $TpmLimit
  max_parallel_requests = $MaxParallelRequests
} | ConvertTo-Json

Invoke-RestMethod -Method Post -Uri "$BaseUrl/key/generate" -Headers @{ Authorization = "Bearer $masterKey" } -ContentType "application/json" -Body $body
