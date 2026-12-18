# TP : Programmation orientée aspect avec AspectJ et Spring AOP

La programmation orientée aspect (AOP) complète la programmation orientée objet en séparant les préoccupations transversales (journalisation, sécurité, correctifs) du code métier. Ce TP se déroule en trois parties : découverte d'AspectJ, application bancaire console avec AspectJ, puis journalisation et autorisations avec Spring AOP.

## Sommaire

- [Environnement technique](#environnement-technique)
- [Partie 1 : Introduction à AspectJ](#partie-1--introduction-à-aspectj)
- [Partie 2 : Application bancaire avec AspectJ](#partie-2--application-bancaire-avec-aspectj)
- [Partie 3 : Spring AOP](#partie-3--spring-aop)
- [Comparaison AspectJ et Spring AOP](#comparaison-aspectj-et-spring-aop)
- [Lancer les projets](#lancer-les-projets)
- [Conclusion](#conclusion)

---

## Environnement technique

| Outil | Version |
|---|---|
| IDE | IntelliJ IDEA 2026.2.3 |
| JDK | OpenJDK 11.0.2 (compilation ciblant Java 8) |
| Maven | 3.9.9 |
| AspectJ | `aspectjrt`, `aspectjtools`, `aspectjweaver` 1.9.6 |
| Plugin AspectJ | `aspectj-maven-plugin` 1.14.0 |
| Spring Framework | 5.3.8 |
| Journalisation | `java.util.logging` (fourni par le JDK) |

---

## Partie 1 : Introduction à AspectJ

### Configuration Maven

[Le POM](aspectj-demo/pom.xml) déclare `aspectjrt` et utilise le compilateur `ajc` (fourni par `aspectjtools`) via le plugin Maven. La compilation `javac` est désactivée pour éviter une seconde compilation sans tissage. L'option `showWeaveInfo` affiche les points de jonction effectivement tissés.

La propriété Maven `demo` sélectionne une seule étape dans `src/examples`. Il faut faire un `clean` à chaque changement d'étape.

### Application sans aspect

`test.Application.main` affiche uniquement `Message from main Application`.

![Test sans aspect : seul le message de main apparaît](screenshots/aspectj-demo/intellij-sans-aspect.png)

### Syntaxe native : `FirstAspect`

`FirstAspect.aj` définit le pointcut `pc1` et des advices `before` et `after`. L'expression `execution(* test.*.main(..))` sélectionne l'exécution de `main` dans les classes du package `test` : `*` représente un type ou un nom quelconque, et `..` une liste quelconque de paramètres.

**Before / After :** l'ordre obtenu est `Before`, message de `main`, puis `After`.

![Test Before/After : l'aspect entoure le message de main](screenshots/aspectj-demo/intellij-natif-before-after.png)

**Around sans `proceed()` :** l'advice affiche ses deux messages mais le corps de `main` n'est pas exécuté.

![Test Around sans proceed : le corps de main n'est pas exécuté](screenshots/aspectj-demo/intellij-natif-sans-proceed.png)

**Around avec `proceed()` :** l'appel explicite à `proceed()` rétablit l'exécution de `main` entre les deux traitements.

### Syntaxe Java : `SecondAspect`

`SecondAspect` utilise les annotations `@Aspect`, `@Pointcut`, `@Before`, `@After` et `@Around`. `ProceedingJoinPoint.proceed()` remplace le `proceed()` de la syntaxe native.

- **Before / After :** les deux messages entourent celui de `main`.
- **Around sans `proceed()` :** le message de l'application disparaît, seuls les traitements de l'aspect s'exécutent.
- **Around avec `proceed()` :** l'application s'exécute normalement.

![Test Around par annotations : proceed exécute main entre les deux traitements](screenshots/aspectj-demo/intellij-annotations-around.png)

### Vérification du tissage statique

L'inspection avec `javap -c -p` montre que le bytecode de `Application` contient `SecondAspect.aspectOf` et des méthodes synthétiques `main_aroundBody...`, absentes du source initial. Le compilateur AspectJ a donc enrichi le fichier `.class` : le tissage est **statique**, car il intervient à la compilation, avant le lancement de la JVM.

---

## Partie 2 : Application bancaire avec AspectJ

### Couche métier

| Classe | Rôle |
|---|---|
| `Compte` | Contient `code`, `solde`, constructeurs, accesseurs et `toString`. |
| `IMetierBanque` | Interface : `addCompte`, `consulter`, `verser`, `retirer`. |
| `MetierBanqueImpl` | Stocke les comptes dans une `HashMap<Long, Compte>`. Aucun contrôle du solde dans `retirer`. |
| `Application` | Lit un compte avec `Scanner`, puis propose `V` (verser), `R` (retirer), `C` (consulter) et `Q` (quitter). |

Les décimales se saisissent avec un point.

### Test avant les aspects

Pour le compte 1, le solde passe de `9000` à `10000` après un versement de `1000`, puis à `8000` après un retrait de `2000`. Un retrait de `20000` donne ensuite `-12000` : le défaut est bien présent.

![Test sans aspects : le retrait excessif produit un solde négatif](screenshots/aspectj-banque/intellij-sans-aspects.png)

### `LoggingAspect`

Le pointcut `execution(* metier.MetierBanqueImpl.*(..))` cible toutes les méthodes de l'implémentation métier.

- **Version 1 :** `@Before` et `@After` avec `JoinPoint.getSignature()`.
- **Version finale :** `@Around`, avec mesure de la durée (`t1`, `t2`) et retour du résultat de `proceed()` pour ne pas perdre le `Compte` retourné par `consulter`. Elle récupère aussi les arguments et la cible.

Une durée de `0 ms` est normale pour ces traitements très courts.

![Test LoggingAspect : signatures, arguments et durées des opérations](screenshots/aspectj-banque/intellij-logging.png)

La journalisation utilise `java.util.logging` avec un `FileHandler("log.xml")` et un `XMLFormatter`. Par défaut la console est désactivée (`setUseParentHandlers(false)`) ; l'option `-Dbanque.log.console=true` permet de revoir les messages dans le terminal.

L'initialisation de `MetierBanqueImpl` est journalisée avec le pointcut `initialization(metier.MetierBanqueImpl.new(..))`, qui accepte `@Before` et `@After` mais pas `@Around`.

### `PatchAspect`

Cet aspect intercepte uniquement `retirer`, lie les paramètres avec `args(code, montant)` et récupère le métier avec `getTarget()` :

```java
Compte compte = metierBanque.consulter(code);
if (compte.getSolde() < montant) {
    throw new RuntimeException("Solde insuffisant");
}
return proceedingJoinPoint.proceed();
```

Le code de `MetierBanqueImpl.retirer` reste inchangé. Un retrait supérieur au solde est refusé et le solde reste à `8000`.

### `SecurityAspect`

Cet aspect entoure `Application.start()`, demande les identifiants `root / 1234` et n'appelle `proceed()` que s'ils sont corrects. Il s'agit d'une authentification pédagogique, pas d'un système de sécurité de production.

**Identifiants incorrects :** `Access denied` est affiché et l'application ne démarre pas.

![Test SecurityAspect : les identifiants incorrects bloquent le démarrage](screenshots/aspectj-banque/intellij-authentification-refusee.png)

**Test final (trois aspects actifs) :** après authentification, le versement et le retrait normal fonctionnent, le retrait excessif est refusé, le solde reste à `8000`, et les appels sont enregistrés dans le journal XML.

![Test final : authentification réussie, retrait refusé, solde conservé à 8000](screenshots/aspectj-banque/intellij-test-final.png)

### `execution` ou `call`

Remplacer `execution` par `call` sur `start` donne le même résultat fonctionnel. La différence :

- `execution` tisse **à l'intérieur** de la méthode exécutée ;
- `call` tisse **au site d'appel** (avec `getThis()` pour l'appelant et `getTarget()` pour le destinataire).

Spring AOP ne prend en charge ni `call` ni `initialization`.

---

## Partie 3 : Spring AOP

### Configuration et couche métier

[Le POM Spring](spring-aop/pom.xml) déclare `spring-core`, `spring-context`, `spring-beans`, `spring-aop`, `spring-aspects`, `aspectjrt` et `aspectjweaver`. Le projet est compilé avec **javac**, sans plugin AspectJ.

- `Application` porte `@ComponentScan("ma.enset")` et `@EnableAspectJAutoProxy`. Le contexte est un `AnnotationConfigApplicationContext`.
- `IMetier` déclare `process()` et `compute()`.
- `MetierImpl` est un `@Service` récupéré avec `context.getBean(IMetier.class)`. Son calcul est `5 * 8`, soit `40.0`.

Sans aspect, le bean est directement un `MetierImpl`, sans proxy.

### Journalisation

- **`@Before` sur `process` :** Spring retourne un proxy JDK ; `From LoggingAspect Before` précède le message métier.
- **`@Around` sur le service :** le pointcut `execution(* ma.enset.service..*.*(..))` cible `process` et `compute`. L'aspect mesure la durée et retourne le résultat, donc `compute` conserve sa valeur `40.0`.

### Annotation personnalisée `@Log`

`@Log` est une annotation de méthode conservée à l'exécution (`@Retention(RUNTIME)`, `@Target(METHOD)`). Le pointcut est `@annotation(ma.enset.aspects.Log)`. Seule `process`, annotée `@Log`, est journalisée ; `compute` s'exécute sans journalisation et retourne toujours `40.0`.

### Contrôle d'accès

- **`SecurityContext`** : utilisateur courant, mot de passe, tableau de rôles, `authenticate` et `hasRole`. Il n'y a qu'un utilisateur fictif `root / 1234`, auquel `main` attribue différents rôles pour les tests.
- **`@SecuredByAspect(roles = {...})`** : annotation de méthode contenant `String[] roles()`.
- **`AuthorizationAspect`** : compare les rôles exigés à ceux du contexte. Un seul rôle correspondant suffit ; sinon une exception est levée.

Règles appliquées :

```java
@SecuredByAspect(roles = {"USER", "ADMIN"}) // process
@SecuredByAspect(roles = {"ADMIN"})         // compute
```

L'aspect se lie à l'annotation :

```java
@Around(value = "@annotation(securedByAspect)",
        argNames = "proceedingJoinPoint,securedByAspect")
```

Aucune vérification n'est placée dans `process` ou `compute`.

### Tests d'authentification et d'autorisation

**Utilisateur inconnu ou mot de passe incorrect :** `Access denied`, sans appel métier.

![Test d'authentification : utilisateur inconnu et mot de passe incorrect refusés](screenshots/spring-aop/intellij-authentification-refusee.png)

**Rôle USER :** `process` s'exécute, `compute` (réservée à ADMIN) est refusée.

![Test du rôle USER : process autorisée, compute refusée](screenshots/spring-aop/intellij-roles-user.png)

**Rôle ADMIN :** les deux opérations sont autorisées, `process` est journalisée et `compute` retourne `40.0`. `AopUtils.isAopProxy` et `Proxy.isProxyClass` retournent `true` : c'est un proxy **JDK**, et non CGLIB.

![Test du rôle ADMIN : deux opérations autorisées, proxy JDK, résultat 40.0](screenshots/spring-aop/intellij-roles-admin.png)

**Autres cas :**

| Cas | Résultat |
|---|---|
| Aucun rôle attribué | Les deux méthodes sont refusées. |
| USER et ADMIN ensemble | Les deux méthodes sont autorisées. |
| Les deux méthodes réservées à ADMIN | L'utilisateur USER ne peut exécuter ni l'une ni l'autre. |

L'inspection de `MetierImpl` avec `javap -c -p` ne montre ni `aspectOf` ni méthodes `ajc$` : le comportement AOP vient du proxy créé à l'exécution.

---

## Comparaison AspectJ et Spring AOP

| Critère | AspectJ | Spring AOP |
|---|---|---|
| Type de tissage | Statique | Dynamique, par proxy |
| Moment | Compilation avec `ajc` | Exécution, à la création des beans |
| Mécanisme | Enrichissement des fichiers `.class` | Proxy généré par Spring |
| Cibles | Méthodes (dont `main`), appels, initialisation | Exécutions de méthodes des beans Spring |
| Exemples du TP | `FirstAspect`, `SecondAspect`, banque, correctif, authentification | `process`, `compute`, `@Log`, rôles |

Spring réutilise les annotations d'AspectJ, mais pas son mécanisme de tissage. CGLIB sert aux proxies de classes ; l'exemple réalisé avec l'interface `IMetier` utilise un proxy JDK.

---

## Lancer les projets

Java et Maven doivent être installés et accessibles dans le terminal :

```powershell
java -version
javac -version
mvn -version
```

### AspectJ : découverte

```powershell
cd aspectj-demo
mvn clean package
java -cp "target/classes;target/dependency/*" test.Application
javap -c -p -classpath target/classes test.Application
```

L'étape par défaut est `annotations-around`. Pour une autre étape : `mvn "-Ddemo=natif-before-after" clean package`. Valeurs possibles : `sans-aspect`, `natif-before-after`, `natif-sans-proceed`, `natif-around`, `annotations-before-after`, `annotations-sans-proceed`, `annotations-around`.

### AspectJ : banque

```powershell
cd aspectj-banque
mvn clean package
java -cp "target/classes;target/dependency/*" test.Application
```

Saisir `root`, `1234`, le code du compte puis le solde initial. Utiliser ensuite `V` ou `R` suivi du montant, `C` pour consulter, `Q` pour quitter. Pour afficher aussi le journal dans la console : ajouter `"-Dbanque.log.console=true"` avant `-cp`.

### Spring AOP

```powershell
cd spring-aop
mvn clean package
java -cp "target/classes;target/dependency/*" ma.enset.Application root 1234 ADMIN
```

Les trois arguments (utilisateur, mot de passe, rôles) permettent de rejouer les scénarios : `inconnu 1234 USER`, `root incorrect ADMIN`, `root 1234 USER`, `root 1234 sans-role`, `root 1234 USER,ADMIN`. Sans argument, le programme utilise `root / 1234` avec ADMIN.

---

## Conclusion

AspectJ permet d'enrichir le bytecode d'une application et d'y ajouter journalisation, correctif et authentification sans toucher à la couche métier. Spring AOP applique la même séparation avec des proxies de beans et des annotations personnalisées. Ce TP a permis de comprendre le rôle de `proceed()`, la conservation des résultats retournés, et la différence entre authentification et autorisation.

---

## Auteur

**Wahiba Moussaoui**

- GitHub : [wahiba155](https://github.com/wahiba155)