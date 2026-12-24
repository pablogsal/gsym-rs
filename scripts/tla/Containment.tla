---------------------------- MODULE Containment ----------------------------
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS MaxAddress, MaxRanges
VARIABLES parents, child

Addresses == 0..MaxAddress
Init ==
    /\ parents = <<>>
    /\ child \in [start : Addresses, end : Addresses]

\* Encoded ranges can touch and can have zero length.
Next ==
    /\ UNCHANGED child
    /\ IF Len(parents) = MaxRanges
       THEN UNCHANGED parents
       ELSE LET lower == IF parents = <<>> THEN 0 ELSE parents[Len(parents)].end
            IN \E a \in lower..MaxAddress : \E b \in a..MaxAddress :
                parents' = Append(parents, [start |-> a, end |-> b])

Contains(p) ==
    /\ p.start <= child.start
    /\ child.start <= child.end
    /\ child.end <= p.end

\* partition_point counts the prefix whose starts do not exceed child.start.
\* TLA+ sequences are one-based, so this count is the last candidate's index.
LastCandidate == Cardinality({i \in DOMAIN parents : parents[i].start <= child.start})
SearchAgrees ==
    (IF LastCandidate = 0 THEN FALSE ELSE Contains(parents[LastCandidate]))
        <=> (\E i \in DOMAIN parents : Contains(parents[i]))
=============================================================================
