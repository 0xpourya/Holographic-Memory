/// # The experiments
namespace Hologram.Experiments {
    import Std.Arrays.*;
    import Std.Convert.*;
    import Std.Math.*;
    import Std.Random.*;
    import Hologram.Code.*;
    import Hologram.Damage.*;

    // ─────────────────────────────────────────────────────────────────────
    //  Pretty printing
    // ─────────────────────────────────────────────────────────────────────

    function Fmt(x : Double) : String {
        let r = IntAsDouble(Round(x * 1000.0)) / 1000.0;
        let sign = r < 0.0 ? "-" | " ";
        let a = AbsD(r);
        let whole = Truncate(a);
        let frac = Round((a - IntAsDouble(whole)) * 1000.0);
        let pad = frac < 10 ? "00" | (frac < 100 ? "0" | "");
        $"{sign}{whole}.{pad}{frac}"
    }

    function Bar(x : Double, width : Int) : String {
        let filled = Round(MaxD(0.0, MinD(1.0, x)) * IntAsDouble(width));
        mutable s = "";
        for i in 1..width {
            set s += i <= filled ? "█" | "░";
        }
        s
    }

    function Title(t : String) : Unit {
        Message("");
        Message("══════════════════════════════════════════════════════════════════");
        Message($"  {t}");
        Message("══════════════════════════════════════════════════════════════════");
    }

    // ─────────────────────────────────────────────────────────────────────
    //  Two storage schemes to compare
    // ─────────────────────────────────────────────────────────────────────

    /// scheme 0 = Holographic ([[5,1,3]] perfect code)
    /// scheme 1 = Naive copies (repetition / GHZ: a|00000⟩ + b|11111⟩)
    function SchemeName(scheme : Int) : String {
        scheme == 0 ? "Holographic [[5,1,3]]" | "Naive copies (GHZ)  "
    }

    operation Store(scheme : Int, block : Qubit[]) : Unit {
        if scheme == 0 {
            Encode(block);
        } else {
            for i in 1..4 { CNOT(block[0], block[i]); }
        }
    }

    /// Repairs (if possible) and pulls the message back into one qubit.
    /// Returns the index of the qubit that now holds the message.
    operation Retrieve(scheme : Int, block : Qubit[], erased : Int[]) : Int {
        if scheme == 0 {
            RecoverFromErasure(block, erased);
            Decode(block);
            0
        } else {
            // Best you can do with copies: read from a surviving copy.
            let alive = Complement(5, erased);
            if Length(alive) == 0 {
                0
            } else {
                let r = alive[0];
                for i in alive[1...] { CNOT(block[r], block[i]); }
                r
            }
        }
    }

    // ─────────────────────────────────────────────────────────────────────
    //  Experiment 1 — Where is the data?
    // ─────────────────────────────────────────────────────────────────────

    /// Estimates ⟨P⟩ for a Pauli string by repeated measurement.
    operation Expectation(
        scheme : Int,
        theta : Double,
        phi : Double,
        paulis : Pauli[],
        targets : Int[],
        shots : Int
    ) : Double {
        mutable sum = 0;
        for _ in 1..shots {
            use block = Qubit[5];
            PrepareMessage(theta, phi, block[0]);
            Store(scheme, block);
            let r = Measure(paulis, Subarray(targets, block));
            set sum += r == Zero ? 1 | -1;
            ResetAll(block);
        }
        IntAsDouble(sum) / IntAsDouble(shots)
    }

    /// How strongly can one observable tell the four test messages apart?
    /// leak = (largest ⟨P⟩ − smallest ⟨P⟩) / 2 across |0⟩, |1⟩, |+⟩, |+i⟩.
    /// 0 = this observable is blind to the message. 1 = it reads it perfectly.
    operation Leak(scheme : Int, paulis : Pauli[], targets : Int[], shots : Int) : Double {
        let angles = [(0.0, 0.0), (PI(), 0.0), (PI() / 2.0, 0.0), (PI() / 2.0, PI() / 2.0)];
        mutable hi = -1.0;
        mutable lo = 1.0;
        for (th, ph) in angles {
            let e = Expectation(scheme, th, ph, paulis, targets, shots);
            set hi = MaxD(hi, e);
            set lo = MinD(lo, e);
        }
        (hi - lo) / 2.0
    }

