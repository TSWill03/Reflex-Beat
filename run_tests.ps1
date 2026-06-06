param(
	[string]$GodotPath = $env:GODOT_BIN
)

$ErrorActionPreference = "Stop"
$ProjectRoot = $PSScriptRoot

function Resolve-GodotExecutable {
	param([string]$ExplicitPath)

	$candidates = @()
	if (-not [string]::IsNullOrWhiteSpace($ExplicitPath)) {
		$candidates += $ExplicitPath
	}

	$localConsole = Get-ChildItem -Path (Join-Path $ProjectRoot ".tools") -Recurse -File -Filter "*console*.exe" -ErrorAction SilentlyContinue |
		Where-Object { $_.Name -like "Godot*" } |
		Select-Object -First 1
	if ($null -ne $localConsole) {
		$candidates += $localConsole.FullName
	}

	$candidates += @(
		"godot",
		"godot4",
		"Godot_v4.6-stable_win64_console",
		"Godot_v4.6-stable_win64",
		"Godot_v4.5-stable_win64_console",
		"Godot_v4.5-stable_win64"
	)

	foreach ($candidate in $candidates) {
		if ([string]::IsNullOrWhiteSpace($candidate)) {
			continue
		}

		if (Test-Path -LiteralPath $candidate) {
			return (Resolve-Path -LiteralPath $candidate).Path
		}

		$command = Get-Command $candidate -ErrorAction SilentlyContinue
		if ($null -ne $command) {
			return $command.Source
		}
	}

	$localTool = Get-ChildItem -Path (Join-Path $ProjectRoot ".tools") -Recurse -File -Filter "Godot*.exe" -ErrorAction SilentlyContinue |
		Select-Object -First 1
	if ($null -ne $localTool) {
		return $localTool.FullName
	}

	throw "Godot nao encontrado. Instale o Godot 4.x, coloque godot no PATH, ou rode: .\run_tests.ps1 -GodotPath C:\caminho\Godot.exe"
}

$GodotExecutable = Resolve-GodotExecutable -ExplicitPath $GodotPath
Write-Host "Rodando testes com: $GodotExecutable"

$LogPath = Join-Path $ProjectRoot ".godot\test-run.log"
if (Test-Path -LiteralPath $LogPath) {
	Remove-Item -LiteralPath $LogPath -Force
}

Push-Location $ProjectRoot
try {
	& $GodotExecutable --headless --path "." --log-file ".godot\test-run.log" -s "tests\reflex_beat_rules_test.gd"
	exit $LASTEXITCODE
}
finally {
	Pop-Location
}
