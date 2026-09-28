Set-StrictMode -Version Latest

function Assert-SpaceSyndicateOutputPath {
    param([Parameter(Mandatory)][string]$Path)
    $approved = [IO.Path]::GetFullPath('E:\SpaceSyndicateData').TrimEnd('\')
    if (-not [IO.Path]::IsPathFullyQualified($Path)) { throw 'STORAGE_ABSOLUTE_PATH_REQUIRED' }
    $full = [IO.Path]::GetFullPath($Path).TrimEnd('\')
    if ($full -ine $approved -and -not $full.StartsWith($approved + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'STORAGE_OUTSIDE_APPROVED_E_ROOT'
    }
    $cursor = $full
    while (-not [string]::IsNullOrWhiteSpace($cursor)) {
        if (Test-Path -LiteralPath $cursor) {
            $item = Get-Item -LiteralPath $cursor -Force -ErrorAction Stop
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw 'STORAGE_REPARSE_POINT_REJECTED' }
            if (-not $item.PSIsContainer -and $cursor -ne $full) { throw 'STORAGE_ANCESTOR_NOT_DIRECTORY' }
        }
        $parent = [IO.Path]::GetDirectoryName($cursor)
        if ($parent -eq $cursor) { break }
        $cursor = $parent
    }
    return $full
}

function Get-SpaceSyndicateStorage {
    param([Parameter(Mandatory)][string]$ProjectPath, [string]$StorageRoot = 'E:\SpaceSyndicateData')
    $approved = Assert-SpaceSyndicateOutputPath $StorageRoot
    if ($approved -ine 'E:\SpaceSyndicateData') { throw 'STORAGE_ROOT_IDENTITY_MISMATCH' }
    $project = (Resolve-Path -LiteralPath $ProjectPath -ErrorAction Stop).Path.TrimEnd('\')
    if (-not (Test-Path -LiteralPath (Join-Path $project 'project.godot') -PathType Leaf)) { throw 'STORAGE_PROJECT_NOT_GODOT' }
    $volume = Get-PSDrive -Name E -PSProvider FileSystem -ErrorAction Stop
    if ([long]$volume.Free -lt 2GB) { throw 'STORAGE_E_FREE_BELOW_2_GIB' }
    $systemVolume = Get-PSDrive -Name C -PSProvider FileSystem -ErrorAction Stop
    if ([long]$systemVolume.Free -lt 512MB) { throw 'STORAGE_C_FREE_BELOW_512_MIB_NO_FALLBACK' }
    $bytes = [Text.Encoding]::UTF8.GetBytes($project.ToLowerInvariant())
    $projectKey = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)).ToLowerInvariant().Substring(0,16)
    $layout = [ordered]@{
        Root = $approved
        ProjectPath = $project
        ProjectKey = $projectKey
        Evidence = Join-Path $approved ('evidence\' + $projectKey)
        Temp = Join-Path $approved ('temp\' + $projectKey)
        Profile = Join-Path $approved ('profiles\' + $projectKey)
        EFreeBytes = [long]$volume.Free
        CFreeBytes = [long]$systemVolume.Free
        FallbackToC = $false
    }
    foreach ($key in @('Root','Evidence','Temp','Profile')) {
        $path = Assert-SpaceSyndicateOutputPath $layout[$key]
        if (Test-Path -LiteralPath $path) {
            if (-not (Test-Path -LiteralPath $path -PathType Container)) { throw 'STORAGE_DESTINATION_NOT_DIRECTORY' }
        } else { New-Item -ItemType Directory -Path $path -Force -ErrorAction Stop | Out-Null }
        Assert-SpaceSyndicateOutputPath $path | Out-Null
    }
    # A unique, self-created probe is deleted by its own file handle, never by a broad cleanup.
    $probe = Join-Path $layout.Temp ('write-probe-' + [guid]::NewGuid().ToString('N'))
    $handle = [IO.FileStream]::new($probe,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None,1,[IO.FileOptions]::DeleteOnClose)
    try { $handle.WriteByte(0); $handle.Flush($true) } finally { $handle.Dispose() }
    return [pscustomobject]$layout
}

Export-ModuleMember -Function Assert-SpaceSyndicateOutputPath, Get-SpaceSyndicateStorage
