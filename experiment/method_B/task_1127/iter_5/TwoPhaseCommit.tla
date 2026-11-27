---- MODULE TwoPhaseCommit ----
EXTENDS TLC, FiniteSets

CONSTANTS RM

VARIABLES rmState

(* Allowed states for each resource manager *)
States == {"working", "prepared", "committed", "aborted"}

(* Type invariant for rmState *)
TCTypeOK == rmState \in [RM -> States]

(* Consistency invariant: no committed and aborted RMs simultaneously *)
TCConsistent == \A r1 \in RM, r2 \in RM: (rmState[r1] = "committed" /\ rmState[r2] = "aborted") => FALSE

(* Initial state: all RMs are working *)
TCInit == rmState = [r \in RM |-> "working"]

(* Prepare action: a working RM moves to prepared *)
Prepare(r) == /\ rmState[r] = "working"
              /\ rmState' = [rmState EXCEPT ![r] = "prepared"]
              /\ \A s \in RM \ {r}: rmState'[s] = rmState[s]

(* Decide action: either commit or abort, with global conditions *)
Decide(r) == \/ /\ rmState[r] = "prepared"
               /\ \A t \in RM: rmState[t] \in {"prepared", "committed"}
               /\ rmState' = [rmState EXCEPT ![r] = "committed"]
               /\ \A t \in RM \ {r}: rmState'[t] = rmState[t]
              \/ /\ \/ rmState[r] = "working"
                    \/ rmState[r] = "prepared"
                 /\ \A t \in RM: rmState[t] # "committed"
                 /\ rmState' = [rmState EXCEPT ![r] = "aborted"]
                 /\ \A t \in RM \ {r}: rmState'[t] = rmState[t]

(* Next-state relation: some RM takes Prepare or Decide *)
TCNext == \E r \in RM: Prepare(r) \/ Decide(r)

(* Specification with stuttering *)
TCSpec == TCInit /\ [][TCNext]_rmState

====