    function Describe(paulis : Pauli[], targets : Int[]) : String {
        mutable full = [PauliI, size = 5];
        for i in IndexRange(targets) {
            set full w/= targets[i] <- paulis[i];
        }
        PauliString(full)
    }

    /// Scans all 15 one-qubit and 90 two-qubit observables.
    operation ScanLocalObservables(scheme : Int, shots : Int) : (Double, String, Double, String) {
        let ps = [PauliX, PauliY, PauliZ];
        mutable best1 = -1.0;
        mutable name1 = "";
        mutable best2 = -1.0;
        mutable name2 = "";
        for i in 0..4 {
            for p in ps {
                let l = Leak(scheme, [p], [i], shots);
                if l > best1 { set best1 = l; set name1 = Describe([p], [i]); }
            }
        }
        for i in 0..4 {
            for j in i + 1..4 {
                for p in ps {
                    for q in ps {
                        let l = Leak(scheme, [p, q], [i, j], shots);
                        if l > best2 { set best2 = l; set name2 = Describe([p, q], [i, j]); }
                    }
                }
            }
        }
        (best1, name1, best2, name2)
    }

    operation WhereIsTheData(shots : Int) : Unit {
        Title("EXPERIMENT 1 — Where is the data?");
        Message("  We store 4 different messages (|0⟩, |1⟩, |+⟩, |+i⟩) and check every");
        Message("  observable that touches 1 or 2 qubits (15 + 90 of them).");
        Message("  'Leak' = how well the best such observable tells the messages apart:");
        Message("  1.000 = reads the message perfectly, 0.000 = completely blind.");
        Message($"  ({shots} shots per measurement; statistical noise reaches ~{Fmt(2.5 / Sqrt(IntAsDouble(shots)))})");
        Message("");
        Message("                           best 1-qubit leak     best 2-qubit leak");
        for scheme in 0..1 {
            let (l1, n1, l2, n2) = ScanLocalObservables(scheme, shots);
            Message($"  {SchemeName(scheme)}    {Fmt(l1)}  ({n1})      {Fmt(l2)}  ({n2})");
        }
        Message("");
        // Where the information really lives.
        let zbar = LogicalZ();
        let xbar = LogicalX();
        let ybar = MultiplyPaulis(xbar, zbar);
        let all = [0, 1, 2, 3, 4];
        let z0 = Expectation(0, 0.0, 0.0, zbar, all, shots);
        let z1 = Expectation(0, PI(), 0.0, zbar, all, shots);
        let xp = Expectation(0, PI() / 2.0, 0.0, xbar, all, shots);
        let yp = Expectation(0, PI() / 2.0, PI() / 2.0, ybar, all, shots);
        Message("  So where IS it? Only in patterns spread over 3 or 5 qubits:");
        Message($"    ⟨{PauliString(zbar)}⟩   |0⟩ → {Fmt(z0)}    |1⟩ → {Fmt(z1)}");
        Message($"    ⟨{PauliString(xbar)}⟩   |+⟩ → {Fmt(xp)}");
        Message($"    ⟨{PauliString(ybar)}⟩   |+i⟩ → {Fmt(yp)}");
        Message("  Every single qubit, and every pair, is perfectly random — whatever you stored.");
    }

    // ─────────────────────────────────────────────────────────────────────
    //  Experiment 2 — How much can you destroy?
    // ─────────────────────────────────────────────────────────────────────

