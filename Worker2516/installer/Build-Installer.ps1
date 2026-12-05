param(
    [string] $Compiler = "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Compiler -PathType Leaf)) {
    $Compiler = (Get-Command ISCC.exe -ErrorAction SilentlyContinue).Source
}
if (-not $Compiler) {
    throw 'Informe o caminho do ISCC.exe pelo parâmetro -Compiler.'
}

$project = Join-Path $PSScriptRoot '..\Worker2516.csproj'
$output = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\dist'))
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$payload = Join-Path $tempRoot ('Worker2516-' + [Guid]::NewGuid().ToString('N'))

try {
    dotnet publish $project -c Release -r win-x64 --self-contained true -o $payload
    if ($LASTEXITCODE -ne 0) { throw "dotnet publish falhou ($LASTEXITCODE)." }

    & $Compiler "/DPayloadDir=$payload" "/O$output" (Join-Path $PSScriptRoot 'Worker2516.iss')
    if ($LASTEXITCODE -ne 0) { throw "O compilador Inno Setup falhou ($LASTEXITCODE)." }
}
finally {
    if (Test-Path -LiteralPath $payload -PathType Container) {
        $resolved = (Resolve-Path -LiteralPath $payload).Path
        if ($resolved -eq $payload -and (Split-Path $resolved -Leaf) -match '^Worker2516-[0-9a-f]{32}$') {
            Remove-Item -LiteralPath $resolved -Recurse -Force
        }
    }
}
