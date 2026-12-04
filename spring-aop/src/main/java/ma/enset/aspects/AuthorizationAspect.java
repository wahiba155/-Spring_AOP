package ma.enset.aspects;

import ma.enset.service.SecurityContext;
import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.springframework.stereotype.Component;

@Aspect
@Component
public class AuthorizationAspect {
    @Around(value = "@annotation(securedByAspect)", argNames = "proceedingJoinPoint,securedByAspect")
    public Object secure(ProceedingJoinPoint proceedingJoinPoint, SecuredByAspect securedByAspect)
            throws Throwable {
        String[] roles = securedByAspect.roles();
        boolean authorized = false;
        for (String role : roles) {
            if (SecurityContext.hasRole(role)) {
                authorized = true;
                break;
            }
        }
        if (authorized) {
            Object result = proceedingJoinPoint.proceed();
            return result;
        }
        throw new RuntimeException("Vous n'etes pas autorise a acceder a "
                + proceedingJoinPoint.getSignature());
    }
}