    /// One trial: random quantum message, destroy k qubits, try to get it back.
    /// Returns true if the retrieved qubit passes the fidelity test.
    operation SurvivalTrial(scheme : Int, k : Int, kind : Int) : Bool {
        use block = Qubit[5];
        let (th, ph) = RandomBlochAngles();
        PrepareMessage(th, ph, block[0]);
        Store(scheme, block);
        let erased = RandomPositions(5, k);
        let _ = DestroyQubits(block, erased, kind);
        let r = Retrieve(scheme, block, erased);
        Adjoint PrepareMessage(th, ph, block[r]);
        let ok = M(block[r]) == Zero;
        ResetAll(block);
        ok
    }

    /// Average fidelity = probability that the un-preparation test passes.
    operation Fidelity(scheme : Int, k : Int, kind : Int, trials : Int) : Double {
        mutable good = 0;
        for _ in 1..trials {
            if SurvivalTrial(scheme, k, kind) { set good += 1; }
        }
        IntAsDouble(good) / IntAsDouble(trials)
    }

    operation HowMuchCanYouDestroy(trials : Int) : Unit {
        Title("EXPERIMENT 2 — How much of the memory can you destroy?");
        Message("  Random quantum message (any point on the Bloch sphere).");
        Message("  We wipe k random qubits, then try to read the message back.");
        Message("  Fidelity 1.000 = perfect.  ~0.667 = only a classical guess survived.");
        Message("  ~0.5 = nothing survived.");
        for scheme in 0..1 {
            Message("");
            Message($"  {SchemeName(scheme)}");
            for k in 0..5 {
                let f = Fidelity(scheme, k, 0, trials);
                Message($"    {k} of 5 destroyed  {Bar(f, 30)} {Fmt(f)}");
            }
        }
        Message("");
        Message("  The holographic memory is a quantum secret-sharing scheme ((3,5)):");
        Message("  ANY 3 qubits hold everything, ANY 2 hold nothing. The cliff at k=3 is");
        Message("  exact, not statistical.");
    }

    // ─────────────────────────────────────────────────────────────────────
    //  Experiment 3 — Every kind of damage
    // ─────────────────────────────────────────────────────────────────────

    operation EveryKindOfDamage(trials : Int) : Unit {
        Title("EXPERIMENT 3 — It does not matter HOW the qubits are destroyed");
        Message($"  2 random qubits destroyed, {trials} random quantum messages each.");
        Message("");
        for kind in 0..2 {
            let f = Fidelity(0, 2, kind, trials);
            Message($"    {DamageName(kind)}");
            Message($"      fidelity {Bar(f, 30)} {Fmt(f)}");
        }
    }

    // ─────────────────────────────────────────────────────────────────────
    //  Experiment 4 — The ship of Theseus
    // ─────────────────────────────────────────────────────────────────────

    operation ShipOfTheseus(rounds : Int, trials : Int) : Unit {
        Title("EXPERIMENT 4 — The Ship of Theseus memory");
        Message($"  Every round, 2 random qubits are destroyed and repaired. After {rounds} rounds");
        Message($"  each physical qubit has been replaced ~{rounds * 2 / 5} times. Is it still the same message?");
        Message("");
        for scheme in 0..1 {
            mutable good = 0;
            for _ in 1..trials {
                use block = Qubit[5];
                let (th, ph) = RandomBlochAngles();
                PrepareMessage(th, ph, block[0]);
                Store(scheme, block);
                for _ in 1..rounds {
                    let erased = RandomPositions(5, 2);
                    let _ = DestroyQubits(block, erased, DrawRandomInt(0, 2));
                    if scheme == 0 {
                        RecoverFromErasure(block, erased);
                    } else {
                        // Copies: re-copy from a surviving qubit (best effort).
                        let alive = Complement(5, erased);
                        for i in erased {
                            Reset(block[i]);
                            CNOT(block[alive[0]], block[i]);
                        }
                    }
                }
                let r = Retrieve(scheme, block, []);
                Adjoint PrepareMessage(th, ph, block[r]);
                if M(block[r]) == Zero { set good += 1; }
                ResetAll(block);
            }
            let f = IntAsDouble(good) / IntAsDouble(trials);
            Message($"    {SchemeName(scheme)}  {Bar(f, 30)} {Fmt(f)}");
        }
    }

