package aspects;

import org.aspectj.lang.JoinPoint;
import org.aspectj.lang.annotation.After;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Before;
import org.aspectj.lang.annotation.Pointcut;

import java.util.logging.Logger;

@Aspect
public class LoggingAspect {
    private Logger logger = Logger.getLogger(LoggingAspect.class.getName());
    private long t1;
    private long t2;

    @Pointcut("execution(* metier.MetierBanqueImpl.*(..))")
    public void pc1() {
    }

    @Before("pc1()")
    public void avant(JoinPoint joinPoint) {
        logger.info("Avant l'execution de " + joinPoint.getSignature());
        t1 = System.currentTimeMillis();
    }

    @After("pc1()")
    public void apres(JoinPoint joinPoint) {
        t2 = System.currentTimeMillis();
        logger.info("Apres l'execution de " + joinPoint.getSignature());
        logger.info("Duree d'execution : " + (t2 - t1) + " ms");
    }
}
