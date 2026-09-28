param([string]$ProjectPath=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
Import-Module (Join-Path $PSScriptRoot 'local_storage_policy.psm1') -Force
$cases=[Collections.Generic.List[object]]::new()
function Check([string]$Name,[bool]$Pass) { $cases.Add([pscustomobject]@{case=$Name;pass=$Pass}) }
$layout=Get-SpaceSyndicateStorage -ProjectPath $ProjectPath
Check 'actual_E_storage_ready' ($layout.Root -ieq 'E:\SpaceSyndicateData')
Check 'no_C_fallback' ($layout.FallbackToC -eq $false)
Check 'temp_on_E' ($layout.Temp.StartsWith('E:\SpaceSyndicateData\temp\'))
Check 'profile_on_E' ($layout.Profile.StartsWith('E:\SpaceSyndicateData\profiles\'))
Check 'evidence_on_E' ($layout.Evidence.StartsWith('E:\SpaceSyndicateData\evidence\'))
Check 'actual_minimum_capacity' ($layout.EFreeBytes -ge 2GB -and $layout.CFreeBytes -ge 512MB)
Check 'stable_project_identity' ((Get-SpaceSyndicateStorage -ProjectPath $ProjectPath).ProjectKey -ceq $layout.ProjectKey)
foreach($bad in @('C:\Temp','D:\Temp','E:\Other','E:\SpaceSyndicateDataWrong','E:\SpaceSyndicateData\..\Other','relative','\\server\share\test')) {
    $rejected=$false
    try { Assert-SpaceSyndicateOutputPath $bad | Out-Null } catch { $rejected=$true }
    Check ('reject_'+$bad) $rejected
}
$badRoot=$false
try { Get-SpaceSyndicateStorage -ProjectPath $ProjectPath -StorageRoot 'E:\SpaceSyndicateData\nested' | Out-Null } catch { $badRoot=$_.Exception.Message -eq 'STORAGE_ROOT_IDENTITY_MISMATCH' }
Check 'reject_alternate_root' $badRoot
$badProject=$false
try { Get-SpaceSyndicateStorage -ProjectPath 'E:\SpaceSyndicateData' | Out-Null } catch { $badProject=$_.Exception.Message -eq 'STORAGE_PROJECT_NOT_GODOT' }
Check 'reject_non_project' $badProject
$parseErrors=$null; $parseTokens=$null
foreach($file in @('local_storage_policy.psm1','invoke_local_development.ps1','launch_role_godot_mcp.ps1')) {
    [Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot $file),[ref]$parseTokens,[ref]$parseErrors) | Out-Null
    Check ('parse_'+$file) (@($parseErrors).Count -eq 0)
}
$beforeTemp=$env:TEMP; $beforeTmp=$env:TMP
$checkResult=& (Join-Path $PSScriptRoot 'invoke_local_development.ps1') -Action Check -ProjectPath $ProjectPath | ConvertFrom-Json
Check 'real_entry_returns_E' ($checkResult.Root -ieq 'E:\SpaceSyndicateData')
Check 'process_env_restored' ($env:TEMP -ceq $beforeTemp -and $env:TMP -ceq $beforeTmp)
$badEntry=$false
try { & (Join-Path $PSScriptRoot 'invoke_local_development.ps1') -Action Check -ProjectPath $ProjectPath -StorageRoot 'C:\Temp' | Out-Null } catch { $badEntry=$true }
Check 'real_entry_rejects_C_before_launch' $badEntry
$failed=@($cases|Where-Object{-not $_.pass})
@{status=$(if($failed.Count -eq 0){'PASS'}else{'FAIL'});case_count=$cases.Count;failure_count=$failed.Count;cases=@($cases);engine_launches=0} | ConvertTo-Json -Depth 6
if($failed.Count){exit 1}
