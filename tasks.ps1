# Task runner for Windows PowerShell. Rscript is not on PATH on this machine,
# so the full path is set here. Change $Rscript if R is installed elsewhere.
# Usage (from the project root):  powershell -ExecutionPolicy Bypass -File tasks.ps1 test
param(
    [ValidateSet("restore", "download", "test", "analysis", "memo", "all")]
    [string]$Task = "all"
)

$ErrorActionPreference = "Stop"
$Rscript = "C:\Program Files\R\R-4.6.2\bin\Rscript.exe"

function Invoke-R([string]$Code) { & $Rscript -e $Code; if ($LASTEXITCODE -ne 0) { throw "R failed: $Code" } }
function Invoke-RFile([string]$Path) { & $Rscript $Path; if ($LASTEXITCODE -ne 0) { throw "R failed: $Path" } }

if ($Task -in @("restore", "all")) { Invoke-R 'renv::restore(prompt = FALSE)' }
if ($Task -in @("download", "all")) { Invoke-RFile "scripts/download_data.R" }
if ($Task -in @("test", "all")) { Invoke-RFile "tests/testthat.R" }
if ($Task -in @("analysis", "all")) { Invoke-RFile "scripts/run_analysis.R" }
if ($Task -in @("memo", "all")) { Invoke-RFile "scripts/render_memo.R" }
