# colofon-to-caatinga

**Caatinga Bounties · Caatinga Developer Experience (DevEx)** · submission by `ThaisFReis`

> Start with [CONTRIBUTIONS.md](CONTRIBUTIONS.md). It has the full case for each fix. This page is the index.

We built [Colofon](https://github.com/ThaisFReis/colofon), a private inheritance protocol on Soroban, with
[Caatinga](https://github.com/Dione-b/caatinga) for every step. It has seven contracts and three Groth16 circuits, and
we used wiring, upgrades, smoke checks and the typed client. While building it we kept a dated friction log. This
repository is what came out of that log: four fixes sent back to Caatinga, the proof that each problem was hit while
building a real project, and the full log.

## Contributions

**A is the main contribution**: it fixes a listed issue (#334) where a silent wrong write could break a deployed verifier. B, C and D are smaller fixes from the same friction log. All four PRs are open on Caatinga and were opened on 12 December 2026; each is small and independent.

| PR | Problem a Caatinga user hits | Friction log | Pull request |
| --- | --- | --- | --- |
| A | With two circuits, `ctg zk build --embed-vk` silently overwrites the first circuit's key and tells you to upgrade the wrong contract | 22, issue #334 | [#400](https://github.com/Dione-b/caatinga/pull/400) (draft; API shape awaiting confirmation in [#334](https://github.com/Dione-b/caatinga/issues/334#issuecomment-7644172576)) |
| B | A check that passes in `ctg wire` fails in `ctg smoke` when `expect` is an object with a placeholder | 14 | [#403](https://github.com/Dione-b/caatinga/pull/403) |
| C | A contract error without a doc comment reaches the app as `"returned a contract error: ."`, with no number | 17 | [#402](https://github.com/Dione-b/caatinga/pull/402) |
| D | ZK onboarding: circomlib's Poseidon uses BN254 parameters and silently disagrees with a BLS12-381 circuit (a day lost); the required `main.circom` entry file; a tutorial command that does not exist | 7, 5, 1 | [#401](https://github.com/Dione-b/caatinga/pull/401) |

**[CONTRIBUTIONS.md](CONTRIBUTIONS.md)** covers each contribution:

- where Colofon hit the problem, with a dated friction log entry and a link to the workaround still in Colofon's code;
- the reproduction on a clean Caatinga checkout;
- what it could have done to Colofon;
- the fix, its tests, decisions and limitations;
- who else it helps.

## Why these are real problems, not code-reading findings

- Every problem has a dated entry in Colofon's friction log, written before any fix existed.
- Colofon's public code still shows how we worked around each one. Most of them have a comment that points to the log
  entry.
- Other contributors fixed other problems from the same log on their own: #357 and #391/#393 are merged, and the
  open PR #399 fixes the verifier that accepts `x` and `x + r`, which we also hit in Colofon's nullifier. We did not
  duplicate those.

## Results on Caatinga 3.16.0

Each fix is on its own branch from Caatinga `main` (`934efd0`). The nine steps of Caatinga's main CI job pass on each
branch (obfuscation guard, lint, format, version alignment, typecheck, docs check, template imports, build, test).
Fix A also passes the CI job that runs the Rust embedded-VK equivalence test, and a three-circuit run with real circom and snarkjs (no network). The two testnet workflows are disabled on forks and
were not run. In fixes A, B and C, the new tests fail without the fix and pass with it. The numbers and logs are in
[CONTRIBUTIONS.md](CONTRIBUTIONS.md#test-results-on-caatinga-3160) and [`evidence/3.16.0/`](evidence/3.16.0/).

### CI on GitHub

The upstream workflows for our pull requests wait for a maintainer to approve them. To get the same checks now, we
opened one pull request per branch inside our own fork. They ran Caatinga's `CI` workflow, with all three jobs
(`ci`, `zk-verifier-cargo`, `stellar-cli-matrix`) green:

| Branch | Upstream PR | CI run in the fork |
| --- | --- | --- |
| A | [#400](https://github.com/Dione-b/caatinga/pull/400) | [passed](https://github.com/ThaisFReis/caatinga/actions/runs/48933204464) |
| D | [#401](https://github.com/Dione-b/caatinga/pull/401) | [passed](https://github.com/ThaisFReis/caatinga/actions/runs/48933208727) |
| C | [#402](https://github.com/Dione-b/caatinga/pull/402) | [passed](https://github.com/ThaisFReis/caatinga/actions/runs/48933213636) |
| B | [#403](https://github.com/Dione-b/caatinga/pull/403) | [passed](https://github.com/ThaisFReis/caatinga/actions/runs/48933217677) |

### Check one result yourself

In a Caatinga checkout at `934efd0`, apply fix B, put the original source back and run its test:

```bash
git checkout fix/smoke-object-expect
git checkout origin/main -- packages/core/src/contracts/run-smoke.ts   # remove the fix, keep the test
pnpm --filter @caatinga/core exec vitest run src/contracts/run-smoke.test.ts   # 1 failed | 4 passed
git checkout fix/smoke-object-expect -- packages/core/src/contracts/run-smoke.ts
pnpm --filter @caatinga/core exec vitest run src/contracts/run-smoke.test.ts   # 5 passed
```

The same method gives the red/green logs for A and C in [`evidence/3.16.0/`](evidence/3.16.0/).

## Repository layout

| Path | Contents |
| --- | --- |
| [`CONTRIBUTIONS.md`](CONTRIBUTIONS.md) | Problem, impact, fix, tests, decisions and limitations for each contribution |
| [`FRICTION_LOG.md`](FRICTION_LOG.md) | The Caatinga friction log: 22 entries, each with its status on 11 December 2026 |
| [`evidence/3.14.2/`](evidence/3.14.2/) | Reproductions on Caatinga 3.14.2 (`4ec7780`), the latest release when we reproduced them, plus the first test runs of each fix |
| [`evidence/3.14.2/repro/`](evidence/3.14.2/repro/) | Scripts and test files behind those reproductions |
| [`evidence/3.16.0/`](evidence/3.16.0/) | CI steps and before/after test runs for each branch on Caatinga 3.16.0 |

Local paths in the logs are replaced with `<caatinga>`, `<tmp>` and `~`. The logs contain no keys, which `gitleaks`
confirms. None of the logged runs called a Stellar RPC or spent funds. The smoke CLI run used a mocked Stellar CLI.

## Demo video

_pending (unlisted link, at most 3 minutes)_

## License

[MIT](LICENSE). The fixes themselves are contributed to Caatinga under that project's own license.
