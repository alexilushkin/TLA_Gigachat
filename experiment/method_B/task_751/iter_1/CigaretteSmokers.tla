---- MODULE CigaretteSmokers ----
EXTENDS FiniteSets, TLC

CONSTANTS
  Ingredients
  Offers

(* 
  Ingredients is a set of all ingredient constants.
  Offers is a set of subsets of Ingredients, each missing exactly one ingredient.
*)

ASSUME /\ \A o \in Offers : o \subseteq Ingredients
       /\ \A i \in Ingredients : \E o \in Offers : i \notin o
       /\ \A o1, o2 \in Offers : o1 \neq o2 => Cardinality(o1) = Cardinality(o2)

(* 
  A smoker record tracks whether the smoker is currently smoking.
*)
SmokerRecord == [smoking : BOOLEAN]

VARIABLES
  smokers,   \* [ingredient :> SmokerRecord]
  dealer     \* a subset of Ingredients (the offer) or empty set

Init ==
  /\ smokers = [i \in Ingredients |-> [smoking |-> FALSE]]
  /\ dealer \in Offers \cup {{}}

(* 
  The smoker whose missing ingredient completes the offer can start smoking.
*)
startSmoking ==
  /\ dealer \neq {}
  /\ LET missing == Ingredients \setminus dealer
         i == CHOOSE i \in Ingredients : i \in missing
     IN smokers' = [smokers EXCEPT ![i].smoking = TRUE]
  /\ dealer' = {}

(* 
  When the table is empty, the currently smoking smoker stops,
  and the dealer places a new offer.
*)
stopSmoking ==
  /\ dealer = {}
  /\ \E i \in Ingredients : smokers[i].smoking
  /\ LET i == CHOOSE i \in Ingredients : smokers[i].smoking
     IN smokers' = [smokers EXCEPT ![i].smoking = FALSE]
  /\ dealer' \in Offers

Next ==
  \/ startSmoking
  \/ stopSmoking

Spec == Init /\ [][Next]_<<smokers, dealer>>

(* Weak fairness for all variables ensures progress. *)
FairSpec == Spec /\ WF_<<smokers, dealer>>(Next)

(* Type invariant: well-typed state. *)
TypeOK ==
  /\ \A i \in Ingredients : smokers[i] \in SmokerRecord
  /\ dealer \in Offers \cup {{}}

(* At most one smoker smokes at any time. *)
AtMostOne ==
  Cardinality({i \in Ingredients : smokers[i].smoking}) <= 1

====