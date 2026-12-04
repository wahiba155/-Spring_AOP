# Outils de verification du TP, sans modifier les parametres de la machine.
$ErrorActionPreference = 'Stop'
$script:Racine = Split-Path $PSScriptRoot -Parent
if (-not $env:JAVA_HOME) {
    throw 'Definir JAVA_HOME vers un JDK 8 complet avant les tests.'
}
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
if (-not (Get-Command mvn.cmd -ErrorAction SilentlyContinue)) {
    throw 'Ajouter le dossier bin de Maven au PATH avant les tests.'
}

function Compiler($Projet, $Options = @(), $Preuve = 'compilation.txt') {
    Push-Location (Join-Path $script:Racine $Projet)
    try {
        $dossier = Join-Path $script:Racine "screenshots/$Projet"
        New-Item -ItemType Directory -Force $dossier | Out-Null
        $sortie = & mvn.cmd -B '-Dstyle.color=never' @Options clean package 2>&1
        $code = $LASTEXITCODE
        $sortie | Out-File (Join-Path $dossier $Preuve) -Encoding utf8
        if ($code -ne 0) { $sortie | Write-Host; throw "Compilation echouee : $Projet" }
        Write-Host "$Projet : BUILD SUCCESS ($($Options -join ' '))"
        return ($sortie -join "`n")
    } finally { Pop-Location }
}

function Executer-Java($Projet, $Classe, $Arguments = @(), $Entree = '', $Options = @()) {
    # ProcessStartInfo conserve stdout/stderr reels, y compris les erreurs attendues.
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $java = Join-Path $env:JAVA_HOME 'bin/java.exe'
    $info.FileName = $env:ComSpec
    $info.WorkingDirectory = Join-Path $script:Racine $Projet
    $argumentsJava = (@('-Dfile.encoding=UTF-8', '-Dsun.stdout.encoding=UTF-8', '-Dsun.stderr.encoding=UTF-8') + $Options + @('-cp', '"target/classes;target/dependency/*"', $Classe) + $Arguments) -join ' '
    # Fusion native des deux flux avant lecture : ordre reel des messages conserve.
    $info.Arguments = '/d /s /c ""' + $java + '" ' + $argumentsJava + ' 2>&1"'
    $info.UseShellExecute = $false
    $info.RedirectStandardInput = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = New-Object System.Text.UTF8Encoding
    $info.StandardErrorEncoding = New-Object System.Text.UTF8Encoding
    $processus = New-Object System.Diagnostics.Process
    $processus.StartInfo = $info
    $null = $processus.Start()
    $stdout = $processus.StandardOutput.ReadToEndAsync()
    $stderr = $processus.StandardError.ReadToEndAsync()
    $processus.StandardInput.Write($Entree)
    $processus.StandardInput.Close()
    if (-not $processus.WaitForExit(30000)) {
        $processus.Kill()
        throw 'Execution bloquee au-dela de 30 secondes.'
    }
    return [PSCustomObject]@{ Sortie = $stdout.Result + $stderr.Result; Code = $processus.ExitCode }
}

function Verifier($Condition, $Message) {
    if (-not $Condition) { throw "ECHEC : $Message" }
    Write-Host "OK : $Message"
}

function Conserver($Projet, $Nom, $Texte) {
    $chemin = Join-Path $script:Racine "screenshots/$Projet/$Nom.txt"
    $Texte | Out-File $chemin -Encoding utf8
    Write-Host $Texte
}
