package test;

import metier.Compte;
import metier.IMetierBanque;
import metier.MetierBanqueImpl;

import java.util.Locale;
import java.util.Scanner;

public class Application {
    // Une seule lecture tamponnee de System.in, partagee avec l'authentification.
    private final Scanner scanner = new Scanner(System.in).useLocale(Locale.US);

    public static void main(String[] args) {
        new Application().start();
    }

    public Scanner getScanner() {
        return scanner;
    }

    public void start() {
        System.out.println("Demarrage de l'application");
        System.out.println("Donner le code du compte :");
        Long code = scanner.nextLong();
        System.out.println("Donner le solde initial :");
        double solde = scanner.nextDouble();
        IMetierBanque metierBanque = new MetierBanqueImpl();
        metierBanque.addCompte(new Compte(code, solde));
        System.out.println(metierBanque.consulter(code));

        while (true) {
            System.out.println("Type operation (V: versement, R: retrait, C: consulter, Q: quitter) :");
            String type = scanner.next();
            if (type.equals("Q")) {
                break;
            }
            try {
                if (type.equals("V") || type.equals("R")) {
                    System.out.println("Montant de l'operation :");
                    double montant = scanner.nextDouble();
                    if (type.equals("V")) {
                        metierBanque.verser(code, montant);
                    } else {
                        metierBanque.retirer(code, montant);
                    }
                }
                System.out.println(metierBanque.consulter(code));
            } catch (Exception e) {
                System.out.println(e.getMessage());
            }
        }
        System.out.println("Fin de l'application");
    }
}
