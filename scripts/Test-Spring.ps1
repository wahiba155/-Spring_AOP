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

if ($Etape -eq 'final') {
    Verifier ($r.Sortie.Contains('roles=[ADMIN]')) 'ADMIN autorise pour les deux methodes'
    Verifier ($r.Sortie -match 'Before.*process' -and $r.Sortie -notmatch 'Before.*compute') '@Log reste selectif'

    Clear-Host
    Write-Host 'TP AOP - Authentification refusee (utilisateur puis mot de passe incorrects)'
    foreach ($identifiants in @(@('inconnu','1234','USER'), @('root','incorrect','ADMIN'))) {
        $echec = Executer-Java 'spring-aop' 'ma.enset.Application' $identifiants
        Write-Host ($identifiants -join ' ')
        Write-Host $echec.Sortie
        Verifier ($echec.Sortie.Contains('Access denied') -and -not $echec.Sortie.Contains('Business')) 'aucun appel metier apres echec authentification'
        $nom = if ($identifiants[0] -eq 'inconnu') { 'auth-utilisateur-inconnu' } else { 'auth-mot-de-passe-incorrect' }
        $echec.Sortie | Out-File "$script:Racine/screenshots/spring-aop/$nom.txt" -Encoding utf8
    }
    if ($Captures) { Capturer 'spring-aop' 'authentification-refusee' }

    foreach ($role in @('USER', 'sans-role', 'USER,ADMIN')) {
        Clear-Host
        Write-Host "TP AOP - Autorisations : root/1234 avec $role"
        $r = Executer-Java 'spring-aop' 'ma.enset.Application' @('root','1234',$role)
        $nom = $role.ToLower().Replace(',', '-')
        Conserver 'spring-aop' "roles-$nom" $r.Sortie
        Verifier ($r.Code -eq 0 -and $r.Sortie.Contains('Authentification reussie')) 'utilisateur authentifie'
        if ($role -eq 'USER') {
            Verifier ($r.Sortie.Contains('Business Process')) 'USER autorise pour process'
            Verifier (-not $r.Sortie.Contains('Business Computing') -and $r.Sortie -match 'pas autorise.*compute') 'USER refuse pour compute reservee ADMIN'
        } elseif ($role -eq 'sans-role') {
            Verifier (-not $r.Sortie.Contains('Business Process') -and -not $r.Sortie.Contains('Business Computing')) 'aucun role requis : aucune execution metier'
            Verifier (([regex]::Matches($r.Sortie, "n'etes pas autorise")).Count -eq 2) 'les deux methodes sont refusees'
        } else {
            Verifier ($r.Sortie.Contains('Business Process') -and $r.Sortie.Contains('Resultat compute : 40.0')) 'USER et ADMIN autorises ; resultat conserve'
        }
        if ($Captures) { Capturer 'spring-aop' "roles-$nom" }
    }
    Push-Location "$script:Racine/spring-aop"
    try {
        $bytecode = & javap -c -p -classpath target/classes ma.enset.service.MetierImpl 2>&1 | Out-String
        Conserver 'spring-aop' 'javap-sans-tissage-statique' $bytecode
        Verifier (-not $bytecode.Contains('aspectOf') -and -not $bytecode.Contains('ajc$')) 'aucun tissage statique dans MetierImpl'
    } finally { Pop-Location }
}
