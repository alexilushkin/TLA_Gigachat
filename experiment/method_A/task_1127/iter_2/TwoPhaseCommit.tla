---- MODULE TwoPhaseCommit ----
EXTENDS Naturals, Sequences

CONSTANT RM

VARIABLES rmState

Init == 
  rmState = [r \in RM |-> "working"]

Prepare(r) ==
  /\ r \in RM
  /\ rmState[r] = "working"
  /\ rmState' = [rmState EXCEPT ![r] = "prepared"]

DecideCommit(r) ==
  /\ r \in RM
  /\ A(q \in RM): (q = r) \/ (rmState[q] \in {"prepared", "committed"})
  /\ rmState' = [rmState EXCEPT ![r] = "committed"]

DecideAbort(r) ==
  /\ r \in RM
  /\ A(q \in RM): rmState[q] \notin {"committed"}
  /\ rmState' = [rmState EXCEPT ![r] = "aborted"]

TCNext == 
  (\E r \in RM: Prepare(r)) 
  \/ 
  (\E r \in RM: DecideCommit(r))
  \/ 
  (\E r \in RM: DecideAbort(r))

TCSpec == Init /\ [][TCNext]_<<rmState>>

TCTypeOK == 
  /\ rmState : [RM -> {"working", "prepared", "committed", "aborted"}]
  /\ UNCHANGED <<rmState>>

TCConsistent == 
  /\ A(r1 \in RM, r2 \in RM):
      ~(rmState[r1] = "committed" /\ rmState[r2] = "aborted")
  /\ UNCHANGED <<rmState>>

====