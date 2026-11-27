---- MODULE CigaretteSmokers ----
EXTENDS FiniteSets, TLC

CONSTANTS
  Ingredients
  Offers

ASSUME Offers = { S \in SUBSET Ingredients : Cardinality(S) = Cardinality(Ingredients) - 1 }

VARIABLES
  smokers
  dealer

TypeOK ==
  /\ smokers \in [Ingredients -> [smoking : BOOLEAN]]
  /\ dealer \in Offers \cup {{}}

AtMostOne ==
  Cardinality({ i \in Ingredients : smokers[i].smoking }) <= 1

Init ==
  /\ smokers = [i \in Ingredients |-> [smoking |-> FALSE]]
  /\ dealer \in Offers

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

FairSpec == Spec /\ WF_<<smokers, dealer>>(Next)

====