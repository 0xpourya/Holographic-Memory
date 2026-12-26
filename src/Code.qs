/// # Holographic Memory — the code itself
///
/// We store one (qu)bit of information in five physical qubits using the
/// [[5,1,3]] "perfect" code, written here in its graph-state form:
///
///      0 ─── 1
///     ╱       ╲          Five qubits on a ring (a pentagon graph).
///    4         2         |0̄⟩ = |G⟩           (the ring graph state)
///     ╲       ╱          |1̄⟩ = Z⊗Z⊗Z⊗Z⊗Z |G⟩
///      └─ 3 ─┘
///
/// Why it is "holographic":
///   • Any 1 or 2 qubits are in a perfectly random state, whatever the message.
///     The information is not *in* any small piece of the memory.
///   • Any 3 qubits are enough to rebuild the message perfectly.
///   This is the same "perfect tensor" used in the HaPPY holographic
///   toy-model of space-time (Pastawski, Yoshida, Harlow, Preskill 2015).
namespace Hologram.Code {
    import Std.Arrays.*;
    import Std.Convert.*;

    /// Number of physical qubits in one memory block.
    function BlockSize() : Int { 5 }

    // ─────────────────────────────────────────────────────────────────────
    //  Encoder / decoder (pure unitary circuits)
    // ─────────────────────────────────────────────────────────────────────

    /// Takes the message in `block[0]` (other four qubits in |0⟩) and spreads it
    /// over all five qubits.
    ///   a|0⟩+b|1⟩  →(CNOTs)→  a|00000⟩+b|11111⟩
    ///              →(H⊗5)→    a|+++++⟩+b|−−−−−⟩
    ///              →(CZ ring)→ a|G⟩ + b Z⊗5|G⟩  = a|0̄⟩ + b|1̄⟩
    operation Encode(block : Qubit[]) : Unit is Adj + Ctl {
        let n = BlockSize();
        for i in 1..n - 1 {
            CNOT(block[0], block[i]);
        }
        for q in block {
            H(q);
        }
        for i in 0..n - 1 {
            CZ(block[i], block[(i + 1) % n]);
        }
    }

    /// Exact inverse of `Encode`: brings the message back into `block[0]`.
    operation Decode(block : Qubit[]) : Unit is Adj + Ctl {
        Adjoint Encode(block);
    }

    // ─────────────────────────────────────────────────────────────────────
    //  Pauli algebra (classical bookkeeping)
    // ─────────────────────────────────────────────────────────────────────

    /// Graph-state stabilizer K_i = Z_{i-1} X_i Z_{i+1} on the ring.
    function RingStabilizer(i : Int) : Pauli[] {
        let n = BlockSize();
        mutable p = Repeated(PauliI, n);
        set p w/= (i + n - 1) % n <- PauliZ;
        set p w/= i <- PauliX;
        set p w/= (i + 1) % n <- PauliZ;
        p
    }

    /// Pauli → (x, z) bits.
    function PauliBits(p : Pauli) : (Bool, Bool) {
        if p == PauliX { (true, false) }
        elif p == PauliZ { (false, true) }
        elif p == PauliY { (true, true) }
        else { (false, false) }
    }

    function BitsToPauli(x : Bool, z : Bool) : Pauli {
        if x and z { PauliY }
        elif x { PauliX }
        elif z { PauliZ }
        else { PauliI }
    }

    /// Product of two Pauli strings (global phase dropped).
    function MultiplyPaulis(a : Pauli[], b : Pauli[]) : Pauli[] {
        mutable out = [];
        for i in IndexRange(a) {
            let (xa, za) = PauliBits(a[i]);
            let (xb, zb) = PauliBits(b[i]);
            set out += [BitsToPauli(xa != xb, za != zb)];
        }
        out
    }

    /// True if two Pauli strings anticommute.
    function Anticommute(a : Pauli[], b : Pauli[]) : Bool {
        mutable count = 0;
        for i in IndexRange(a) {
            if a[i] != PauliI and b[i] != PauliI and a[i] != b[i] {
                set count += 1;
            }
        }
        count % 2 == 1
    }

