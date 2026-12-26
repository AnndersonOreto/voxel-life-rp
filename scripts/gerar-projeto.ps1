<#
.SYNOPSIS
  Gera o default.project.json do Rojo a partir das pastas em src/modules.

.DESCRIPTION
  Cada mecânica do jogo é um módulo numa pasta só: src/modules/<Nome>.
  Dentro dela, até três partes, cada uma levada para o lugar certo no Studio:

    Server  ->  ServerScriptService.Modules.<Nome>            (só o servidor vê)
    Client  ->  StarterPlayer.StarterPlayerScripts.Modules.<Nome>
    Shared  ->  ReplicatedStorage.Modules.<Nome>              (servidor e cliente)

  Os testes (src/tests) vão para ServerStorage.Tests.

  Rode sempre que criar, renomear ou apagar um módulo ou uma dessas partes.

.PARAMETER Check
  Só confere se o default.project.json está atualizado. Sai com erro se não estiver.

.EXAMPLE
  .\scripts\gerar-projeto.ps1
  .\scripts\gerar-projeto.ps1 -Check
#>
param([switch]$Check)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$modulesDir = Join-Path $root 'src/modules'
$outFile = Join-Path $root 'default.project.json'

function ConvertTo-JsonString([string]$text) {
	return '"' + ($text -replace '\\', '\\' -replace '"', '\"') + '"'
}

# Escreve JSON com 2 espaços de recuo e mantendo a ordem das chaves.
function ConvertTo-PrettyJson($value, [int]$indent = 0) {
	$pad = '  ' * $indent
	$innerPad = '  ' * ($indent + 1)
	if ($value -is [System.Collections.IDictionary]) {
		if ($value.Count -eq 0) { return '{}' }
		$items = foreach ($key in $value.Keys) {
			$innerPad + (ConvertTo-JsonString $key) + ': ' + (ConvertTo-PrettyJson $value[$key] ($indent + 1))
		}
		return "{`n" + ($items -join ",`n") + "`n$pad}"
	}
	if ($value -is [System.Collections.IEnumerable] -and $value -isnot [string]) {
		$array = @($value)
		if ($array.Count -eq 0) { return '[]' }
		$items = foreach ($item in $array) { $innerPad + (ConvertTo-PrettyJson $item ($indent + 1)) }
		return "[`n" + ($items -join ",`n") + "`n$pad]"
	}
	if ($value -is [bool]) { return $value.ToString().ToLowerInvariant() }
	if ($value -is [int]) { return [string]$value }
	if ($null -eq $value) { return 'null' }
	return ConvertTo-JsonString ([string]$value)
}

$serverModules = [ordered]@{ '$className' = 'Folder' }
$clientModules = [ordered]@{ '$className' = 'Folder' }
$sharedModules = [ordered]@{ '$className' = 'Folder' }
$parts = @(
	@{ Name = 'Server'; Target = $serverModules },
	@{ Name = 'Client'; Target = $clientModules },
	@{ Name = 'Shared'; Target = $sharedModules }
)

$moduleCount = 0
if (Test-Path $modulesDir) {
	foreach ($module in (Get-ChildItem $modulesDir -Directory | Sort-Object Name)) {
		$name = $module.Name
		if ($name -cnotmatch '^[A-Z][A-Za-z0-9]*$') {
			throw "Nome de módulo inválido: '$name'. Use PascalCase em inglês, sem espaços nem acentos (ex.: Economy)."
		}
		$hasPart = $false
		foreach ($part in $parts) {
			if (Test-Path (Join-Path $module.FullName $part.Name) -PathType Container) {
				$part.Target[$name] = [ordered]@{ '$path' = "src/modules/$name/$($part.Name)" }
				$hasPart = $true
			}
		}
		if ($hasPart) {
			$moduleCount++
		} else {
			Write-Warning "O módulo '$name' não tem pasta Server, Client nem Shared e foi ignorado."
		}
	}
}

$project = [ordered]@{
	name = 'voxel-life-rp'
	globIgnorePaths = @('**/*.md', '**/.gitkeep')
	tree = [ordered]@{
		'$className' = 'DataModel'
		# Server Authority (VOX-10): vai junto com o código para todo lugar em que o Rojo conectar.
		Workspace = [ordered]@{
			'$properties' = [ordered]@{
				AuthorityMode = 'Server'
				# Streaming (VOX-24): o celular recebe só o que está perto do jogador.
				StreamingEnabled = $true
				StreamingMinRadius = 64
				StreamingTargetRadius = 512
				StreamingIntegrityMode = 'PauseOutsideLoadedArea'
				StreamOutBehavior = 'Opportunistic'
				PredictiveStreamingMode = 'Enabled'
			}
		}
		# Ban API do Roblox (VOX-16): /ban e /tempban usam Players:BanAsync.
		Players = [ordered]@{
			'$properties' = [ordered]@{ BanningEnabled = $true }
		}
		ReplicatedStorage = [ordered]@{
			Shared = [ordered]@{ '$path' = 'src/shared' }
			Modules = $sharedModules
			Packages = [ordered]@{ '$path' = [ordered]@{ optional = 'Packages' } }
		}
		ServerScriptService = [ordered]@{
			Server = [ordered]@{ '$path' = 'src/server' }
			Modules = $serverModules
			ServerPackages = [ordered]@{ '$path' = [ordered]@{ optional = 'ServerPackages' } }
		}
		ServerStorage = [ordered]@{
			Tests = [ordered]@{ '$path' = 'src/tests' }
			# Ferramentas do Studio (gerador da ilha...). Só no servidor; os jogadores não recebem.
			Ferramentas = [ordered]@{ '$path' = 'src/tools' }
		}
		StarterPlayer = [ordered]@{
			# O Shift é da corrida (Sprint); a trava de câmera do Roblox usa a mesma tecla.
			'$properties' = [ordered]@{ EnableMouseLockOption = $false }
			StarterPlayerScripts = [ordered]@{
				Client = [ordered]@{ '$path' = 'src/client' }
				Modules = $clientModules
			}
		}
	}
}

$json = (ConvertTo-PrettyJson $project) + "`n"

if ($Check) {
	$current = if (Test-Path $outFile) { [System.IO.File]::ReadAllText($outFile) -replace "`r`n", "`n" } else { '' }
	if ($current -ne $json) {
		Write-Error 'O default.project.json está desatualizado. Rode .\scripts\gerar-projeto.ps1 e faça commit do resultado.'
		exit 1
	}
	Write-Host "default.project.json atualizado ($moduleCount módulos)."
	exit 0
}

[System.IO.File]::WriteAllText($outFile, $json, (New-Object System.Text.UTF8Encoding $false))
Write-Host "default.project.json gerado com $moduleCount módulos."
