---- MODULE CyclicBarrier ----
EXTENDS TLC, FiniteSets, Integers

CONSTANT N

VARIABLES pc

Proc == 1..N

b0(self) == /\ pc[self] = "b0"
            /\ pc' = [pc EXCEPT ![self] = "b1"]
            /\ \A p \in Proc \ {self}: UNCHANGED pc[p]

b1 == /\ \A p \in Proc: pc[p] = "b1"
      /\ pc' = [p \in Proc |-> "b0"]

Next == (\E p \in Proc: b0(p)) \/ b1

Spec == pc = [p \in Proc |-> "b0"] /\ [][Next]_pc

TypeOK == \A p \in Proc: pc[p] \in {"b0", "b1"}

BarrierProperty == [][(\A p1, p2 \in Proc: (pc[p1] = "b0" /\ pc[p2] = "b1") => (pc'[p2] = "b1"))]_pc

====