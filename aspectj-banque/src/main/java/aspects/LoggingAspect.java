package aspects;

import org.aspectj.lang.JoinPoint;
import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.After;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Before;
import org.aspectj.lang.annotation.Pointcut;

import java.io.IOException;
import java.util.Arrays;
import java.util.logging.FileHandler;
import java.util.logging.Logger;
import java.util.logging.XMLFormatter;

@Aspect
public class LoggingAspect {
    private Logger logger = Logger.getLogger(LoggingAspect.class.getName());

    public LoggingAspect() {
        try {
            FileHandler fileHandler = new FileHandler("log.xml");
            fileHandler.setFormatter(new XMLFormatter());
            logger.addHandler(fileHandler);
            // false comme dans la video ; true permet de revoir la demonstration console.
            logger.setUseParentHandlers(Boolean.getBoolean("banque.log.console"));
        } catch (IOException e) {
            throw new IllegalStateException(e);
        }
    }

    @Pointcut("execution(* metier.MetierBanqueImpl.*(..))")
    public void pc1() {
    }

    @Around("pc1()")
    public Object autour(ProceedingJoinPoint proceedingJoinPoint) throws Throwable {
        logger.info("Avant l'execution de " + proceedingJoinPoint.getSignature()
                + " ; arguments=" + Arrays.toString(proceedingJoinPoint.getArgs())
                + " ; cible=" + proceedingJoinPoint.getTarget().getClass().getName()
                + " ; source=" + proceedingJoinPoint.getSourceLocation());
        long t1 = System.currentTimeMillis();
        try {
            Object result = proceedingJoinPoint.proceed();
            return result;
        } finally {
            long t2 = System.currentTimeMillis();
            logger.info("Apres l'execution de " + proceedingJoinPoint.getSignature());
            logger.info("Duree d'execution de " + proceedingJoinPoint.getSignature()
                    + " : " + (t2 - t1) + " ms");
        }
    }

    // initialization ne supporte pas Around : deux advices separes sont utilises.
    @Pointcut("initialization(metier.MetierBanqueImpl.new(..))")
    public void constructeur() {
    }

    @Before("constructeur()")
    public void avantInitialisation(JoinPoint joinPoint) {
        logger.info("Avant initialisation : " + joinPoint.getSignature());
    }

    @After("constructeur()")
    public void apresInitialisation(JoinPoint joinPoint) {
        logger.info("Apres initialisation : " + joinPoint.getSignature());
    }
}
