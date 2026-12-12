# Roda todos os testes automáticos (testes/teste_*.tscn) e mostra quais passaram.
#
# Uso, na pasta do projeto:
#   powershell -ExecutionPolicy Bypass -File testes\rodar_testes.ps1 -Godot "C:\caminho\Godot_v4.7.2-stable_win64_console.exe"
# Sem -Godot, usa a variável de ambiente GODOT, ou procura o Godot na Área de Trabalho.
# Sai com 0 se todos passaram.

param([string]$Godot = $env:GODOT)

$projeto = Split-Path -Parent $PSScriptRoot
if (-not $Godot) {
    $achado = Get-ChildItem -Path "$env:USERPROFILE\Desktop" -Recurse -Depth 2 -Filter "Godot_v4.7*_console.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($achado) { $Godot = $achado.FullName }
}
if (-not $Godot -or -not (Test-Path $Godot)) {
    Write-Host "Godot não encontrado. Passe -Godot com o caminho do Godot_v4.7.2-stable_win64_console.exe."
    exit 2
}

# Importa os recursos uma vez (necessário num clone novo).
& $Godot --headless --path $projeto --import *> $null

$falhas = @()
foreach ($cena in Get-ChildItem -Path "$projeto\testes" -Filter "teste_*.tscn" | Sort-Object Name) {
    $saida = & $Godot --headless --path $projeto "res://testes/$($cena.Name)" 2>&1 | Out-String
    $erros = ([regex]::Matches($saida, "SCRIPT ERROR|ERROR:")).Count
    if ($LASTEXITCODE -eq 0 -and $erros -eq 0) {
        Write-Host ("ok      " + $cena.BaseName)
    } else {
        Write-Host ("FALHOU  " + $cena.BaseName)
        $saida -split "`n" | Where-Object { $_ -match "FALHOU|ERROR" } | ForEach-Object { Write-Host ("        " + $_.Trim()) }
        $falhas += $cena.BaseName
    }
}

if ($falhas.Count -eq 0) {
    Write-Host "`nTUDO OK"
    exit 0
}
Write-Host ("`n{0} teste(s) falharam: {1}" -f $falhas.Count, ($falhas -join ", "))
exit 1
