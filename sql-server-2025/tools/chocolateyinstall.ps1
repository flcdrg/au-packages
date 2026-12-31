$ErrorActionPreference = 'Stop'; # stop on all errors
$toolsDir   = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"
$url        = 'https://download.microsoft.com/download/dea8c210-c44a-4a9d-9d80-0c81578860c5/ENU/SQLServer2025-x64-ENU-EntDev.iso'

. $toolsDir\Get-PendingReboot.ps1

if ([Version] (Get-CimInstance Win32_OperatingSystem).Version -lt [version] "10.0.0.0") {
  Write-Error "SQL Server 2025 requires a minimum of Windows 10 or Windows Server 2016"
}

if ($env:ChocolateyPreviousPackageVersion) {
  Write-Warning "Upgrading an existing installation of SQL Server via this package is not supported. The package is marked as upgraded, but SQL Server is left unchanged."
  # Restart service as it was probably stopped by chocolateybeforemodify.ps1 script
  Get-Service -Name 'MSSQLSERVER' -ErrorAction SilentlyContinue | Start-Service -ErrorAction SilentlyContinue
  return
}

$pp = Get-PackageParameters

if ( (!$pp['IGNOREPENDINGREBOOT']) -and (Get-PendingReboot).RebootPending) {
  Write-Error "A system reboot is pending. You must restart Windows first before installing SQL Server"
} else {
  if ($pp['IGNOREPENDINGREBOOT']) {
    $pp.Remove('IGNOREPENDINGREBOOT')
    if(!$pp['ACTION']) {
      $pp['ACTION']='Install'
    }
    if(!$pp['SkipRules']) {
      $pp['SkipRules']='RebootRequiredCheck'
    }
  }
}

# Default to use supplied configuration file and current user as sysadmin
if (!$pp['CONFIGURATIONFILE']) {
  $pp['CONFIGURATIONFILE'] = "$toolsDir\ConfigurationFile.ini"
}

if (!$pp['SQLSYSADMINACCOUNTS']) {
  # Test for presence of "^SQLSYSADMINACCOUNTS=" in the ini - add the default only if not present
  if (-not ((Get-Content -Path $($pp['CONFIGURATIONFILE'])) -match "^SQLSYSADMINACCOUNTS=")) {
    $pp['SQLSYSADMINACCOUNTS'] = "$env:USERDOMAIN\$env:USERNAME"
  }
}

if (!$pp['PID']) {
  #  <Setting Id="FREEEDITIONS" Value="[00000-00000-00000-00000-00000, Evaluation], [22222-00000-00000-00000-00000, Enterprise Developer], [33333-00000-00000-00000-00000, Standard Developer], [11111-00000-00000-00000-00000, Express]" Source="Default" IsApplicable="true" IsChangeableByUser="false" />
  # Default to Developer Enterprise edition PID
  $pp['PID'] = "22222-00000-00000-00000-00000"
}

$packageArgs = @{
  packageName   = $env:ChocolateyPackageName

  fileType      = 'EXE'
  url           = $url

  softwareName  = 'Microsoft SQL Server 2025 (64-bit)'
  checksum      = 'F78F869D44E8C2CBF93BE16CE6EA52DD811636F046DED29E7A74DD1352134851'
  checksumType  = 'sha256'

  silentArgs   = "/IAcceptSqlServerLicenseTerms /Q "
  validExitCodes= @(0, 3010)
}

# Download if we don't have an existing .iso
if (!$pp['IsoPath']) {

  $chocTempDir = $env:TEMP
  $tempDir = Join-Path $chocTempDir "$($env:chocolateyPackageName)"
  if ($env:chocolateyPackageVersion -ne $null) {
     $tempDir = Join-Path $tempDir "$($env:chocolateyPackageVersion)";
  }

  $tempDir = $tempDir -replace '\\chocolatey\\chocolatey\\', '\chocolatey\'
  if (![System.IO.Directory]::Exists($tempDir)) {
    [System.IO.Directory]::CreateDirectory($tempDir) | Out-Null
  }

  $fileFullPath = Join-Path $tempDir "SQLServer2025-x64-ENU.iso"
  Get-ChocolateyWebFile @packageArgs -FileFullPath $fileFullPath
} else {
  $fileFullPath = $pp['IsoPath']
  $pp.Remove("IsoPath")
}

# append remaining package parameters
$packageArgs.silentArgs += ($pp.GetEnumerator() | ForEach-Object { "/$($_.name)=`"$($_.value)`"" }) -join " "

try {
  Mount-DiskImage -ImagePath $fileFullPath -StorageType ISO | Out-Null

  # Re-query via Get-DiskImage rather than piping PassThru directly; on virtual machines
  # the drive-letter assignment can lag behind the mount operation and leave DriveLetter empty.
  $MountVolume = $null
  for ($i = 0; $i -lt 5 -and -not $MountVolume; $i++) {
    $MountVolume = Get-DiskImage -ImagePath $fileFullPath | Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter } | Select-Object -First 1
    if (-not $MountVolume) { Start-Sleep -Seconds 2 }
  }

  if (-not $MountVolume.DriveLetter) {
    throw "Failed to get drive letter for mounted ISO after 5 attempts: $fileFullPath"
  }

  $MountLocation = "$($MountVolume.DriveLetter):"

  Install-ChocolateyInstallPackage @packageArgs -File "$($MountLocation)\setup.exe"
}
finally {
  Dismount-DiskImage -ImagePath $fileFullPath
}
