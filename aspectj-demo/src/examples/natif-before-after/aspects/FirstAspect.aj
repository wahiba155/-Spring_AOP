package aspects;

public aspect FirstAspect {
    pointcut pc1(): execution(* test.*.main(..));

    before(): pc1() {
        System.out.println("Before main from AspectJ syntax");
    }

    after(): pc1() {
        System.out.println("After main from AspectJ syntax");
    }
}
