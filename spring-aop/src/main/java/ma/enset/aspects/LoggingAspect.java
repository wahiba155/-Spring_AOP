package ma.enset.aspects;

import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Before;
import org.springframework.stereotype.Component;

@Aspect
@Component
public class LoggingAspect {
    @Before("execution(public void ma.enset.service.MetierImpl.process())")
    public void log() {
        System.out.println("From LoggingAspect Before");
    }
}
