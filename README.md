# TP : Programmation orientée aspect avec AspectJ et Spring AOP
Réalisé par : Wahiba MOUSSAOUI

## 1. Introduction

La programmation orientée aspect (AOP) complète la programmation orientée objet en séparant les préoccupations transversales du code métier. Ce TP reproduit progressivement les démonstrations du professeur : découverte d’AspectJ, application bancaire console, puis journalisation et autorisations avec Spring AOP.


## 2. Environnement technique

| Outil | Version utilisée |
|---|---|
| Système | Windows 11, x64 |
| IDE | IntelliJ IDEA 2026.2.3, terminal PowerShell intégré |
| JDK | OpenJDK 11.0.2 installé, compilation ciblant Java 8 |
| Maven | Apache Maven 3.9.9 |
| AspectJ | `aspectjrt`, `aspectjtools`, `aspectjweaver` 1.9.6 selon le projet |
| Plugin de compilation AspectJ | `aspectj-maven-plugin` 1.14.0 |
| Spring Framework | 5.3.8 |
| Journalisation | `java.util.logging`, fourni par le JDK |
| Git | 2.55.0.windows.5 |


## 3. Partie 1 — Introduction à AspectJ

### Configuration Maven

[Le POM](aspectj-demo/pom.xml) déclare `aspectjrt` et utilise le compilateur `ajc` fourni par `aspectjtools`, via le plugin Maven. La compilation principale par `javac` est désactivée pour éviter une seconde compilation sans tissage. `showWeaveInfo` affiche les points de jonction effectivement tissés.

La propriété Maven `demo` sélectionne une seule étape dans `src/examples`. Les deux syntaxes ne sont donc pas actives simultanément. Un `clean` est nécessaire à chaque changement d’étape.

**Test : configuration et tissage à la compilation.** Le build réussit et `ajc` annonce les advices appliqués à `main`.

![Configuration Maven et messages réels de tissage](screenshots/aspectj-demo/configuration-maven.png)

### Première application sans aspect

**Test : `sans-aspect`.** `test.Application.main(String[] args)` affiche uniquement `Message from main Application`.

![Application sans aspect](screenshots/aspectj-demo/sans-aspect.png)

### Syntaxe native : FirstAspect

`FirstAspect.aj` définit le pointcut `pc1` et les advices `before` et `after`. L’expression `execution(* test.*.main(..))` sélectionne l’exécution de `main` dans les classes du package `test` : `*` représente un type ou un nom quelconque et `..` une liste quelconque de paramètres.

![Code source réel de FirstAspect et Application](screenshots/aspectj-demo/code-before-after.png)

**Test : `natif-before-after`.** L’ordre obtenu est bien `Before`, message de `main`, puis `After`.

![Before et After natifs](screenshots/aspectj-demo/natif-before-after.png)

**Test : `natif-sans-proceed`.** L’advice `around` affiche ses deux messages mais le corps de `main` n’est pas exécuté.

![Around natif sans proceed](screenshots/aspectj-demo/natif-sans-proceed.png)

**Test : `natif-around`.** L’appel explicite à `proceed()` rétablit l’exécution de `main` entre les deux traitements.

![Around natif avec proceed](screenshots/aspectj-demo/natif-around.png)

### Syntaxe Java : SecondAspect

`SecondAspect` utilise `@Aspect`, `@Pointcut`, `@Before`, `@After` et, dans l’étape suivante, `@Around`. `ProceedingJoinPoint.proceed()` remplace le `proceed()` de la syntaxe native. La variante sans `proceed` utilise également la signature exacte `execution(public static void test.Application.main(String[]))` montrée dans le cours.

**Test : `annotations-before-after`.** Les deux messages entourent celui de `main`.

![Before et After par annotations](screenshots/aspectj-demo/annotations-before-after.png)

**Test : `annotations-sans-proceed`.** Le message de l’application disparaît ; seuls les traitements de l’aspect sont exécutés.

![Annotations sans proceed](screenshots/aspectj-demo/annotations-sans-proceed.png)

**Test : `annotations-around`.** L’advice appelle `proceed()` et l’application s’exécute normalement.

![Around par annotations](screenshots/aspectj-demo/annotations-around.png)

### Vérification du tissage statique

