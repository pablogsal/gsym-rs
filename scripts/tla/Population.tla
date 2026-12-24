----------------------------- MODULE Population -----------------------------
EXTENDS Naturals, FiniteSets

CONSTANT Writers
VARIABLES phase, staged, object, failure
vars == <<phase, staged, object, failure>>

Init ==
    /\ phase = [w \in Writers |-> "start"]
    /\ staged = [w \in Writers |-> "none"]
    /\ object \in {"none", "corrupt", "verified"}
    /\ failure = FALSE

Working == {"acquired", "writing", "verified"}
Owners == {w \in Writers : phase[w] \in Working \cup {"published"}}
Advance(w, next) == phase' = [phase EXCEPT ![w] = next]

\* try_begin_population can observe a miss before a competing writer finishes.
Inspect(w) ==
    /\ phase[w] = "start"
    /\ Advance(w, IF object = "verified" \/ failure THEN "done" ELSE "pending")
    /\ UNCHANGED <<staged, object, failure>>

\* The second inspection and any repair run under the same entry lock.
TryLock(w) ==
    /\ phase[w] = "pending"
    /\ IF Owners # {} \/ object = "verified" \/ failure
       THEN /\ Advance(w, "done")
            /\ UNCHANGED object
       ELSE /\ Advance(w, "acquired")
            /\ object' = "none"
    /\ UNCHANGED <<staged, failure>>

Stage(w) ==
    /\ phase[w] = "acquired"
    /\ Advance(w, "writing")
    /\ staged' = [staged EXCEPT ![w] = "raw"]
    /\ UNCHANGED <<object, failure>>

Verify(w) ==
    /\ phase[w] = "writing"
    /\ Advance(w, "verified")
    /\ staged' = [staged EXCEPT ![w] = "verified"]
    /\ UNCHANGED <<object, failure>>

\* persist_noclobber makes the file visible before sync and reopen finish.
Publish(w) ==
    /\ phase[w] = "verified"
    /\ object = "none"
    /\ object' = staged[w]
    /\ staged' = [staged EXCEPT ![w] = "none"]
    /\ Advance(w, "published")
    /\ UNCHANGED failure

\* A crash can leave a staging file. Drop and record_failure_for remove it.
Finish(w) ==
    /\ w \in Owners
    /\ Advance(w, "done")
    /\ UNCHANGED object
    /\ \/ UNCHANGED <<staged, failure>>
       \/ /\ phase[w] \in Working
          /\ staged' = [staged EXCEPT ![w] = "none"]
          /\ failure' \in IF phase[w] = "verified" THEN {FALSE} ELSE BOOLEAN

Expire ==
    /\ failure
    /\ failure' = FALSE
    /\ UNCHANGED <<phase, staged, object>>

Prune ==
    /\ Owners = {}
    /\ object # "none"
    /\ object' = "none"
    /\ UNCHANGED <<phase, staged, failure>>

\* Any staged file can be old enough to scrub, including a slow writer's.
ScrubStaging ==
    /\ Owners = {}
    /\ staged' = [w \in Writers |-> "none"]
    /\ UNCHANGED <<phase, object, failure>>

Next ==
    \/ \E w \in Writers :
          Inspect(w) \/ TryLock(w) \/ Stage(w) \/ Verify(w) \/ Publish(w) \/ Finish(w)
    \/ Expire \/ Prune \/ ScrubStaging

Spec == Init /\ [][Next]_vars

Exclusive == Cardinality(Owners) <= 1
NoRedundantWork ==
    \A w \in Writers : phase[w] \in Working => object = "none" /\ ~failure
StagingIntact ==
    \A w \in Writers :
        /\ phase[w] = "writing" => staged[w] = "raw"
        /\ phase[w] = "verified" => staged[w] = "verified"
VerifiedBeforeReopen ==
    \A w \in Writers : phase[w] = "published" => object = "verified"
OnlyPruneRemovesValid ==
    [][(object = "verified" /\ object' # "verified") => Prune]_vars
=============================================================================
