param([switch]$Captures, [switch]$SansAspectsSeulement)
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
