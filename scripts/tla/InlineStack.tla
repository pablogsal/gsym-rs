--------------------------- MODULE InlineStack ----------------------------
EXTENDS Naturals, Sequences

CONSTANT MaxNodes
VARIABLES opened, stack, completed, children, parents, ranges
vars == <<opened, stack, completed, children, parents, ranges>>

\* Node zero is the function. Nodes are numbered in DWARF encounter order.
Init ==
    /\ opened = 0
    /\ stack = <<[id |-> 0, firstChild |-> 1, firstRange |-> 1]>>
    /\ completed = <<>>
    /\ children = [i \in 0..MaxNodes |-> <<>>]
    /\ parents = [i \in 1..MaxNodes |-> 0]
    /\ ranges = <<0>>

Top == stack[Len(stack)]
Open ==
    /\ opened < MaxNodes
    /\ opened' = opened + 1
    /\ parents' = [parents EXCEPT ![opened'] = Top.id]
    /\ stack' = Append(stack, [id |-> opened',
                               firstChild |-> Len(completed) + 1,
                               firstRange |-> Len(ranges) + 1])
    /\ ranges' \in {Append(ranges, opened'), ranges \o <<opened', opened'>>}
    /\ UNCHANGED <<completed, children>>

Close ==
    /\ Len(stack) > 1
    /\ children' = [children EXCEPT ![Top.id] =
                           SubSeq(completed, Top.firstChild, Len(completed))]
    /\ completed' = Append(SubSeq(completed, 1, Top.firstChild - 1), Top.id)
    /\ ranges' = SubSeq(ranges, 1, Top.firstRange - 1)
    /\ stack' = SubSeq(stack, 1, Len(stack) - 1)
    /\ UNCHANGED <<opened, parents>>

Next == Open \/ Close \/ (opened = MaxNodes /\ Len(stack) = 1 /\ UNCHANGED vars)

\* Each active node can only see its own ranges at the end of the buffer.
OwnRanges ==
    /\ Top.firstRange <= Len(ranges)
    /\ \A i \in Top.firstRange..Len(ranges) : ranges[i] = Top.id
    /\ Top.firstRange > 1 => ranges[Top.firstRange - 1] # Top.id

\* Independently derive each expected child list from encounter order.
ChildList(id) == SelectSeq([i \in 1..opened |-> i], LAMBDA i : parents[i] = id)
OrderedChildren ==
    /\ SubSeq(completed, Top.firstChild, Len(completed)) = ChildList(Top.id)
    /\ \A id \in 1..opened :
        (\A level \in DOMAIN stack : stack[level].id # id) => children[id] = ChildList(id)
=============================================================================
