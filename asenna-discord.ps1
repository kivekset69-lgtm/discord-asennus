# asenna-discord.ps1
# Asentaa Discordin Windowsiin. Lataa asennusohjelman aina Discordin
# virallisesta osoitteesta, joten mitaan muuta tiedostoa ei tarvita.
#
# Ajo suoraan GitHubista:
#   irm https://raw.githubusercontent.com/KAYTTAJA/REPO/main/asenna-discord.ps1 | iex

& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'   # nopeuttaa latausta
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $installer = Join-Path $env:TEMP 'DiscordSetup.exe'

    Write-Host 'Ladataan Discordin asennusohjelma discord.comista...'
    Invoke-WebRequest -Uri 'https://discord.com/api/download?platform=win' -OutFile $installer -UseBasicParsing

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
