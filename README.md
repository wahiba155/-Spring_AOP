# TP : Programmation orientée aspect avec AspectJ et Spring AOP
Réalisé par : Wahiba MOUSSAOUI

## 1. Introduction

La programmation orientée aspect (AOP) complète la programmation orientée objet en séparant les préoccupations transversales du code métier. Ce TP reproduit progressivement les démonstrations du professeur : découverte d’AspectJ, application bancaire console, puis journalisation et autorisations avec Spring AOP.

Le rapport présente uniquement les **11 captures essentielles des tests dans le terminal intégré d’IntelliJ IDEA** : 4 pour AspectJ, 4 pour la banque et 3 pour Spring AOP. Toutes sont utilisées ci-dessous et conservées dans `screenshots/`.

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

### Première application sans aspect

**Test : `sans-aspect`.** `test.Application.main(String[] args)` affiche uniquement `Message from main Application`.

![Test sans aspect dans le terminal IntelliJ : seul le message de main apparaît](screenshots/aspectj-demo/intellij-sans-aspect.png)

### Syntaxe native : FirstAspect

`FirstAspect.aj` définit le pointcut `pc1` et les advices `before` et `after`. L’expression `execution(* test.*.main(..))` sélectionne l’exécution de `main` dans les classes du package `test` : `*` représente un type ou un nom quelconque et `..` une liste quelconque de paramètres.

**Test : `natif-before-after`.** L’ordre obtenu est bien `Before`, message de `main`, puis `After`.

![Test AspectJ dans IntelliJ : Before, message de main, puis After](screenshots/aspectj-demo/intellij-natif-before-after.png)

**Test : `natif-sans-proceed`.** L’advice `around` affiche ses deux messages mais le corps de `main` n’est pas exécuté.

![Test Around sans proceed dans IntelliJ : le corps de main n’est pas exécuté](screenshots/aspectj-demo/intellij-natif-sans-proceed.png)

**Test : `natif-around`.** L’appel explicite à `proceed()` rétablit l’exécution de `main` entre les deux traitements.

### Syntaxe Java : SecondAspect

`SecondAspect` utilise `@Aspect`, `@Pointcut`, `@Before`, `@After` et, dans l’étape suivante, `@Around`. `ProceedingJoinPoint.proceed()` remplace le `proceed()` de la syntaxe native. La variante sans `proceed` utilise également la signature exacte `execution(public static void test.Application.main(String[]))` montrée dans le cours.

**Test : `annotations-before-after`.** Les deux messages entourent celui de `main`.

**Test : `annotations-sans-proceed`.** Le message de l’application disparaît ; seuls les traitements de l’aspect sont exécutés.

**Test : `annotations-around`.** L’advice appelle `proceed()` et l’application s’exécute normalement.

![Test Around par annotations dans IntelliJ : proceed exécute main entre les deux traitements](screenshots/aspectj-demo/intellij-annotations-around.png)

### Vérification du tissage statique

**Test : inspection avec `javap -c -p`.** Le bytecode de `Application` contient `SecondAspect.aspectOf` et les méthodes synthétiques `main_aroundBody...`, absentes du source initial. Le compilateur AspectJ a donc enrichi le fichier `.class` ; aucun agent Java ni plugin IntelliJ n’est nécessaire à son exécution.

Le tissage est dit statique ici parce qu’il intervient pendant la compilation, avant le lancement de la JVM. La commande `javap` permettant de reproduire cette vérification figure dans les instructions d’exécution.

## 4. Partie 2 — Application bancaire avec AspectJ

### Couche métier et application console

- `metier.Compte` : `Long code`, `double solde`, constructeurs, accesseurs et `toString`.
- `IMetierBanque` : `addCompte`, `consulter`, `verser` et `retirer`.
- `MetierBanqueImpl` : stockage dans une `HashMap<Long, Compte>` ; aucun contrôle du solde dans `retirer`.
- `test.Application` : `main` appelle `start`, qui lit un compte avec `Scanner`, puis propose `V`, `R`, `C` et `Q`.

Les décimales se saisissent avec un point. Un seul `Scanner` est partagé avec l’aspect de sécurité, afin d’éviter que deux lecteurs tamponnés de `System.in` consomment les saisies l’un de l’autre, notamment lors des tests automatisés. Cette adaptation ne place aucune vérification de sécurité dans le métier.

### Test avant les aspects

**Test : création, versement, retrait normal puis retrait excessif.** Pour le compte 1, le solde évolue de `9000` à `10000` après un versement de `1000`, puis à `8000` après un retrait de `2000`. Un retrait de `20000` produit ensuite `-12000` : le défaut pédagogique est bien présent.

