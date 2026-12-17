param(
    [switch]$Preview,
    [string]$HerdrCommand = 'herdr'
)

$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$stateFile = Join-Path $project 'build/ci-reports/delivered.txt'
$inboxFile = Join-Path $project '.agent/inbox/ci.md'
$repo = 'vancuon1614/Hoczita'
$api = "https://api.github.com/repos/$repo/actions"
$headers = @{ Accept = 'application/vnd.github+json' }

$attempts = @( (Invoke-RestMethod -Uri "$api/workflows/flutter_ci.yml/runs?status=completed&per_page=50" -Headers $headers -TimeoutSec 20).workflow_runs )
if (-not (Test-Path -LiteralPath $stateFile)) {
    $attempts = @($attempts | Select-Object -First 1)
}
$delivered = @()
if (Test-Path -LiteralPath $stateFile) {
    $delivered = @(Get-Content -LiteralPath $stateFile)
}

foreach ($run in ($attempts | Sort-Object updated_at)) {
    $key = "$($run.id)/$($run.run_attempt)"
    if ($key -in $delivered) { continue }

    $pr = $run.pull_requests | Select-Object -First 1
    $source = if ($pr) { "PR #$($pr.number)" } else { "commit $($run.head_sha.Substring(0, 7))" }
    $jobs = (Invoke-RestMethod -Uri "$api/runs/$($run.id)/attempts/$($run.run_attempt)/jobs" -Headers $headers -TimeoutSec 20).jobs
    $job = $jobs | Where-Object name -eq 'Analyze and test' | Select-Object -First 1
    $details = ''
    if ($job) {
        $steps = $job.steps | Where-Object { $_.name -in @('Analyze', 'Run tests') -or $_.conclusion -eq 'failure' }
        $details = ($steps | ForEach-Object { "$($_.name): $($_.conclusion)" }) -join ', '
        try {
            $log = (Invoke-WebRequest -UseBasicParsing -Uri "$api/jobs/$($job.id)/logs" -Headers $headers -TimeoutSec 10).Content
            $counts = [regex]::Matches([string]$log, '\b\d+ tests? passed(?:, \d+ failed)?\b')
            if ($counts.Count) { $details += ". $($counts[$counts.Count - 1].Value)" }
        } catch {
            # Public runner logs may be unavailable or expired. Job results are still reported.
        }
    }
    $message = "[BAO CAO tu ci] Flutter CI #$($run.run_number), attempt $($run.run_attempt), ${source}: $($run.conclusion). $details https://github.com/$repo/actions/runs/$($run.id)"
    if ($Preview) { Write-Output $message; continue }

    New-Item -ItemType Directory -Force -Path (Split-Path $stateFile) | Out-Null
    if (-not (Test-Path -LiteralPath $stateFile)) { New-Item -ItemType File -Path $stateFile | Out-Null }
    try {
        $response = & $HerdrCommand agent prompt lead $message 2>&1
        if ($LASTEXITCODE -ne 0) { throw ($response -join ' ') }
    } catch {
        New-Item -ItemType Directory -Force -Path (Split-Path $inboxFile) | Out-Null
        if (-not (Test-Path -LiteralPath $inboxFile) -or -not (Select-String -LiteralPath $inboxFile -SimpleMatch "[$key]" -Quiet)) {
            Add-Content -LiteralPath $inboxFile -Value "- [$key] $message" -Encoding UTF8
        }
        throw
    }
    Add-Content -LiteralPath $stateFile -Value $key -Encoding ASCII
    Write-Output $message
}
