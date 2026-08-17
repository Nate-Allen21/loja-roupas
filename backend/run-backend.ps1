param(
  [switch]$SkipTests,
  [int]$Port = 8085
)

$ErrorActionPreference = 'Stop'

function Get-JavaMajorVersion {
  param([string]$JavaExe)

  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $JavaExe
  $psi.Arguments = '-version'
  $psi.RedirectStandardError = $true
  $psi.RedirectStandardOutput = $true
  $psi.UseShellExecute = $false
  $psi.CreateNoWindow = $true

  $process = [System.Diagnostics.Process]::Start($psi)
  $output = $process.StandardError.ReadToEnd() + $process.StandardOutput.ReadToEnd()
  $process.WaitForExit()

  if ($output -match 'version "([^"]+)"') {
    $version = $Matches[1]
    if ($version -match '^1\.(\d+)\.') {
      return [int]$Matches[1]
    }
    if ($version -match '^(\d+)') {
      return [int]$Matches[1]
    }
  }

  return $null
}

function Find-CompatibleJavaHome {
  $candidates = @()

  if ($env:JAVA_HOME) {
    $candidates += $env:JAVA_HOME
  }

  $candidates += Get-ChildItem 'C:\Program Files\Java' -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }
  $candidates += Get-ChildItem 'C:\Program Files\Microsoft' -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }

  foreach ($candidate in $candidates | Select-Object -Unique) {
    $javaExe = Join-Path $candidate 'bin\java.exe'
    if (Test-Path $javaExe) {
      $major = Get-JavaMajorVersion -JavaExe $javaExe
      if ($major -ge 17) {
        return $candidate
      }
    }
  }

  return $null
}

function Clear-PortIfNeeded {
  param([int]$TargetPort)

  $connection = Get-NetTCPConnection -LocalPort $TargetPort -ErrorAction SilentlyContinue |
    Where-Object { $_.State -eq 'Listen' } |
    Select-Object -First 1

  if (-not $connection) {
    return
  }

  $process = Get-Process -Id $connection.OwningProcess -ErrorAction SilentlyContinue
  if (-not $process) {
    return
  }

  if ($process.ProcessName -ne 'java') {
    throw "A porta $TargetPort ja esta em uso pelo processo '$($process.ProcessName)' (PID $($process.Id)). Feche esse processo e tente novamente."
  }

  Write-Host "Liberando a porta $TargetPort (processo java PID $($process.Id))..."
  Stop-Process -Id $process.Id -Force

  Start-Sleep -Seconds 1
}

function Start-DockerDesktopIfNeeded {
  if (Get-Command docker -ErrorAction SilentlyContinue) {
    try {
      docker info | Out-Null
      return
    }
    catch {
      # Fall through and try to start Docker Desktop.
    }
  }

  $dockerDesktopPaths = @(
    'C:\Program Files\Docker\Docker\Docker Desktop.exe',
    'C:\Program Files\Docker\Docker\resources\Docker desktop.exe'
  )

  foreach ($path in $dockerDesktopPaths) {
    if (Test-Path $path) {
      Write-Host 'Iniciando o Docker Desktop...'
      Start-Process -FilePath $path -WindowStyle Hidden | Out-Null
      return
    }
  }
}

function Wait-ForDocker {
  for ($attempt = 0; $attempt -lt 60; $attempt++) {
    try {
      docker info | Out-Null
      return
    }
    catch {
      Start-Sleep -Seconds 2
    }
  }

  throw 'Docker nao ficou disponivel a tempo. Abra o Docker Desktop e tente novamente.'
}

function Ensure-DatabaseAvailable {
  $dbPort = 5437
  $connection = Get-NetTCPConnection -LocalPort $dbPort -ErrorAction SilentlyContinue |
    Where-Object { $_.State -eq 'Listen' } |
    Select-Object -First 1

  if ($connection) {
    return
  }

  Start-DockerDesktopIfNeeded
  Wait-ForDocker

  Push-Location (Join-Path $PSScriptRoot '..')
  try {
    docker compose up -d | Out-Null
  }
  finally {
    Pop-Location
  }

  for ($attempt = 0; $attempt -lt 30; $attempt++) {
    $connection = Get-NetTCPConnection -LocalPort $dbPort -ErrorAction SilentlyContinue |
      Where-Object { $_.State -eq 'Listen' } |
      Select-Object -First 1
    if ($connection) {
      return
    }
    Start-Sleep -Seconds 2
  }

  throw 'O banco nao subiu na porta 5437. Verifique o Docker Desktop e o container db-loja.'
}

$javaHome = Find-CompatibleJavaHome
if (-not $javaHome) {
  throw 'Nenhum JDK 17+ foi encontrado. Instale o Java 17 ou superior e tente novamente.'
}

$env:JAVA_HOME = $javaHome
$env:PATH = "$(Join-Path $javaHome 'bin');$env:PATH"

Push-Location $PSScriptRoot
try {
  Ensure-DatabaseAvailable
  Clear-PortIfNeeded -TargetPort $Port
  Write-Host "Usando JAVA_HOME=$javaHome"
  if ($SkipTests) {
    mvn -DskipTests spring-boot:run "-Dspring-boot.run.arguments=--server.port=$Port"
  }
  else {
    mvn spring-boot:run "-Dspring-boot.run.arguments=--server.port=$Port"
  }
}
finally {
  Pop-Location
}
