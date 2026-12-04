package aspects;

import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Pointcut;

@Aspect
public class SecondAspect {
    // Variante avec la signature exacte, egalement presentee dans la video.
    @Pointcut("execution(public static void test.Application.main(String[]))")
    public void pc1() {
    }

    @Around("pc1()")
    public void aroundMain(ProceedingJoinPoint proceedingJoinPoint) throws Throwable {
        System.out.println("Before main from class syntax");
        // L'absence de proceedingJoinPoint.proceed() court-circuite main.
        System.out.println("After main from class syntax");
    }
}
