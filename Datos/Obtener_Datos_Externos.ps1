<# =========================================================================
   Universidad: Universidad Nacional de La Matanza (UNLaM)
   Materia: 3641 - Bases de Datos Aplicada
   Fecha: Noviembre 2026
   Integrantes: Matías Ezequiel Chiaravalle, Nahuel Battistelli, Agustín Nicolás Mussi Pulcini
   Objetivo: Script auxiliar:
             1) Web Scraping real de Wikipedia (List of FIFA World Cup referees)
                -> genera Datos\arbitros_scraping.csv
             2) Consumo de API 1 (Frankfurter - tipo de cambio)
                -> guarda Datos\api_frankfurter.json
             3) Consumo de API 2 (Banco Mundial - PBI per cápita)
                -> guarda Datos\api_worldbank_pbi.json
========================================================================= #>

$CarpetaDatos = Split-Path -Parent $MyInvocation.MyCommand.Path


# 1. API 1: Frankfurter (Tipo de cambio base USD)
#    URL: https://api.frankfurter.app/latest?from=USD&to=EUR,BRL,MXN,GBP

Write-Host "Descargando API 1 (Frankfurter - Tipo de Cambio)..." -ForegroundColor Cyan
$UrlFrankfurter = "https://api.frankfurter.app/latest?from=USD&to=EUR,BRL,MXN,GBP"
Invoke-WebRequest -Uri $UrlFrankfurter -OutFile (Join-Path $CarpetaDatos "api_frankfurter.json") -UseBasicParsing
Write-Host "  -> Guardado en api_frankfurter.json" -ForegroundColor Green


# 2. API 2: Banco Mundial (Indicador NY.GDP.PCAP.CD - PBI per cápita)
#    URL: https://api.worldbank.org/v2/country/ARG;BRA;USA;ITA;ESP;FRA/indicator/NY.GDP.PCAP.CD?format=json&date=2023

Write-Host "Descargando API 2 (Banco Mundial - PBI per cápita)..." -ForegroundColor Cyan
$UrlWorldBank = "https://api.worldbank.org/v2/country/ARG;BRA;USA;ITA;ESP;FRA/indicator/NY.GDP.PCAP.CD?format=json&date=2023"
Invoke-WebRequest -Uri $UrlWorldBank -OutFile (Join-Path $CarpetaDatos "api_worldbank_pbi.json") -UseBasicParsing
Write-Host "  -> Guardado en api_worldbank_pbi.json" -ForegroundColor Green


# 3. WEB SCRAPING: Wikipedia - List of FIFA World Cup referees
#    URL: https://en.wikipedia.org/wiki/List_of_FIFA_World_Cup_referees
#    Técnica: se descarga el HTML con Invoke-WebRequest. En la tabla "World Cup Final
#    match officials" cada árbitro aparece con la plantilla "flag athlete", que trae el
#    nombre y el código FIFA del país, por ejemplo [[John Langenus]] + BEL.
#    Con una expresión regular (regex) se extraen esos dos datos, el código se traduce
#    al nombre del país en español y se arma el CSV.

Write-Host "Haciendo Web Scraping de Wikipedia (Árbitros Mundialistas)..." -ForegroundColor Cyan
$UrlWiki = "https://en.wikipedia.org/wiki/List_of_FIFA_World_Cup_referees"
$Headers = @{ "User-Agent" = "UNLaM-BDA-TP-Mundial2026/1.0" }
$Html = (Invoke-WebRequest -Uri $UrlWiki -Headers $Headers -UseBasicParsing).Content

# Código FIFA -> nombre del país como figura en op.Pais (los que no están quedan con el código)
$Paises = @{
    ARG = 'Argentina'; BRA = 'Brasil'; URU = 'Uruguay'; MEX = 'México'; USA = 'Estados Unidos'
    ESP = 'España'; FRA = 'Francia'; ITA = 'Italia'; GER = 'Alemania'; ENG = 'Inglaterra'
    NED = 'Países Bajos'; BEL = 'Bélgica'; POL = 'Polonia'; POR = 'Portugal'; SUI = 'Suiza'
    SWE = 'Suecia'; HUN = 'Hungría'; AUT = 'Austria'; SCO = 'Escocia'; WAL = 'Gales'
    BOL = 'Bolivia'; ECU = 'Ecuador'; VEN = 'Venezuela'; COL = 'Colombia'; CRC = 'Costa Rica'
    KSA = 'Arabia Saudita'; QAT = 'Catar'; JPN = 'Japón'; IRN = 'Irán'; MAR = 'Marruecos'
    JOR = 'Jordania'; ISR = 'Israel'; SVN = 'Eslovenia'; CHI = 'Chile'
    URS = 'Unión Soviética'; TCH = 'Checoslovaquia'; GDR = 'Alemania Oriental'
}

$Patron = '"wt":"flag athlete","href":"[^"]*"\},"params":\{"1":\{"wt":"\[\[([^\]|"]+)(?:\|([^\]"]*))?\]\]"\},"2":\{"wt":"([A-Z]{3})"'

$FilasCsv = New-Object System.Collections.Generic.List[string]
$FilasCsv.Add("Nombre;Apellido;Nacionalidad;Categoria")
$Vistos = @{}
$Contador = 0

foreach ($m in [regex]::Matches($Html, $Patron)) {
    # Si el link tiene texto visible ([[Página|Nombre]]) se usa ese; si no, el nombre de la página
    $NombreCompleto = if ($m.Groups[2].Success) { $m.Groups[2].Value } else { $m.Groups[1].Value }
    $NombreCompleto = [System.Net.WebUtility]::HtmlDecode($NombreCompleto) -replace '\s*\(.*\)$', ''
    $NombreCompleto = $NombreCompleto.Trim()
    if ($NombreCompleto -eq '' -or $Vistos.ContainsKey($NombreCompleto)) { continue }
    $Vistos[$NombreCompleto] = $true

    $Codigo = $m.Groups[3].Value
    $Pais = if ($Paises.ContainsKey($Codigo)) { $Paises[$Codigo] } else { $Codigo }
    $Partes = $NombreCompleto -split '\s+', 2
    $FilasCsv.Add("$($Partes[0]);$($Partes[1]);$Pais;FIFA")
    $Contador++
}

if ($Contador -eq 0) {
    Write-Host "  !! No se encontró ningún árbitro: Wikipedia pudo haber cambiado el formato de la página." -ForegroundColor Red
}

$RutaCsv = Join-Path $CarpetaDatos "arbitros_scraping.csv"
[System.IO.File]::WriteAllLines($RutaCsv, $FilasCsv, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "  -> Scrapeados $Contador árbitros en arbitros_scraping.csv" -ForegroundColor Green
