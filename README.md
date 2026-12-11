# Adaptive Decision Engine (ADE)

**Status: functional verification passes. Physical deployment was not done, because no board or programmer was available.** A simulated design and a generated bitstream do not replace running it on a real FPGA. **Crucible is beta.**

- [Why it is used and how it is used](#why-it-is-used-and-how-it-is-used)
- [How it works](#how-it-works)
- [RTL and what it does](#rtl-and-what-it-does)
- [Recorded software results](#recorded-software-results)
- [Test results](#test-results)
- [Target and parameters](#target-and-parameters)
- [Quick start](#quick-start)
- [Repository layout](#repository-layout)
- [Individual stages](#individual-stages)
- [Results and controls](#results-and-controls)
- [Troubleshooting](#troubleshooting)
- [Limits](#limits)
- [AI assistance](#ai-assistance)
- [References and design inspiration](#references-and-design-inspiration)
- [Licence](#licence)

This design watches how much traffic two requesters (a CPU and a DMA) send to one shared memory, and switches the arbitration policy between FIFO and Priority based on what it measures. It is built for the iCE40HX1K (TQ144) with the Crucible open-source flow: Yosys, nextpnr-ice40 and IceStorm.

![Adaptive memory arbiter project overview](docs/overview.png)

*Figure 1: Conceptual project architecture. The request buffer represents two separate FIFOs in the RTL. The memory controller with fixed service latency represents the external memory model, not an implemented memory controller.*

## Why it is used and how it is used

### Why it is used

When two requesters share one memory, the arbiter has to decide who goes first. FIFO serves the oldest request first, so it is fair by arrival order, but it cannot favour a requester that is very busy. Priority serves the CPU first, so the CPU is answered quickly, but the DMA can wait a long time while the CPU keeps sending. Traffic changes over time, so one fixed policy is always a compromise. This design lets the hardware choose the policy from the traffic it measures.

### How it is used

- The monitor counts the requests that the buffers accept, in fixed windows.
- The decision engine looks at those counts once per window and chooses FIFO or Priority.
- The arbiter applies that choice through `policy_sel`.
- `force_mode` can lock the policy for testing: 0 = FIFO, 1 = Priority, 2 = let the engine decide.

The same loop of measure, decide and act could switch other things too, such as a power level, by changing what is counted and what is switched. This repository builds only the memory-arbitration case.

## How it works

![General closed-loop decision engine](docs/closed_loop.png)

*Figure 2: General closed-loop architecture. The current design implements Monitor, Decide and Act. The Adapt block for automatic threshold tuning is a future extension and is not implemented in the current RTL.*

The loop is closed because the policy decides which requests leave the buffers. That changes how full each buffer is, and a full buffer rejects new requests, which changes what the monitor counts in the next window.

### Why hysteresis

Take a system with two modes, normal and high performance, that switches by memory utilization. Suppose it used a single switching point. When utilization sits around that point, it would go up into high performance, back down to normal, up again, over and over.

Hysteresis uses two points instead of one:

- In normal mode, the system moves to high performance only when utilization goes above 80%.
- In high-performance mode, it goes back to normal only when utilization falls below 60%.

Between 60% and 80% nothing changes, and whichever mode is running stays. That gap stops the constant up and down switching.

In this design the same idea is applied to the CPU's share of the accepted requests. Above 80% the engine requests a switch to Priority. Below 60% it requests a switch back to FIFO. Both transitions must satisfy the dwell condition. In between it keeps the current policy.

### Why a dwell counter

Hysteresis handles traffic that hovers around one value. A different problem is a short spike: one window with a very high CPU share that is gone in the next window. Changing policy for a single window like that would be wasted switching.

The dwell counter prevents this. It counts how many windows in a row meet the switching condition, and the engine switches only when the count reaches 2. If any window in between does not meet the condition, including one inside the 60% to 80% band, the count goes back to 0 and the engine starts again.

For example, in FIFO mode:

- CPU share 85%, 85%: the engine switches to Priority after the second window.
- CPU share 85%, 75%, 85%: no switch, because the 75% window breaks the streak.

Two complete qualifying windows span 30 cycles. The actual response time depends on window alignment and the decision logic timing.

### Decision flow

![Hysteresis and dwell decision flow](docs/decision_flow.png)

*Figure 3: Adaptive-mode decision flow. The switching condition must hold for two consecutive windows, including the current window. If no requests are accepted, no switching condition is met. The diagram uses CPU request share rather than actual memory utilization, matching the current RTL design.*

## RTL and what it does

| RTL | What it does |
|---|---|
| `request_buffer` | One FIFO per requester (8 entries). Stores a 16-bit timestamp and an 8-bit address. The oldest entry is always visible at the output. |
| `monitor` | Counts accepted CPU and DMA requests in a 15-cycle window. At the end of the window it saves the counts and pulses `window`. |
| `decision_engine` | Reads the saved counts once per window. Switches to Priority after 2 windows in a row with the CPU above 80% of requests. Switches back to FIFO after 2 windows in a row below 60%. Between 60% and 80% it holds. |
| `arbiter` | FIFO policy: serves the older request. Priority policy: serves the CPU first. Grants only when memory is ready, and never grants both at once. |
| `ade_top` | Connects the blocks. `force_mode` can lock the policy. |

## Recorded software results

The following results were obtained by running the complete Crucible software verification workflow.

| Check | Observed result |
|---|---|
| Directed tests on the RTL | 4 of 4 pass |
| Same tests on the synthesized netlist | 4 of 4 pass |
| Route | HX1K, TQ144, 12 MHz target: 616 of 1,280 logic cells used (48.13%) |
| Timing estimate | 61.90 MHz against the 12 MHz target; timing passed (5.16× target) |
| Bitstream | 265 decoded configuration records match; repacked bytes identical. Size: 32,220 bytes (31.46 KiB) |
| Negative controls | A 1000 MHz timing target and a changed configuration bit are rejected |
| Physical programming and observations | **Not performed. No board or programmer was available.** |

### Resource utilization

| Resource | Used | Available | Utilization |
|---|---:|---:|---:|
| Logic cells | 616 | 1280 | 48.13% |
| PLL | 0 | 1 | 0.00% |
| Block RAM | 0 | 16 | 0.00% |
| Global buffers | 6 | 8 | 75.00% |
| I/O blocks | 28 | 112 | 25.00% |
| Warmboot | 0 | 1 | 0.00% |

The timing figure is the nextpnr estimate, not a measured board clock. The mapped simulation uses the official iCE40 cell models with zero delays. Matching decoded configuration shows that the bitstream is consistent with what was routed. It does not prove behaviour on physical hardware.

## Test results

From `tests/ade_top_tb.v`, run with `igny run --env fpga-demo make run`. The same four tests print the same result on the RTL (`rtl` stage) and on the synthesized netlist (`mapped` stage).

| Test | What it checks | Result | Seen in the log |
|---|---|---|---|
| 1 | DMA request arrives first, CPU request one cycle later, FIFO policy: the DMA is granted | PASS | `grant_dma=1` at 40 ns |
| 2 | The same two requests still waiting, policy changed to Priority: the CPU is granted | PASS | `grant_cpu=1` at 41 ns |
| 3 | Engine mode, CPU-only traffic: the engine switches to Priority | PASS | `policy` goes from 0 to 1 at 365 ns |
| 4 | Engine mode, DMA-only traffic afterwards: the engine switches back to FIFO | PASS | `policy` goes from 1 to 0 at 1415 ns |

The run ends with `ALL TESTS PASS`, and the pipeline summary ends with `ADE_SOFTWARE_VERIFICATION_PASS`.

In test 3 the reported switch occurs at 365 ns, approximately 303 ns after CPU-only traffic starts at 62 ns. This is consistent with the two-window dwell interval in the simulation.

Individual module test results are pending confirmation and are not included in the reported pass counts.

### Scope of these tests

These tests check whether the design behaves as expected: correct grants and policy transitions. They do not compare latency, throughput or fairness under different workloads.

## Target and parameters

Software build target: iCE40HX1K, package TQ144, 12 MHz clock. This does not mean a board was bought or used.

| Item | Value |
|---|---|
| Inputs | `clk`, `rst`, `cpu_wr_en`, `cpu_wr_addr[7:0]`, `dma_wr_en`, `dma_wr_addr[7:0]`, `mem_ready`, `force_mode[1:0]` |
| Outputs | `cpu_full`, `dma_full`, `grant_cpu`, `grant_dma`, `policy_sel` |
| Window | 15 clock cycles (`WINDOW_LEN`) |
| Count width | 4 bits (`WIDTH`), which limits the window to 15 cycles |
| FIFO depth | 8 entries per requester (`DEPTH`) |
| Timestamp | 16 bits (`TS_W`) |
| Thresholds | Above 80% of requests: Priority. Below 60%: FIFO. |
| Dwell | 2 windows in a row |

The pin file `constraints/icestick.pcf` is a placeholder. It was used to build the bitstream, and the design was never loaded on a board.

## Quick start

Open a Linux or WSL terminal in this repository root. Crucible is beta.

```sh
igny init
igny workspace sync
igny tool install make --version 4.4.1 --env fpga-demo
igny run --env fpga-demo make setup
igny run --env fpga-demo make check
```

Run the complete flow:

```sh
igny run --env fpga-demo make run
```

Every command goes through Igny. Make runs the stage scripts, and a failed stage stops the workflow.

### Recorded tool versions

- Yosys: 0.63+188 (git sha1 cede13a74)
- nextpnr-ice40: 0.10-22-gd6b4d3ed
- Icarus Verilog: 14.0 (development) (s20260301-286-g15689210c-dirty)

These are the executable versions recorded during the run. Pinned package identifiers in `crucible.lock` may differ.

## Repository layout

```text
.
|-- Makefile             Workflow entry points
|-- crucible.toml        Workspace selection
|-- crucible.lock        Engineering-tool identities
|-- rtl/                 RTL design
|-- constraints/         Placeholder pins
|-- tests/               Testbenches
|-- scripts/             Build and verification scripts
|-- docs/                Diagrams
|-- evidence/            Saved results
|-- reports/             Generated reports
`-- build/               Generated artifacts
```

## Individual stages

Run these in order from the same prepared workspace. `make run` performs the full ordered flow.

| Command | Work performed |
|---|---|
| `igny run --env fpga-demo make identity` | Record the tools in use |
| `igny run --env fpga-demo make rtl` | Run the testbenches on the source RTL |
| `igny run --env fpga-demo make synth` | Map the RTL to iCE40 cells |
| `igny run --env fpga-demo make mapped` | Run the same tests on the synthesized netlist |
| `igny run --env fpga-demo make route` | Place and route HX1K / TQ144 at 12 MHz |
| `igny run --env fpga-demo make pack` | Pack the bitstream, decode it, compare and repack |
| `igny run --env fpga-demo make negative` | Check that bad timing and a changed configuration bit are rejected |

To look at existing results without rebuilding:

```sh
igny run --env fpga-demo make smoke
igny run --env fpga-demo make report
igny run --env fpga-demo make help
```

## Results and controls

The flow ends with `ADE_SOFTWARE_VERIFICATION_PASS` only when every stage passes: identity, rtl, synth, mapped, route, pack, negative and verify.

- `negative`: The reported controls check that an impossible timing target and a modified configuration bit are rejected.
- `pack`: the bitstream is unpacked and repacked, and the bytes match.

A missing tool, a compile error or a missing file does not count as a passed control. If you change a source file, rerun the affected stages and every stage after them.

## Troubleshooting

| Symptom | Check / next action |
|---|---|
| Wrong workspace or missing tool | Open the terminal in the folder that contains `crucible.toml`, and restore the lock. |
| Make is not found | Repeat the Make installation in Quick start. |
| A stage fails | Read the log in `reports/`. Fix the cause. Do not edit the expected values. |
| A negative control unexpectedly passes | Treat that check as broken and look at its artifacts. |

## Limits

- Functional verification only. The tests check that the policy picks the right request and switches at the right moments. There is no measurement of wait time or throughput.
- The engine uses fixed thresholds. It does not tune them itself.
- Two requesters and two policies.
- Priority serves the CPU first whenever the CPU has a request waiting, so the DMA can wait a long time while the CPU keeps sending. That comes from the policy itself.
- The pin file is a placeholder. The bitstream was built but never loaded on a board, so pin, clock and LED behaviour on real hardware is unverified.

## AI assistance

AI tools were used during certain stages of research, development, debugging and documentation.

## References and design inspiration

The following papers were studied as background for runtime control, feedback and activity monitoring. Their voltage-control and machine-learning algorithms are not implemented in this project.

1. J. Nunez-Yanez and A. F. Farhadi Beldachi, [Run-time power and performance scaling with CPU-FPGA hybrids](https://doi.org/10.1109/AHS.2014.6880158), AHS 2014 — runtime feedback and control architecture.
2. A. Ben Ahmed, T. Hirofuchi and T. Fukai, [VolTune: A Fine-Grained Runtime Voltage Control Architecture for FPGA Systems](https://arxiv.org/abs/2603.26147), 2026 — separation of monitoring, policy and actuation.
3. Z. Lin, W. Zhang and S. Sinha, [Decision Tree Based Hardware Power Monitoring for Run Time Dynamic Power Management in FPGA](https://arxiv.org/abs/2009.01434), 2020 — windowed activity monitoring and hardware inference.

### Future work

Automatic threshold tuning and learned scheduling policies could extend the current fixed-threshold engine. Supplementary reading: H. Kheddar, [Reinforcement Learning for Hardware Acceleration and System-Level Optimization on FPGA and Integrated-Circuit Platforms: A Survey](https://arxiv.org/abs/2610.28699), 2026. No learned policy is implemented in this version.

## Licence

Project licence: not yet selected. Dependencies keep their upstream licences.
