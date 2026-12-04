param([switch]$Captures, [switch]$SansAspectsSeulement, [switch]$LoggingSeulement)
. "$PSScriptRoot/Commun.ps1"
if ($Captures) { . "$PSScriptRoot/Capture.ps1" }

Clear-Host
Write-Host 'TP AOP - Banque sans aspects : creation, versement, retrait, solde negatif'
$null = Compiler 'aspectj-banque' @('-Psans-aspects') 'compilation-sans-aspects.txt'
Write-Host 'Entree : compte 1, solde 9000, V 1000, R 2000, R 20000, C, Q'
$r = Executer-Java 'aspectj-banque' 'test.Application' @() "1`n9000`nV`n1000`nR`n2000`nR`n20000`nC`nQ`n"
Conserver 'aspectj-banque' '01-sans-aspects' $r.Sortie
Verifier ($r.Code -eq 0) 'sortie normale'
foreach ($solde in @(9000, 10000, 8000, -12000)) {
    Verifier ($r.Sortie.Contains("solde=$solde.0}")) "solde observe : $solde"
}
Verifier (-not $r.Sortie.Contains('execution de')) 'aucun aspect de journalisation'
if ($Captures) { Capturer 'aspectj-banque' '01-sans-aspects' }
if ($SansAspectsSeulement) { exit 0 }

foreach ($profil in @('before-after', 'logging')) {
    $compilation = Compiler 'aspectj-banque' @("-P$profil") "compilation-$profil.txt"
    Clear-Host
    Write-Host "TP AOP - Banque : journalisation $profil"
    $r = Executer-Java 'aspectj-banque' 'test.Application' @() "1`n9000`nV`n1000`nR`n2000`nQ`n" @('-Dbanque.log.console=true')
    Conserver 'aspectj-banque' "02-$profil" $r.Sortie
    Verifier ($r.Code -eq 0 -and $r.Sortie.Contains('solde=8000.0}')) 'operations et valeurs de retour conservees'
    foreach ($methode in @('addCompte', 'consulter', 'verser', 'retirer')) {
        Verifier ($r.Sortie.Contains($methode)) "signature journalisee : $methode"
    }
    Verifier ($r.Sortie -match 'Duree d.execution.*\d+ ms') 'duree reelle mesuree'
    if ($profil -eq 'logging') {
        Verifier ($r.Sortie.Contains('Avant initialisation') -and $r.Sortie.Contains('Apres initialisation')) 'initialisation du constructeur avec Before et After'
        $xml = Get-Content "$script:Racine/aspectj-banque/log.xml" -Raw
        $xml | Out-File "$script:Racine/screenshots/aspectj-banque/03-journal.xml" -Encoding utf8
        $document = [xml]$xml
        Verifier ($document.log.record.Count -gt 10) 'fichier XML reel complet et lisible'
    }
    if ($Captures) {
        Clear-Host
        Write-Host "Execution reelle : journalisation $profil (extrait stderr JUL)"
        $r.Sortie -split '\r?\n' | Where-Object { $_ -match '^INFO:' } | Select-Object -Last 15 | ForEach-Object { Write-Host $_ }
        Write-Host 'Sortie complete conservee dans le fichier .txt correspondant.'
        Capturer 'aspectj-banque' "02-$profil"
    }
}
Clear-Host
Write-Host 'Fichier log.xml produit par java.util.logging.FileHandler (debut)'
Get-Content "$script:Racine/aspectj-banque/log.xml" | Select-Object -First 27 | ForEach-Object { Write-Host $_ }
if ($Captures) { Capturer 'aspectj-banque' '03-journal-xml' }
if ($LoggingSeulement) { exit 0 }
