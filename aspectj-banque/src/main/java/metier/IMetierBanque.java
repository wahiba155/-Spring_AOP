package metier;

public interface IMetierBanque {
    void addCompte(Compte compte);
    Compte consulter(Long code);
    void verser(Long code, double montant);
    void retirer(Long code, double montant);
}
