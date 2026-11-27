---- MODULE CyclicBarrier ----
EXTENDS Naturals, FiniteSets, TLC

CONSTANTS N

VARIABLES pc

ProcSet == 1..N

Init ==
    \A i \in ProcSet: pc[i] = "b0"

b0(self) ==
    /\ pc[self] = "b0"
    /\ pc' = [pc EXCEPT ![self] = "b1"]
    /\ \A i \in ProcSet \ {self}: UNCHANGED pc[i]

b1 ==
    /\ \A i \in ProcSet: pc[i] = "b1"
    /\ pc' = [i \in ProcSet |-> "b0"]

Next ==
    \/ \E i \in ProcSet: b0(i)
    \/ b1

Spec ==
    Init /\ [][Next]_pc

TypeOK ==
    \A i \in ProcSet: pc[i] \in {"b0", "b1"}

BarrierProperty ==
    \A i, j \in ProcSet:
        (pc[i] = "b0" /\ pc[j] = "b1") => (pc'[j] = "b1")

====

---- MODULE CyclicBarrierRefinement ----
EXTENDS CyclicBarrier

BarrierPropertyCorrected ==
    \A i, j \in ProcSet:
        (pc[i] = "b0" /\ pc[j] = "b1") => (pc'[j] = "b1" \/ \A k \in ProcSet: pc'[k] = "b0")

====