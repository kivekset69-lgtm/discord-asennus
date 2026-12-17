# asenna-discord.ps1
# Asentaa Discordin Windowsiin. Lataa asennusohjelman aina Discordin
# virallisesta osoitteesta, joten mitaan muuta tiedostoa ei tarvita.
#
# Ajo suoraan GitHubista:
#   irm https://raw.githubusercontent.com/kivekset69-lgtm/discord-asennus/main/asenna-discord.ps1 | iex

& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'   # nopeuttaa latausta

    # Sallitaan TLS 1.2 ja 1.3 (ei pakoteta vain yhta)
    try {
        [Net.ServicePointManager]::SecurityProtocol =
            [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls13
    } catch {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    }

    $url = 'https://discord.com/api/download?platform=win'
    $installer = Join-Path $env:TEMP 'DiscordSetup.exe'
    Remove-Item $installer -Force -ErrorAction SilentlyContinue

    Write-Host 'Ladataan Discordin asennusohjelma discord.comista...'
    $ok = $false

    # Tapa 1: Invoke-WebRequest
    try {
        Invoke-WebRequest -Uri $url -OutFile $installer -UseBasicParsing
        $ok = $true
    } catch {
        Write-Host "Tapa 1 ei toiminut: $($_.Exception.Message)" -ForegroundColor Yellow
    }

    # Tapa 2: Windowsin oma curl.exe
    if (-not $ok -and (Get-Command curl.exe -ErrorAction SilentlyContinue)) {
        Write-Host 'Kokeillaan curlilla...'
        & curl.exe -L --fail -s -o $installer $url
        if ($LASTEXITCODE -eq 0 -and (Test-Path $installer)) { $ok = $true }
        else { Write-Host "Tapa 2 ei toiminut (curl virhekoodi $LASTEXITCODE)" -ForegroundColor Yellow }
    }

    # Tapa 3: BITS
    if (-not $ok) {
        Write-Host 'Kokeillaan BITS-latausta...'
        try {
            Start-BitsTransfer -Source $url -Destination $installer
            $ok = $true
        } catch {
            Write-Host "Tapa 3 ei toiminut: $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }

    if (-not $ok) {
        Write-Host 'Lataus ei onnistunut millaan tavalla. Verkko saattaa estaa discord.comin.' -ForegroundColor Red
        return
    }

    # Tarkistetaan, etta asennusohjelma on aidosti Discordin allekirjoittama
    $sig = Get-AuthenticodeSignature -FilePath $installer
    if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Discord') {
        Write-Host "VAROITUS: allekirjoitus ei ole Discordin ($($sig.Status)). Asennus keskeytetty." -ForegroundColor Red
        Remove-Item $installer -Force -ErrorAction SilentlyContinue
        return
    }
    Write-Host "Allekirjoitus OK: $($sig.SignerCertificate.Subject)" -ForegroundColor Green

    Write-Host 'Asennetaan Discordia...'
    Start-Process -FilePath $installer -Wait
    Remove-Item $installer -Force -ErrorAction SilentlyContinue

    if (Test-Path "$env:LOCALAPPDATA\Discord\Update.exe") {
        Write-Host 'Discord asennettu!' -ForegroundColor Green
    } else {
        Write-Host 'Asennus kaynnistyi, mutta Discordia ei viela loydy. Odota hetki.' -ForegroundColor Yellow
    }
}
