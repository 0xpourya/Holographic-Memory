/// # Unit tests (run from the VS Code Test Explorer)
namespace Hologram.Tests {
    import Std.Diagnostics.*;
    import Std.Math.*;
    import Hologram.Code.*;
    import Hologram.Damage.*;

    @Test()
    function GeneratorsCommute() : Unit {
        let g = Generators();
        for i in 0..3 {
            for j in 0..3 {
                Fact(not Anticommute(g[i], g[j]), "Generators must commute.");
            }
            Fact(not Anticommute(g[i], LogicalX()), "X̄ must commute with the stabilizer.");
            Fact(not Anticommute(g[i], LogicalZ()), "Z̄ must commute with the stabilizer.");
        }
        Fact(Anticommute(LogicalX(), LogicalZ()), "X̄ and Z̄ must anticommute.");
    }

    @Test()
    operation EncodeDecodeIsIdentity() : Unit {
        use block = Qubit[5];
        PrepareMessage(1.234, 0.567, block[0]);
        Encode(block);
        Decode(block);
        Adjoint PrepareMessage(1.234, 0.567, block[0]);
        Fact(CheckAllZero(block), "Encode then Decode must return the input.");
    }

    @Test()
    operation EncodedStateIsInCodeSpace() : Unit {
        use block = Qubit[5];
        PrepareMessage(0.9, 2.1, block[0]);
        Encode(block);
        for s in MeasureSyndrome(block) {
            Fact(not s, "Fresh codeword must have trivial syndrome.");
        }
        ResetAll(block);
    }

    /// Every one of the 10 pairs × 16 Pauli errors must be undone exactly.
    @Test()
    operation EveryTwoQubitErasureIsRepaired() : Unit {
        let ps = [PauliI, PauliX, PauliY, PauliZ];
        for i in 0..4 {
            for j in i + 1..4 {
                for a in ps {
                    for b in ps {
                        use block = Qubit[5];
                        PrepareMessage(1.1, 0.4, block[0]);
                        Encode(block);
                        mutable err = [PauliI, size = 5];
                        set err w/= i <- a;
                        set err w/= j <- b;
                        ApplyPauliString(err, block);
                        RecoverFromErasure(block, [i, j]);
                        Decode(block);
                        Adjoint PrepareMessage(1.1, 0.4, block[0]);
                        Fact(CheckAllZero(block), $"Failed on qubits {i},{j} with {a},{b}.");
                    }
                }
            }
        }
    }
}
