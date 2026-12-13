function Start-LabLog([string]$Label) {
    $retentionDays = 2
    if ($env:MONGODB_LAB_LOG_RETENTION_DAYS -and
        (-not [int]::TryParse($env:MONGODB_LAB_LOG_RETENTION_DAYS, [ref]$retentionDays) -or
         $retentionDays -lt 1 -or $retentionDays -gt 365)) {
        throw 'MONGODB_LAB_LOG_RETENTION_DAYS must be a whole number from 1 to 365.'
    }

    $directory = $env:MONGODB_LAB_LOG_DIR
    if (-not $directory) {
        $directory = Join-Path (Split-Path -Parent $PSScriptRoot) 'Logs'
    }
    $directory = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($directory)
    New-Item -ItemType Directory -Path $directory -Force -ErrorAction Stop | Out-Null

    $transcript = Join-Path ([IO.Path]::GetTempPath()) "MongoDB_Lab_$([guid]::NewGuid()).tmp"
    Start-Transcript -LiteralPath $transcript -ErrorAction Stop | Out-Null
    Write-Host "=== $Label | $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==="
    $log = @{
        Directory = $directory
        RetentionDays = $retentionDays
        Transcript = $transcript
        StartedAt = Get-Date
        Diagnostics = [Collections.Generic.List[string]]::new()
    }
    Add-LabDiagnostic $log "PowerShell $($PSVersionTable.PSVersion); working directory: $($PWD.Path)"
    Add-LabDiagnostic $log "Log directory: $directory; retention: $retentionDays calendar day(s)"
    return $log
}

function Add-LabDiagnostic($Log, [string]$Message) {
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff zzz'
    $Log.Diagnostics.Add("[$timestamp] $Message")
}

function Write-LabError($Log, [System.Management.Automation.ErrorRecord]$Record) {
    Write-Host "[ERROR] $($Record.Exception.Message)" -ForegroundColor Red
    if ($Log) {
        Add-LabDiagnostic $Log (@"
PowerShell error: $($Record.FullyQualifiedErrorId)
Category: $($Record.CategoryInfo)
Location: $($Record.InvocationInfo.PositionMessage)
Script stack:
$($Record.ScriptStackTrace)
Exception:
$($Record.Exception.ToString())
"@)
    }
}

function Invoke-LoggedMongoShell($Log, [string]$Executable, [string[]]$Arguments) {
    Add-LabDiagnostic $Log "Running $Executable with arguments: $($Arguments -join ' ')"
    # Windows PowerShell represents native stderr as error records. Capture it without aborting the pipeline.
    $ErrorActionPreference = 'Continue'
    # If the process cannot start, do not report a previous program's exit code.
    $global:LASTEXITCODE = 1
    & $Executable @Arguments 2>&1 | ForEach-Object {
        Write-Host "$_"
        if ($_ -is [System.Management.Automation.ErrorRecord]) {
            Add-LabDiagnostic $Log "mongosh stderr: $_"
        }
    }
    $exitCode = $global:LASTEXITCODE
    Add-LabDiagnostic $Log "mongosh exit code: $exitCode"
    return $exitCode
}

function Add-LabLogEntry([string]$Path, [string]$Entry) {
    $encoding = [Text.UTF8Encoding]::new($false)
    for ($attempt = 1; $attempt -le 20; $attempt++) {
        try {
            [IO.File]::AppendAllText($Path, $Entry, $encoding)
            return
        } catch [IO.IOException] {
            # Another launcher, possibly running as a different user, can be appending.
            $errorCode = $_.Exception.GetBaseException().HResult -band 0xFFFF
            if ($attempt -eq 20 -or $errorCode -notin (32, 33)) {
                throw
            }
            Start-Sleep -Milliseconds 100
        }
    }
}

function Stop-LabLog($Log, [int]$ExitCode) {
    try {
        Write-Host "Exit code: $ExitCode"
        Stop-Transcript -ErrorAction Stop | Out-Null
        $duration = (Get-Date) - $Log.StartedAt
        Add-LabDiagnostic $Log "Run finished in $([math]::Round($duration.TotalSeconds, 2)) seconds; exit code: $ExitCode"
        $details = $Log.Diagnostics -join [Environment]::NewLine
        [IO.File]::AppendAllText($Log.Transcript, "`r`n--- Detailed diagnostics ---`r`n$details`r`n")
        $today = (Get-Date).Date
        $dateText = $today.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
        $dailyPath = Join-Path $Log.Directory "MongoDB_Lab_$dateText.log"
        $entry = [IO.File]::ReadAllText($Log.Transcript)
        Add-LabLogEntry $dailyPath ($entry + [Environment]::NewLine)
        Remove-Item -LiteralPath $Log.Transcript -ErrorAction Stop
        Write-Host "Log: $dailyPath"

        $cutoff = $today.AddDays(1 - $Log.RetentionDays)
        Get-ChildItem -LiteralPath $Log.Directory -File -Filter 'MongoDB_Lab_????-??-??.log' -ErrorAction Stop |
            ForEach-Object {
                $fileDate = [datetime]::MinValue
                if ($_.BaseName -match '^MongoDB_Lab_(\d{4}-\d{2}-\d{2})$' -and
                    [datetime]::TryParseExact($Matches[1], 'yyyy-MM-dd',
                        [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$fileDate) -and
                    $fileDate -lt $cutoff) {
                    [IO.File]::Delete($_.FullName)
                }
            }
    } catch {
        Write-Warning "Daily log processing failed: $($_.Exception.Message)"
        if (Test-Path -LiteralPath $Log.Transcript) {
            Write-Warning "This run's transcript is at '$($Log.Transcript)'."
        }
    }
}
