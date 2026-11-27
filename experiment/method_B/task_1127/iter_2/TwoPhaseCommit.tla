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
Prepare(rm) == /\ rmState[rm] = "working"
               /\ rmState' = [rmState EXCEPT ![rm] = "prepared"]
               /\ \A other \in RM \ {rm}: UNCHANGED rmState[other]

(* Decide action: either commit or abort, with global conditions *)
Decide(rm) == \/ /\ rmState[rm] = "prepared"
                /\ \A r \in RM: rmState[r] \in {"prepared", "committed"}
                /\ rmState' = [rmState EXCEPT ![rm] = "committed"]
                /\ \A other \in RM \ {rm}: UNCHANGED rmState[other]
             \/ /\ rmState[rm] \in {"working", "prepared"}
                /\ \A r \in RM: rmState[r] # "committed"
                /\ rmState' = [rmState EXCEPT ![rm] = "aborted"]
                /\ \A other \in RM \ {rm}: UNCHANGED rmState[other]

(* Next-state relation: some RM takes Prepare or Decide *)
TCNext == \E rm \in RM: Prepare(rm) \/ Decide(rm)

(* Specification with stuttering *)
TCSpec == TCInit /\ [][TCNext]_rmState

====