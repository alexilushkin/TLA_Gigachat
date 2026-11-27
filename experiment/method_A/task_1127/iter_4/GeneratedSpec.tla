EXTENDS Integers, Sequences, FiniteSets, TLCCompact

CONSTANT RM
VARIABLES rmState

(* The four possible states of a resource manager *)
CONSTANTS Working, Prepared, Committed, Aborted

(* Initial condition: all RMs start in the "working" state. *)
Init == 
  /\ rmState = [r \in RM |-> Working]
  
(* Next-state relation for each action taken by some RM.
   Each step must be performed by exactly one RM and transition it to an allowed next state. *)
TCNext ==
  \/ (\E r \in RM:
        (rmState[r] = Working /\ Prepare(r))
      )
  \/ (\E r \in RM:
        (rmState[r] = Prepared /\ DecideCommitted(r))
      )
  \/ (\E r \in RM:
        (rmState[r] /= Committed /\ DecideAborted(r))
      )

Prepare(r) == 
  WITH s \in [rmState :> {Working}] :
    IF r \in DOMAIN s THEN
      s[r] := Prepared
    ELSE
      s
DecideCommitted(r) == 
  WITH s \in [rmState :> {Prepared}] :
    IF ALL x \in RM : x <> r => s[x] = Committed \/ s[x] = Prepared THEN
      s[r] := Committed
    ELSE
      s
DecideAborted(r) == 
  WITH s \in [rmState :> {Working, Prepared}] :
    IF NONE x \in RM : s[x] = Committed THEN
      s[r] := Aborted
    ELSE
      s

(* Type invariant: every RM is always in one of the four valid states. *)
TCTypeOK == 
  /\ UNIV = {Working, Prepared, Committed, Aborted}
  /\ rmState : [RM -> {Working, Prepared, Committed, Aborted}]

(* Consistency invariant: no conflicting decisions among RMs.
   No RM can commit while another has aborted or vice versa. *)
TCConsistent == 
  /\ ~(\E r1, r2 \in RM : r1 <> r2 /\ rmState[r1] = Committed /\ rmState[r2] = Aborted)
  /\ ~(\E r1, r2 \in RM : r1 <> r2 /\ rmState[r1] = Aborted /\ rmState[r2] = Committed)

(* Temporal specification: starts from Init and allows any sequence where TCNext holds at each step,
   tolerating stuttering steps that do not change variables. *)
TCSpec == Init /\ [][TCNext]_<<rmState>>

(* Model checking configuration constants *)
CONSTANTS RM_SET == {r1, r2, r3}