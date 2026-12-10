# Runs the world map generator with a Python that has numpy.
# Order tried: $env:WORLDMAP_PYTHON, python on PATH, then the newest Blender's bundled Python.
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

function Test-Py($exe) {
    if (-not $exe) { return $false }
    try { & $exe -c "import numpy, tomllib" 2>$null; return $LASTEXITCODE -eq 0 } catch { return $false }
}

$py = $null
if (Test-Py $env:WORLDMAP_PYTHON) { $py = $env:WORLDMAP_PYTHON }
elseif (Test-Py "python") { $py = "python" }
else {
    $blender = Get-ChildItem "C:\Program Files\Blender Foundation\Blender*\*\python\bin\python.exe" -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if ($blender -and (Test-Py $blender.FullName)) { $py = $blender.FullName }
}
if (-not $py) {
    Write-Error "No Python 3.11+ with numpy found. Install one, or set `$env:WORLDMAP_PYTHON to its python.exe."
}
& $py (Join-Path $here "worldmap.py") @args
exit $LASTEXITCODE