**Test : inspection avec `javap -c -p`.** Le bytecode de `Application` contient `SecondAspect.aspectOf` et les méthodes synthétiques `main_aroundBody...`, absentes du source initial. Le compilateur AspectJ a donc enrichi le fichier `.class` ; aucun agent Java ni plugin IntelliJ n’est nécessaire à son exécution.

![Bytecode réellement tissé](screenshots/aspectj-demo/tissage-javap.png)

La [sortie complète de javap](screenshots/aspectj-demo/tissage-javap.txt) est conservée. Le tissage est dit statique ici parce qu’il intervient pendant la compilation, avant le lancement de la JVM.

## 4. Partie 2 — Application bancaire avec AspectJ

### Couche métier et application console

- `metier.Compte` : `Long code`, `double solde`, constructeurs, accesseurs et `toString`.
- `IMetierBanque` : `addCompte`, `consulter`, `verser` et `retirer`.
- `MetierBanqueImpl` : stockage dans une `HashMap<Long, Compte>` ; aucun contrôle du solde dans `retirer`.
- `test.Application` : `main` appelle `start`, qui lit un compte avec `Scanner`, puis propose `V`, `R`, `C` et `Q`.

Les décimales se saisissent avec un point. Un seul `Scanner` est partagé avec l’aspect de sécurité, afin d’éviter que deux lecteurs tamponnés de `System.in` consomment les saisies l’un de l’autre, notamment lors des tests automatisés. Cette adaptation ne place aucune vérification de sécurité dans le métier.

### Test avant les aspects

**Test : création, versement, retrait normal puis retrait excessif.** Pour le compte 1, le solde évolue de `9000` à `10000` après un versement de `1000`, puis à `8000` après un retrait de `2000`. Un retrait de `20000` produit ensuite `-12000` : le défaut pédagogique est bien présent.

![Compte et solde négatif sans aspects](screenshots/aspectj-banque/01-sans-aspects.png)

### LoggingAspect

Le pointcut `execution(* metier.MetierBanqueImpl.*(..))` cible les méthodes de l’implémentation métier, variante explicitement proposée par le professeur. La première version utilise `@Before` et `@After` avec `JoinPoint.getSignature()`.

**Test : journalisation Before/After.** Les noms des quatre opérations et leurs durées sont présents ; les opérations bancaires continuent à fonctionner.

![Journalisation Before et After](screenshots/aspectj-banque/02-before-after.png)

La version finale utilise `@Around`, des instants locaux `t1` et `t2`, puis retourne le résultat de `proceed()` pour ne pas perdre le `Compte` retourné par `consulter`. Elle récupère aussi les arguments, la cible et l’emplacement source du point de jonction.

**Test : journalisation Around et durées.** Les signatures et les durées réellement mesurées sont enregistrées. Une durée de `0 ms` est normale pour ces traitements très courts ; aucun délai artificiel n’a été ajouté.

![Journalisation Around et durées réelles](screenshots/aspectj-banque/02-logging.png)

Le seul système utilisé est `java.util.logging` : `Logger`, `FileHandler("log.xml")` et `XMLFormatter`. Par défaut, `setUseParentHandlers(false)` désactive la console comme dans la vidéo. L’option de démonstration `-Dbanque.log.console=true` permet de revoir les messages dans le terminal.

**Test : fichier XML et constructeur.** Le XML produit est complet et analysable. L’initialisation de `MetierBanqueImpl` est journalisée par un pointcut `initialization(metier.MetierBanqueImpl.new(..))` avec deux advices `@Before` et `@After` : ce point de jonction n’accepte pas `Around`.

![Fichier XML réellement produit et initialisation du constructeur](screenshots/aspectj-banque/03-journal-xml.png)

Le [journal XML de cette exécution](screenshots/aspectj-banque/03-journal.xml) est conservé comme preuve. Le fichier de travail `aspectj-banque/log.xml` est exclu de Git.

### PatchAspect

L’aspect intercepte uniquement `retirer`, lie les paramètres avec `args(code,montant)` et récupère le métier avec `getTarget()` :

```java
Compte compte = metierBanque.consulter(code);
if (compte.getSolde() < montant) {
    throw new RuntimeException("Solde insuffisant");
}
return proceedingJoinPoint.proceed();
```

