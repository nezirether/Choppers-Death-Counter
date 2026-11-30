# Windows convenience wrapper:  .\tools\package.ps1 public   |   .\tools\package.ps1 tester -Source "D:\...\ChoppersDeathCounter"
param(
    [Parameter(Mandatory = $true)][ValidateSet('dev', 'tester', 'public')][string]$Mode,
    [string]$Source,
    [string]$Out,
    [int]$Build,
    [string]$PrivateFrom
)
$py = Get-Command py -ErrorAction SilentlyContinue
$exe = if ($py) { 'py' } else { 'python' }
$args2 = @("$PSScriptRoot\package.py", $Mode)
if ($Source) { $args2 += @('--source', $Source) }
if ($Out)    { $args2 += @('--out', $Out) }
if ($Build)  { $args2 += @('--build', $Build) }
if ($PrivateFrom) { $args2 += @('--private-from', $PrivateFrom) }
& $exe @args2
exit $LASTEXITCODE
