package aspects;

import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Pointcut;
import test.Application;

import java.util.Scanner;

@Aspect
public class SecurityAspect {
    @Pointcut("execution(* test.Application.start(..))")
    public void startApplicationPointcut() {
    }

    @Around("startApplicationPointcut()")
    public void autourStart(ProceedingJoinPoint proceedingJoinPoint) throws Throwable {
        Scanner scanner = ((Application) proceedingJoinPoint.getTarget()).getScanner();
        System.out.println("Donner le username :");
        String username = scanner.next();
        System.out.println("Donner le password :");
        String password = scanner.next();
        if (username.equals("root") && password.equals("1234")) {
            proceedingJoinPoint.proceed();
        } else {
            System.err.println("Access denied");
        }
    }
}
