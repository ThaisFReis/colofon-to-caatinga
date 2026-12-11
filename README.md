# colofon-to-caatinga

**Caatinga Bounties · Caatinga Developer Experience (DevEx)**

We built [Colofon](https://github.com/ThaisFReis/colofon), a private inheritance protocol on Soroban, with
[Caatinga](https://github.com/Dione-b/caatinga) for every step. It has seven contracts and three Groth16 circuits, and
we used wiring, upgrades, smoke checks and the typed client. While building it we kept a dated friction log. This
repository is what came out of that log: four fixes sent back to Caatinga, the proof that each problem was hit while
building a real project, and the full log.

## Contributions

| PR | Problem a Caatinga user hits | Friction log | Pull request |
| --- | --- | --- | --- |
| A | With two circuits, `ctg zk build --embed-vk` silently overwrites the first circuit's key and tells you to upgrade the wrong contract | 22, issue #334 | _pending_ |
| B | A check that passes in `ctg wire` fails in `ctg smoke` when `expect` is an object with a placeholder | 14 | _pending_ |
| C | A contract error without a doc comment reaches the app as `"returned a contract error: ."`, with no number | 17 | _pending_ |
| D | ZK onboarding: circomlib's Poseidon uses BN254 parameters and silently disagrees with a BLS12-381 circuit (a day lost); the required `main.circom` entry file; a tutorial command that does not exist | 7, 5, 1 | _pending_ |

**[CONTRIBUTIONS.md](CONTRIBUTIONS.md)** covers each contribution:

- where Colofon hit the problem, with a dated friction log entry and a link to the workaround still in Colofon's code;
- the reproduction on a clean Caatinga checkout;
- what it could have done to Colofon;
- the fix, its tests, decisions and limitations;
- who else it helps.

## Why these are real problems, not code-reading findings

- Every problem has a dated entry in Colofon's friction log, written before any fix existed.
- Colofon's public code still carries the workaround for each one, with a comment that points to the log.
- Other contributors fixed other entries of the same log on their own: #357, #391, #393, and #399 for the verifier
  issue. We did not duplicate those.

## Results on Caatinga 3.16.0

Each fix is on its own branch from Caatinga `main` (`934efd0`). All nine steps of Caatinga's CI pass on each branch.
In fixes A, B and C, the new tests fail without the fix and pass with it. The numbers and logs are in
[CONTRIBUTIONS.md](CONTRIBUTIONS.md#test-results-on-caatinga-3160) and [`evidence/3.16.0/`](evidence/3.16.0/).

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
