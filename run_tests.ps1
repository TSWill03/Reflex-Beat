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

$TestSuites = @(
	@{
		Name = "Regras integradas"
		Script = "tests\reflex_beat_rules_test.gd"
		Log = ".godot\reflex_beat_rules_test.log"
		PassMarker = "Reflex Beat rules test: PASS"
		FailMarker = "Reflex Beat rules test: FAIL"
	},
	@{
		Name = "Unitarios por funcao"
		Script = "tests\reflex_beat_unit_test.gd"
		Log = ".godot\reflex_beat_unit_test.log"
		PassMarker = "Reflex Beat unit test: PASS"
		FailMarker = "Reflex Beat unit test: FAIL"
	}
)

$SuiteTimeoutSeconds = 90

function Get-GodotProcessIds {
	return @(Get-Process -ErrorAction SilentlyContinue |
		Where-Object { $_.ProcessName -like "Godot*" } |
		Select-Object -ExpandProperty Id)
}

function Stop-NewGodotProcesses {
	param([int[]]$BeforeIds)

	$processes = Get-Process -ErrorAction SilentlyContinue |
		Where-Object { $_.ProcessName -like "Godot*" -and ($BeforeIds -notcontains $_.Id) }
	foreach ($process in $processes) {
		try {
			Stop-Process -Id $process.Id -Force -ErrorAction Stop
		}
		catch {
			if ($null -ne (Get-Process -Id $process.Id -ErrorAction SilentlyContinue)) {
				Write-Host "Aviso: nao foi possivel encerrar processo Godot $($process.Id)."
			}
		}
	}
}

function Test-LogContains {
	param(
		[string]$Path,
		[string]$Text
	)

	if (-not (Test-Path -LiteralPath $Path)) {
		return $false
	}

	try {
		return [bool](Select-String -LiteralPath $Path -SimpleMatch $Text -Quiet)
	}
	catch {
		return $false
	}
}

function Show-SuiteLog {
	param(
		[hashtable]$Suite,
		[string]$LogPath
	)

	if (Test-Path -LiteralPath $LogPath) {
		Write-Host ""
		Write-Host "===== LOG DO ERRO: $($Suite["Log"]) ====="
		Get-Content -LiteralPath $LogPath
		Write-Host "===== FIM DO LOG ====="
	}
	else {
		Write-Host "Arquivo de log nao encontrado: $($Suite["Log"])"
	}
}

$LegacyLogPath = Join-Path $ProjectRoot ".godot\test-run.log"
if (Test-Path -LiteralPath $LegacyLogPath) {
	try {
		Remove-Item -LiteralPath $LegacyLogPath -Force
	}
	catch {
		Write-Host "Aviso: nao foi possivel remover log legado em uso: $LegacyLogPath"
	}
}

$InitialGodotIds = Get-GodotProcessIds

Push-Location $ProjectRoot
try {
	foreach ($Suite in $TestSuites) {
		$LogPath = Join-Path $ProjectRoot $Suite["Log"]
		if (Test-Path -LiteralPath $LogPath) {
			try {
				Remove-Item -LiteralPath $LogPath -Force
			}
			catch {
				Write-Host "Aviso: nao foi possivel remover log antigo em uso: $($Suite["Log"])"
			}
		}

		Write-Host ""
		Write-Host "Suite: $($Suite["Name"])"
		Write-Host "Script: $($Suite["Script"])"
		Write-Host "Log: $($Suite["Log"])"

		$BeforeGodotIds = Get-GodotProcessIds
		$Arguments = @("--headless", "--path", ".", "--log-file", $Suite["Log"], "-s", $Suite["Script"])
		$Process = Start-Process -FilePath $GodotExecutable -ArgumentList $Arguments -WindowStyle Hidden -PassThru
		$StartedAt = Get-Date
		$PassSeenAt = $null
		$FailSeenAt = $null
		$ExitCode = $null

		while ($true) {
			$Process.Refresh()
			if ($Process.HasExited) {
				$ExitCode = $Process.ExitCode
				for ($i = 0; $i -lt 20 -and -not (Test-Path -LiteralPath $LogPath); $i++) {
					Start-Sleep -Milliseconds 100
				}
				break
			}

			if ($null -eq $PassSeenAt -and (Test-LogContains -Path $LogPath -Text $Suite["PassMarker"])) {
				$PassSeenAt = Get-Date
			}

			if ($null -eq $FailSeenAt -and (Test-LogContains -Path $LogPath -Text $Suite["FailMarker"])) {
				$FailSeenAt = Get-Date
			}

			if ($null -ne $FailSeenAt -and ((Get-Date) - $FailSeenAt).TotalSeconds -ge 1) {
				Stop-NewGodotProcesses -BeforeIds $BeforeGodotIds
				$ExitCode = 1
				break
			}

			if ($null -ne $PassSeenAt -and ((Get-Date) - $PassSeenAt).TotalSeconds -ge 2) {
				Write-Host "Marcador de PASS encontrado; encerrando processos Godot restantes desta suite."
				Stop-NewGodotProcesses -BeforeIds $BeforeGodotIds
				$ExitCode = 0
				break
			}

			if (((Get-Date) - $StartedAt).TotalSeconds -ge $SuiteTimeoutSeconds) {
				Write-Host ""
				Write-Host "ERRO: suite '$($Suite["Name"])' excedeu $SuiteTimeoutSeconds segundos."
				Stop-NewGodotProcesses -BeforeIds $BeforeGodotIds
				Show-SuiteLog -Suite $Suite -LogPath $LogPath
				exit 124
			}

			Start-Sleep -Milliseconds 500
		}

		Stop-NewGodotProcesses -BeforeIds $BeforeGodotIds
		if ($ExitCode -eq 0 -and -not (Test-Path -LiteralPath $LogPath)) {
			Set-Content -LiteralPath $LogPath -Value "Suite '$($Suite["Name"])' finalizada com exit code 0, mas o Godot nao emitiu log detalhado."
		}
		if ($ExitCode -ne 0 -and (Test-LogContains -Path $LogPath -Text $Suite["PassMarker"])) {
			Write-Host "Aviso: Godot retornou exit code $ExitCode, mas a suite registrou PASS no log."
			$ExitCode = 0
		}

		if ($ExitCode -ne 0) {
			Write-Host ""
			Write-Host "ERRO: suite '$($Suite["Name"])' falhou com exit code $ExitCode."
			Show-SuiteLog -Suite $Suite -LogPath $LogPath
			exit $ExitCode
		}

		Write-Host "OK: $($Suite["Name"])"
	}

	Write-Host ""
	Write-Host "Todas as suites passaram."
	exit 0
}
finally {
	Stop-NewGodotProcesses -BeforeIds $InitialGodotIds
	Pop-Location
}
