$packageArgs = @{
  PackageName         = "vault"
  Url                 = "https://releases.hashicorp.com/vault/$($env:ChocolateyPackageVersion)/vault_$($env:ChocolateyPackageVersion)_windows_386.zip"
  UnzipLocation       = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"
  Url64               = "https://releases.hashicorp.com/vault/$($env:ChocolateyPackageVersion)/vault_$($env:ChocolateyPackageVersion)_windows_amd64.zip"
  Checksum            = '8da1bad0fb2aa6121c3a6c2bf3af8ab93f6a0e267f5c0745ecb8fb6996a7378e'
  ChecksumType        = 'sha256'
  Checksum64          = '07d9e2ef7e77460f1ccdd09acb7fe6bf6e9d6cac7af9a0a668113643451e60fd'
  version             = $env:ChocolateyPackageVersion
}

Install-ChocolateyZipPackage @packageArgs
