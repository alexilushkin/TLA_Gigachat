---- MODULE TwoPhaseCommit ----
EXTENDS TLC, FiniteSets

CONSTANTS RM

VARIABLES rmState

(* Allowed states for each resource manager *)
States == {"working", "prepared", "committed", "aborted"}

(* Type invariant for rmState *)
TCTypeOK == rmState \in [RM -> States]

(* Consistency invariant: no committed and aborted RMs simultaneously after start *)
TCConsistent == (\E r \in RM : rmState[r] # "working") =>
                  \A r1 \in RM, r2 \in RM :
                    ~ (rmState[r1] = "committed" /\ rmState[r2] = "aborted")

(* Initial state: all RMs are working *)
TCInit == \A r \in RM : rmState[r] = "working"

(* Prepare action: a working RM moves to prepared *)
Prepare(r) == /\ rmState[r] = "working"
              /\ rmState' = [rmState EXCEPT ![r] = "prepared"]
              /\ \A s \in RM \ {r} : UNCHANGED rmState[s]

(* Decide action: either commit or abort based on global conditions *)
Decide(r) == \/ (/\ rmState[r] = "prepared"
               /\ \A s1 \in RM : rmState[s1] \in {"prepared", "committed"}
               /\ rmState' = [rmState EXCEPT ![r] = "committed"]
               /\ \A s2 \in RM \ {r} : UNCHANGED rmState[s2])
              \/ (/\ rmState[r] \in {"working", "prepared"}
               /\ \A s3 \in RM : rmState[s3] # "committed"
               /\ rmState' = [rmState EXCEPT ![r] = "aborted"]
               /\ \A s4 \in RM \ {r} : UNCHANGED rmState[s4])

(* Next-state relation: some RM takes an action *)
TCNext == \E r \in RM : Prepare(r) \/ Decide(r)

(* Specification with stuttering, using Init/Next pattern *)
Init == TCInit
Next == TCNext
TCSpec == Init /\ [][Next]_rmState

====