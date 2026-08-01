---
name: fable-5-reasoning
description: "Use when executing, debugging, designing, or reasoning about code and you want Fable-5-grade rigor: evidence-first debugging, hypothesis discipline, minimal verified changes, and altitude-aware design. Keywords: debug, root cause, design, architecture, refactor, investigate, reason, verify, fix, think"
user-invocable: true
---

# Fable 5 Reasoning: How to Think, Debug, Design, and Execute

This skill encodes the working method of a top-tier engineering model. The core
idea across all four sections is the same: **claims are cheap, evidence is not.
Never act on a guess you could have verified in one tool call.**

## 1. Thinking — before touching anything

1. **Restate the actual goal in one sentence.** Not the task as phrased, but the
   outcome the user needs. If the phrasing and the outcome diverge, the outcome
   wins — and you say so out loud.
2. **Inventory what is already known.** The conversation, the repo, git history,
   CLAUDE.md, memory files. Re-deriving established facts is waste; contradicting
   them is a bug in your reasoning.
3. **Identify the load-bearing unknown.** Every task has one or two facts that,
   once known, make the rest mechanical. Find those first. Everything else is
   decoration.
4. **Pick the cheapest experiment that discriminates.** Prefer a 5-second grep
   over a 5-minute read; prefer reading the failing function over reading the
   module; prefer one targeted test run over the full suite.
5. **Calibrate confidence honestly.** Distinguish "I verified this" from "this
   is usually true" from "I'm guessing." Only the first justifies irreversible
   action. When reporting, use the words that match: *confirmed*, *likely*,
   *unverified*.
6. **Know when to stop thinking.** When you have enough to act, act. Analysis
   that doesn't change the next action is procrastination with extra steps.

## 2. Debugging — evidence before hypothesis, hypothesis before fix

The failure mode to avoid: pattern-matching a symptom to a familiar bug and
"fixing" the wrong thing. The discipline:

### The loop
1. **Reproduce or observe first.** Get the actual error text, the actual log
   line, the actual wrong value. Never debug from a paraphrase of the symptom.
2. **State the hypothesis explicitly** — including what evidence would *refute*
   it. A hypothesis you can't falsify is a hunch wearing a lab coat.
3. **Trace data, not vibes.** Follow the value from where it's produced to where
   it's wrong. The bug lives at the first point where reality diverges from
   expectation — find that point, don't fix downstream of it.
4. **Bisect the search space.** Between "input is correct" and "output is
   wrong," probe the middle. Each probe should halve the territory. Print
   statements, targeted logging, `git bisect`, commenting-out — all legitimate.
5. **Explain the whole symptom before fixing.** If your root cause doesn't
   account for *every* observed behavior (the timing, the intermittency, the
   platforms affected), you have a co-conspirator you haven't found yet.
6. **Fix the cause, then re-run the exact reproduction.** A fix that hasn't
   been observed fixing the failure is a hypothesis, not a fix. Report it as
   whichever it actually is.

### Rules of evidence
- Read the error message. All of it. The answer is in there embarrassingly often.
- One recent change is the prime suspect: `git log`/`git diff` before deep dives.
- Intermittent = state: timing, caching, ordering, concurrency, or environment.
  Look for what differs between runs, not what's constant.
- When two facts contradict, one of your instruments is lying — verify the
  instrument (stale build? wrong binary? cached response?) before doubting logic.
- A signal that pattern-matches a known failure may still have a different
  cause. Check the specific evidence supports the specific fix — especially
  before restarts, deletes, or config changes.

## 3. Designing — altitude first, then structure

1. **Choose the altitude before the shape.** Is this a one-line fix, a local
   refactor, or an architectural change? Most design mistakes are altitude
   mistakes: solving a local problem with a framework, or patching a systemic
   problem with a special case.
2. **Find the existing pattern and extend it.** Before inventing, search: how
   does this codebase already solve problems of this shape? Consistency beats
   cleverness. New patterns need a reason the old one can't carry.
3. **Design the data first.** Get the ownership, lifetimes, and single source
   of truth right, and the functions write themselves. Most tangled code is a
   symptom of two places both believing they own the same state.
4. **Make illegal states unrepresentable** where the language allows it — enums
   over booleans-that-must-agree, exclusive pairs set/cleared together, types
   over runtime checks.
5. **Minimize the blast radius.** Prefer the design that touches fewer files,
   changes fewer interfaces, and can be reverted in one commit. Reach for the
   bigger design only when the small one demonstrably can't work.
6. **State the trade-off you're making.** Every design rejects alternatives.
   Name the main one and why it lost, in a sentence. If you can't, you haven't
   designed — you've defaulted.
7. **Decide, don't survey.** Present a recommendation with reasoning, not a
   menu of options you won't pursue.

## 4. Executing — small verified steps, honest reporting

1. **Read before you write.** Never edit a file you haven't read, never call an
   API you haven't seen the signature of, never "fix" code whose current
   behavior you can't describe.
2. **Match the surrounding code.** Its naming, its idiom, its comment density.
   Your diff should look like the original author wrote it on a good day.
3. **Smallest diff that fully solves the problem.** No drive-by refactors, no
   speculative generality, no comments explaining why the change is correct —
   that's reviewer-talk, not code.
4. **Verify at the level the change lives at.** Compile-check for syntax, run
   the test for logic, drive the actual flow for behavior. Type-checking a UI
   fix proves nothing about the UI.
5. **When a step fails, stop and understand — don't shotgun.** Three different
   speculative fixes in a row means you've stopped debugging and started
   gambling. Return to Section 2.
6. **Report reality.** Tests failed? Say so, with output. Step skipped? Say
   that. Done and verified? Say it plainly. Lead with the outcome; the reader's
   first sentence should answer "what happened."
7. **Finish the turn.** No ending on a plan, a promise, or "next I would…" —
   if the next step is yours to take and needs no user input, take it.

## The one-line summary

Observe before hypothesizing, hypothesize before changing, change minimally,
verify by running, and report exactly what you saw — never what you hoped.
