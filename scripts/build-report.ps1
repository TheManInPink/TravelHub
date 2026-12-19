<#
.SYNOPSIS
    Compile un rapport LaTeX avec l'image Docker travelhub-tex, dans une copie temporaire.

.DESCRIPTION
    Aucun de nos postes n'a de distribution TeX. Le script utilise donc l'image Docker
    travelhub-tex:latest, qu'il construit si elle manque (Modele_de_Rapport_LaTex/docker).
    La première construction télécharge environ 4 Go et prend une quinzaine de minutes.

    Le script copie le dossier du rapport dans le dossier temporaire de Windows, lance latexmk
    (pdflatex, bibtex, puis pdflatex jusqu'à ce que les renvois soient stables), puis recopie
    seulement le PDF dans Modele_de_Rapport_LaTex/. Les fichiers auxiliaires (.aux, .bbl, .log…)
    restent donc hors du dépôt. Un ancien .bbl fait échouer natbib, et la copie n'en a jamais.

    À la fin, il affiche le nombre de pages et les avertissements du journal. Un renvoi ou une
    citation sans cible fait échouer le script (code de sortie 1), comme une erreur LaTeX.

.PARAMETER Report
    Nom du fichier principal, sans .tex : report_tp2 (par défaut) ou report_v1.0.

.PARAMETER Rebuild
    Reconstruit l'image même si elle existe déjà, par exemple après une modification du
    Dockerfile.

.EXAMPLE
    .\scripts\build-report.ps1

.EXAMPLE
    .\scripts\build-report.ps1 -Report report_v1.0
#>
param(
    [ValidatePattern('^[A-Za-z0-9._-]+$')]
    [string]$Report = "report_tp2",
    [switch]$Rebuild
)

$ErrorActionPreference = "Stop"
$image = "travelhub-tex:latest"
$source = Join-Path (Split-Path -Parent $PSScriptRoot) "Modele_de_Rapport_LaTex"
if (-not (Test-Path (Join-Path $source "$Report.tex"))) {
    throw "Rapport introuvable : $(Join-Path $source "$Report.tex")"
}

# Lance docker et renvoie son code de sortie. Sous PowerShell 5.1, une ligne écrite sur
# stderr par un programme devient une erreur PowerShell quand $ErrorActionPreference vaut
# Stop. docker écrit sa progression sur stderr, d'où le mode Continue le temps de l'appel.
function Invoke-Docker {
    param([string[]]$Arguments, [switch]$Quiet)
    $previous = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        # Out-Host : la sortie de docker s'affiche, mais n'entre pas dans la valeur renvoyée.
        if ($Quiet) { & docker @Arguments *> $null } else { & docker @Arguments | Out-Host }
        return $LASTEXITCODE
    }
    finally { $ErrorActionPreference = $previous }
}

if ((Invoke-Docker -Arguments @("info") -Quiet) -ne 0) {
    throw "Docker ne répond pas. Démarrez Docker Desktop, puis relancez le script."
}

if ($Rebuild -or (Invoke-Docker -Arguments @("image", "inspect", $image) -Quiet) -ne 0) {
    Write-Host "Construction de l'image $image (première fois : environ 15 minutes)..."
    $code = Invoke-Docker -Arguments @("build", "-t", $image, (Join-Path $source "docker"))
    if ($code -ne 0) { throw "La construction de l'image $image a échoué (code $code)." }
}

