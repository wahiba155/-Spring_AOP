package ma.enset;

import ma.enset.service.IMetier;
import org.springframework.aop.support.AopUtils;
import org.springframework.context.annotation.AnnotationConfigApplicationContext;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.EnableAspectJAutoProxy;

import java.lang.reflect.Proxy;

@ComponentScan(basePackages = "ma.enset")
@EnableAspectJAutoProxy
public class Application {
    public static void main(String[] args) {
        try (AnnotationConfigApplicationContext context = new AnnotationConfigApplicationContext(Application.class)) {
            IMetier metier = context.getBean(IMetier.class);
            System.out.println("Classe du bean : " + metier.getClass().getName());
            System.out.println("Proxy Spring : " + AopUtils.isAopProxy(metier));
            System.out.println("Proxy JDK : " + Proxy.isProxyClass(metier.getClass()));
            metier.process();
            System.out.println("Resultat compute : " + metier.compute());
        }
    }
}
