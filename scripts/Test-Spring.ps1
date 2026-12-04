param([switch]$Captures, [ValidateSet('initial', 'before', 'around', 'annotation', 'final')]$Etape = 'final')
. "$PSScriptRoot/Commun.ps1"
if ($Captures) { . "$PSScriptRoot/Capture.ps1" }
$null = Compiler 'spring-aop' @() "compilation-$Etape.txt"
Clear-Host
Write-Host "TP AOP - Spring : $Etape"
$r = Executer-Java 'spring-aop' 'ma.enset.Application'
Conserver 'spring-aop' $Etape $r.Sortie
Verifier ($r.Code -eq 0 -and $r.Sortie.Contains('Business Process') -and $r.Sortie.Contains('Resultat compute : 40.0')) 'process et compute (double) fonctionnent'
if ($Etape -eq 'initial') {
    Verifier ($r.Sortie.Contains('Proxy Spring : false') -and $r.Sortie.Contains('Classe du bean : ma.enset.service.MetierImpl')) 'bean initial sans proxy'
} else {
    Verifier ($r.Sortie.Contains('Proxy Spring : true') -and $r.Sortie.Contains('Proxy JDK : true')) 'proxy JDK cree par Spring'
}
if ($Etape -eq 'before') {
    Verifier ($r.Sortie.Contains('From LoggingAspect Before')) 'Before intercepte process'
}
if ($Etape -eq 'around') {
    foreach ($methode in @('process', 'compute')) {
        Verifier ($r.Sortie -match "Before.*$methode" -and $r.Sortie -match "After.*$methode") "Around sur $methode"
    }
    Verifier ($r.Sortie -match 'Duree d.execution : \d+ ms') 'duree mesuree'
}
if ($Etape -eq 'annotation') {
    Verifier ($r.Sortie -match 'Before.*process' -and $r.Sortie -notmatch 'Before.*compute') 'seule process annotee @Log est journalisee'
}
if ($Captures) { Capturer 'spring-aop' $Etape }
