<#
Belediye sitesindeki haber görsellerini API'nin uploads klasörüne indirir, sonra
site-icerigi.sql ile haber ve duyuruları taslak ekler. Yeniden çalıştırılabilir.

  powershell -ExecutionPolicy Bypass -File backend/seed/site-icerigi.ps1

Canlıda -Server, -Database ve -Uploads (API'nin Uploads:Path klasörü) verilir.
#>
param(
    [string]$Server = '(localdb)\MSSQLLocalDB',
    [string]$Database = 'AgriBelediyesi',
    [string]$Uploads = "$PSScriptRoot\..\AgriBelediyesi.Api\uploads"
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$images = [ordered]@{
    '946' = 'kadina-yonelik-siddete-karsi-dayanisma-paneli.jpeg'
    '945' = 'market-denetimlerimiz-devam-ediyor.jpeg'
    '944' = 'agri-belediyesinden-cifte-park-acilisi.jpeg'
    '943' = 'agri-belediyesi-agac-budama-calismalarini-surduruyor.jpeg'
    '942' = 'irat-mahallesi-927-sokakta-200-metrelik-hat-yenilendi.jpeg'
    '941' = 'kazim-karabekir-mahallesinde-400-metrelik-icme-suyu-hatti-yenilendi.jpeg'
    '940' = 'agri-belediyesinden-sivil-toplum-kuruluslariyla-istisare-bulusmasi.jpeg'
    '938' = 'kadin-kent-bostaninda-sezonun-son-hasadi-yapildi.jpeg'
    '937' = 'agri-belediyesi-yeni-park-alani-olusturuyor.jpeg'
    '934' = 'fatih-mahallesinde-yeni-altyapi-calismalari-basladi.jpeg'
    '933' = 'asfalt-calismalarimiz-kent-genelinde-devam-ediyor.jpeg'
    '930' = 'agri-belediyesinin-kaldirim-calismalari-devam-ediyor.jpeg'
    '928' = 'agri-belediyesi-katilimci-butce-surecinde-4-pilot-mahallede-halkin-proje-tercihleri-belirlendi.JPG'
}

$null = New-Item -ItemType Directory -Force $Uploads
$Uploads = (Resolve-Path $Uploads).Path
$web = New-Object Net.WebClient
$downloaded = 0
foreach ($no in $images.Keys) {
    # site-icerigi.sql içindeki kimliğin tiresiz hâli
    $path = Join-Path $Uploads "0a9e1000000040008000000000000$no.jpg"
    if (Test-Path $path) { continue }
    $web.Headers['User-Agent'] = 'Mozilla/5.0'
    $bytes = $web.DownloadData("https://www.agri.bel.tr/dosya/haber/730x411/$($images[$no])")
    # Yeniden çizilir; böylece konum gibi EXIF bilgileri elenir.
    $source = [Drawing.Image]::FromStream([IO.MemoryStream]::new($bytes))
    $clean = New-Object Drawing.Bitmap $source.Width, $source.Height
    $graphics = [Drawing.Graphics]::FromImage($clean)
    $graphics.DrawImage($source, 0, 0, $source.Width, $source.Height)
    $clean.Save($path, [Drawing.Imaging.ImageFormat]::Jpeg)
    $graphics.Dispose(); $clean.Dispose(); $source.Dispose()
    $downloaded++
}
"$downloaded görsel indirildi."

sqlcmd -S $Server -d $Database -I -b -f 65001 -i "$PSScriptRoot\site-icerigi.sql"
exit $LASTEXITCODE
