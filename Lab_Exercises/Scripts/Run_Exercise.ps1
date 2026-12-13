param(
    [Parameter(Mandatory)]
    [string]$ExerciseScript
)

. (Join-Path $PSScriptRoot '..\..\Support\Daily_Log.ps1')
$log = $null
$result = 1
try {
    $log = Start-LabLog ([IO.Path]::GetFileNameWithoutExtension($ExerciseScript))
    Add-LabDiagnostic $log "Exercise script: $ExerciseScript"
    if (-not (Test-Path -LiteralPath $ExerciseScript -PathType Leaf)) {
        throw "Exercise script was not found: $ExerciseScript"
    }

    $shell = Join-Path $env:ProgramFiles 'mongosh\mongosh.exe'
    if (-not (Test-Path -LiteralPath $shell -PathType Leaf)) {
        $command = Get-Command mongosh.exe -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1
        $shell = $command.Source
    }
    if (-not $shell) {
        throw 'MongoDB Shell was not found. Run Installation\Install_MongoDB.bat first.'
    }

    $uri = 'mongodb://127.0.0.1:27017/?serverSelectionTimeoutMS=5000'
    $result = Invoke-LoggedMongoShell $log $shell @($uri, '--norc', '--quiet', '--file', $ExerciseScript)
} catch {
    Write-LabError $log $_
} finally {
    if ($log) {
        Stop-LabLog $log $result
    }
}
exit $result