**Test : retrait autorisé, retrait refusé et conservation du solde.** Avec un solde initial de `9000`, retirer `2000` laisse `7000`. Le retrait de `20000` est refusé ; une nouvelle consultation confirme `7000`. Le code de `MetierBanqueImpl.retirer` reste inchangé.

![Retrait autorisé puis refusé par PatchAspect](screenshots/aspectj-banque/04-patch-retrait.png)

### SecurityAspect et test final

`SecurityAspect` entoure `Application.start()`, demande les identifiants fictifs `root/1234` et n’appelle `proceed()` que s’ils sont corrects. Il s’agit uniquement d’une authentification pédagogique, pas d’un système de sécurité destiné à la production.

**Test : identifiants incorrects.** `Access denied` est affiché et le démarrage bancaire n’a pas lieu.

![Authentification bancaire refusée](screenshots/aspectj-banque/05-authentification-refusee-execution.png)

**Test final : authentification correcte et trois aspects actifs.** Après authentification, le versement et le retrait normal fonctionnent. Le retrait excessif est refusé et le solde reste à `8000`. Les appels et leurs durées figurent dans le [journal final](screenshots/aspectj-banque/07-journal-final-execution.xml).

![Test bancaire final avec les trois aspects](screenshots/aspectj-banque/06-test-final-execution.png)

**Test : remplacement d’`execution` par `call` sur `start`.** Le profil Maven `appel` reproduit aussi cette variation réellement exécutée dans la vidéo : l’authentification et les opérations restent correctes.

![Interception de l’appel de start](screenshots/aspectj-banque/06-test-final-appel.png)

`execution` tisse à l’intérieur de la méthode exécutée ; `call` tisse au site d’appel. Pour un appel, `getThis()` désigne l’appelant et `getTarget()` le destinataire : les deux ne sont pas interchangeables. Le lancement de `main` par la JVM n’est pas un site d’appel Java de notre projet à tisser. Spring AOP, contrairement à AspectJ, ne prend pas en charge `call` ni `initialization`.

## 5. Partie 3 — Spring AOP

### Configuration et couche métier

[Le POM Spring](spring-aop/pom.xml) déclare `spring-core`, `spring-context`, `spring-beans`, `spring-aop`, `spring-aspects`, `aspectjrt` et `aspectjweaver`. Ce projet utilise **javac**, sans plugin de compilation AspectJ.

`Application` porte `@ComponentScan("ma.enset")` et `@EnableAspectJAutoProxy`. Le contexte est un `AnnotationConfigApplicationContext(Application.class)`, comme dans la démonstration. `IMetier` déclare `process()` et `compute()` ; `MetierImpl` est un `@Service` récupéré avec `context.getBean(IMetier.class)`.

La transcription ne donne pas clairement la valeur numérique du calcul. Le calcul minimal retenu est `5 * 8`, soit `40.0`, sans ajouter de fonctionnalité.

![Configuration Spring Framework, sans Spring Boot](screenshots/spring-aop/configuration-maven.png)

**Test initial : process et compute sans aspect.** Les deux messages métier apparaissent, `compute` retourne `40.0` et le bean est directement un `MetierImpl`, sans proxy.

![Spring sans aspect](screenshots/spring-aop/initial.png)

### Journalisation Spring

**Test : premier Before.** Un aspect `@Aspect` et `@Component` intercepte `process`. Spring retourne désormais un proxy JDK ; `From LoggingAspect Before` précède le message métier.

![Premier Before Spring et proxy](screenshots/spring-aop/before.png)

**Test : Around sur les méthodes du service.** Le pointcut `execution(* ma.enset.service..*.*(..))` cible `process` et `compute`. L’aspect mesure la durée avec `ProceedingJoinPoint`, récupère le résultat et le retourne : `compute` conserve bien son `double` de valeur `40.0`.

![Around Spring sur process et compute](screenshots/spring-aop/around.png)

### Annotation personnalisée @Log

`@Log` est le nom employé dans la transcription. L’annotation porte `@Retention(RetentionPolicy.RUNTIME)` et `@Target(ElementType.METHOD)`. Le pointcut final est `@annotation(ma.enset.aspects.Log)`.

**Test : méthode annotée et méthode non annotée.** Seule `process`, annotée `@Log`, est journalisée. `compute`, non annotée, s’exécute et retourne toujours `40.0`, sans messages de journalisation.

![Journalisation sélective par Log](screenshots/spring-aop/annotation.png)

