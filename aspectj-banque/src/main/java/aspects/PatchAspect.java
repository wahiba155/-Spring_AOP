package aspects;

import metier.Compte;
import metier.MetierBanqueImpl;
import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Pointcut;

@Aspect
public class PatchAspect {
    @Pointcut("execution(* metier.MetierBanqueImpl.retirer(..))")
    public void pc1() {
    }

    @Around(value = "pc1() && args(code,montant)", argNames = "proceedingJoinPoint,code,montant")
    public Object autourRetirer(ProceedingJoinPoint proceedingJoinPoint, Long code, double montant)
            throws Throwable {
        MetierBanqueImpl metierBanque = (MetierBanqueImpl) proceedingJoinPoint.getTarget();
        Compte compte = metierBanque.consulter(code);
        if (compte.getSolde() < montant) {
            throw new RuntimeException("Solde insuffisant");
        }
        return proceedingJoinPoint.proceed();
    }
}