![Test bancaire sans aspects dans IntelliJ : le retrait excessif produit un solde négatif](screenshots/aspectj-banque/intellij-sans-aspects.png)

### LoggingAspect

Le pointcut `execution(* metier.MetierBanqueImpl.*(..))` cible les méthodes de l’implémentation métier, variante explicitement proposée par le professeur. La première version utilise `@Before` et `@After` avec `JoinPoint.getSignature()`.

**Test : journalisation Before/After.** Les noms des quatre opérations et leurs durées sont présents ; les opérations bancaires continuent à fonctionner.

La version finale utilise `@Around`, des instants locaux `t1` et `t2`, puis retourne le résultat de `proceed()` pour ne pas perdre le `Compte` retourné par `consulter`. Elle récupère aussi les arguments, la cible et l’emplacement source du point de jonction.

**Test : journalisation Around et durées.** Les signatures et les durées réellement mesurées sont enregistrées. Une durée de `0 ms` est normale pour ces traitements très courts ; aucun délai artificiel n’a été ajouté.

![Test LoggingAspect dans IntelliJ : signatures, arguments et durées réelles des opérations](screenshots/aspectj-banque/intellij-logging.png)

Le seul système utilisé est `java.util.logging` : `Logger`, `FileHandler("log.xml")` et `XMLFormatter`. Par défaut, `setUseParentHandlers(false)` désactive la console comme dans la vidéo. L’option de démonstration `-Dbanque.log.console=true` permet de revoir les messages dans le terminal.

**Test : fichier XML et constructeur.** Le XML produit est complet et analysable. L’initialisation de `MetierBanqueImpl` est journalisée par un pointcut `initialization(metier.MetierBanqueImpl.new(..))` avec deux advices `@Before` et `@After` : ce point de jonction n’accepte pas `Around`.

Le journal `aspectj-banque/log.xml` est produit lors de l’exécution et exclu de Git. Les copies de journaux ne sont pas conservées dans le dossier des captures.

### PatchAspect

L’aspect intercepte uniquement `retirer`, lie les paramètres avec `args(code,montant)` et récupère le métier avec `getTarget()` :

```java
Compte compte = metierBanque.consulter(code);
if (compte.getSolde() < montant) {
    throw new RuntimeException("Solde insuffisant");
}
return proceedingJoinPoint.proceed();
```

**Test repris dans la capture finale ci-dessous : retrait autorisé, retrait refusé et conservation du solde.** Le solde initial de `9000` passe à `10000` après un versement de `1000`, puis à `8000` après un retrait de `2000`. Le retrait de `20000` est refusé ; une nouvelle consultation confirme `8000`. Le code de `MetierBanqueImpl.retirer` reste inchangé.

### SecurityAspect et test final

`SecurityAspect` entoure `Application.start()`, demande les identifiants fictifs `root/1234` et n’appelle `proceed()` que s’ils sont corrects. Il s’agit uniquement d’une authentification pédagogique, pas d’un système de sécurité destiné à la production.

**Test : identifiants incorrects.** `Access denied` est affiché et le démarrage bancaire n’a pas lieu.

![Test SecurityAspect dans IntelliJ : les identifiants incorrects bloquent le démarrage bancaire](screenshots/aspectj-banque/intellij-authentification-refusee.png)

**Test final : authentification correcte et trois aspects actifs.** Après authentification, le versement et le retrait normal fonctionnent. Le retrait excessif est refusé et le solde reste à `8000`. Les appels et leurs durées sont enregistrés dans le journal XML généré à l’exécution.

![Test bancaire final dans IntelliJ : authentification réussie, retrait refusé et solde conservé à 8000](screenshots/aspectj-banque/intellij-test-final.png)

**Test : remplacement d’`execution` par `call` sur `start`.** Le profil Maven `appel` reproduit aussi cette variation réellement exécutée dans la vidéo : l’authentification et les opérations restent correctes.

`execution` tisse à l’intérieur de la méthode exécutée ; `call` tisse au site d’appel. Pour un appel, `getThis()` désigne l’appelant et `getTarget()` le destinataire : les deux ne sont pas interchangeables. Le lancement de `main` par la JVM n’est pas un site d’appel Java de notre projet à tisser. Spring AOP, contrairement à AspectJ, ne prend pas en charge `call` ni `initialization`.

## 5. Partie 3 — Spring AOP

### Configuration et couche métier

[Le POM Spring](spring-aop/pom.xml) déclare `spring-core`, `spring-context`, `spring-beans`, `spring-aop`, `spring-aspects`, `aspectjrt` et `aspectjweaver`. Ce projet utilise **javac**, sans plugin de compilation AspectJ.

