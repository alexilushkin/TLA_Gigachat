EXTENDS Naturals, Sequences, TLC

CONSTANT Data

VARIABLES val, rdy, ack

vars == <<val, rdy, ack>>

Init ==
    /\ val \in Data
    /\ rdy \in {0, 1}
    /\ ack = rdy

Send ==
    /\ rdy = ack
    /\ val' = CHOOSE v \in Data : TRUE
    /\ rdy' = 1 - rdy
    /\ ack' = ack

Rcv ==
    /\ rdy # ack
    /\ val' = val
    /\ rdy' = rdy
    /\ ack' = 1 - ack

Next ==
    \/ Send
    \/ Rcv

Spec ==
    /\ Init
    /\ [][Next]_vars

TypeInvariant ==
    /\ val \in Data
    /\ rdy \in {0, 1}
    /\ ack \in {0, 1}

THEOREM TypeInvariantPreserved ==
    Spec => []TypeInvariant