    // ─────────────────────────────────────────────────────────────────────
    //  Experiment 5 — The thief
    // ─────────────────────────────────────────────────────────────────────

    function Alphabet() : String[] {
        ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P",
         "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z", " ", ".", "!", "?", "-", ","]
    }

    function LetterToBits(letter : String) : Bool[] {
        let i = IndexOf(x -> x == letter, Alphabet());
        let code = i < 0 ? 29 | i;
        mutable bits = [];
        for b in 0..4 {
            set bits += [((code >>> b) &&& 1) == 1];
        }
        bits
    }

    function BitsToLetter(bits : Bool[]) : String {
        mutable code = 0;
        for b in 0..4 {
            if bits[b] { set code += 1 <<< b; }
        }
        Alphabet()[code]
    }

    function Join(xs : String[]) : String {
        mutable s = "";
        for x in xs { set s += x; }
        s
    }

    /// Stores one classical bit, lets a thief take `stolen` qubits, and returns
    /// (what the thief reads, what the owner reads from what is left).
    operation StoreBitAndSteal(bit : Bool, stolen : Int) : (Bool, Bool) {
        use block = Qubit[5];
        if bit { X(block[0]); }
        Encode(block);
        let thiefPos = RandomPositions(5, stolen);
        let ownerPos = Complement(5, thiefPos);
        mutable thiefBit = false;
        mutable ownerBit = false;
        if stolen <= 2 {
            // Thief measures his qubits and walks away with them.
            let loot = DestroyQubits(block, thiefPos, 2);
            set thiefBit = Fold((a, b) -> a != b, false, loot);
            // Owner rebuilds from the 3 that are left.
            RecoverFromErasure(block, thiefPos);
            Decode(block);
            set ownerBit = M(block[0]) == One;
        } else {
            // Now the owner holds only 2 qubits: let him try first.
            let loot = DestroyQubits(block, ownerPos, 2);
            set ownerBit = Fold((a, b) -> a != b, false, loot);
            // The thief holds 3: he can rebuild everything.
            RecoverFromErasure(block, ownerPos);
            Decode(block);
            set thiefBit = M(block[0]) == One;
        }
        ResetAll(block);
        (thiefBit, ownerBit)
    }

    operation TheThief(message : String[]) : Unit {
        Title("EXPERIMENT 5 — The thief");
        Message($"  Each letter = 5 bits, each bit = its own 5-qubit block ({Length(message) * 25} qubits total).");
        for stolen in [2, 3] {
            mutable thief = [];
            mutable owner = [];
            mutable thiefOk = 0;
            mutable ownerOk = 0;
            for letter in message {
                let bits = LetterToBits(letter);
                mutable tb = [];
                mutable ob = [];
                for b in bits {
                    let (t, o) = StoreBitAndSteal(b, stolen);
                    set tb += [t];
                    set ob += [o];
                    if t == b { set thiefOk += 1; }
                    if o == b { set ownerOk += 1; }
                }
                set thief += [BitsToLetter(tb)];
                set owner += [BitsToLetter(ob)];
            }
            let total = 5 * Length(message);
            Message("");
            Message($"  The thief steals {stolen} of the 5 qubits from EVERY block:");
            Message($"    stored  : {Join(message)}");
            Message($"    owner   : {Join(owner)}   ({ownerOk}/{total} bits right)");
            Message($"    thief   : {Join(thief)}   ({thiefOk}/{total} bits right)");
        }
        Message("");
        Message("  With 2 stolen, the thief gets pure noise and the owner loses nothing.");
        Message("  With 3 stolen, the roles flip. The message is never in two places at");
        Message("  once — the no-cloning theorem, visible in plain text.");
    }
}
