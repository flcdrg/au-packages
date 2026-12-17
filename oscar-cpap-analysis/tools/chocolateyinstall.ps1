$ErrorActionPreference = 'Stop';
$toolsDir     = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"

$packageArgs = @{
  packageName   = $env:ChocolateyPackageName
  softwareName  = 'OSCAR'
  fileType      = 'exe'

  silentArgs   = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-'
  
  validExitCodes= @(0) #please insert other valid exit codes here
  url64bit      = 'https://www.sleepfiles.com/OSCAR/2.2.0/OSCAR-2.2.0-Win64.exe'
  checksum64    = '0d2c6ad01aa6bcfb7205f44e29a18ab0813989f883d8790ff120616841d1ad88'
  checksumType64= 'sha256'
  destination   = $toolsDir
}

Install-ChocolateyPackage @packageArgs