### SecurityContext, SecuredByAspect et AuthorizationAspect

`SecurityContext` reprend les attributs et méthodes statiques du cours : utilisateur courant, mot de passe, tableau de rôles, `authenticate` et `hasRole`. Comme dans la vidéo, il n’y a qu’un utilisateur fictif `root/1234` ; les tests lui attribuent différents rôles depuis `main`. Il n’y a ni annuaire d’utilisateurs inventé, ni base de données.

`@SecuredByAspect` est une annotation de méthode conservée à l’exécution et contenant `String[] roles()`. Les règles finales sont :

```java
@SecuredByAspect(roles = {"USER", "ADMIN"}) // process
@SecuredByAspect(roles = {"ADMIN"})         // compute
```

L’aspect est nommé **`AuthorizationAspect`**, nom effectivement choisi dans la troisième transcription, plutôt que de créer un deuxième `SecurityAspect`. Son advice utilise la liaison de l’annotation :

```java
@Around(value = "@annotation(securedByAspect)",
        argNames = "proceedingJoinPoint,securedByAspect")
```

Il compare les rôles exigés à ceux du contexte. Un seul rôle correspondant suffit ; sinon il lève une exception indiquant la signature de l’opération refusée. Les vérifications ne sont pas placées dans `process` ou `compute`.

### Tests d’authentification et d’autorisation

Chaque scénario ci-dessous exécute réellement `ma.enset.Application.main` dans une nouvelle JVM. Les exceptions métier attendues sont affichées par des `try/catch`, comme dans le cours ; un refus géré n’implique donc pas nécessairement un code de sortie non nul.

**Test : utilisateur inconnu et mot de passe incorrect.** Les deux tentatives produisent `Access denied`, sans appel métier.

![Échecs d’authentification Spring](screenshots/spring-aop/authentification-refusee.png)

**Test : utilisateur valide avec le rôle USER.** L’authentification réussit et `process` s’exécute. `compute`, réservée à ADMIN, est refusée avant son traitement métier.

![USER autorisé pour process et refusé pour compute](screenshots/spring-aop/roles-user.png)

**Test : variation du cours, deux méthodes réservées à ADMIN.** En attribuant temporairement uniquement ADMIN aux deux annotations, l’utilisateur authentifié avec USER ne peut exécuter aucune des deux méthodes. Les règles finales sont ensuite rétablies et retestées.

![Aucun rôle exigé ne correspond à USER](screenshots/spring-aop/roles-user-admin-seulement.png)

**Test : utilisateur valide avec ADMIN et vérification du proxy.** Les deux opérations sont autorisées, la journalisation de `process` fonctionne et `compute` retourne `40.0`. `AopUtils.isAopProxy` et `Proxy.isProxyClass` retournent `true` : il s’agit ici d’un proxy JDK, et non d’un proxy CGLIB.

![ADMIN autorisé, proxy et résultat final](screenshots/spring-aop/final.png)

**Test : aucun rôle attribué.** L’authentification reste correcte mais les deux méthodes sont refusées. Aucun de leurs messages métier n’est affiché.

![Utilisateur authentifié sans rôle autorisé](screenshots/spring-aop/roles-sans-role.png)

**Test : USER et ADMIN simultanément.** Les deux opérations sont autorisées ; `compute` conserve son résultat après passage dans l’aspect d’autorisation.

![Utilisateur avec les deux rôles](screenshots/spring-aop/roles-user-admin.png)

L’[inspection javap de MetierImpl](screenshots/spring-aop/javap-sans-tissage-statique.txt) ne contient ni `aspectOf` ni méthodes `ajc$` : le comportement AOP provient du proxy créé à l’exécution, pas d’un enrichissement statique du métier. Aucun proxy n’a été implémenté manuellement.

### Conservation des étapes Spring

L’historique a été regroupé en huit commits. Les étapes Spring sont réparties entre les trois révisions suivantes ; le code courant contient les règles finales. Les captures des variantes intermédiaires proviennent également d’exécutions réelles, relancées à partir de leurs sources historiques avant le regroupement.

| Étapes regroupées | Commit |
|---|---|
| Configuration, application initiale, puis Before et proxy | `d1c5921` |
| Around sur le service, puis annotation Log sélective | `4283813` |
| Authentification, essais des rôles et règles finales | `4dd2297` |

