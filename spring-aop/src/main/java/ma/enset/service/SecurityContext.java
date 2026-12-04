package ma.enset.service;

public class SecurityContext {
    private static String username = "";
    private static String password = "";
    private static String[] roles = new String[0];

    public static void authenticate(String u, String p, String[] r) {
        if ("root".equals(u) && "1234".equals(p)) {
            username = u;
            password = p;
            roles = r;
        } else {
            throw new RuntimeException("Access denied");
        }
    }

    public static boolean hasRole(String role) {
        for (String r : roles) {
            if (role.equals(r)) {
                return true;
            }
        }
        return false;
    }
}
