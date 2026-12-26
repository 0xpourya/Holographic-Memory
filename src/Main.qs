/// # Holographic Memory
/// Data that lives in no single qubit — and survives losing any two of them.
///
/// Run: open this folder in VS Code with the Microsoft "Quantum Development Kit"
/// extension and press "Run" above `Main`.
namespace Hologram {
    import Hologram.Code.*;
    import Hologram.Experiments.*;

    @EntryPoint()
    operation Main() : Unit {
        Message("");
        Message("   ╔════════════════════════════════════════════════════════════╗");
        Message("   ║   H O L O G R A P H I C   M E M O R Y                      ║");
        Message("   ║   data that lives in no single qubit — and cannot be lost  ║");
        Message("   ╚════════════════════════════════════════════════════════════╝");
        Message("");
        Message("   Code: [[5,1,3]] perfect code on a ring of 5 qubits");
        Message("   Stabilizer generators:");
        for g in Generators() {
            Message($"      {PauliString(g)}");
        }
        Message($"   Logical X̄ = {PauliString(LogicalX())}   Logical Z̄ = {PauliString(LogicalZ())}");

        // Turn the numbers up for smoother statistics (slower).
        WhereIsTheData(300);
        HowMuchCanYouDestroy(400);
        EveryKindOfDamage(400);
        ShipOfTheseus(50, 200);
        TheThief(["Q", "U", "A", "N", "T", "U", "M", " ", "D", "A", "T", "A", " ",
                  "L", "I", "V", "E", "S", " ", "N", "O", "W", "H", "E", "R", "E", "!"]);
        Message("");
    }
}
