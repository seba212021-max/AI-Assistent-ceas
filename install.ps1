# ASISTENT: descarca ultimul build in folderul "Asistent" de pe Desktop si il deschide.
# Ruleaza in PowerShell:
#   irm https://raw.githubusercontent.com/seba212021-max/AI-Assistent-ceas/main/install.ps1 | iex
# Nu cere parola sau Apple ID si nu instaleaza nimic pe PC. Textele sunt fara diacritice ca sa arate bine in orice consola.
# Pentru teste: ASISTENT_FARA_DESCHIDERE=1, ASISTENT_FOLDER (destinatia), ASISTENT_SURSA (adresa de descarcare).
function Install-Asistent {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'   # altfel descarcarea e foarte lenta in PowerShell 5.1
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $repo = 'seba212021-max/AI-Assistent-ceas'
    $sursa = if ($env:ASISTENT_SURSA) { $env:ASISTENT_SURSA } else { "https://github.com/$repo/releases/latest/download" }
    $folder = if ($env:ASISTENT_FOLDER) { $env:ASISTENT_FOLDER } else { Join-Path ([Environment]::GetFolderPath('Desktop')) 'Asistent' }
    $temp = Join-Path ([IO.Path]::GetTempPath()) ('asistent-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $temp | Out-Null
    try {
        Write-Host "`n  ASISTENT pentru Apple Watch" -ForegroundColor Cyan
        Write-Host '  1/3 Descarc ultimul build...'
        $ipa = Join-Path $temp 'Asistent.ipa'; $suma = "$ipa.sha256"
        try {
            Invoke-WebRequest -UseBasicParsing -Uri "$sursa/Asistent.ipa" -OutFile $ipa
            Invoke-WebRequest -UseBasicParsing -Uri "$sursa/Asistent.ipa.sha256" -OutFile $suma
        } catch { throw "Nu am putut descarca aplicatia. Verifica internetul si incearca din nou. Detalii: $($_.Exception.Message)" }
        Write-Host '  2/3 Verific fisierul...'
        $asteptat = ((Get-Content -Raw $suma).Trim() -split '\s+')[0]
        if ($asteptat -ne (Get-FileHash -Algorithm SHA256 -Path $ipa).Hash) { throw 'Fisierul descarcat este incomplet sau modificat. Ruleaza comanda din nou.' }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [IO.Compression.ZipFile]::OpenRead($ipa)
        try { $areCeas = @($zip.Entries | Where-Object { $_.FullName -like 'Payload/*.app/Watch/*.app/Info.plist' }).Count -gt 0 } finally { $zip.Dispose() }
        if (-not $areCeas) { throw 'Fisierul descarcat nu contine aplicatia de ceas.' }
        Write-Host '  3/3 Copiez in folderul Asistent...'
        New-Item -ItemType Directory -Force -Path $folder | Out-Null
        Copy-Item -Force $ipa (Join-Path $folder 'Asistent.ipa')
        Set-Content -Encoding ASCII -Path (Join-Path $folder 'Pasii urmatori.url') -Value "[InternetShortcut]`r`nURL=https://github.com/$repo/blob/main/INSTALARE.md"
        Write-Host "`n  Gata. Aplicatia este in: $folder" -ForegroundColor Green
        Write-Host "  Mai departe: deschide ""Pasii urmatori"" din acel folder.`n"
        if (-not $env:ASISTENT_FARA_DESCHIDERE) { Invoke-Item $folder }
    } finally { Remove-Item -Recurse -Force $temp -ErrorAction SilentlyContinue }
}
try { Install-Asistent } catch {
    Write-Host "`n  $($_.Exception.Message)`n" -ForegroundColor Red
    if ($env:ASISTENT_FARA_DESCHIDERE) { throw }   # in teste, eroarea trebuie sa se vada
}
