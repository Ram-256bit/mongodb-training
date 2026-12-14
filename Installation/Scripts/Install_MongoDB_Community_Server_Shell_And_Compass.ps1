# Run in Windows PowerShell. Use -DownloadOnly to prepare an offline lab package.
[CmdletBinding()]
param(
    [switch]$DownloadOnly,
    [ValidateSet('Windows10', 'Windows11')]
    [string]$TargetOS
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\..\Support\Daily_Log.ps1')
$installerDirectory = Join-Path (Split-Path -Parent $PSScriptRoot) 'Installers'
$labUri = 'mongodb://127.0.0.1:27017/?serverSelectionTimeoutMS=5000'

# Official Windows x64 packages. Pinning the SHA-256 hashes also validates files offline.
$windows10ServerPackages = @(
    @{
        Name = 'mongodb-windows-x86_64-6.0.30-signed.msi'
        Url = 'https://fastdl.mongodb.org/windows/mongodb-windows-x86_64-6.0.30-signed.msi'
        Hash = '979C4F031E007D190DCB02B5EC3D64096ACF3B4621F91AE2F14DD3AB0435FC0A'
    }
)
$windows11ServerPackages = @(
    @{
        Name = 'mongodb-windows-x86_64-8.0.26-signed.msi'
        Url = 'https://fastdl.mongodb.org/windows/mongodb-windows-x86_64-8.0.26-signed.msi'
        Hash = 'C098FF1C829307B40E61BEB1C9B24FAF31D489F45E75A4100938D8501DD6FE94'
    }
)
$shellPackages = @(
    @{
        Name = 'mongosh-2.14.4-x64.msi'
        Url = 'https://downloads.mongodb.com/compass/mongosh-2.14.4-x64.msi'
        Hash = 'E94B6D708AEDE5A55546EF2280C62F88B8A8DA02EFCE4E3E17CD9300E3F6D4A1'
    }
)
$windows10CompassPackages = @(
    @{
        Name = 'mongodb-compass-1.49.12-win32-x64.msi'
        Url = 'https://downloads.mongodb.com/compass/mongodb-compass-1.49.12-win32-x64.msi'
        Hash = '2A03F58827BDAB485A38B5D9F6A8EE5517D7515E7F9AAD95769DAA0FC30AB47F'
    },
    @{
        Name = 'mongodb-compass-1.49.12-win32-x64.exe'
        Url = 'https://downloads.mongodb.com/compass/mongodb-compass-1.49.12-win32-x64.exe'
        Hash = 'BD27D378E1FDE62DF292F8F82F62CB712C0136B1ADFE668FC09F750C2E7F8BA7'
    }
)
$windows11CompassPackages = @(
    @{
        Name = 'mongodb-compass-1.53.4-win32-x64.msi'
        Url = 'https://downloads.mongodb.com/compass/mongodb-compass-1.53.4-win32-x64.msi'
        Hash = 'A7DF81E8B32C29B5FDA326D6032E2A2E0062E8510D8EB6E51844CDA6008B3BE0'
    },
    @{
        Name = 'mongodb-compass-1.53.4-win32-x64.exe'
        Url = 'https://downloads.mongodb.com/compass/mongodb-compass-1.53.4-win32-x64.exe'
        Hash = '466E2B44DFEADCC46681B284746D8A89EA213C70AC70AD523E6A2382183FCD7F'
    }
)

function Get-WindowsTarget {
    $os = Get-CimInstance Win32_OperatingSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $build = [int]$os.BuildNumber
    Add-LabDiagnostic $log "OS: $($os.Caption); build: $build; CPU architecture: $($cpu.Architecture); 64-bit process: $([Environment]::Is64BitProcess)"
    if (-not [Environment]::Is64BitProcess -or $cpu.Architecture -ne 9 -or
        $os.ProductType -ne 1 -or ([version]$os.Version).Major -ne 10 -or $build -lt 10240) {
        throw 'This lab installer requires Windows 10 or Windows 11 x64 and 64-bit Windows PowerShell.'
    }
    if ($build -ge 22000) {
        return 'Windows11'
    }
    return 'Windows10'
}

function Confirm-PackageHash($Path, $Package) {
    $actualHash = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    Add-LabDiagnostic $log "SHA-256 for '$Path': actual=$actualHash; expected=$($Package.Hash)"
    if ($actualHash -ne $Package.Hash) {
        throw "SHA-256 validation failed for $($Package.Name). Replace the file with the matching official release: $($Package.Url)"
    }
}

function Get-VerifiedInstaller($Packages) {
    foreach ($package in $Packages) {
        $localFile = Join-Path $installerDirectory $package.Name
        Add-LabDiagnostic $log "Checking for bundled installer '$localFile'"
        if (Test-Path -LiteralPath $localFile -PathType Leaf) {
            Confirm-PackageHash $localFile $package
            Write-Host "[FOUND] $($package.Name)"
            return $localFile
        }
    }

    # No supported local package was found. Download only the preferred package.
    $package = $Packages[0]
    $localFile = Join-Path $installerDirectory $package.Name
    $partialFile = "$localFile.$([guid]::NewGuid()).partial"
    Write-Host "[DOWNLOAD] $($package.Name)"
    Add-LabDiagnostic $log "Downloading $($package.Url) to '$localFile' (timeout: 300 seconds)"
    try {
        $curl = Join-Path $env:SystemRoot 'System32\curl.exe'
        if (Test-Path -LiteralPath $curl -PathType Leaf) {
            # Let curl draw its progress bar directly in the setup console.
            $arguments = "--disable --fail --location --progress-bar --max-time 300 --output `"$partialFile`" `"$($package.Url)`""
            $transfer = Start-Process -FilePath $curl -ArgumentList $arguments -NoNewWindow -Wait -PassThru
            Add-LabDiagnostic $log "curl.exe exit code: $($transfer.ExitCode)"
            if ($transfer.ExitCode -ne 0) {
                throw "Download failed with curl exit code $($transfer.ExitCode)."
            }
        } else {
            $ProgressPreference = 'Continue'
            Invoke-WebRequest -UseBasicParsing -Uri $package.Url -OutFile $partialFile -TimeoutSec 300
        }
        Confirm-PackageHash $partialFile $package
        Move-Item -LiteralPath $partialFile -Destination $localFile
        Add-LabDiagnostic $log "Download verified and cached: '$localFile' ($((Get-Item -LiteralPath $localFile).Length) bytes)"
    } catch {
        Add-LabDiagnostic $log "Download/cache error: $($_.Exception.ToString())"
        throw "Could not cache $($package.Name). Copy the official installer into '$installerDirectory'. $($_.Exception.Message)"
    } finally {
        if (Test-Path -LiteralPath $partialFile) {
            Remove-Item -LiteralPath $partialFile -Force
        }
    }
    return $localFile
}

function Install-Msi($Path, $Properties = '') {
    $logFile = Join-Path ([IO.Path]::GetTempPath()) ("{0}-{1}.log" -f
        [IO.Path]::GetFileNameWithoutExtension($Path), [guid]::NewGuid())
    $arguments = "/i `"$Path`" /qn /norestart /L*v `"$logFile`" $Properties"
    try {
        Add-LabDiagnostic $log "Running msiexec.exe $arguments"
        $process = Start-Process -FilePath "$env:SystemRoot\System32\msiexec.exe" -ArgumentList $arguments -Wait -PassThru
        Add-LabDiagnostic $log "msiexec.exe exit code for '$Path': $($process.ExitCode)"
        if ($process.ExitCode -eq 3010 -or $process.ExitCode -eq 1641) {
            throw 'The installer requests a restart. Restart Windows and run this script again.'
        }
        if ($process.ExitCode -ne 0) {
            throw "Installation failed with Windows Installer code $($process.ExitCode). See the daily log."
        }
    } finally {
        if (Test-Path -LiteralPath $logFile) {
            try {
                $msiDetails = Get-Content -LiteralPath $logFile -Raw
                Add-LabDiagnostic $log "Windows Installer diagnostics for '$Path':`r`n$msiDetails"
                Remove-Item -LiteralPath $logFile
            } catch {
                Add-LabDiagnostic $log "Could not collect or remove the MSI diagnostics at '$logFile': $($_.Exception.ToString())"
            }
        }
    }
}

function Get-CompatibleShell {
    $defaultShell = Join-Path $env:ProgramFiles 'mongosh\mongosh.exe'
    $pathShell = Get-Command mongosh.exe -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty Source
    foreach ($candidate in @($defaultShell, $pathShell)) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            $versionText = (& $candidate --version | Out-String).Trim()
            $versionExitCode = $LASTEXITCODE
            Add-LabDiagnostic $log "Shell version check at '$candidate': '$versionText'; exit code: $versionExitCode"
            if ($versionExitCode -eq 0 -and $versionText -match '^(\d+\.\d+\.\d+)') {
                if ([version]$Matches[1] -ge [version]'2.6.0') {
                    return $candidate
                }
            }
        }
    }
}

