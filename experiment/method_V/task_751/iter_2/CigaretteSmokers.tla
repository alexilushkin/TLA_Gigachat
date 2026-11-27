---- MODULE CigaretteSmokers ----
EXTENDS TLC, FiniteSets

CONSTANTS
  Ingredients,
  Offers

(* --algorithm cigarette_smokers
variables
  smokers = [i \in Ingredients |-> [smoking |-> FALSE]],
  dealer = CHOOSE o \in Offers : TRUE;

define
  TypeOK ==
    /\ \A i \in Ingredients : smokers[i] \in [smoking : BOOLEAN]
    /\ dealer \in Offers \cup {{}}

  AtMostOne ==
    Cardinality({i \in Ingredients : smokers[i].smoking}) <= 1
end define;

startSmoking ==
  /\ dealer # {}
  /\ \E i \in Ingredients :
       /\ dealer = Ingredients \ {i}
       /\ smokers' = [smokers EXCEPT ![i].smoking = TRUE]
       /\ dealer' = {}
       /\ UNCHANGED << >>

stopSmoking ==
  /\ dealer = {}
  /\ \E i \in Ingredients :
       /\ smokers[i].smoking
       /\ smokers' = [smokers EXCEPT ![i].smoking = FALSE]
       /\ dealer' \in Offers
       /\ UNCHANGED << >>

Next ==
  \/ startSmoking
  \/ stopSmoking

Spec == Init /\ [][Next]_<<smokers, dealer>>

FairSpec == Spec /\ WF_<<smokers, dealer>>(Next)

Init ==
  /\ smokers = [i \in Ingredients |-> [smoking |-> FALSE]]
  /\ dealer \in Offers
end algorithm; *)
====