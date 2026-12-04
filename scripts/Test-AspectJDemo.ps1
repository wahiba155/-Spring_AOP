param([switch]$Captures)
. "$PSScriptRoot/Commun.ps1"
if ($Captures) { . "$PSScriptRoot/Capture.ps1" }

$etapes = @('sans-aspect', 'natif-before-after', 'natif-sans-proceed', 'natif-around',
    'annotations-before-after', 'annotations-sans-proceed', 'annotations-around')
foreach ($etape in $etapes) {
    Clear-Host
    Write-Host "TP AOP - AspectJ : $etape"
    $compilation = Compiler 'aspectj-demo' @("-Ddemo=$etape") "compilation-$etape.txt"
    $r = Executer-Java 'aspectj-demo' 'test.Application'
    Conserver 'aspectj-demo' $etape $r.Sortie
    Verifier ($r.Code -eq 0) "$etape : code de sortie 0"
    $lignes = @($r.Sortie.Trim() -split '\r?\n')
    if ($etape -eq 'sans-aspect') {
        Verifier ($lignes.Count -eq 1 -and $lignes[0] -eq 'Message from main Application') 'main seul'
    } else {
        $sansProceed = $etape -like '*sans-proceed'
        Verifier ($lignes[0] -like 'Before main*' -and $lignes[-1] -like 'After main*') 'ordre Before / After'
        Verifier (($r.Sortie.Contains('Message from main Application')) -eq (-not $sansProceed)) 'presence de main controlee par proceed'
        Verifier ($compilation.Contains('advised by')) 'tissage confirme par ajc'
    }
    if ($Captures) { Capturer 'aspectj-demo' $etape }
}
Clear-Host
Write-Host 'Verification du tissage statique : javap -c -p test.Application'
Push-Location "$script:Racine/aspectj-demo"
try {
    $bytecode = & javap -c -p -classpath target/classes test.Application 2>&1 | Out-String
    Conserver 'aspectj-demo' 'tissage-javap' $bytecode
    Clear-Host
    Write-Host 'javap -c -p -classpath target/classes test.Application (extraits reels)'
    $bytecode -split '\r?\n' | Select-String 'aspectOf|main_aroundBody|Before main|After main|Message from' -Context 1,1 | ForEach-Object { Write-Host $_ }
    Verifier ($bytecode.Contains('aspects/SecondAspect.aspectOf') -and $bytecode.Contains('main_aroundBody1$advice')) 'appels de SecondAspect dans le bytecode de Application'
    if ($Captures) { Capturer 'aspectj-demo' 'tissage-javap' }
} finally { Pop-Location }
