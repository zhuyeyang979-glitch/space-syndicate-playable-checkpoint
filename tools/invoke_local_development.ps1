# Current-machine development entry. Existing low-level runners and historical evidence stay unchanged.
[CmdletBinding()]
param(
    [ValidateSet('Check','Test','Python','Editor')][string]$Action = 'Check',
    [string]$ProjectPath = (Split-Path -Parent $PSScriptRoot),
    [string]$StorageRoot = 'E:\SpaceSyndicateData',
    [string]$TestScript = '',
    [string]$PythonPath = $env:SPACE_SYNDICATE_PYTHON,
    [ValidateSet('Resume','Continuity139','Continuation50','Development173')][string]$Gate = 'Resume',
    [string[]]$TestArgument = @(),
    [string]$ExpectedCompletionMarker = '',
    [string]$GodotPath = $env:V075_GODOT_PATH,
    [ValidateRange(1,86400)][int]$TimeoutSeconds = 600,
    [ValidateRange(1,65535)][int]$Port = 23207
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'local_storage_policy.psm1') -Force
$layout = Get-SpaceSyndicateStorage -ProjectPath $ProjectPath -StorageRoot $StorageRoot
$oldTemp = $env:TEMP
$oldTmp = $env:TMP
try {
    $env:TEMP = $layout.Temp
    $env:TMP = $layout.Temp
    switch ($Action) {
        'Check' { $layout | ConvertTo-Json -Depth 4; break }
        'Editor' {
            & (Join-Path $PSScriptRoot 'launch_role_godot_mcp.ps1') -Role Supervisor -Port $Port -Worktree $layout.ProjectPath -GodotPath $GodotPath -ToolProfile full -StorageRoot $StorageRoot
            break
        }
        'Test' {
            if ($TestScript -notmatch '^res://[^\r\n]+\.gd$') { throw 'STORAGE_TEST_SCRIPT_REQUIRED' }
            $parameters = @{ProjectPath=$layout.ProjectPath;TestScript=$TestScript;LogRoot=(Join-Path $layout.Evidence 'godot-tests');TimeoutSeconds=$TimeoutSeconds;TestArgument=$TestArgument}
            if (-not [string]::IsNullOrWhiteSpace($GodotPath)) { $parameters.GodotPath=$GodotPath }
            if (-not [string]::IsNullOrWhiteSpace($ExpectedCompletionMarker)) { $parameters.ExpectedCompletionMarker=$ExpectedCompletionMarker }
            & (Join-Path $PSScriptRoot 'invoke_godot_test.ps1') @parameters
            exit $LASTEXITCODE
        }
        'Python' {
            if ([string]::IsNullOrWhiteSpace($PythonPath)) {
                $pythonCommand = Get-Command python -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
                if ($null -eq $pythonCommand) { throw 'STORAGE_PYTHON_EXECUTABLE_REQUIRED_USE_PythonPath' }
                $PythonPath = $pythonCommand.Source
            }
            $PythonPath = (Resolve-Path -LiteralPath $PythonPath -ErrorAction Stop).Path
            if (-not (Test-Path -LiteralPath $PythonPath -PathType Leaf)) { throw 'STORAGE_PYTHON_EXECUTABLE_REQUIRED' }
            $targets = @{
                Resume = @('tools/product_continuity/version_continuity_gate.py','--resume')
                Continuity139 = @('tools/product_continuity/version_continuity_selftest.py')
                Continuation50 = @('tools/product_continuity/current_work_continuation_selftest.py')
                Development173 = @('tools/product_continuity/current_work_development_lane_selftest.py')
            }
            Push-Location -LiteralPath $layout.ProjectPath
            try { & $PythonPath -B -X utf8 @($targets[$Gate]); $code=$LASTEXITCODE } finally { Pop-Location }
            exit $code
        }
    }
} finally { $env:TEMP=$oldTemp; $env:TMP=$oldTmp }
