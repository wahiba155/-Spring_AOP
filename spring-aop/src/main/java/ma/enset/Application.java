package ma.enset;

import ma.enset.service.IMetier;
import ma.enset.service.SecurityContext;
import org.springframework.aop.support.AopUtils;
import org.springframework.context.annotation.AnnotationConfigApplicationContext;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.EnableAspectJAutoProxy;

import java.lang.reflect.Proxy;
import java.util.Arrays;

@ComponentScan(basePackages = "ma.enset")
@EnableAspectJAutoProxy
public class Application {
    public static void main(String[] args) {
        // Les arguments font varier les exemples du cours sans recompiler le main.
        String username = args.length > 0 ? args[0] : "root";
        String password = args.length > 1 ? args[1] : "1234";
        String[] roles = args.length > 2
                ? ("sans-role".equals(args[2]) ? new String[0] : args[2].split(","))
                : new String[]{"ADMIN"};
        try {
            SecurityContext.authenticate(username, password, roles);
            System.out.println("Authentification reussie : " + username + " ; roles=" + Arrays.toString(roles));
        } catch (RuntimeException e) {
            System.out.println(e.getMessage());
            return;
        }
        try (AnnotationConfigApplicationContext context = new AnnotationConfigApplicationContext(Application.class)) {
            IMetier metier = context.getBean(IMetier.class);
            System.out.println("Classe du bean : " + metier.getClass().getName());
            System.out.println("Proxy Spring : " + AopUtils.isAopProxy(metier));
            System.out.println("Proxy JDK : " + Proxy.isProxyClass(metier.getClass()));
            try {
                metier.process();
            } catch (RuntimeException e) {
                System.out.println(e.getMessage());
            }
            try {
                System.out.println("Resultat compute : " + metier.compute());
            } catch (RuntimeException e) {
                System.out.println(e.getMessage());
            }
        }
    }
}
