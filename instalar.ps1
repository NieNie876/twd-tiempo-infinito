# Instala o quita el mod Tiempo Infinito.
#   .\instalar.ps1            instala (o actualiza, sin tocar tus ajustes)
#   .\instalar.ps1 -Quitar    lo quita
#   .\instalar.ps1 -Ruta "X:\...\The Walking Dead The Telltale Definitive Series"
param([switch]$Quitar, [string]$Ruta)
$ErrorActionPreference = 'Stop'
$AppId = '1449690'

function Stop-ConAviso([string]$Texto) { Write-Host $Texto -ForegroundColor Yellow; exit 1 }

# Steam apunta en libraryfolders.vdf todas las carpetas donde instala juegos, y en cada una hay
# un appmanifest_<id>.acf por juego con el nombre de su carpeta.
function Find-Juego {
  $steam = @()
  foreach ($r in @(@('HKCU:\Software\Valve\Steam', 'SteamPath'), @('HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'InstallPath'))) {
    try { $steam += (Get-ItemProperty -Path $r[0] -Name $r[1] -ErrorAction Stop).($r[1]) } catch { }
  }
  $bibliotecas = @($steam)
  foreach ($s in $steam) {
    $vdf = Join-Path $s 'steamapps\libraryfolders.vdf'
    if (Test-Path -LiteralPath $vdf) {
      $texto = [IO.File]::ReadAllText($vdf)
      foreach ($m in [regex]::Matches($texto, '"path"\s+"([^"]+)"')) { $bibliotecas += $m.Groups[1].Value.Replace('\\', '\') }
    }
  }
  foreach ($b in $bibliotecas) {
    $acf = [IO.Path]::Combine($b, "steamapps\appmanifest_$AppId.acf")
    if (-not (Test-Path -LiteralPath $acf)) { continue }
    $m = [regex]::Match([IO.File]::ReadAllText($acf), '"installdir"\s+"([^"]+)"')
    $carpeta = [IO.Path]::Combine($b, 'steamapps\common', $m.Groups[1].Value)
    if ($m.Success -and (Test-Path -LiteralPath "$carpeta\WDC.exe")) { return $carpeta }
  }
}

$juego = if ($Ruta) { $Ruta.Trim('"', ' ').TrimEnd('\') } else { Find-Juego }
if (-not $juego) { Stop-ConAviso 'No encuentro el juego. Dime dónde está: .\instalar.ps1 -Ruta "carpeta del juego"' }
if (-not (Test-Path -LiteralPath "$juego\WDC.exe")) { Stop-ConAviso "En esa carpeta no está el juego (falta WDC.exe): $juego" }
if (Get-Process WDC -ErrorAction SilentlyContinue) { Stop-ConAviso 'Cierra antes el juego.' }

$archivos = 'Archives\_resdesc_50_TiempoInfinito.lua', 'Archives\TiempoInfinito\_preSystem.lua', 'TiempoInfinito\tiempo_infinito.lua'
$ajustes = 'TiempoInfinito\ajustes.txt'
$sobrantes = 'Archives\TiempoInfinito\TI_preSystem_original.lua' # de las primeras versiones

if ($Quitar) {
  # Solo se borran los archivos del mod; las carpetas, si se quedan vacías.
  foreach ($a in $archivos + $ajustes + $sobrantes + 'TiempoInfinito\registro.txt') {
    if (Test-Path -LiteralPath "$juego\$a") { Remove-Item -LiteralPath "$juego\$a" -Force -Confirm:$false }
  }
  foreach ($c in "$juego\Archives\TiempoInfinito", "$juego\TiempoInfinito") {
    if ((Test-Path -LiteralPath $c) -and -not (Get-ChildItem -LiteralPath $c -Force)) { Remove-Item -LiteralPath $c -Confirm:$false }
  }
  Write-Host 'Mod quitado. Tus partidas siguen igual.' -ForegroundColor Green
  return
}

if (Test-Path -LiteralPath "$juego\TWDAccess") {
  Write-Host 'Aviso: también tienes TWD Access, que hace lo mismo. Usa solo uno de los dos.' -ForegroundColor Yellow
}
foreach ($a in $archivos + $ajustes) {
  $origen = "$PSScriptRoot\juego\$a"; $destino = "$juego\$a"
  if (-not (Test-Path -LiteralPath $origen)) { Stop-ConAviso "Falta un archivo del mod: $origen. Descomprime el .zip entero." }
  if ($a -eq $ajustes -and (Test-Path -LiteralPath $destino)) { continue }
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  Copy-Item -LiteralPath $origen -Destination $destino -Force
}
foreach ($a in $sobrantes) { if (Test-Path -LiteralPath "$juego\$a") { Remove-Item -LiteralPath "$juego\$a" -Force -Confirm:$false } }
Write-Host "Mod instalado en: $((Get-Item -LiteralPath $juego).FullName)" -ForegroundColor Green
