--------------------------- MODULE LineOpcode ---------------------------
EXTENDS Naturals

VARIABLES opcode, width

\* Widths above 255 all exceed the largest adjusted opcode.
\* Use 256 to represent that class.
Init ==
    /\ opcode \in 4..255
    /\ width \in 1..256

Next == UNCHANGED <<opcode, width>>

Deltas(divisor) ==
    LET adjusted == opcode - 4
    IN <<adjusted \div divisor, adjusted % divisor>>

SameDeltas ==
    Deltas(IF width > 255 THEN 255 ELSE width) = Deltas(width)
=========================================================================