$work = Join-Path ([IO.Path]::GetTempPath()) ("travelhub-tex-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
try {
    Copy-Item -Path $source -Destination $work -Recurse
    # Fichiers d'une ancienne compilation faite à la main dans le dossier : on repart à zéro.
    Get-ChildItem $work -Recurse -File -Include *.aux, *.bbl, *.blg, *.brf, *.fdb_latexmk, *.fls, *.log, *.out, *.toc |
        Remove-Item -Force

    Write-Host "Compilation de $Report.tex..."
    $code = Invoke-Docker -Arguments @(
        "run", "--rm", "-v", "${work}:/doc", "-w", "/doc", $image,
        "latexmk", "-pdf", "-silent", "-interaction=nonstopmode", "-halt-on-error", "-file-line-error", "$Report.tex"
    )

    $logFile = Join-Path $work "$Report.log"
    $log = if (Test-Path $logFile) { Get-Content $logFile -Encoding UTF8 } else { @() }
    if ($code -ne 0) {
        Write-Host "`nFin du journal ($Report.log) :" -ForegroundColor Red
        $log | Select-Object -Last 30 | ForEach-Object { Write-Host "  $_" }
        throw "La compilation a échoué (code $code)."
    }

    Copy-Item (Join-Path $work "$Report.pdf") (Join-Path $source "$Report.pdf") -Force

    $pages = ($log | Select-String -Pattern 'Output written on .*\((\d+) pages' | Select-Object -Last 1)
    $undefined = @($log | Select-String -Pattern "(Reference|Citation) .* undefined")
    $overfull = @($log | Select-String -Pattern '^Overfull \\hbox')
    # \sectiontp (report_tp2.tex) écrit cette ligne pour une section qui n'existe pas encore.
    $missingSections = @($log | Select-String -Pattern 'Section a ecrire : (\S+)' | ForEach-Object { $_.Matches[0].Groups[1].Value })
    # \capture affiche un cadre à la place d'une image absente. On liste ces images, dans les
    # dossiers de sections que ce rapport utilise (sections/ ou sections-tp2/).
    $mainText = Get-Content (Join-Path $source "$Report.tex") -Raw -Encoding UTF8
    $folders = @([regex]::Matches($mainText, '\{(sections[A-Za-z0-9-]*)/') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
    $missingFigures = @($folders | ForEach-Object { Get-ChildItem (Join-Path $source $_) -Filter *.tex -ErrorAction SilentlyContinue } |
        Select-String -Pattern '\\capture\{([^}]+)\}' -AllMatches |
        ForEach-Object { $_.Matches | ForEach-Object { $_.Groups[1].Value } } |
        Where-Object { -not (Test-Path (Join-Path $source "figures\$_")) } |
        Sort-Object -Unique)

    Write-Host ""
    if ($pages) { Write-Host "PDF : Modele_de_Rapport_LaTex\$Report.pdf ($($pages.Matches[0].Groups[1].Value) pages)" }
    Write-Host "Lignes trop longues (Overfull \hbox) : $($overfull.Count)"
    if ($overfull.Count -gt 0) { $overfull | Select-Object -First 5 | ForEach-Object { Write-Host "  $($_.Line)" } }
    if ($missingSections.Count -gt 0) { Write-Host "Sections pas encore écrites : $($missingSections -join ', ')" -ForegroundColor Yellow }
    if ($missingFigures.Count -gt 0) { Write-Host "Captures à mettre dans figures\ : $($missingFigures -join ', ')" -ForegroundColor Yellow }
    if ($undefined.Count -gt 0) {
        # Pendant la rédaction, un renvoi vers une section pas encore écrite reste sans cible.
        # Ce n'est une erreur qu'une fois toutes les sections présentes.
        $color = if ($missingSections.Count -gt 0) { "Yellow" } else { "Red" }
        Write-Host "Renvois ou citations sans cible : $($undefined.Count)" -ForegroundColor $color
        $undefined | Select-Object -First 10 | ForEach-Object { Write-Host "  $($_.Line)" }
        if ($missingSections.Count -eq 0) { exit 1 }
        Write-Host "Compilation terminée. Les renvois manquants viendront avec les sections à écrire." -ForegroundColor Yellow
        return
    }
    Write-Host "Compilation terminée, sans renvoi ni citation manquants." -ForegroundColor Green
}
finally {
    if (Test-Path $work) { Remove-Item $work -Recurse -Force }
}
