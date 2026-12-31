BeforeAll {
    $installer = Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\chocolateyInstall.ps1'
    $originalChocolateyVersion = $env:ChocolateyPackageVersion
    function Install-ChocolateyPath { param($PathToInstall, $PathType) }
}

AfterAll {
    $env:ChocolateyPackageVersion = $originalChocolateyVersion
}

Describe 'AgentRC installation' {
    It 'installs and verifies the npm package when the prefix exists: <Existing>' -ForEach @(
        @{ Existing = $true }
        @{ Existing = $false }
    ) {
        $prefix = Join-Path $TestDrive "npm-prefix-$Existing"
        $root = Join-Path $prefix 'node_modules'
        $packageDir = Join-Path $root '@microsoft\agentrc'
        if ($Existing) {
            New-Item -ItemType Directory -Path $prefix | Out-Null
        }

        $node = Join-Path $TestDrive 'node.cmd'
        $npm = Join-Path $TestDrive 'npm.cmd'
        $log = Join-Path $TestDrive "npm-$Existing.log"
        @('@echo off', 'echo v22.1.0') | Set-Content $node
        @(
            '@echo off'
            "echo %* >> `"$log`""
            "if `"%1 %2`"==`"prefix --global`" echo $prefix"
            "if `"%1 %2`"==`"root --global`" echo $root"
            'if "%1 %2"=="install --global" ('
            "  mkdir `"$packageDir`" 2>nul"
            "  echo {`"version`":`"2.0.1-107`"} > `"$packageDir\package.json`""
            "  type nul > `"$prefix\agentrc.cmd`""
            ')'
            'exit /b 0'
        ) | Set-Content $npm

        Mock Get-Command { @{ Source = $node } } -ParameterFilter { $Name -eq 'node.exe' }
        Mock Get-Command { @{ Source = $npm } } -ParameterFilter { $Name -eq 'npm.cmd' }
        Mock Install-ChocolateyPath {}
        $env:ChocolateyPackageVersion = '2.0.1-pre00107'

        { & $installer } | Should -Not -Throw
        @(Get-Content $log | ForEach-Object { $_.Trim() }) | Should -Be @(
            'prefix --global'
            'install --global @microsoft/agentrc@2.0.1-107'
            'root --global'
        )
        Should -Invoke Install-ChocolateyPath -Times 1 -Exactly -ParameterFilter {
            $PathToInstall -eq $prefix -and $PathType -eq 'User'
        }
    }
}
