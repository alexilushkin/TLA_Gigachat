---- MODULE CigaretteSmokers ----
EXTENDS FiniteSets, TLC

CONSTANTS
  Ingredients,
  Offers

ASSUME /\ \A o \in Offers : o \subseteq Ingredients
       /\ \A i \in Ingredients : \E o \in Offers : i \notin o
       /\ \A o1, o2 \in Offers : o1 \neq o2 => Cardinality(o1) = Cardinality(o2)

SmokerRecord == [smoking : BOOLEAN]

VARIABLES
  smokers,   \* [ingredient :> SmokerRecord]
  dealer     \* a subset of Ingredients (the offer) or empty set

Init ==
  /\ smokers = [i \in Ingredients |-> [smoking |-> FALSE]]
  /\ dealer \in Offers \cup {{}}

startSmoking ==
  /\ dealer \neq {}
  /\ LET missing == Ingredients \setminus dealer
         i == CHOOSE i \in Ingredients : i \in missing
     IN smokers' = [smokers EXCEPT ![i].smoking = TRUE]
  /\ dealer' = {}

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

FairSpec == Spec /\ WF_<<smokers, dealer>>(Next)

TypeOK ==
  /\ \A i \in Ingredients : smokers[i] \in SmokerRecord
  /\ dealer \in Offers \cup {{}}

AtMostOne ==
  Cardinality({i \in Ingredients : smokers[i].smoking}) <= 1

====