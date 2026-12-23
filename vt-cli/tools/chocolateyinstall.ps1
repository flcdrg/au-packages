$ErrorActionPreference = 'Stop';
$toolsDir   = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"
$url        = 'https://github.com/VirusTotal/vt-cli/releases/download/1.4.0/Windows32.zip'
$url64      = 'https://github.com/VirusTotal/vt-cli/releases/download/1.4.0/Windows64.zip'
$checksum   = 'f8d9b8d48c04a1e44cafba2b07e6551e9874b3e5632f9a2c564efa9da386ab62'
$checksum64 = '7380e66f8be30aea7ca4005f0249b54a0e712ce31f02ee50733af603247fce89'

$packageArgs = @{
  packageName   = $env:ChocolateyPackageName
  unzipLocation = $toolsDir
  url           = $url
  url64bit      = $url64
  softwareName  = 'vt-cli*'
  checksum      = $checksum
  checksumType  = 'sha256'
  checksum64    = $checksum64
  checksumType64= 'sha256'
}

Install-ChocolateyZipPackage @packageArgs
