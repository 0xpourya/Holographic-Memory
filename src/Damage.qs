/// # Ways to destroy part of the memory, plus small random helpers.
namespace Hologram.Damage {
    import Std.Arrays.*;
    import Std.Math.*;
    import Std.Random.*;

    /// How a qubit gets destroyed.
    ///   0 = Wipe     : reset to |0⟩ (like formatting a disk)
    ///   1 = Scramble : hit with a random rotation (like a cosmic ray)
    ///   2 = Steal    : someone measures it in a random basis and takes it away
    function DamageName(kind : Int) : String {
        if kind == 0 { "wipe (reset to |0⟩)" }
        elif kind == 1 { "scramble (random rotation)" }
        else { "steal (measured & removed)" }
    }

    /// Destroys one qubit. Returns the measured bit for the "steal" kind
    /// (the thief's loot), otherwise `false`.
    operation DestroyQubit(q : Qubit, kind : Int) : Bool {
        if kind == 0 {
            Reset(q);
            false
        } elif kind == 1 {
            Rx(DrawRandomDouble(0.0, 2.0 * PI()), q);
            Ry(DrawRandomDouble(0.0, 2.0 * PI()), q);
            Rz(DrawRandomDouble(0.0, 2.0 * PI()), q);
            false
        } else {
            let basis = [PauliX, PauliY, PauliZ][DrawRandomInt(0, 2)];
            let bit = Measure([basis], [q]) == One;
            Reset(q);
            bit
        }
    }

    /// Destroys every qubit listed in `positions`. Returns the thief's bits.
    operation DestroyQubits(block : Qubit[], positions : Int[], kind : Int) : Bool[] {
        mutable loot = [];
        for i in positions {
            set loot += [DestroyQubit(block[i], kind)];
        }
        loot
    }

    /// k distinct random positions out of 0..n-1 (Fisher–Yates).
    operation RandomPositions(n : Int, k : Int) : Int[] {
        mutable idx = SequenceI(0, n - 1);
        for i in 0..k - 1 {
            let j = DrawRandomInt(i, n - 1);
            let tmp = idx[i];
            set idx w/= i <- idx[j];
            set idx w/= j <- tmp;
        }
        idx[0..k - 1]
    }

    /// Positions in 0..n-1 that are NOT in `taken`.
    function Complement(n : Int, taken : Int[]) : Int[] {
        mutable rest = [];
        for i in 0..n - 1 {
            if IndexOf(x -> x == i, taken) < 0 {
                set rest += [i];
            }
        }
        rest
    }

    /// A random point on the Bloch sphere (uniform), as (θ, φ).
    operation RandomBlochAngles() : (Double, Double) {
        let u = DrawRandomDouble(-1.0, 1.0);
        (ArcCos(u), DrawRandomDouble(0.0, 2.0 * PI()))
    }

    /// |ψ(θ,φ)⟩ = Rz(φ) Ry(θ) |0⟩.
    operation PrepareMessage(theta : Double, phi : Double, q : Qubit) : Unit is Adj + Ctl {
        Ry(theta, q);
        Rz(phi, q);
    }
}
