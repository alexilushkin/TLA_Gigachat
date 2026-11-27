MODULE CigaretteSmokersProblem

CONSTANTS Ingredients, Offers
VARIABLES smokers, dealer

TypeOK ==
  /\ smokers : [Ingredients -> {"idle", "smoking"}]
  /\ dealer \in (Offers \cup {<<>>})

AtMostOne ==
  /\ UNCHANGED smokers
  /\ ~Exists2(s1, s2 \in DOMAIN smokers,
              s1 # s2 /\ smokers[s1] = "smoking")

Init ==
  (* Each smoker has an infinite supply of exactly one ingredient.
     The dealer's offer is a subset from OFFERS. *)
  /\ smokers = [i \in Ingredients |-> "idle"]
  /\ dealer \in Offers

startSmoking ==
  IF dealer /= <<>>
    THEN LET missing == 
           LET all_ingredients == UNION(Offers)
           IN Ingredients \setminus all_ingredients
      IN  WITH smokers <- [s \in Ingredients |-> IF s = missing THEN "smoking" ELSE smokers[s]]
          , dealer <- <<>>

stopSmoking ==
  IF dealer = <<>>
    THEN WITH smokers' <- [s \in Ingredients |-> IF smokers[s] = "smoking" THEN "done" ELSE smokers[s]],
               dealer' <- CHOOSE o \in Offers: TRUE
        IN smokers := smokers', dealer := dealer'

Next ==
  \/ startSmoking
  \/ stopSmoking

Spec ==
  Init /\ [][Next]_<<smokers, dealer>>

FairSpec ==
  Spec /\ WF_vars(Next)