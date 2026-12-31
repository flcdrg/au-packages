BeforeAll {
    $packageDir = Split-Path $PSScriptRoot -Parent
    $updatePath = Join-Path $packageDir 'update.ps1'
    $tokens = $null
    $parseErrors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($updatePath, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors) { throw $parseErrors[0] }
    . (Join-Path $packageDir 'tools\Get-AgentRcChocolateyVersion.ps1')
    $getLatest = $ast.Find({
        param($node)
        $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'global:au_GetLatest'
    }, $true)
    Invoke-Expression $getLatest.Extent.Text

    $installer = Get-Content (Join-Path $packageDir 'tools\chocolateyInstall.ps1') -Raw
    $installer = $installer -replace '(?m)^\. "\$PSScriptRoot\\Invoke-AgentRcNpm\.ps1"\r?\n', ''
    $installer = $installer -replace '(?m)^\. "\$PSScriptRoot\\Get-AgentRcChocolateyVersion\.ps1"\r?\n', ''
    $installer = $installer -replace '(?s)\$nodeCommand = Get-Command node\.exe.*$', ''
    $originalChocolateyVersion = $env:ChocolateyPackageVersion
}

AfterAll {
    $env:ChocolateyPackageVersion = $originalChocolateyVersion
}

Describe 'AgentRC package versions' {
    BeforeEach {
        Mock Invoke-RestMethod {
            @{
                name = '@microsoft/agentrc'
                version = $script:npmVersion
                bin = @{ agentrc = 'bin/agentrc.js' }
                engines = @{ node = '>=22' }
                dist = @{ integrity = 'sha512-test'; tarball = 'https://registry.npmjs.org/agentrc.tgz' }
            }
        }
    }

    It 'maps <Npm> to <Chocolatey> without changing the npm version' -ForEach @(
        @{ Npm = '2.0.1-9'; Chocolatey = '2.0.1-pre00009' }
        @{ Npm = '2.0.1-10'; Chocolatey = '2.0.1-pre00010' }
        @{ Npm = '2.0.1-99'; Chocolatey = '2.0.1-pre00099' }
        @{ Npm = '2.0.1-103'; Chocolatey = '2.0.1-pre00103' }
        @{ Npm = '2.0.1-99999'; Chocolatey = '2.0.1-pre99999' }
        @{ Npm = '2.0.1-beta'; Chocolatey = '2.0.1-prebeta' }
        @{ Npm = '2.0.1-beta.10'; Chocolatey = '2.0.1-prebeta00010' }
        @{ Npm = '2.0.1'; Chocolatey = '2.0.1' }
    ) {
        $script:npmVersion = $Npm
        $latest = au_GetLatest
        $latest.Version | Should -Be $Chocolatey
        $latest.NpmVersion | Should -Be $Npm
        $latest.ReleaseNotes | Should -Be "https://www.npmjs.com/package/@microsoft/agentrc/v/$Npm"

        $env:ChocolateyPackageVersion = $Chocolatey
        $script = $installer -replace "(?m)^\`$npmPackageVersion = '.*'\r?$", "`$npmPackageVersion = '$Npm'"
        { & ([scriptblock]::Create($script)) } | Should -Not -Throw

        $env:ChocolateyPackageVersion = '0.0.0'
        { & ([scriptblock]::Create($script)) } | Should -Throw '*Expected Chocolatey package version*'
    }

    It 'orders prereleases and the stable version correctly in AU' {
        Import-Module chocolatey-au
        $ordered = & (Get-Module chocolatey-au) {
            ([AUVersion]'2.0.1-pre00099' -lt [AUVersion]'2.0.1-pre00100') -and
            ([AUVersion]'2.0.1-prebeta00002' -lt [AUVersion]'2.0.1-prebeta00010') -and
            ([AUVersion]'2.0.1-pre00100' -lt [AUVersion]'2.0.1')
        }
        $ordered | Should -BeTrue
    }

    It 'ignores unsupported prerelease <Npm> instead of producing an incorrectly ordered version' -ForEach @(
        @{ Npm = '2.0.1-100000' }
        @{ Npm = '2.0.1-beta.01' }
        @{ Npm = '2.0.1-beta.1.2' }
    ) {
        $script:npmVersion = $Npm
        Mock Write-Warning {}
        au_GetLatest | Should -Be 'Ignore'
        Should -Invoke Write-Warning -Times 1 -Exactly
    }
}
