package ma.enset.service;

import org.springframework.stereotype.Service;

@Service
public class MetierImpl implements IMetier {
    @Override
    public void process() {
        System.out.println("Business Process");
    }

    @Override
    public double compute() {
        System.out.println("Business Computing");
        double data = 5 * 8;
        return data;
    }
}