`Application` porte `@ComponentScan("ma.enset")` et `@EnableAspectJAutoProxy`. Le contexte est un `AnnotationConfigApplicationContext(Application.class)`, comme dans la démonstration. `IMetier` déclare `process()` et `compute()` ; `MetierImpl` est un `@Service` récupéré avec `context.getBean(IMetier.class)`.

La transcription ne donne pas clairement la valeur numérique du calcul. Le calcul minimal retenu est `5 * 8`, soit `40.0`, sans ajouter de fonctionnalité.

**Test initial : process et compute sans aspect.** Les deux messages métier apparaissent, `compute` retourne `40.0` et le bean est directement un `MetierImpl`, sans proxy.

### Journalisation Spring

**Test : premier Before.** Un aspect `@Aspect` et `@Component` intercepte `process`. Spring retourne désormais un proxy JDK ; `From LoggingAspect Before` précède le message métier.

**Test : Around sur les méthodes du service.** Le pointcut `execution(* ma.enset.service..*.*(..))` cible `process` et `compute`. L’aspect mesure la durée avec `ProceedingJoinPoint`, récupère le résultat et le retourne : `compute` conserve bien son `double` de valeur `40.0`.

### Annotation personnalisée @Log

`@Log` est le nom employé dans la transcription. L’annotation porte `@Retention(RetentionPolicy.RUNTIME)` et `@Target(ElementType.METHOD)`. Le pointcut final est `@annotation(ma.enset.aspects.Log)`.

**Test : méthode annotée et méthode non annotée.** Seule `process`, annotée `@Log`, est journalisée. `compute`, non annotée, s’exécute et retourne toujours `40.0`, sans messages de journalisation.

La capture finale avec ADMIN, plus bas, montre cette journalisation sélective et le résultat de `compute`.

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

![Test d’authentification Spring dans IntelliJ : utilisateur inconnu et mot de passe incorrect refusés](screenshots/spring-aop/intellij-authentification-refusee.png)

**Test : utilisateur valide avec le rôle USER.** L’authentification réussit et `process` s’exécute. `compute`, réservée à ADMIN, est refusée avant son traitement métier.

![Test du rôle USER dans IntelliJ : process autorisée, compute refusée](screenshots/spring-aop/intellij-roles-user.png)

**Test : variation du cours, deux méthodes réservées à ADMIN.** En attribuant temporairement uniquement ADMIN aux deux annotations, l’utilisateur authentifié avec USER ne peut exécuter aucune des deux méthodes. Les règles finales sont ensuite rétablies et retestées.

**Test : utilisateur valide avec ADMIN et vérification du proxy.** Les deux opérations sont autorisées, la journalisation de `process` fonctionne et `compute` retourne `40.0`. `AopUtils.isAopProxy` et `Proxy.isProxyClass` retournent `true` : il s’agit ici d’un proxy JDK, et non d’un proxy CGLIB.

![Test du rôle ADMIN dans IntelliJ : deux opérations autorisées, proxy JDK et résultat 40.0](screenshots/spring-aop/intellij-roles-admin.png)

**Test : aucun rôle attribué.** L’authentification reste correcte mais les deux méthodes sont refusées. Aucun de leurs messages métier n’est affiché.

**Test : USER et ADMIN simultanément.** Les deux opérations sont autorisées ; `compute` conserve son résultat après passage dans l’aspect d’autorisation.

L’inspection de `MetierImpl` avec `javap -c -p` ne contient ni `aspectOf` ni méthodes `ajc$` : le comportement AOP provient du proxy créé à l’exécution, pas d’un enrichissement statique du métier. Aucun proxy n’a été implémenté manuellement.

### Conservation des étapes Spring

L’historique a été regroupé en huit commits. Les étapes Spring sont réparties entre les trois révisions suivantes ; le code courant contient les règles finales. Les variantes intermédiaires ont également été testées, mais seules les captures essentielles d’authentification et d’autorisation sont conservées dans ce rapport.

| Étapes regroupées | Commit |
|---|---|
| Configuration, application initiale, puis Before et proxy | `d1c5921` |
| Around sur le service, puis annotation Log sélective | `4283813` |
| Authentification, essais des rôles et règles finales | `4dd2297` |

Un commit regroupé conserve l’état final de ses étapes, pas chacune de leurs versions intermédiaires. Les annotations du code courant restent USER/ADMIN pour `process` et ADMIN pour `compute`.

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



## 8. Conclusion

AspectJ permet d’enrichir le bytecode d’une application et d’ajouter journalisation, correctif et authentification sans intégrer ces traitements à la couche métier. Spring AOP applique une séparation similaire avec des proxies de beans et des annotations personnalisées. Les exécutions vérifient notamment le rôle de `proceed()`, la conservation des résultats et la distinction entre authentification et autorisation.
