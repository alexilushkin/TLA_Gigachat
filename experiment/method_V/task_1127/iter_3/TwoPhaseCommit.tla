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

(* Decide action: commit or abort based on global conditions *)
Decide(rm) == \/ (/\ rmState[rm] = "prepared"
                /\ \A other \in RM: rmState[other] \in {"prepared", "committed"}
                /\ rmState' = [rmState EXCEPT ![rm] = "committed"]
                /\ \A other2 \in RM \ {rm}: UNCHANGED rmState[other2])
             \/ (/\ rmState[rm] \in {"working", "prepared"}
                /\ \A other \in RM: rmState[other] # "committed"
                /\ rmState' = [rmState EXCEPT ![rm] = "aborted"]
                /\ \A other2 \in RM \ {rm}: UNCHANGED rmState[other2])

(* Next-state relation: some RM takes Prepare or Decide *)
TCNext == \E rm \in RM: Prepare(rm) \/ Decide(rm)

(* Specification: initial condition and always TCNext, stuttering allowed *)
TCSpec == TCInit /\ [][TCNext]_rmState

====