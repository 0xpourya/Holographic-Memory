<p align="center">
  <img src="assets/banner.png" alt="Holographic Memory: a pentagon of five qubits, two of them destroyed, still holding the state psi" width="100%">
</p>

<p align="center">
  <img alt="Language: Q#" src="https://img.shields.io/badge/language-Q%23-22d3ee?style=flat-square">
  <img alt="Code: [[5,1,3]]" src="https://img.shields.io/badge/code-%5B%5B5%2C1%2C3%5D%5D%20perfect-a3e635?style=flat-square">
  <img alt="Unit tests: 4 of 4 pass" src="https://img.shields.io/badge/unit%20tests-4%2F4%20pass-a3e635?style=flat-square">
  <img alt="Simulated trials: 745,000" src="https://img.shields.io/badge/simulated%20trials-745%2C000-fb923c?style=flat-square">
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-8b949e?style=flat-square">
</p>

<p align="center">
  <b>Store a quantum state in five qubits. Destroy any two. Get it back perfectly.</b><br>
  Look at any two, and you learn nothing at all.
</p>

---

Smash a hologram and each large enough shard still shows the whole picture. This project does the same with a quantum state, in about 770 lines of Q#.

One qubit of information is spread over five physical qubits using the **[[5,1,3]] perfect code**. Afterwards the message is in no particular qubit. It exists only in the *correlations* between them, and that has consequences you can run and measure:

| | Result | Evidence |
|---|---|---|
| 🛡️ | **Any 2 of 5 qubits can be destroyed with zero loss** | 60,000 damaged memories repaired, 0 failures |
| 🙈 | **Any 1 or 2 qubits reveal nothing** | Exactly 0 bits of mutual information, for every subset |
| 🚢 | **Every qubit can be replaced 400 times over** | 1,000 destroy-and-repair rounds, fidelity still 1.000 |
| 🕵️ | **A thief with 2 qubits reads noise. With 3, he reads everything** | 50.6% of bits (a coin flip), then 100% |
| 📉 | **It beats a bare qubit at any random loss rate below 50%** | 12× less error at 10% loss |