function Get-InstalledCompassVersion {
    $uninstallKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    Get-ItemProperty -Path $uninstallKeys -ErrorAction SilentlyContinue |
        Where-Object {
            $_.DisplayName -match '^MongoDB Compass(?: \d[\d.]*)?$' -and
            $_.DisplayVersion -match '^\d+\.\d+'
        } |
        ForEach-Object { [version]([regex]::Match($_.DisplayVersion, '^\d+(?:\.\d+){1,2}').Value) } |
        Sort-Object -Descending |
        Select-Object -First 1
}

function Test-CompatibleCompass([version]$Version) {
    if ($target -eq 'Windows10') {
        return $Version -eq [version]'1.49.12'
    }
    return $Version -ge [version]'1.49'
}

$log = $null
$result = 1
try {
    $log = Start-LabLog 'MongoDB Lab Setup'
    Add-LabDiagnostic $log "Setup script: $PSCommandPath; download only: $($DownloadOnly.IsPresent); installer directory: $installerDirectory"
    if ($TargetOS -and -not $DownloadOnly) {
        throw '-TargetOS can only be used with -DownloadOnly. Normal installation detects the current Windows version.'
    }
    $target = $TargetOS
    if (-not $target) {
        $target = Get-WindowsTarget
    }
    if ($target -eq 'Windows10') {
        $serverPackages = $windows10ServerPackages
        $compassPackages = $windows10CompassPackages
        $serverRequirement = '6.0.30'
        $serverVersionCheck = "reply.version === '6.0.30'"
    } else {
        $serverPackages = $windows11ServerPackages
        $compassPackages = $windows11CompassPackages
        $serverRequirement = '7.0 or later'
        $serverVersionCheck = 'reply.versionArray[0] >= 7'
    }
    Write-Host "[INFO] Setup target: $target x64"
    New-Item -ItemType Directory -Path $installerDirectory -Force | Out-Null
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor
        [Net.SecurityProtocolType]::Tls12

    if ($DownloadOnly) {
        Get-VerifiedInstaller $serverPackages | Out-Null
        Get-VerifiedInstaller $shellPackages | Out-Null
        Get-VerifiedInstaller $compassPackages | Out-Null
        Write-Host "[OK] Offline installers for $target are ready in '$installerDirectory'."
        $result = 0
        exit $result
    }

    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Open Windows PowerShell using Run as administrator, then run this script again.'
    }
    Write-Host '[OK] Administrator access'

    $service = Get-Service -Name MongoDB -ErrorAction SilentlyContinue
    if (-not $service) {
        if (Get-NetTCPConnection -State Listen -LocalPort 27017 -ErrorAction SilentlyContinue) {
            throw 'Port 27017 is already in use, and no MongoDB service was found. Free the lab port before running setup.'
        }
        $serverMsi = Get-VerifiedInstaller $serverPackages
        Install-Msi $serverMsi 'ADDLOCAL=ServerService MONGO_SERVICE_INSTALL=1 MONGO_SERVICE_NAME=MongoDB SHOULD_INSTALL_COMPASS=0'
        $service = Get-Service -Name MongoDB
    } else {
        Write-Host '[FOUND] Existing MongoDB service'
    }
    if ($service.Status -ne 'Running') {
        Add-LabDiagnostic $log "Starting MongoDB service; previous status: $($service.Status)"
        Start-Service -Name MongoDB
    }
    Write-Host '[OK] MongoDB service is running'

    $shell = Get-CompatibleShell
    if (-not $shell) {
        Install-Msi (Get-VerifiedInstaller $shellPackages) 'ALLUSERS=1'
        $shell = Get-CompatibleShell
        if (-not $shell) {
            throw 'MongoDB Shell 2.6 or later was not found after installation.'
        }
    } else {
        Write-Host '[FOUND] Compatible MongoDB Shell'
    }

    $shellDirectory = Split-Path -Parent $shell
    if ($shellDirectory -eq (Join-Path $env:ProgramFiles 'mongosh')) {
        $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
        if (($machinePath -split ';').TrimEnd('\') -notcontains $shellDirectory) {
            [Environment]::SetEnvironmentVariable('Path', "$machinePath;$shellDirectory", 'Machine')
        }
    }
    $env:Path = "$shellDirectory;$env:Path"
    Write-Host '[OK] MongoDB Shell is ready'

    $versionQuery = "const reply = db.adminCommand({ buildInfo: 1 }); if (!reply.ok) quit(1); print('MongoDB Server ' + reply.version); if (!($serverVersionCheck)) quit(2);"
    $probeResult = Invoke-LoggedMongoShell $log $shell @($labUri, '--norc', '--quiet', '--eval', $versionQuery)
    if ($probeResult -eq 2) {
        throw "$target requires MongoDB Server $serverRequirement for this lab. Setup does not replace an existing MongoDB service."
    }
    if ($probeResult -ne 0) {
        throw 'Could not connect to MongoDB at 127.0.0.1:27017. Check the service, port, and local access.'
    }
    Write-Host '[OK] Database connection verified'

    $compassVersion = Get-InstalledCompassVersion
    Add-LabDiagnostic $log "Detected MongoDB Compass version: $compassVersion"
    if (-not (Test-CompatibleCompass $compassVersion)) {
        if ($target -eq 'Windows10' -and $compassVersion -gt [version]'1.49.12') {
            throw "Windows 10 lab setup requires MongoDB Compass 1.49.12. Version $compassVersion is already installed; setup will not downgrade it."
        }
        $compassInstaller = Get-VerifiedInstaller $compassPackages
        if ([IO.Path]::GetExtension($compassInstaller) -eq '.exe') {
            Add-LabDiagnostic $log "Running '$compassInstaller' --silent"
            $process = Start-Process -FilePath $compassInstaller -ArgumentList '--silent' -Wait -PassThru
            Add-LabDiagnostic $log "Compass EXE exit code: $($process.ExitCode)"
            if ($process.ExitCode -ne 0) {
                throw "Compass EXE setup failed with exit code $($process.ExitCode)."
            }
        } else {
            Install-Msi $compassInstaller
        }
        $compassVersion = Get-InstalledCompassVersion
        if (-not (Test-CompatibleCompass $compassVersion)) {
            throw 'The required MongoDB Compass version was not found after installation.'
        }
    } else {
        Write-Host '[FOUND] Compatible MongoDB Compass'
    }
    Write-Host "[OK] MongoDB Compass $compassVersion is ready"
    Write-Host '[OK] Setup complete. Open Lab_Exercises and double-click an ExNN_Run.bat file.'
    $result = 0
} catch {
    Write-LabError $log $_
} finally {
    if ($log) {
        Stop-LabLog $log $result
    }
}
exit $result