    /// The four stabilizer generators of the code: S_j = K_j · K_{j+1}.
    /// (Even products of K's commute with Z⊗5, so they fix both |0̄⟩ and |1̄⟩.)
    function Generators() : Pauli[][] {
        mutable gens = [];
        for j in 0..3 {
            set gens += [MultiplyPaulis(RingStabilizer(j), RingStabilizer(j + 1))];
        }
        gens
    }

    /// Logical X̄ = Z⊗Z⊗Z⊗Z⊗Z (swaps |0̄⟩ ↔ |1̄⟩).
    function LogicalX() : Pauli[] { Repeated(PauliZ, BlockSize()) }

    /// Logical Z̄ = K_0 = Z₄ X₀ Z₁ (+1 on |0̄⟩, −1 on |1̄⟩).
    function LogicalZ() : Pauli[] { RingStabilizer(0) }

    /// Syndrome (which generators anticommute) of a Pauli error.
    function SyndromeOf(error : Pauli[]) : Bool[] {
        mutable s = [];
        for g in Generators() {
            set s += [Anticommute(g, error)];
        }
        s
    }

    /// Given the positions that were destroyed and the measured syndrome,
    /// find a Pauli supported only on those positions with that syndrome.
    /// For ≤ 2 erased qubits this answer is unique up to a stabilizer,
    /// so the correction is exact. For ≥ 3 it is only a guess.
    function ErasureCorrection(erased : Int[], syndrome : Bool[]) : Pauli[] {
        let n = BlockSize();
        let k = Length(erased);
        let paulis = [PauliI, PauliX, PauliY, PauliZ];
        mutable result = Repeated(PauliI, n);
        mutable found = false;
        for code in 0..(1 <<< (2 * k)) - 1 {
            if not found {
                mutable candidate = Repeated(PauliI, n);
                for j in 0..k - 1 {
                    set candidate w/= erased[j] <- paulis[(code >>> (2 * j)) &&& 3];
                }
                if SyndromeOf(candidate) == syndrome {
                    set result = candidate;
                    set found = true;
                }
            }
        }
        result
    }

    /// Renders a Pauli string like "XZZXI".
    function PauliString(p : Pauli[]) : String {
        mutable s = "";
        for x in p {
            set s += x == PauliI ? "I" | (x == PauliX ? "X" | (x == PauliY ? "Y" | "Z"));
        }
        s
    }

    // ─────────────────────────────────────────────────────────────────────
    //  Syndrome extraction and recovery (quantum part)
    // ─────────────────────────────────────────────────────────────────────

    /// Measures one Pauli string with a fresh ancilla (hardware-style circuit).
    operation MeasureWithAncilla(p : Pauli[], block : Qubit[]) : Result {
        use anc = Qubit();
        H(anc);
        for i in IndexRange(p) {
            if p[i] == PauliX { Controlled X([anc], block[i]); }
            elif p[i] == PauliY { Controlled Y([anc], block[i]); }
            elif p[i] == PauliZ { Controlled Z([anc], block[i]); }
        }
        H(anc);
        MResetZ(anc)
    }

    /// Reads the four syndrome bits without touching the stored message.
    operation MeasureSyndrome(block : Qubit[]) : Bool[] {
        mutable s = [];
        for g in Generators() {
            set s += [MeasureWithAncilla(g, block) == One];
        }
        s
    }

    /// Applies a Pauli string.
    operation ApplyPauliString(p : Pauli[], block : Qubit[]) : Unit {
        for i in IndexRange(p) {
            if p[i] == PauliX { X(block[i]); }
            elif p[i] == PauliY { Y(block[i]); }
            elif p[i] == PauliZ { Z(block[i]); }
        }
    }

    /// Repairs the memory after the qubits at `erased` were destroyed.
    /// Works for ANY damage (reset, random rotation, theft) on ≤ 2 known qubits.
    operation RecoverFromErasure(block : Qubit[], erased : Int[]) : Unit {
        let syndrome = MeasureSyndrome(block);
        let fix = ErasureCorrection(erased, syndrome);
        ApplyPauliString(fix, block);
    }
}
