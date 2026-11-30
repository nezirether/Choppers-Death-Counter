# Windows convenience wrapper: .\tests\run_tests.ps1 [--full] [--public] [--addon PATH]
$py = Get-Command py -ErrorAction SilentlyContinue
$exe = if ($py) { 'py' } else { 'python' }
& $exe "$PSScriptRoot\run_tests.py" @args
exit $LASTEXITCODE
