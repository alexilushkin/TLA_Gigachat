MODULE Barrier

EXTENDS Naturals, Sequences, TLCCompact

CONSTANT N  (* Number of processes *)

(* pc maps each process to its program counter location: "b0" or "b1". *)
VARIABLE pc

TypeOK == pc \in [1..N -> {"b0", "b1"}]

Init ==
    *!*
pc = [p \in 1..N |-> "b0"]

b0(self) ==
    /\ self \in 1..N
    /\ pc[self] = "b0"
    /\ pc' = [pc EXCEPT ![self] = "b1"]

b1 ==
    /\ A1 == {p \in 1..N : pc[p] = "b1"}
    /\ Cardinality(A1) = N
    /\ pc' = [p \in 1..N |-> "b0"]

Next ==
    b0(self)
    \/ b1

BarrierProperty ==
    /\ (\A p \in 1..N : pc[p] = "b1") => (pc' = pc)
    /\ (\E p,q \in 1..N : p != q /\ pc[p] = "b0" /\ pc[q] = "b1")
        => (q \in DOMAIN(pc') /\ pc'[q] = "b1")

Spec == Init /\ [][Next]_<<pc>>