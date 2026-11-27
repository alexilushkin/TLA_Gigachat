---- MODULE CigaretteSmokers ----
EXTENDS FiniteSets, TLC

CONSTANTS
  Ingredients
  Offers

(* 
  The set of all possible offers is the set of all subsets of Ingredients
  of size (Cardinality(Ingredients) - 1). The constant Offers is expected
  to be equal to this set.
*)
ASSUME Offers = { S \in SUBSET Ingredients : Cardinality(S) = Cardinality(Ingredients) - 1 }

VARIABLES
  smokers
  dealer

(* 
  Type invariant for the state.
  - smokers is a function from Ingredients to records with a "smoking" boolean.
  - dealer is either an empty set or a valid offer (a set of size |Ingredients|-1).
*)
TypeOK ==
  /\ smokers \in [Ingredients -> [smoking : BOOLEAN]]
  /\ dealer \in Offers \cup {{}}

(* 
  At most one smoker is smoking at any time.
*)
AtMostOne ==
  Cardinality({ i \in Ingredients : smokers[i].smoking }) <= 1

(* 
  Initial state: all smokers are idle, and the dealer has placed some offer.
*)
Init ==
  /\ smokers = [i \in Ingredients |-> [smoking |-> FALSE]]
  /\ dealer \in Offers

(* 
  A smoker can start smoking if the dealer has an offer and the smoker's
  missing ingredient is exactly the one not in the offer.
*)
startSmoking ==
  /\ dealer # {}
  /\ \E i \in Ingredients :
       /\ ~smokers[i].smoking
       /\ dealer = Ingredients \ {i}
  /\ smokers' = [j \in Ingredients |->
                 IF j \in (Ingredients \ dealer)
                 THEN [smoking |-> TRUE]
                 ELSE smokers[j]]
  /\ dealer' = {}

(* 
  A smoker can stop smoking when the dealer's table is empty.
  The currently smoking smoker becomes idle, and the dealer places a new offer.
*)
stopSmoking ==
  /\ dealer = {}
  /\ \E i \in Ingredients :
       /\ smokers[i].smoking
       /\ smokers' = [j \in Ingredients |->
                      IF j = i
                      THEN [smoking |-> FALSE]
                      ELSE smokers[j]]
  /\ dealer' \in Offers

Next ==
  \/ startSmoking
  \/ stopSmoking

Spec == Init /\ [][Next]_<<smokers, dealer>>

(* Weak fairness for all variables to avoid stuttering deadlocks. *)
FairSpec == Spec /\ WF_<<smokers, dealer>>(Next)

====