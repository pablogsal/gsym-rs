---------------------------- MODULE SplitDwarf ----------------------------
EXTENDS Naturals

\* One skeleton can have both a loose file and a package contribution.
\* "unusable" covers recoverable failures before import starts.
VARIABLES loose, package, version, phase, source, bases, imports
vars == <<loose, package, version, phase, source, bases, imports>>

Init ==
    /\ loose \in {"disabled", "missing", "unusable", "found"}
    /\ package \in {"missing", "unusable", "found"}
    /\ version \in {4, 5}
    /\ phase = "lookup"
    /\ source = "none"
    /\ bases = [pc |-> "split", addr |-> "split", ranges |-> "split"]
    /\ imports = 0

Lookup ==
    /\ phase = "lookup"
    /\ IF loose = "found"
       THEN /\ source' = "loose"
            /\ phase' = "relocate"
       ELSE /\ source' = "none"
            /\ phase' = "package"
    /\ UNCHANGED <<bases, imports>>

LookupPackage ==
    /\ phase = "package"
    /\ IF package = "found"
       THEN /\ source' = "package"
            /\ phase' = "relocate"
       ELSE /\ source' = "skeleton"
            /\ phase' = "done"
    /\ UNCHANGED <<bases, imports>>

Relocate ==
    /\ phase = "relocate"
    /\ bases' = [bases EXCEPT !.pc = "parent", !.addr = "parent",
                            !.ranges = IF version < 5 THEN "parent" ELSE @]
    /\ phase' = "import"
    /\ UNCHANGED <<source, imports>>

Import ==
    /\ phase = "import"
    /\ imports' = imports + 1
    /\ phase' = "done"
    /\ UNCHANGED <<source, bases>>

Next ==
    /\ UNCHANGED <<loose, package, version>>
    /\ (Lookup \/ LookupPackage \/ Relocate \/ Import
        \/ (phase = "done" /\ UNCHANGED vars))

CorrectBases ==
    phase \in {"import", "done"} /\ source # "skeleton" =>
        /\ bases.pc = "parent"
        /\ bases.addr = "parent"
        /\ bases.ranges = IF version = 5 THEN "split" ELSE "parent"

PreferredSource ==
    phase = "done" =>
        /\ source = CASE loose = "found" -> "loose"
                       [] loose # "found" /\ package = "found" -> "package"
                       [] OTHER -> "skeleton"
        /\ imports = IF source = "skeleton" THEN 0 ELSE 1
=============================================================================
