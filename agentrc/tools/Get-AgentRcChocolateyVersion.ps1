function Get-AgentRcChocolateyVersion {
    param([string] $NpmVersion)

    if ($NpmVersion -notmatch '^(\d+\.\d+\.\d+)(?:-(.+))?$') {
        throw "Unsupported AgentRC npm version '$NpmVersion'."
    }

    $baseVersion = $Matches[1]
    $prerelease = $Matches[2]
    if (-not $prerelease) {
        return $baseVersion
    }
    if ($prerelease -match '^(0|[1-9][0-9]{0,4})$') {
        return "$baseVersion-pre$($prerelease.PadLeft(5, '0'))"
    }
    if ($prerelease -match '^([A-Za-z]{1,12})\.(0|[1-9][0-9]{0,4})$') {
        return "$baseVersion-pre$($Matches[1])$($Matches[2].PadLeft(5, '0'))"
    }
    if ($prerelease -match '^[A-Za-z]{1,12}$') {
        return "$baseVersion-pre$prerelease"
    }
    throw "Unsupported AgentRC npm prerelease '$prerelease'; cannot safely map it to a SemVer 1 version."
}