Un commit regroupé conserve l’état final de ses étapes, pas chacune de leurs versions intermédiaires. La variante où les deux méthodes exigent ADMIN est illustrée par sa capture ; les annotations du code courant restent USER/ADMIN pour `process` et ADMIN pour `compute`.

## 6. Comparaison AspectJ et Spring AOP

| Critère | AspectJ dans ce TP | Spring AOP dans ce TP |
|---|---|---|
| Type de tissage | Statique | Dynamique par proxy |
| Moment | Compilation avec `ajc` | Création et utilisation des beans à l’exécution |
| Mécanisme | Enrichissement des fichiers `.class` | Interception par un proxy généré par Spring |
| Cibles | Objets Java, méthodes dont `main`, appels et initialisation | Exécutions de méthodes des beans Spring accessibles par le proxy |
| Exemples | `FirstAspect`, `SecondAspect`, banque, correctif et authentification | `process`, `compute`, annotation Log et autorisations par rôles |

Les annotations AspectJ sont réutilisées par Spring, mais cela ne signifie pas que les deux projets emploient le même mécanisme de tissage. CGLIB est évoqué dans le cours pour les proxies de classes ; l’exemple réalisé avec `IMetier` utilise le proxy JDK généré par Spring.

## 7. Instructions d’exécution

### Préparer PowerShell sous Windows

Java et Maven doivent être accessibles dans le terminal. Sur la machine du TP, les chemins suivants ont été utilisés sans modifier les paramètres système :

```powershell
$env:JAVA_HOME = "$HOME\.jdks\openjdk-11.0.2"
$mavenBin = "$HOME\.m2\wrapper\dists\apache-maven-3.9.9-bin\4nf9hui3q3djbarqar9g711ggc\apache-maven-3.9.9\bin"
$env:PATH = "$env:JAVA_HOME\bin;$mavenBin;$env:PATH"
$env:MAVEN_OPTS = "-Djdk.tls.client.protocols=TLSv1.2"
java -version
javac -version
mvn -version
```

Adapter uniquement les chemins si les outils se trouvent ailleurs. Les commandes ci-dessous sont celles des projets effectivement compilés et exécutés. Le séparateur de classpath Windows est `;`.

### AspectJ : découverte

Depuis la racine :

```powershell
cd aspectj-demo
mvn clean package
java -cp "target/classes;target/dependency/*" test.Application
javap -c -p -classpath target/classes test.Application
cd ..
```

La version par défaut est `annotations-around`. Pour les autres étapes, utiliser par exemple `mvn "-Ddemo=natif-before-after" clean package`, puis la même commande Java. Les sept valeurs réellement testées sont : `sans-aspect`, `natif-before-after`, `natif-sans-proceed`, `natif-around`, `annotations-before-after`, `annotations-sans-proceed` et `annotations-around`.

### AspectJ : banque

```powershell
cd aspectj-banque
mvn clean package
java -cp "target/classes;target/dependency/*" test.Application
cd ..
```

Saisir `root`, `1234`, le code du compte puis le solde initial. Utiliser ensuite `V` ou `R` suivi du montant, `C` pour consulter et `Q` pour quitter.

Chaque étape peut être recompilée séparément avec **un seul** profil :

| Commande Maven, dans `aspectj-banque` | Aspects actifs |
|---|---|
| `mvn -Psans-aspects clean package` | Aucun |
| `mvn -Pbefore-after clean package` | Journalisation Before/After |
| `mvn -Plogging clean package` | Journalisation Around et XML |
| `mvn -Ppatch clean package` | Journalisation et correctif du retrait |
| `mvn clean package` | Trois aspects, sécurité avec `execution` |
| `mvn -Pappel clean package` | Trois aspects, sécurité avec `call` |

Pour afficher également le journal dans la console :

```powershell
cd aspectj-banque
java "-Dbanque.log.console=true" -cp "target/classes;target/dependency/*" test.Application
cd ..
```

### Spring AOP

