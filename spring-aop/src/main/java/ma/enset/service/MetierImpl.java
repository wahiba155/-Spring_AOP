package ma.enset.service;

import ma.enset.aspects.Log;
import ma.enset.aspects.SecuredByAspect;
import org.springframework.stereotype.Service;

@Service
public class MetierImpl implements IMetier {
    @Override
    @Log
    @SecuredByAspect(roles = {"USER", "ADMIN"})
    public void process() {
        System.out.println("Business Process");
    }

    @Override
    @SecuredByAspect(roles = {"ADMIN"})
    public double compute() {
        System.out.println("Business Computing");
        double data = 5 * 8;
        return data;
    }
}