> All of these are ideal-gate simulations. What happens when the gates themselves are noisy is measured too: see [Experiment 7](#experiment-7-noisy-gates).

**In a hurry?** Read [The idea in one minute](#the-idea-in-one-minute), then look at the figures in [Part 3](#part-3-the-experiments). **Want to understand it fully?** Read from top to bottom. No background beyond "a qubit can be in a superposition" is assumed, and there is a [glossary](#glossary).

## Contents

**[Part 1: Getting started](#part-1-getting-started)**
- [Quick start](#quick-start)
- [The idea in one minute](#the-idea-in-one-minute)
- [How this work was done](#how-this-work-was-done)

**[Part 2: How the memory works](#part-2-how-the-memory-works)**
- [The full cycle](#the-full-cycle)
- [Step 1: Encode](#step-1-encode)
- [Step 2: The rules of a healthy memory](#step-2-the-rules-of-a-healthy-memory)
- [Step 3: Damage](#step-3-damage)
- [Step 4: Diagnose](#step-4-diagnose)
- [Step 5: Repair](#step-5-repair)
- [Step 6: Decode and check](#step-6-decode-and-check)
- [Why two losses is the limit](#why-two-losses-is-the-limit)
- [What makes the code "perfect"](#what-makes-the-code-perfect)
- [Gate cost](#gate-cost)

**[Part 3: The experiments](#part-3-the-experiments)**
- [How to read the results](#how-to-read-the-results)
- [Experiment 1: Where is the data?](#experiment-1-where-is-the-data)
- [Experiment 2: How much can you destroy?](#experiment-2-how-much-can-you-destroy)
- [Experiment 3: Does the kind of damage matter?](#experiment-3-does-the-kind-of-damage-matter)
- [Experiment 4: The Ship of Theseus](#experiment-4-the-ship-of-theseus)
- [Experiment 5: The thief](#experiment-5-the-thief)
- [Experiment 6: Random loss](#experiment-6-random-loss)
- [Experiment 7: Noisy gates](#experiment-7-noisy-gates)
- [What the seven experiments say together](#what-the-seven-experiments-say-together)

**[Part 4: Can you trust these numbers?](#part-4-can-you-trust-these-numbers)**
- [Unit tests](#unit-tests)
- [Benchmark design](#benchmark-design)
- [Checks against theory](#checks-against-theory)
- [A bug we caught: correlated random seeds](#a-bug-we-caught-correlated-random-seeds)
- [Reproduce every number](#reproduce-every-number)

**[Part 5: Reference](#part-5-reference)**
- [Project layout](#project-layout) · [Source code guide](#source-code-guide) · [Use it in your own code](#use-it-in-your-own-code)
- [Limitations](#limitations) · [Where to go next](#where-to-go-next) · [FAQ](#faq) · [Glossary](#glossary)
- [Full program output](#full-program-output) · [References](#references) · [License](#license)

---

# Part 1: Getting started

## Quick start

**In VS Code**

1. Install the Microsoft **Quantum Development Kit (QDK)** extension.
2. Open this folder, then open `src/Main.qs`.
3. Click **Run** above `Main()`. For the unit tests, use the Test Explorer.

**In a terminal** (Python 3.10 or newer)

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r benchmarks/requirements.txt
python benchmarks/run_main.py
```

This runs the unit tests and then the five built-in experiments. It takes about 13 seconds on an Intel Core Ultra 9 275HX. No quantum hardware is needed. You can see everything it prints in [Full program output](#full-program-output).

## The idea in one minute

The obvious way to protect data is to copy it. Quantum mechanics forbids copying an unknown state. The closest substitute is the GHZ state `a|00000⟩ + b|11111⟩`, and it is fragile: lose or measure *one* qubit and the quantum part of the message is gone.

The perfect code hides the message instead of repeating it.

| | Naive copies (GHZ) | Holographic [[5,1,3]] |
|---|:---:|:---:|
| Physical qubits | 5 | 5 |
| Losses survived with a perfect quantum state | **0** | **2** |
| What one stolen qubit reveals | The whole classical bit | Nothing |
| What two stolen qubits reveal | The whole classical bit | Nothing |
| Qubits needed to rebuild a quantum message | All 5 | Any 3 |

Two properties do all the work:

1. **Any 1 or 2 qubits look perfectly random**, whatever you stored.
2. **Any 3 qubits are enough to rebuild the message exactly.**

Together they make the memory a **((3,5)) quantum secret-sharing scheme**: five shares, of which any three open the secret and any two are useless.

### Why "holographic"?

The five-qubit code gives the *perfect tensor* used to build the **HaPPY code** (Pastawski, Yoshida, Harlow and Preskill, 2015). That is a toy model of an idea from quantum gravity: that everything inside a region of space can be described by information on its boundary. In that model the inside is protected against losing parts of the boundary, exactly as the message here is protected against losing qubits. This project implements one tile of that network.

## How this work was done

```mermaid
flowchart TD
    A["Q# source<br/>src/"] --> B["Unit tests<br/>4 tests, 160 exact repairs"]
    B --> C["Demo run<br/>5 experiments, 12 s"]
    C --> D["Large sweeps<br/>1,380 jobs, 745,000 trials"]
    A --> E["Independent NumPy model<br/>exact, no sampling"]
    D --> F{"Agrees with<br/>theory?"}
    E --> F
    F -- "no: seed bug found" --> G["Fix the benchmark"]
    G --> D
    F -- yes --> H["results/ and assets/"]
    H --> I["This README"]
```

| Stage | What was done | Output |
|---|---|---|
| 1. Verify | Ran all unit tests, including every possible two-qubit Pauli error | 4 of 4 pass |
| 2. Demonstrate | Ran `Main()` with a fixed seed | `results/main_output.txt` |
| 3. Measure | Repeated the experiments with far more trials, and added random loss and gate noise | `results/benchmark.json` |
| 4. Cross-check | Rebuilt the code in NumPy without Q#, and compared all noise-free fidelities with exact formulas | [Part 4](#part-4-can-you-trust-these-numbers) |
| 5. Draw | Generated every figure from the saved data | `assets/` |

Experiments 1 to 5 are part of the Q# program. Experiments 6 and 7 are extra sweeps in `benchmarks/benchmark.py`, built from the same Q# operations.

---

# Part 2: How the memory works

## The full cycle

```mermaid
flowchart LR
    M["Message<br/>1 qubit"] --> E["Encode<br/>14 gates"]
    E --> B["5 entangled<br/>qubits"]
    B --> D["Damage<br/>any 2 qubits"]
    D --> S["Measure<br/>4 stabilizers"]
    S --> C["Find the matching<br/>Pauli error"]
    C --> F["Undo it"]
    F --> R["Decode"]
    R --> O["Message<br/>intact"]
    F -. "next round" .-> D
```

## Step 1: Encode

The five qubits sit on a ring, and each one is entangled with its two neighbours:

```text
            0
          ╱   ╲
        4       1
         ╲     ╱
          3 ── 2
```

Put the message `a|0⟩ + b|1⟩` in qubit 0, leave the other four in `|0⟩`, and apply three layers of gates:

| Layer | Gates | State afterwards |
|---|---|---|
| Fan out | 4 × CNOT from qubit 0 | `a\|00000⟩ + b\|11111⟩` |
| Change basis | 5 × H | `a\|+++++⟩ + b\|−−−−−⟩` |
| Entangle the ring | 5 × CZ between neighbours | `a\|G⟩ + b Z⊗⁵\|G⟩` |

`|G⟩` is the ring **graph state**. The two logical states are

$$|\bar 0\rangle = |G\rangle \qquad\qquad |\bar 1\rangle = Z^{\otimes 5}\,|G\rangle$$

After the first layer the state is exactly the naive GHZ scheme. The other two layers, just ten more gates, turn a fragile state into a robust one. In both schemes the message starts from the same point.

The circuit as drawn by the QDK from the `Encode` operation:

```text
q_0    ── ● ──── ● ──── ● ──── ● ──── H ──── ● ───────────────────────── Z ──
q_1    ── X ─────┼──────┼──────┼───── H ──── Z ──── ● ───────────────────┼───
q_2    ───────── X ─────┼──────┼───── H ─────────── Z ──── ● ────────────┼───
q_3    ──────────────── X ─────┼───── H ────────────────── Z ──── ● ─────┼───
q_4    ─────────────────────── X ──── H ───────────────────────── Z ──── ● ──
```

## Step 2: The rules of a healthy memory

A healthy memory obeys four rules. Each rule is a **stabilizer**: a joint measurement on four qubits whose answer is always +1, *whatever message is stored*. That is what makes it possible to check for damage without reading the data.

**Where they come from.** A ring graph state has five natural symmetries, one per qubit, each with `X` on that qubit and `Z` on its neighbours:

| | K₀ | K₁ | K₂ | K₃ | K₄ |
|---|:---:|:---:|:---:|:---:|:---:|
| Operator | `XZIIZ` | `ZXZII` | `IZXZI` | `IIZXZ` | `ZIIZX` |

Each `K` gives +1 on `|0̄⟩` but −1 on `|1̄⟩`, so a single `K` would reveal the message. The product of two of them gives +1 on both. The code uses products of neighbours:

| Stabilizer | Product | Operator |
|:---:|:---:|:---:|
| S₀ | K₀ · K₁ | `YYZIZ` |
| S₁ | K₁ · K₂ | `ZYYZI` |
| S₂ | K₂ · K₃ | `IZYYZ` |
| S₃ | K₃ · K₄ | `ZIZYY` |

**The message has its own operators.** They commute with all four rules, so reading or changing the message is invisible to the checks:

| Logical operator | Representative | Effect |
|:---:|:---:|---|
| X̄ | `ZZZZZ` | Flips the stored bit |
| Z̄ | `XZIIZ` (this is K₀) | Reads the stored bit |
| Ȳ | `YIZZI` | Reads the remaining quantum component |

<details>
<summary><b>All 16 stabilizers and all 48 logical operators</b></summary>

<br>

Multiplying the four generators in every combination gives 16 stabilizers. Apart from the identity, every one touches exactly four qubits:

| | | | |
|:---:|:---:|:---:|:---:|
| `IIIII` | `IXZZX` | `IYXXY` | `IZYYZ` |
| `XIXZZ` | `XXYIY` | `XYIYX` | `XZZXI` |
| `YIYXX` | `YXXYI` | `YYZIZ` | `YZIZY` |
| `ZIZYY` | `ZXIXZ` | `ZYYZI` | `ZZXIX` |

Multiplying a logical operator by a stabilizer gives another operator with the same effect on the message. So each logical operator has 16 versions, ten touching three qubits and six touching all five:

| Operator | On 3 qubits | On 5 qubits |
|:---:|---|---|
| X̄ | `XXIZI` `IXXIZ` `YZYII` `ZIXXI` `IYZYI` `YIIYZ` `IZIXX` `IIYZY` `ZYIIY` `XIZIX` | `ZZZZZ` `XYYXZ` `YXZXY` `ZXYYX` `XZXYY` `YYXZX` |
| Z̄ | `XZIIZ` `ZXZII` `IZXZI` `XIYYI` `YYIXI` `IIZXZ` `IXIYY` `YIXIY` `IYYIX` `ZIIZX` | `YXYZZ` `ZYXYZ` `YZZYX` `XXXXX` `ZZYXY` `XYZZY` |
| Ȳ | `YIZZI` `IYIZZ` `XYXII` `ZIYIZ` `IXYXI` `ZZIYI` `XIIXY` `IIXYX` `YXIIX` `IZZIY` | `YZXXZ` `XXZYZ` `ZYZXX` `YYYYY` `XZYZX` `ZXXZY` |

(Signs are dropped.) The smallest logical operator touches three qubits. That number is the **distance** of the code, the 3 in [[5,1,3]].

There are 10 ways to choose three qubits out of five, and each logical operator has exactly one version on every choice. This is why *any* three qubits are enough.

</details>

## Step 3: Damage

`Damage.qs` implements three ways to lose a qubit:

| Kind | What happens | Real-world picture |
|---|---|---|
| **Wipe** | Reset to `\|0⟩` | Formatting a disk |
| **Scramble** | Three random rotations, about the x, y and z axes | A cosmic ray |
| **Steal** | Measured in a random basis (x, y or z), then reset | Someone takes it and leaves a blank |

The attacker chooses which qubits to hit. The memory is told *where* the damage is, but not *what* it was. This is called an **erasure**.

## Step 4: Diagnose

Damage breaks some of the four rules. Measuring them gives four bits, the **syndrome**: `0` for a rule that holds and `1` for a rule that is broken.

Each rule is measured through a fresh helper qubit (ancilla, `q_5` below). It collects the answer to one joint question and never touches the message. This is the circuit for `YYZIZ`:

```text
q_0    ───────── Y ──────────────────────────────────────────────
q_1    ──────────┼───── Y ───────────────────────────────────────
q_2    ──────────┼──────┼───── Z ────────────────────────────────
q_3    ──────────┼──────┼──────┼─────────────────────────────────
q_4    ──────────┼──────┼──────┼───── Z ─────────────────────────
q_5    ── H ──── ● ──── ● ──── ● ──── ● ──── H ──── M ──── |0〉 ──
```

**The measurement also does something remarkable.** Damage can be any continuous rotation, so there are infinitely many possibilities. But any operation on a qubit is a mixture of just four: `I`, `X`, `Y` and `Z`. Measuring the rules forces the memory to pick one of them. An infinite family of possible errors collapses into a short list, and the syndrome tells you which entry you got.

## Step 5: Repair

The decoder knows the lost positions and the syndrome. It tries every Pauli error on those positions until one explains the syndrome, then applies the same Pauli again. Paulis are their own inverse, so this cancels the error.

**A worked example.** Qubits 1 and 3 are lost, and the damage collapses to `IYIXI` (a `Y` on qubit 1 and an `X` on qubit 3).

| Step | Value |
|---|---|
| Known lost positions | `{1, 3}` |
| Candidates to try | 4² = 16 |
| Measured syndrome | `0101` |
| Only candidate that matches | `IYIXI` |
| Apply it again | `IYIXI · IYIXI = IIIII`, repaired |

This is the complete lookup table for that pair. Every syndrome appears exactly once:

| Qubit 1 ↓ / Qubit 3 → | I | X | Y | Z |
|:---:|:---:|:---:|:---:|:---:|
| **I** | `0000` | `0111` | `0100` | `0011` |
| **X** | `1110` | `1001` | `1010` | `1101` |
| **Y** | `0010` | **`0101`** | `0110` | `0001` |
| **Z** | `1100` | `1011` | `1000` | `1111` |

**Knowing the location matters.** A single `Y` on qubit 0 also gives `0101`. The syndrome alone cannot tell these two errors apart. The knowledge that qubits 1 and 3 were hit settles it.

## Step 6: Decode and check

`Decode` runs the encoder backwards and brings the message back into qubit 0.

To test the result, each trial prepares a known random state `|ψ⟩ = U|0⟩`, stores it, damages it, repairs it, and finally applies `U†`. If the state survived, the qubit is back in `|0⟩` and the measurement gives 0 every time. The fraction of trials that pass is the **fidelity**.

## Why two losses is the limit

Four syndrome bits can take 2⁴ = 16 values. Compare this with the number of possible errors:

| Qubits lost | Possible errors | Syndromes | Errors per syndrome | Outcome |
|:---:|:---:|:---:|:---:|---|
| 1 | 4 | 16 | 1 | Exact repair |
| 2 | 16 | 16 | **1** | Exact repair, with no room to spare |
| 3 | 64 | 16 | **4** | A guess |

The figure shows all 160 combinations of a lost pair and an error. Each row contains all 16 syndromes exactly once, for every one of the 10 pairs:

![Grid of the syndromes for all ten lost pairs and all sixteen Pauli errors. No value repeats within a row.](assets/syndromes.png)

**Three losses do not just make repair harder. They erase everything.** With three lost qubits, each syndrome fits four different errors. Those four differ from each other by exactly the logical operators Ī, X̄, Ȳ and Z̄. So the decoder has a 1 in 4 chance of the right repair, and otherwise it applies a random logical flip. A wrong flip still passes the test one time in three on average, which gives

$$F = \tfrac14\cdot 1 + \tfrac34\cdot\tfrac13 = \tfrac12$$

That is what a completely random qubit scores, and it is what the simulation measures.

## What makes the code "perfect"

Suppose one qubit is hit and you do *not* know which. There are 5 × 3 = 15 possible errors, plus "no error": 16 cases for 16 syndromes. The code uses every one:

| Error | Qubit 0 | Qubit 1 | Qubit 2 | Qubit 3 | Qubit 4 |
|:---:|:---:|:---:|:---:|:---:|:---:|
| **X** | `1101` | `1110` | `1111` | `0111` | `1011` |
| **Y** | `0101` | `0010` | `1001` | `0100` | `1010` |
| **Z** | `1000` | `1100` | `0110` | `0011` | `0001` |

All 15 are different, and none is `0000`. Nothing is wasted, and that is the technical meaning of *perfect*. Five is also the smallest number of qubits that can correct an unknown single-qubit error.

> The decoder in this project uses known positions only. Correcting an *unknown* error needs the table above as a lookup, which is on the [roadmap](#where-to-go-next).

## Gate cost

| Circuit | Two-qubit gates | One-qubit gates | Measurements | Qubits |
|---|:---:|:---:|:---:|:---:|
| Encode or decode | 9 | 5 | 0 | 5 |
| One stabilizer check | 4 | 2 | 1 | 5 + 1 ancilla |
| Full syndrome (4 checks) | 16 | 8 | 4 | 5 + 1 ancilla |

Every gate here is a Clifford gate, so none of these circuits needs expensive T gates.

---

# Part 3: The experiments

## How to read the results

- **Fidelity** is the average over random messages drawn uniformly from the Bloch sphere (all possible qubit states).
- **Error ranges** in brackets are 95% Wilson confidence intervals.
- **Baseline:** "naive copies" is the five-qubit GHZ state. When qubits are lost, the message is read from the surviving copies.

| Fidelity | Meaning |
|:---:|---|
| **1.000** | The quantum state came back perfectly |
| **0.667** | Only classical information survived. This is the best any classical record can do |
| **0.500** | Nothing survived. Same as a random qubit |

---

## Experiment 1: Where is the data?

**Question.** If someone looks at one or two qubits of the memory, what can they learn?

**Method**

1. Store four different messages: `|0⟩`, `|1⟩`, `|+⟩` and `|+i⟩`.
2. For each message, measure every Pauli observable on one qubit (15 of them) and on two qubits (90).
3. For each observable, compute the *leak*: half the gap between its largest and smallest average across the four messages. 1 means it reads the message perfectly and 0 means it is blind.

**Data.** 4,000 shots for each message and observable, 3.36 million measurements in total.

![Heatmaps of the leak for every one- and two-qubit observable. The holographic memory is dark everywhere. The naive copies light up at Z on every qubit.](assets/leak_heatmap.png)

*Diagonal cells are single-qubit observables. The others are pairs. Black cells near the diagonal would need two observables on the same qubit, so they are not measured.*

| Scheme | Best 1-qubit leak | Best 2-qubit leak | Verdict |
|---|:---:|:---:|---|
| Holographic | 0.035 | 0.030 | Blind: only shot noise |
| Naive copies | **1.000** | 0.040 | Any single `Z` reads the bit |

**What it means**

- **The small numbers are noise.** Even an observable with no information shows a small leak, because four averages of 4,000 shots never agree exactly. Pure noise predicts about 0.016, and the holographic average is 0.015.
- **The naive copies fail at once.** `Z` on any of the five qubits reads the stored bit. A thief needs only one.
- **`ZZ` on two copies shows no leak**, which may look odd. It only asks "are these two equal?", and copies always are. The thief simply looks at one of them.

### So where is the message?

Sampling can never prove that a leak is *exactly* zero. Linear algebra can. The next figure is computed from the state itself, without shots:

![Left: mutual information is 0 bits for up to 2 qubits and 2 bits for 3 or more. Right: only weight-3 and weight-5 observables see the message.](assets/where_it_lives.png)

| Qubits you hold | 0 | 1 | 2 | 3 | 4 | 5 |
|---|:---:|:---:|:---:|:---:|:---:|:---:|
| Information about the message (bits) | 0 | 0 | **0** | **2** | 2 | 2 |
| Subsets of this size, all identical | 1 | 5 | 10 | 10 | 5 | 1 |

| Qubits the observable touches | 0 | 1 | 2 | 3 | 4 | 5 | Total |
|---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| Pauli observables | 1 | 15 | 90 | 270 | 405 | 243 | 1,024 |
| Of these, able to see the message | 0 | 0 | 0 | **30** | 0 | **18** | **48** |

- **Information appears all at once.** Two bits is the maximum for one qubit. The jump from nothing to everything happens at the third qubit, with no step between.
- **Only 48 of 1,024 observables see the message**, and each of those reads its part of it with certainty. They are the 48 logical operators listed in [Step 2](#step-2-the-rules-of-a-healthy-memory).
- **Not one observable on four qubits works**, although 30 on three qubits do. More access does not help unless you ask exactly the right question.

The demo confirms this by measuring the logical operators directly:

| Observable | Message | Measured average |
|:---:|:---:|:---:|
| `XZIIZ` | `\|0⟩` | +1.000 |
| `XZIIZ` | `\|1⟩` | −1.000 |
| `ZZZZZ` | `\|+⟩` | +1.000 |
| `YIZZI` | `\|+i⟩` | −1.000 |

The last value is −1 because the code drops overall signs when it multiplies Pauli strings. It still identifies the message with certainty.

---

## Experiment 2: How much can you destroy?

**Question.** How many qubits can be lost before the message is damaged?

**Method**

1. Pick a random quantum state and store it.
2. Wipe `k` randomly chosen qubits, for `k` from 0 to 5.
3. Repair, decode, and test the result.
4. Do the same with naive copies.

**Data.** 10,000 trials per cell.

![Bar chart of fidelity against qubits destroyed. The holographic memory stays at 1.000 through 2 losses and falls to 0.5 at 3. Naive copies fall to 0.67 after the first loss.](assets/cliff.png)

| Qubits destroyed | Holographic | Theory | Naive copies | Theory |
|:---:|:---:|:---:|:---:|:---:|
| 0 | **1.0000** | 1 | 1.0000 | 1 |
| 1 | **1.0000** | 1 | 0.6722 | ⅔ |
| 2 | **1.0000** | 1 | 0.6716 | ⅔ |
| 3 | 0.4975 | ½ | 0.6611 | ⅔ |
| 4 | 0.5042 | ½ | 0.6660 | ⅔ |
| 5 | 0.5099 | ½ | 0.5038 | ½ |

**What it means**

- **There is no gradual decay, only a cliff.** Through two losses, not one trial out of 30,000 failed. At three, everything is gone.
- **Naive copies lose the quantum part at the first loss.** After that, more losses change nothing until the last copy goes.
- **From three losses on, the holographic memory does worse than the copies.** That is the price of its secrecy. If two qubits reveal nothing to a thief, they reveal nothing to you either.

<details>
<summary><b>Why exactly ⅔ for the copies?</b></summary>

<br>

Losing one qubit of `a|00000⟩ + b|11111⟩` destroys the phase between the two halves. What remains is a classical mixture: `|0⟩` with probability |a|² and `|1⟩` with probability |b|². For a message at angle θ on the Bloch sphere the fidelity is

$$F(\theta) = \cos^4\tfrac{\theta}{2} + \sin^4\tfrac{\theta}{2} = 1 - \tfrac12\sin^2\theta$$

The average of sin²θ over the sphere is ⅔, so the average fidelity is 1 − ⅓ = ⅔. Messages at the poles (`|0⟩`, `|1⟩`) survive fully. Messages on the equator (`|+⟩`, `|+i⟩`) are reduced to a coin flip.

</details>

---

## Experiment 3: Does the kind of damage matter?

**Question.** Is the repair tuned to one kind of damage, or does it handle anything?

**Method.** Repeat Experiment 2 with all three kinds of damage. The decoder is never told which kind was used.

**Data.** 10,000 trials per cell, 360,000 in total.

![Heatmap of fidelity for each damage type and number of losses. The holographic memory is 1.000 for up to two losses with every damage type.](assets/damage_matrix.png)

| Scheme | Damage | 0 lost | 1 lost | 2 lost | 3 lost | 4 lost | 5 lost |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| **Holographic** | Wipe | 1.0000 | **1.0000** | **1.0000** | 0.4975 | 0.5042 | 0.5099 |
| | Scramble | 1.0000 | **1.0000** | **1.0000** | 0.5003 | 0.5041 | 0.5021 |
| | Steal | 1.0000 | **1.0000** | **1.0000** | 0.4933 | 0.4957 | 0.5031 |
| **Naive copies** | Wipe | 1.0000 | 0.6722 | 0.6716 | 0.6611 | 0.6660 | 0.5038 |
| | Scramble | 1.0000 | 0.6646 | 0.6675 | 0.6656 | 0.6741 | 0.5075 |
| | Steal | 1.0000 | 0.6653 | 0.6746 | 0.6792 | 0.6606 | 0.4988 |

**What it means**

- **Only the number of lost qubits counts.** The rows within each scheme agree within statistical error.
- **Zero failures in 60,000 trials with one or two losses.** With that many trials, a true failure rate above about 0.006% would very likely have shown up. The unit tests go further and [prove it is zero](#unit-tests).
- **The reason is [Step 4](#step-4-diagnose):** measuring the rules turns any damage into one of a few Pauli errors, and those can be undone exactly.

---

## Experiment 4: The Ship of Theseus

**Question.** If every part of a ship is replaced, is it still the same ship? And does the memory wear out if it is repaired again and again?

**Method**

1. Store a random quantum state.
2. Each round, destroy two random qubits, with a random kind of damage, and repair them.
3. After `R` rounds, decode and test. On average each qubit has then been replaced 0.4 × R times.
4. For naive copies, "repair" means copying again from a surviving qubit.

**Data.** 1,000 trials per point.

![Fidelity against number of rounds on a log scale. The holographic memory is flat at 1.0 up to 1000 rounds. Naive copies sit near two thirds.](assets/theseus.png)

| Rounds | Replacements per qubit | Holographic | Naive copies | 95% range (copies) |
|---:|---:|:---:|:---:|:---:|
| 1 | 0.4 | **1.000** | 0.678 | [0.648, 0.706] |
| 2 | 0.8 | **1.000** | 0.655 | [0.625, 0.684] |
| 5 | 2 | **1.000** | 0.673 | [0.643, 0.701] |
| 10 | 4 | **1.000** | 0.669 | [0.639, 0.697] |
| 20 | 8 | **1.000** | 0.671 | [0.641, 0.699] |
| 50 | 20 | **1.000** | 0.675 | [0.645, 0.703] |
| 100 | 40 | **1.000** | 0.667 | [0.637, 0.696] |
| 200 | 80 | **1.000** | 0.664 | [0.634, 0.693] |
| 500 | 200 | **1.000** | 0.650 | [0.620, 0.679] |
| 1,000 | 400 | **1.000** | 0.681 | [0.651, 0.709] |

**What it means**

- **1.89 million repairs without a single failure.** Each repair is exact, so nothing accumulates.
- **The copies lose their quantum part in round one**, then stay at ⅔. Copying again preserves the classical bit but cannot bring back the lost phase.
- **The answer to the riddle:** the message is not made of its parts. It is a pattern, and the pattern survives as long as three of the five qubits hold it at every moment.

This holds for perfect gates. [Experiment 7](#experiment-7-noisy-gates) shows what noisy ones do.

---

## Experiment 5: The thief

**Question.** What does a thief learn from stolen qubits, and what is left for the owner?

**Method**

1. Turn each character of a message into 5 bits, using a 32-symbol alphabet.
2. Store each bit in its own five-qubit block.
3. The thief takes the same number of random qubits from *every* block.
4. Whoever holds three or more qubits runs the repair and decodes. The other side measures its qubits in random bases and combines the results.

**The demo.** 27 characters, 135 blocks, 675 qubits. This is real program output:

```text
The thief steals 2 of the 5 qubits from EVERY block:
  stored  : QUANTUM DATA LIVES NOWHERE!
  owner   : QUANTUM DATA LIVES NOWHERE!   (135/135 bits right)
  thief   : BN?FQI-ZXNMQVSNRG.O -TA-.HP   (70/135 bits right)

The thief steals 3 of the 5 qubits from EVERY block:
  stored  : QUANTUM DATA LIVES NOWHERE!
  owner   : J,-TVEJSFWTIFJORW,RC L.QCF.   (70/135 bits right)
  thief   : QUANTUM DATA LIVES NOWHERE!   (135/135 bits right)
```

**Data.** 20,000 random bits per row.

![Bits read correctly by owner and thief against qubits stolen. The owner has 100% through 2, the thief has 100% from 3, and the other is always at 50%.](assets/thief.png)

| Stolen per block | Owner reads | 95% range | Thief reads | 95% range |
|:---:|:---:|:---:|:---:|:---:|
| 0 | **100%** | | 49.88% | [49.2, 50.6] |
| 1 | **100%** | | 49.98% | [49.3, 50.7] |
| 2 | **100%** | | 50.57% | [49.9, 51.3] |
| 3 | 50.61% | [49.9, 51.3] | **100%** | |
| 4 | 50.13% | [49.4, 50.8] | **100%** | |
| 5 | 50.24% | [49.6, 50.9] | **100%** | |

**What it means**

- **70 of 135 right is a coin flip.** Guessing gives 67.5 on average.
- **A cleverer thief would do no better.** His strategy here is simple, but [Experiment 1](#experiment-1-where-is-the-data) shows that two qubits carry exactly 0 bits, so *no* measurement can help.
- **One more qubit swaps the two roles completely.** There is never a moment when both can read the message.
- **For a code that also protects quantum states, this is forced by the no-cloning theorem.** If two separate parties could each rebuild the state, it would have been copied.

---

## Experiment 6: Random loss

**Question.** Real losses do not come in neat pairs. What if each qubit is lost independently, with probability `p`?

**Method.** Encode a random state, lose each of the five qubits with probability `p`, then repair and test. Compare with keeping the message in one bare qubit that is lost with the same probability.

**Data.** 10,000 trials per row for the simulated column. The other columns are exact formulas.

![Fidelity against loss probability. The five-qubit memory beats a bare qubit below 50% loss, and concatenated versions approach a step at 50%.](assets/loss.png)

| Loss per qubit | Bare qubit (theory) | This memory (theory) | This memory (simulated) | 95% range |
|:---:|:---:|:---:|:---:|:---:|
| 0% | 1.0000 | 1.0000 | **1.0000** | [1.000, 1.000] |
| 10% | 0.9500 | 0.9957 | **0.9959** | [0.994, 0.997] |
| 20% | 0.9000 | 0.9710 | **0.9720** | [0.969, 0.975] |
| 30% | 0.8500 | 0.9185 | **0.9162** | [0.911, 0.921] |
| 40% | 0.8000 | 0.8413 | **0.8383** | [0.831, 0.845] |
| 50% | 0.7500 | 0.7500 | 0.7494 | [0.741, 0.758] |
| 60% | 0.7000 | 0.6587 | 0.6590 | [0.650, 0.668] |
| 70% | 0.6500 | 0.5815 | 0.5846 | [0.575, 0.594] |
| 80% | 0.6000 | 0.5290 | 0.5359 | [0.526, 0.546] |
| 90% | 0.5500 | 0.5043 | 0.5041 | [0.494, 0.514] |
| 100% | 0.5000 | 0.5000 | 0.4918 | [0.482, 0.502] |

**What it means**

- **Below 50% loss the memory always wins.** At 10% loss the error falls from 5% to 0.41%, about 12 times less.
- **Above 50% it is worse than a bare qubit.** You then usually lose three or more, and the cliff works against you.
- **50% is a hard limit for any code.** Above it, whoever collects the lost qubits would usually hold more than you do. If you could still recover the state, so could they, and it would be cloned.

**The formula.** The memory fails only when three or more qubits are lost, and failure means fidelity ½:

$$p_\text{fail} = \sum_{k=3}^{5}\binom{5}{k}p^k(1-p)^{5-k} \qquad\qquad F = 1 - \tfrac12\,p_\text{fail}$$

### Nesting the code inside itself

Encode each of the five qubits in five more, and the failure rate of one level becomes the loss rate of the next. The curve sharpens towards a perfect step at 50%:

| Loss per qubit | 1 qubit | 5 qubits | 25 qubits | 125 qubits |
|:---:|:---:|:---:|:---:|:---:|
| 20% | 0.9000 | 0.9710 | 0.9991 | 1.0000 |
| 30% | 0.8500 | 0.9185 | 0.9833 | 0.9998 |
| 40% | 0.8000 | 0.8413 | 0.9065 | 0.9758 |
| 50% | 0.7500 | 0.7500 | 0.7500 | 0.7500 |
| 60% | 0.7000 | 0.6587 | 0.5935 | 0.5242 |

This table is theory only. Nesting is not implemented yet.

---

## Experiment 7: Noisy gates

**Question.** Everything so far assumed perfect gates. What happens when the repair circuit itself makes mistakes?

**Method.** Use the QDK simulator's depolarizing noise, which adds a random Pauli error to operations with probability `p`. It acts throughout the trial: preparation, encoding, syndrome checks, repair, decoding and readout. Three scenarios are compared:

| Scenario | Losses | Syndrome checks |
|---|:---:|:---:|
| Store and read | None | 1 round |
| Lose 2, repair, read | 2 qubits, once | 1 round |
| 10 rounds of repair | 2 qubits, ten times | 11 rounds (one is the final readout) |

**Data.** 5,000 trials per cell.

![Fidelity against error per operation for one store and read, one repair, and ten repairs. Fidelity falls as the noise rises.](assets/noise.png)

| Error per operation | Store and read | Lose 2, repair, read | 10 rounds of repair |
|:---:|:---:|:---:|:---:|
| 0.01% | 0.9958 | 0.9948 | 0.9812 |
| 0.03% | 0.9892 | 0.9874 | 0.9396 |
| 0.1% | 0.9670 | 0.9564 | 0.8284 |
| 0.2% | 0.9364 | 0.9210 | 0.7128 |
| 0.5% | 0.8420 | 0.8180 | 0.5552 |
| 1% | 0.7408 | 0.7112 | 0.5066 |
| 2% | 0.6162 | 0.5722 | 0.4998 |
| 5% | 0.5214 | 0.5090 | 0.5044 |
| 10% | 0.5070 | 0.4994 | 0.4882 |

**What it means**

- **Losing two qubits is not the problem. The gates are.** At 0.1% error, storing and reading costs 3.3 points of fidelity. Losing two qubits adds only about 1 more.
- **Errors now accumulate.** At 0.1%, each extra repair round costs roughly 1.4 points, and ten rounds cost 17 in total. The flat line of Experiment 4 is gone.
- **At low noise the damage is proportional to `p`.** Halving the gate error halves the loss, but the code gives no extra protection. A fault-tolerant design would make the damage shrink like `p²`.

**Why it happens**

1. Each check uses one bare ancilla coupled to four data qubits. One fault on the ancilla can spread to several of them.
2. Each check is measured once and trusted. A wrong bit leads to a wrong repair.
3. The decoder only looks at the qubits reported as lost. A gate error on any other qubit goes uncorrected or is misread.

The memory is immune to *losing* qubits, but it is **not fault tolerant**. Fixing that is the most interesting next step.

---

## What the seven experiments say together

| # | Experiment | Naive copies | Holographic memory |
|:---:|---|---|---|
| 1 | Looking at 1 or 2 qubits | Reads the bit | Reads nothing |
| 2 | Losing 2 qubits | Quantum state lost | Perfect |
| 3 | Any kind of damage | Quantum state lost | Perfect for up to 2 losses |
| 4 | 1,000 rounds of repair | 0.681 | 1.000 |
| 5 | Theft of 2 qubits per block | *(not run)* | Thief learns nothing |
| 6 | 10% random loss | *(not run)* | 12× less error than a bare qubit |
| 7 | Noisy gates | *(not run)* | Degrades: not fault tolerant |

Experiments 1, 2 and 5 are the same fact seen from three sides. **Hiding the message from two qubits and surviving the loss of two qubits are one and the same property.** If two qubits hold no information, then losing them loses no information, and the other three must hold it all.

---

# Part 4: Can you trust these numbers?

## Unit tests

| Test | What it checks | Result | Time |
|---|---|:---:|---:|
| `GeneratorsCommute` | The stabilizers and logical operators form a valid code | ✅ | 0.5 ms |
| `EncodeDecodeIsIdentity` | Decoding exactly inverts encoding | ✅ | 0.2 ms |
| `EncodedStateIsInCodeSpace` | A fresh memory shows no damage | ✅ | 0.3 ms |
| `EveryTwoQubitErasureIsRepaired` | All 160 cases (10 pairs × 16 Pauli errors) are repaired exactly | ✅ | 164.8 ms |

The last test matters most. Any damage to two qubits is a combination of those 16 Paulis, so passing it covers *every* possible two-qubit loss, not just the sampled ones. It inspects the simulator's full state rather than sampling, so it leaves no statistical doubt.

## Benchmark design

| Sweep | Settings | Trials per setting | Total |
|---|---|---:|---:|
| Fidelity (Experiments 2, 3) | 2 schemes × 3 damage kinds × 6 loss counts | 10,000 | 360,000 |
| Theseus (Experiment 4) | 2 schemes × 10 round counts | 1,000 | 20,000 |
| Thief (Experiment 5) | 6 theft sizes | 20,000 | 120,000 |
| Random loss (Experiment 6) | 11 loss rates | 10,000 | 110,000 |
| Noisy gates (Experiment 7) | 3 scenarios × 9 error rates | 5,000 | 135,000 |
| **Total trials** | | | **745,000** |
| Leak scan (Experiment 1) | 2 schemes × 105 observables × 4 messages | 4,000 shots | 3,360,000 shots |

The work is split into 1,380 independent jobs over 22 processes. Confidence intervals use the Wilson method, which stays meaningful when every trial succeeds.

## Checks against theory

- **Exact formulas.** All 67 noise-free fidelities (36 from the fidelity sweep, 20 from Theseus, 11 from random loss) were compared with their exact values. The largest deviation is 2.7 standard errors, which is normal for that many comparisons.
- **Every case predicted to be perfect was perfect.** Wherever theory says fidelity 1, not one trial failed.
- **No shared code.** The information content and observable counts in Experiment 1 come from a separate NumPy model that uses none of the Q# code.

## A bug we caught: correlated random seeds

The first full benchmark contained one strange number. Naive copies with two scrambled qubits scored **0.502**, while theory and every neighbouring cell said **0.667**. With 10,000 trials that cannot be chance.

The physics code was fine. The benchmark had given the QDK's two random generators, one for classical choices and one for measurement outcomes, the *same* seed. The random messages and the "random" measurement results were then no longer independent.

| Seeding | Measured fidelity (theory: 0.667) |
|---|:---:|
| Same seed for both generators | 0.505 |
| Different seeds | 0.670 |
| No seed | 0.660 |

All results were discarded and measured again. The noisy runs needed their own fix, because `run(seed=...)` showed the same problem, so they are now left unseeded.

> **If you seed your own runs,** give `set_quantum_seed` and `set_classical_seed` *different* values.

## Reproduce every number

```bash
python benchmarks/run_main.py --seed 2026   # the demo log
python benchmarks/benchmark.py              # results/benchmark.json
python benchmarks/plots.py                  # assets/*.png
```

| | |
|---|---|
| Machine | Intel Core Ultra 9 275HX, 22 worker processes, no GPU |
| Software | QDK 1.35.0, Python 3.13.14 |
| Demo time | 12.2 s |
| Benchmark time | 3 min 36 s |

| Option | Effect |
|---|---|
| `run_main.py --tests-only` | Run just the unit tests |
| `run_main.py --seed N` | Make the demo repeatable |
| `benchmark.py --scale 0.1` | Fewer trials: faster and rougher |
| `benchmark.py --workers N` | Set the number of processes |

The noise-free sweeps are seeded. The noisy-gate sweep is not, so its values will shift slightly within their error ranges.

---

# Part 5: Reference

## Project layout

```text
.
├── src/
│   ├── Main.qs           Entry point: runs the five built-in experiments
│   ├── Code.qs           Encoder, stabilizers, syndrome measurement, decoder
│   ├── Damage.qs         Wipe, scramble, steal, and random helpers
│   ├── Experiments.qs    The experiments and the naive-copy baseline
│   └── Tests.qs          Unit tests
├── benchmarks/
│   ├── run_main.py       Tests and demo from a terminal
│   ├── benchmark.py      Large sweeps, random loss, gate noise, exact NumPy model
│   ├── plots.py          Every figure in this README
│   └── requirements.txt  Python packages
├── results/
│   ├── main_output.txt   Full log of a seeded demo run
│   └── benchmark.json    All measured values with confidence intervals
├── assets/               Figures
└── qsharp.json           Q# project manifest
```

```mermaid
flowchart BT
    Code["Code.qs<br/>the memory"]
    Damage["Damage.qs<br/>the attacks"]
    Exp["Experiments.qs"] --> Code
    Exp --> Damage
    Main["Main.qs"] --> Exp
    Main --> Code
    Tests["Tests.qs"] --> Code
    Tests --> Damage
    Bench["benchmark.py"] --> Exp
    Bench --> Code
    Bench --> Damage
```

## Source code guide

**`Code.qs`: the memory**

| Name | Purpose |
|---|---|
| `Encode` / `Decode` | Spread one qubit over five, and bring it back |
| `RingStabilizer(i)` | The graph-state operator Kᵢ |
| `Generators()` | The four stabilizers, built as Kⱼ · Kⱼ₊₁ |
| `LogicalX()` / `LogicalZ()` | The operators that act on the stored message |
| `MultiplyPaulis`, `Anticommute` | Pauli arithmetic (overall signs are dropped) |
| `SyndromeOf(error)` | The syndrome an error *would* give, computed classically |
| `MeasureWithAncilla`, `MeasureSyndrome` | The quantum circuits that measure the syndrome |
| `ErasureCorrection(erased, syndrome)` | The decoder: searches the 4ᵏ errors on the lost qubits |
| `RecoverFromErasure(block, erased)` | Measure, decode and repair in one call |

**`Damage.qs`: the attacks**

| Name | Purpose |
|---|---|
| `DestroyQubit(q, kind)` | Wipe (0), scramble (1) or steal (2) one qubit |
| `DestroyQubits(block, positions, kind)` | The same for several. Returns the thief's measured bits |
| `RandomPositions(n, k)` | `k` different random positions |
| `RandomBlochAngles`, `PrepareMessage` | A random quantum state, uniform on the Bloch sphere |

**`Experiments.qs`: the measurements**

| Name | Purpose |
|---|---|
| `Store` / `Retrieve` | One interface for both schemes: 0 is holographic, 1 is naive |
| `Expectation`, `Leak`, `ScanLocalObservables` | Experiment 1 |
| `SurvivalTrial`, `Fidelity` | Experiments 2 and 3 |
| `ShipOfTheseus` | Experiment 4 |
| `StoreBitAndSteal`, `TheThief` | Experiment 5 |

To change the number of trials in the demo, edit the calls in `Main.qs`.

## Use it in your own code

```qsharp
import Hologram.Code.*;

operation SurviveTwoLosses() : Result {
    use block = Qubit[5];
    X(block[0]);                          // the message: |1⟩
    Encode(block);

    Reset(block[1]);                      // destroy two qubits
    Reset(block[3]);

    RecoverFromErasure(block, [1, 3]);
    Decode(block);
    let message = M(block[0]);            // always One
    ResetAll(block);
    message
}
```

Or call an experiment from Python:

```python
from qdk import qsharp

qsharp.init(project_root=".")
# Fidelity(scheme, qubits lost, damage kind, trials)
print(qsharp.eval("Hologram.Experiments.Fidelity(0, 2, 1, 1000)"))   # 1.0
```

## Limitations

- **Simulation only.** Nothing here has been run on quantum hardware.
- **Loss positions must be known.** The decoder handles erasures. It does not locate errors on unknown qubits, although the code itself could correct one of those.
- **Not fault tolerant.** Noisy repair circuits add errors of their own, [as measured in Experiment 7](#experiment-7-noisy-gates).
- **No noisy baseline.** Experiment 7 does not compare against a bare qubit or naive copies under the same gate noise.
- **One block at a time.** Experiment 5 uses 675 qubits in total, but simulates its 135 independent blocks one after another.
- **A toy model of holography.** One block is a single tile of the HaPPY code, not the full network, and it is not a claim about real gravity.

## Where to go next

- [ ] **Concatenate** the code (5 → 25 qubits) and check the theory curves in Experiment 6.
- [ ] **Decode unknown errors** using the 15-entry table in [What makes the code "perfect"](#what-makes-the-code-perfect).
- [ ] **Make the repair fault tolerant** with flag qubits or repeated checks, then look for a noise threshold.
- [ ] **Build a two-layer HaPPY network** and test entanglement-wedge reconstruction.
- [ ] **Run one block on real hardware.** Five data qubits and one reusable ancilla are enough.

## FAQ

**Does this break the no-cloning theorem?**
No, it depends on it. The message is never copied. It is spread out so that only one group of qubits can rebuild it at any time.

**How can you repair a qubit without knowing what was on it?**
There was nothing on it to know. A single qubit of the memory is perfectly random. The repair restores its *relationship* to the other qubits, and the four rules say what that relationship must be.

**Doesn't measuring destroy the quantum state?**
Measuring a single qubit would. The syndrome checks ask joint questions whose answers do not depend on the message, so the message is untouched.

**Is this useful for ordinary data?**
Not directly. Classical bits can be copied for free. This matters for *quantum* states, which cannot.

**Why does a random result score 0.5 and not 0?**
A random qubit still passes a yes/no test half the time.

**Could it survive three losses with a better decoder?**
No. The remaining two qubits hold exactly 0 bits about the message. There is nothing left to decode.

## Glossary

| Term | Meaning |
|---|---|
| **Ancilla** | A helper qubit used to measure something indirectly |
| **[[n,k,d]]** | A code that stores `k` qubits in `n`, with distance `d`. It survives any `d − 1` known losses |
| **((k,n))** | A secret split into `n` shares, where any `k` recover it and fewer reveal nothing |
| **Bloch sphere** | The set of all states of one qubit, drawn as a sphere |
| **Clifford gate** | One of the simpler quantum gates (H, CNOT, CZ and similar) |
| **Depolarizing noise** | Noise that applies a random `X`, `Y` or `Z` with some probability |
| **Distance** | The smallest number of qubits an undetectable change to the message must touch |
| **Erasure** | Damage at a known position |
| **Fidelity** | How close the recovered state is to the original, from 0 to 1 |
| **GHZ state** | `a\|00000⟩ + b\|11111⟩`, the closest thing to copying a quantum message |
| **Graph state** | Qubits in `\|+⟩` joined by CZ gates along the lines of a graph |
| **Logical qubit** | The protected message, as opposed to the physical qubits that carry it |
| **Mutual information** | How much one system reveals about another. For one qubit the maximum is 2 bits |
| **Pauli operators** | `X` (bit flip), `Z` (phase flip), `Y` (both), `I` (nothing) |
| **Stabilizer** | A joint measurement that always gives +1 on a healthy memory |
| **Syndrome** | The list of which stabilizers are broken |

## Full program output

<details>
<summary><b>Complete log of <code>python benchmarks/run_main.py --seed 2026</code></b></summary>

```text
GeneratorsCommute                     0.5 ms  PASS
EncodeDecodeIsIdentity                0.2 ms  PASS
EncodedStateIsInCodeSpace             0.3 ms  PASS
EveryTwoQubitErasureIsRepaired      164.8 ms  PASS

   ╔════════════════════════════════════════════════════════════╗
   ║   H O L O G R A P H I C   M E M O R Y                      ║
   ║   data that lives in no single qubit — and cannot be lost  ║
   ╚════════════════════════════════════════════════════════════╝

   Code: [[5,1,3]] perfect code on a ring of 5 qubits
   Stabilizer generators:
      YYZIZ
      ZYYZI
      IZYYZ
      ZIZYY
   Logical X̄ = ZZZZZ   Logical Z̄ = XZIIZ

══════════════════════════════════════════════════════════════════
  EXPERIMENT 1 — Where is the data?
══════════════════════════════════════════════════════════════════
  We store 4 different messages (|0⟩, |1⟩, |+⟩, |+i⟩) and check every
  observable that touches 1 or 2 qubits (15 + 90 of them).
  'Leak' = how well the best such observable tells the messages apart:
  1.000 = reads the message perfectly, 0.000 = completely blind.
  (300 shots per measurement; statistical noise reaches ~ 0.144)

                           best 1-qubit leak     best 2-qubit leak
  Holographic [[5,1,3]]     0.130  (IZIII)       0.130  (ZZIII)
  Naive copies (GHZ)       1.000  (ZIIII)       0.137  (XIIXI)

  So where IS it? Only in patterns spread over 3 or 5 qubits:
    ⟨XZIIZ⟩   |0⟩ →  1.000    |1⟩ → -1.000
    ⟨ZZZZZ⟩   |+⟩ →  1.000
    ⟨YIZZI⟩   |+i⟩ → -1.000
  Every single qubit, and every pair, is perfectly random — whatever you stored.

══════════════════════════════════════════════════════════════════
  EXPERIMENT 2 — How much of the memory can you destroy?
══════════════════════════════════════════════════════════════════
  Random quantum message (any point on the Bloch sphere).
  We wipe k random qubits, then try to read the message back.
  Fidelity 1.000 = perfect.  ~0.667 = only a classical guess survived.
  ~0.5 = nothing survived.

  Holographic [[5,1,3]]
    0 of 5 destroyed  ██████████████████████████████  1.000
    1 of 5 destroyed  ██████████████████████████████  1.000
    2 of 5 destroyed  ██████████████████████████████  1.000
    3 of 5 destroyed  ██████████████░░░░░░░░░░░░░░░░  0.475
    4 of 5 destroyed  ████████████████░░░░░░░░░░░░░░  0.517
    5 of 5 destroyed  ███████████████░░░░░░░░░░░░░░░  0.487

  Naive copies (GHZ)  
    0 of 5 destroyed  ██████████████████████████████  1.000
    1 of 5 destroyed  █████████████████████░░░░░░░░░  0.687
    2 of 5 destroyed  ████████████████████░░░░░░░░░░  0.662
    3 of 5 destroyed  ███████████████████░░░░░░░░░░░  0.645
    4 of 5 destroyed  ███████████████████░░░░░░░░░░░  0.645
    5 of 5 destroyed  ███████████████░░░░░░░░░░░░░░░  0.495

  The holographic memory is a quantum secret-sharing scheme ((3,5)):
  ANY 3 qubits hold everything, ANY 2 hold nothing. The cliff at k=3 is
  exact, not statistical.

══════════════════════════════════════════════════════════════════
  EXPERIMENT 3 — It does not matter HOW the qubits are destroyed
══════════════════════════════════════════════════════════════════
  2 random qubits destroyed, 400 random quantum messages each.

    wipe (reset to |0⟩)
      fidelity ██████████████████████████████  1.000
    scramble (random rotation)
      fidelity ██████████████████████████████  1.000
    steal (measured & removed)
      fidelity ██████████████████████████████  1.000

══════════════════════════════════════════════════════════════════
  EXPERIMENT 4 — The Ship of Theseus memory
══════════════════════════════════════════════════════════════════
  Every round, 2 random qubits are destroyed and repaired. After 50 rounds
  each physical qubit has been replaced ~20 times. Is it still the same message?

    Holographic [[5,1,3]]  ██████████████████████████████  1.000
    Naive copies (GHZ)    ████████████████████░░░░░░░░░░  0.660

══════════════════════════════════════════════════════════════════
  EXPERIMENT 5 — The thief
══════════════════════════════════════════════════════════════════
  Each letter = 5 bits, each bit = its own 5-qubit block (675 qubits total).

  The thief steals 2 of the 5 qubits from EVERY block:
    stored  : QUANTUM DATA LIVES NOWHERE!
    owner   : QUANTUM DATA LIVES NOWHERE!   (135/135 bits right)
    thief   : BN?FQI-ZXNMQVSNRG.O -TA-.HP   (70/135 bits right)

  The thief steals 3 of the 5 qubits from EVERY block:
    stored  : QUANTUM DATA LIVES NOWHERE!
    owner   : J,-TVEJSFWTIFJORW,RC L.QCF.   (70/135 bits right)
    thief   : QUANTUM DATA LIVES NOWHERE!   (135/135 bits right)

  With 2 stolen, the thief gets pure noise and the owner loses nothing.
  With 3 stolen, the roles flip. The message is never in two places at
  once — the no-cloning theorem, visible in plain text.

Finished in 12.2 s
```

</details>

The demo uses 200 to 400 trials per number, so its values scatter more than the benchmark tables above.

## References

1. R. Laflamme, C. Miquel, J. P. Paz, W. H. Zurek, *Perfect Quantum Error Correcting Code*, Phys. Rev. Lett. **77**, 198 (1996). [arXiv:quant-ph/9602019](https://arxiv.org/abs/quant-ph/9602019)
2. R. Cleve, D. Gottesman, H.-K. Lo, *How to Share a Quantum Secret*, Phys. Rev. Lett. **83**, 648 (1999). [arXiv:quant-ph/9901025](https://arxiv.org/abs/quant-ph/9901025)
3. F. Pastawski, B. Yoshida, D. Harlow, J. Preskill, *Holographic Quantum Error-Correcting Codes: Toy Models for the Bulk/Boundary Correspondence*, JHEP **06**, 149 (2015). [arXiv:1503.06237](https://arxiv.org/abs/1503.06237)

## License

MIT · **Pourya Bagheri**

<p align="center"><i>The message is not in the qubits. It is between them.</i></p>