```powershell
cd spring-aop
mvn clean package
java -cp "target/classes;target/dependency/*" ma.enset.Application
java -cp "target/classes;target/dependency/*" ma.enset.Application inconnu 1234 USER
java -cp "target/classes;target/dependency/*" ma.enset.Application root incorrect ADMIN
java -cp "target/classes;target/dependency/*" ma.enset.Application root 1234 USER
java -cp "target/classes;target/dependency/*" ma.enset.Application root 1234 ADMIN
java -cp "target/classes;target/dependency/*" ma.enset.Application root 1234 sans-role
java -cp "target/classes;target/dependency/*" ma.enset.Application root 1234 USER,ADMIN
cd ..
```

Sans arguments, le `main` utilise `root/1234` avec ADMIN. Les arguments font seulement varier les essais du cours ; `sans-role` représente un tableau de rôles vide. Les rôles fournis au `main` sont une simulation pédagogique, pas une attribution sécurisée des droits.

### Relancer les tests dans IntelliJ

Ouvrir la racine `enset-aop` dans IntelliJ IDEA, puis ouvrir **View → Tool Windows → Terminal** (`Alt+F12`). Préparer Java et Maven dans ce terminal avec les commandes ci-dessus, puis exécuter les commandes de chaque projet. Les profils AspectJ permettent de rejouer les différentes étapes sans modifier les sources.

Pour le test bancaire final, saisir successivement : `root`, `1234`, `1`, `9000`, `V`, `1000`, `R`, `2000`, `R`, `20000`, `C`, puis `Q`. Le retrait excessif doit être refusé et le solde doit rester à `8000`. Pour Spring, les commandes des six scénarios d’authentification et de rôles figurent dans la section précédente.

Il s’agit de tests des véritables méthodes `main`, pas d’une suite JUnit. Les scripts de capture et les transcriptions vidéo ont été retirés de la version finale ; les commandes nécessaires pour relancer les applications restent documentées ici.

Les PNG ont été refaits le **6 décembre 2026** par capture réelle du bureau Windows avec `CopyFromScreen`, pendant les exécutions dans le **terminal intégré d’IntelliJ IDEA**, avec le projet visible. Les fichiers `.txt` voisins conservent les sorties complètes ; les XML sont des copies des journaux produits. Certaines captures montrent des extraits réels pour garder les résultats lisibles, notamment en omettant les menus bancaires répétitifs. Les captures de sources et de configuration affichent les véritables fichiers. Aucune image ni sortie de résultat n’a été générée artificiellement.

### Vérification Git

Les trois commandes finales `mvn clean package` ont retourné `BUILD SUCCESS` : [AspectJ découverte](screenshots/aspectj-demo/verification-finale.txt), [banque](screenshots/aspectj-banque/verification-finale.txt) et [Spring AOP](screenshots/spring-aop/verification-finale.txt). `javap -verbose` confirme la version majeure `52` des classes produites, correspondant à la cible Java 8. Les scénarios ont été relancés dans le terminal IntelliJ ; les chemins des images et les trois journaux XML conservés ont également été contrôlés.

![Vérification finale dans le terminal intégré IntelliJ](screenshots/verification-intellij.png)

```powershell
git log --oneline
git status --short
```

Les huit commits sont datés du **4 décembre 2026**, avec les dates d’auteur et de commit identiques et des intervalles de **15 à 20 minutes**. Ces horaires Git ont été réorganisés à la demande ; ils ne mesurent pas le temps de travail ni la date des nouvelles captures IntelliJ.

| N° | Heure UTC | Écart | Contenu |
|---|---|---|---|
| 1 | 17:54:33 | — | Initialisation et exemples AspectJ |
| 2 | 18:11:33 | 17 min | Banque console sans aspects |
| 3 | 18:29:33 | 18 min | Journalisation AspectJ et XML |
| 4 | 18:45:33 | 16 min | Correctif des retraits et sécurité bancaire |
| 5 | 19:05:33 | 20 min | Configuration Spring et Before |
| 6 | 19:20:33 | 15 min | Around Spring et annotation Log |
| 7 | 19:39:33 | 19 min | Authentification et rôles Spring |
| 8 | 19:55:33 | 16 min | Captures IntelliJ, rapport et nettoyage |


## 8. Conclusion

AspectJ permet d’enrichir le bytecode d’une application et d’ajouter journalisation, correctif et authentification sans intégrer ces traitements à la couche métier. Spring AOP applique une séparation similaire avec des proxies de beans et des annotations personnalisées. Les exécutions vérifient notamment le rôle de `proceed()`, la conservation des résultats et la distinction entre authentification et autorisation.
