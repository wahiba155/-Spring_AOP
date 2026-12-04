package aspects;

public aspect FirstAspect {
    pointcut pc1(): execution(* test.*.main(..));

    void around(): pc1() {
        System.out.println("Before main from AspectJ syntax");
        proceed();
        System.out.println("After main from AspectJ syntax");
    }
}
