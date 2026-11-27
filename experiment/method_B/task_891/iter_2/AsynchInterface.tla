---- MODULE AsynchInterface ----
EXTENDS Naturals, TLC

CONSTANTS Data

VARIABLES val, rdy, ack

Init == /\ val \in Data
        /\ rdy \in {0, 1}
        /\ ack = rdy

Send == /\ rdy = ack
        /\ \E d \in Data : val' = d
        /\ rdy' = IF rdy = 0 THEN 1 ELSE 0
        /\ UNCHANGED <<ack>>

Rcv == /\ rdy # ack
       /\ ack' = rdy
       /\ UNCHANGED <<val, rdy>>

Next == \/ Send
        \/ Rcv

Spec == Init /\ [][Next]_<<val, rdy, ack>>

TypeInvariant == /\ val \in Data
                 /\ rdy \in {0, 1}
                 /\ ack \in {0, 1}

THEOREM Spec => []TypeInvariant
====