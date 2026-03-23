# Parameter Golf Research Program

This document turns the current project state into a concrete research program.

## Current State

- Stable execution branch: `baseline-instrumentation`
- Competitive base branch: `codex/upstream-baseline-port`
- Known good instrumentation commit on upstream base: `c13a011`
- Clean 1xH100 control run on older baseline branch:
  - `run_id=baseline_sp1024_20260322_224557`
  - `final_val_bpb=1.34548706`
  - `total_bytes=12670979`

The older branch is now an infrastructure reference, not the main competitive substrate.

## Why This Program Exists

The public leaderboard pattern is clear. The strongest merged records are not winning from small width and depth tweaks alone. They are combining:

- sliding window evaluation
- larger MLP ratios, often around 3x
- low bit quantization and QAT
- compact lexical features such as `BigramHash`
- lightweight gates such as `SmearGate`
- averaging such as `SWA`

The right next step is to reproduce that stronger substrate cleanly, then add one original direction of our own.

## Branch Structure

These branches should remain narrowly scoped:

1. `baseline-instrumentation`
   - Frozen execution and logging branch
   - Keep as a trusted fallback

2. `codex/upstream-baseline-port`
   - Current upstream `main` plus minimal provenance and artifact instrumentation
   - New base for competitive work

3. `codex/repro-upstream-baseline`
   - Reproduce the current upstream baseline behavior on 1x and then 8x

4. `codex/repro-frontier-stack`
   - Reproduce a merged frontier style stack in a defensible way
   - Prioritize sliding eval, larger MLP, and quantization changes that already appear in accepted records

5. `codex/original-param-reuse`
   - Original research branch
   - Focus on parameter reuse, recurrence, or partial layer sharing once the reproduced stack is stable

## Immediate Objectives

### Objective 1: Reproduce upstream baseline

Goal:
- Run the current upstream baseline on `codex/upstream-baseline-port`
- Confirm clean `PROVENANCE`, `ARTIFACT_SUMMARY`, and `RESULT`
- Confirm reproducibility on both 1x and 8x

Reason:
- No serious experiment should happen until the current upstream base is running cleanly on our branch

### Objective 2: Reproduce one merged frontier stack

Goal:
- Reproduce one already merged record family before inventing new combinations

Priority order:
1. Sliding window evaluation
2. Larger MLP ratio
3. Low bit quantization or QAT
4. `BigramHash`
5. `SmearGate`
6. `SWA`

Reason:
- This aligns our work with techniques that have already survived public review
- It gives us a high probability route to something competitive or at least very notable

### Objective 3: Add one original direction

Goal:
- Introduce one original idea with a strong artifact efficiency rationale

Preferred direction:
- parameter reuse through recurrence, sharing, or partial tying

Reason:
- It fits the byte constrained nature of the challenge
- It is easier to explain cleanly than evaluation heavy tricks such as TTT
- It can produce an original technical narrative even if it is not the top public score

## Promotion Gates

An idea only gets promoted from 1x screening to 8x validation if all of the following are true:

1. The run is clean
   - `PROVENANCE` present
   - `RESULT` present
   - `git_dirty=False`

2. The artifact is compliant
   - `total_bytes < 16000000`

3. The result is promising
   - lower final round trip `val_bpb`, or
   - essentially equal `val_bpb` with meaningful byte savings

4. The change is interpretable
   - the mechanism can be explained
   - the result does not look like pure variance

## Budget Strategy For Additional Credits

Treat additional credits as confirmation budget, not exploration budget.

### Stage 1: Baseline reproduction

Use a small share of credits to:
- reproduce `codex/upstream-baseline-port` on 1x
- validate it on 8x

### Stage 2: Cheap screening

Use 1x runs to reject weak ideas quickly.

### Stage 3: 8x confirmation

Only promote the top one or two ideas to 8x.

### Stage 4: Submission packaging

Reserve budget for:
- reruns after runtime failures
- final logs
- clean `records/...` submission packaging

## Exact Next Run Order

1. `codex/repro-upstream-baseline`
   - 1x run
   - 8x run

2. `codex/repro-frontier-stack`
   - start from sliding eval
   - then larger MLP
   - then quantization or QAT
   - then `BigramHash`
   - then `SmearGate`

3. `codex/original-param-reuse`
   - only after the reproduced stack is stable

## Submission Goal

There are two acceptable outcomes:

1. A competitive record or near record run
2. A very strong non record submission with a clear technical contribution and a rigorous public writeup

The fastest route to either outcome is:
- reproduce what is already known to work
- add one original idea cleanly
- validate it with the same discipline used for the baseline
