param(
    [string]$GitHubUrl,
    [string]$RunnerToken,
    [string]$RunnerName = "windows-$env:COMPUTERNAME"
)

$ErrorActionPreference = "Stop"

$RunnerDir = "C:\actions-runner"

New-Item -Path $RunnerDir -ItemType Directory -Force | Out-Null
Set-Location $RunnerDir

Invoke-WebRequest `
    -Uri "https://github.com/actions/runner/releases/download/v2.336.0/actions-runner-win-x64-2.336.0.zip" `
    -OutFile "runner.zip"

Expand-Archive -Path "runner.zip" -DestinationPath $RunnerDir -Force

.\config.cmd `
    --url $GitHubUrl `
    --token $RunnerToken `
    --name $RunnerName `
    --labels "windows,azure" `
    --unattended `
    --ephemeral

.\run.cmd