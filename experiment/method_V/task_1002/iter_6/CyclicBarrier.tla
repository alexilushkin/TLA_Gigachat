---- MODULE CyclicBarrier ----
EXTENDS Naturals, Sequences, FiniteSets, TLC

CONSTANTS N

VARIABLES pc

vars == <<pc>>

Init == pc = [self \in 1..N |-> "b0"]

TypeOK ==
  \A i \in 1..N : pc[i] \in {"b0", "b1"}

BarrierProperty == [][\A i, j \in 1..N :
    (pc[i] = "b0" /\ pc[j] = "b1") => (pc'[j] = "b1")
  ]_vars

b0(self) == /\ pc[self] = "b0"
            /\ pc' = [pc EXCEPT ![self] = "b1"]
            /\ UNCHANGED << >>

b1 == IF \A i \in 1..N : pc[i] = "b1"
      THEN /\ pc' = [self \in 1..N |-> "b0"]
           /\ UNCHANGED << >>
      ELSE /\ UNCHANGED vars

Next == \/ \E self \in 1..N : b0(self)
        \/ b1

Spec == Init /\ [][Next]_vars

====