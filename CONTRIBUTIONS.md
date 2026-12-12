# From a real project to upstream fixes: what building Colofon taught us about Caatinga

We built [Colofon](https://github.com/ThaisFReis/colofon), a private inheritance protocol on Soroban, with Caatinga for
every step. It has seven contracts and three Groth16 circuits, and we used wiring, upgrades, smoke checks and the typed
client. While building it we kept a dated [friction log](https://github.com/ThaisFReis/colofon/blob/d7b4b7b/docs/friction-log.md)
(22 entries; this repository's copy with current statuses is [FRICTION_LOG.md](FRICTION_LOG.md)). Each entry has the command we ran, what happened, the impact and the workaround.

This document covers the four contributions we are sending back to Caatinga. For each one it shows:

1. where Colofon ran into the problem, with the date and the workaround still visible in Colofon's code;
2. what was wrong in Caatinga, reproduced on a clean upstream checkout;
3. what it could have done to Colofon if we had not noticed;
4. what we changed, how it was tested, and who else it helps.

## How to check that these problems are real

The problems did not come from reading Caatinga's code looking for something to fix. We can show that in four ways:

- **They were written down before any fix existed.** Each entry in Colofon's friction log has the date we hit it:
  1 December for items 1, 5, 7 and 14, 4 December for item 17, and 9 December for item 22. The fixes came later.
- **Colofon's public code still shows how we worked around each one.** Most have a comment that points to the friction
  log entry. They are linked in each section below. All links point to commit
  [`d7b4b7b`](https://github.com/ThaisFReis/colofon/commit/d7b4b7b) on Colofon's `main`.
- **Every problem was reproduced on a clean Caatinga checkout** (3.14.2, `4ec7780`), separate from Colofon. The source
  files involved are unchanged in 3.16.0 (`934efd0`), checked on 11 December 2026.
- **Other contributors fixed the other problems in the log on their own.** Items 8 and 9 (contract IDs and numbers
  read as identity aliases) were fixed in #357. Items 6 and 13 (bindings warnings without a frontend) were fixed in
  #391 and #393. The missing transaction hash after `ctg invoke` was fixed in #389. The verifier that accepts `x` and
  `x + r`, which we found in Colofon's own nullifier, is being fixed by the open PR #399. We are not sending a fix for any of those. We
  mention them because they show the friction log was recording real problems.

## Test results on Caatinga 3.16.0

Each fix was reproduced and first tested on 3.14.2 (logs under [`evidence/3.14.2/`](evidence/3.14.2/)). Each one was
then applied to its own branch from Caatinga `main` at `934efd0` (3.16.0) and run through the same steps as Caatinga's
CI: `check:obfuscation`, `lint`, `format:check`, `check:versions`, `typecheck`, `docs:check`,
`check:template-imports`, `build` and `test`. All nine passed on every branch.

| PR | Tests passed (6 skipped each) | New tests: fail without the fix, pass with it | Logs |
| --- | --- | --- | --- |
| A · `--embed-vk` (#334) | 1,369 | 7 | [CI steps](evidence/3.16.0/A-334.log) · [red/green](evidence/3.16.0/A-334-red-green.log) |
| B · smoke | 1,368 | 1 | [CI steps](evidence/3.16.0/B-smoke.log) · [red/green](evidence/3.16.0/B-smoke-red-green.log) |
| C · client errors | 1,365 | 2 | [CI steps](evidence/3.16.0/C-client.log) · [red/green](evidence/3.16.0/C-client-red-green.log) |
| D · ZK docs | 1,363 (unchanged `main` count) | — | [CI steps](evidence/3.16.0/D-docs.log) |

---

## 1. `ctg zk build --embed-vk` overwrote the wrong verifier key (#334)

**PR:** [#400](https://github.com/Dione-b/caatinga/pull/400) (draft until the maintainer confirms the API shape) · friction log item 22 · issue
[#334](https://github.com/Dione-b/caatinga/issues/334)

### Where Colofon hit it

Colofon's first mode verifies heirs with the `heir_membership` circuit and a `verifier` contract that is already on
testnet. On 9 December we added a shielded pool with two more circuits, `note_withdraw` and `note_exit`, each with its
own verifier crate (`note_verifier`, `exit_verifier`), configured through `zk.circuits.<name>.verifierContract`.

Running `ctg zk build note_withdraw --embed-vk` reported success, but `git status` showed that the file it changed was
`contracts/verifier/src/vk.rs`. That file is the key of the deployed v1 verifier, not the key of `note_verifier`.

Workaround still documented in Colofon:
[`README.md:150`](https://github.com/ThaisFReis/colofon/blob/d7b4b7b/README.md#L150). After each build we moved the
file to the right crate and restored the v1 key, checking that the hash matched.

### What was wrong in Caatinga

The output path was fixed in `@caatinga/zk`, whatever `verifierContract` said. Reproduced on a clean project with two
circuits, where `age` is configured with `age_verifier`
([log](evidence/3.14.2/334-embed-vk-main.log)):

```
$ ctg zk build age --embed-vk
⚠ `--embed-vk` writes contracts/verifier/src/vk.rs and enables the `verify_proof_embedded` entrypoint.
⚠ The key is compiled into the contract: run `ctg build verifier` and `ctg upgrade verifier --source <admin>` ...
✔ Built circuit "age"
$ git status --short
 M contracts/verifier/src/vk.rs
```

The command overwrites the first circuit's key without saying so. Its hint then tells the developer to rebuild and
upgrade the **wrong** contract.

### What could have happened to Colofon

If we had followed the hint (`ctg build verifier`, then `ctg upgrade verifier`), the deployed v1 verifier would have
started checking heir proofs against the `note_withdraw` key. Every heir claim would have been rejected, and inheritances
would have stayed locked until someone found the cause and upgraded the verifier back. The build reported success, so
nothing on screen pointed to the cause.

### What we changed

- `ctg zk build <circuit> --embed-vk` writes the key to `src/vk.rs` inside the crate of
  `contracts[zk.circuits.<circuit>.verifierContract].path`.
- The build hint and the `ctg zk invoke --embed-vk` check use that same path, so they name the right contract.
- An incomplete setup fails **before** compiling, with `CAATINGA_INVALID_CONFIG` and a hint that names the field to
  set. This covers a circuit with no `verifierContract` and a verifier crate with no `src/` directory.
- `docs/zk.md` explains where the key goes and that each embedded key needs its own verifier crate.

### How it was tested

- Colocated tests in `build-circuit.test.ts`, `zk-build.command.test.ts`, `zk-invoke.command.test.ts` and
  `invoke-verifier-trap.test.ts`.
- An end-to-end run with real Circom 2.1.9 and snarkjs 0.7.5, with three circuits and three verifier crates. One crate
  is configured with an absolute path. We ran it on 3.14.2 and again on the 3.16.0 branch, with the same result
  ([3.16.0 log](evidence/3.16.0/A-334-multi-circuit.log), [3.14.2 log](evidence/3.14.2/334-local-multi-circuit.log),
  [script](evidence/3.14.2/repro/334-multi-circuit-local.sh)):
  - each key went to its own crate, and snarkjs verified all three proofs;
  - after rebuilding one circuit, only its own `vk.rs` hash changed;
  - the other two keys, and a sentinel file at the old default path, kept the same hash;
  - both invalid setups exited with code 1 and created no artifacts.
- No network calls and no deploys.

### Decisions and limitations

- **Public interface (needs maintainer approval).** `BuildCircuitOptions` gains an optional `verifierPath`, and
  `embeddedVkSourcePath` gains an optional argument. Both are exported by `@caatinga/zk`. Direct API calls that omit
  them keep the old default path, so existing callers do not change.
- **Shared crates.** Circuits configured with the same verifier crate still share one `vk.rs`. We document this rather
  than add a new rule.

### Who it helps

Anyone with more than one circuit. A project usually reaches that point after its first verifier is already deployed,
which is exactly when an overwritten key costs the most.

---

## 2. `ctg smoke` failed checks that `ctg wire` passed (friction item 14)

**PR:** [#403](https://github.com/Dione-b/caatinga/pull/403) · friction log item 14

### Where Colofon hit it

Colofon checks its wiring after every deploy: the registry, trigger and vault must point to each other. Those checks live
in `postDeployRead`, as `{ matcher: "contains", value: "${contracts.trigger.contractId}" }`. The docs say `ctg smoke`
reuses `postDeployRead` when there is no `smoke.reads`. On 1 December, the same checks that passed in `ctg wire` failed in
`ctg smoke`.

Workaround still in Colofon:
[`caatinga.config.ts:83-96`](https://github.com/ThaisFReis/colofon/blob/d7b4b7b/caatinga.config.ts#L83-L96). The
checks are written twice, once in object form for `wire` and once as quoted strings for `smoke`, with a comment that
points to item 14.

### What was wrong in Caatinga

`resolveSmokeExpect` in `packages/core/src/contracts/run-smoke.ts` only replaced `${…}` placeholders when `expect` was a
string. `run-post-deploy.ts` handles both forms. In object form, smoke compared the contract's real answer with the
literal text `${contracts.registry.contractId}`
([unit reproduction](evidence/3.14.2/14-smoke-main.log), [CLI](evidence/3.14.2/devex-local-smoke-cli.log)):

```
$ ctg wire --source alice      ✔ Wire complete
$ ctg smoke --source alice     ✖ vault.registry — expect failed   (exit 1)
```

### What could have happened to Colofon

A smoke check that fails while the deploy is healthy is worse than no check. In CI it blocks a correct release, and the
usual reaction is to switch the check off. Our workaround has a quieter cost: two copies of the same wiring checks that
can drift apart. After an upgrade, a wiring change could be checked by `wire` and skipped by `smoke`.

### What we changed

`resolveSmokeExpect` now resolves placeholders in `expect.value` too, and keeps the matcher. String expectations and
expectations without placeholders behave exactly as before.

### How it was tested

- A new colocated `run-smoke.test.ts` (five tests). The object-placeholder case failed on the base
  ([red](evidence/3.14.2/devex-local-red.log)) and passes with the fix ([green](evidence/3.14.2/devex-local-green.log)).
- The same config was run through the built CLI on the base and on the fix. The base failed with exit 1 and the fix
  passed with exit 0 ([log](evidence/3.14.2/devex-local-smoke-cli.log)).

### Decisions and limitations

- The CLI comparison used a mocked Stellar CLI, so no RPC call was made. The unit test runs the real resolution code.
- No config format or public API changes.

### Who it helps

Anyone who follows the documented path of defining reads once in `postDeployRead` and letting `ctg smoke` reuse them,
which is what multi-contract projects do.

---

## 3. Contract errors reached the app with no number (friction item 17)

**PR:** [#402](https://github.com/Dione-b/caatinga/pull/402) · friction log item 17

### Where Colofon hit it

On 4 December we moved Colofon's web app to `@caatinga/client`. The app explains contract errors to heirs and guardians
in Portuguese and English, using a table keyed by contract error number. Examples are `#307` "You have already
confirmed." and `#308` "Guardian confirmations are still missing."
([`app/src/domain.ts:85-122`](https://github.com/ThaisFReis/colofon/blob/d7b4b7b/app/src/domain.ts#L85-L122)). Through
the client, every contract error arrived as:

```
Simulation for "registry.get_plan" returned a contract error: .
```

The message had no number, and `cause.message` was empty.

Workaround still in Colofon:
[`app/src/contracts.ts:23-25`](https://github.com/ThaisFReis/colofon/blob/d7b4b7b/app/src/contracts.ts#L23-L25). We
catch `CAATINGA_XDR_RESULT_FAILED` and assume `#202` (plan not found). That only works because `get_plan` has a single
possible error.

### What was wrong in Caatinga

The Stellar SDK builds the error message from the Rust variant's doc comment and keeps only `{ message }`. With no doc
comment, the message is empty, and `normalizeSimulationValue` in `packages/client` turned it into `"…: ."`. None of the
`#[contracterror]` enums in Caatinga's own templates had doc comments, so a project that starts from a template hits
this on its first error. Reproduced with the SDK's real `Spec` and `AssembledTransaction.parseError` path
([log](evidence/3.14.2/17-contract-error-main.log)):

```
message: "Simulation for \"vault.claim\" returned a contract error: ."
code:    CAATINGA_XDR_RESULT_FAILED
cause:   {"message":""}
```

### What could have happened to Colofon

The workaround only covers one read. In the claim and confirmation flows, where a method can fail for several reasons,
the app could not tell "already paid" from "too early" or "missing confirmations". The person would see a message that
says nothing at the moment they are dealing with an inheritance. Any retry logic built on the error number would have
nothing to read.

### What we changed

- When the variant is undocumented, the client now says so and includes the number (`#3`) whenever the SDK's error
  table identifies the entry unambiguously.
- The hint now tells the developer to add a doc comment to the variant.
- Documented variants keep their existing message. The error code (`CAATINGA_XDR_RESULT_FAILED`) and the original
  `cause` are unchanged.
- The `react-vite-counter` template's `CounterError::Overflow` gets a doc comment, so new projects start with a readable
  error.

### How it was tested

The colocated `transaction-simulate.test.ts` now includes the undocumented case built from the SDK's own error types.
It failed on the base ([red](evidence/3.14.2/devex-client-red.log)) and passes with the fix
([green](evidence/3.14.2/devex-local-green.log)).

### Decisions and limitations

- The number is shown only when the SDK's error table gives a single match. Several undocumented variants can share an
  identical empty entry. In that case the client says the error is undocumented and points to the enum, rather than
  guess a number.
- The ZK verifier templates' `Groth16Error` is left out of this PR, because #399 is changing those files. Their doc
  comments can follow once #399 is merged.

### Who it helps

Every app that uses `@caatinga/client`, starting with apps generated from Caatinga's own templates. Errors become
something an interface can act on, instead of a blank message.

---

## 4. ZK onboarding: Poseidon parameters, the entry file and a broken tutorial command (friction items 7, 5 and 1)

**PR:** [#401](https://github.com/Dione-b/caatinga/pull/401) · friction log items 7, 5 and 1

### Where Colofon hit it

All three are dated 1 December, the first day of building Colofon's heir-membership circuit:

- **Item 7, which cost a day.** Colofon proves that an heir belongs to a Merkle tree. The tree is built off-chain and
  the circuit recomputes the root. We started with circomlib's Poseidon and its JavaScript twin, circomlibjs. The
  circuit compiled for BLS12-381 without a warning, but the roots never matched. circomlib's Poseidon uses BN254
  parameters. Colofon now ships a BLS12-381 Poseidon
  ([`circuits/heir_membership/main.circom:8`](https://github.com/ThaisFReis/colofon/blob/d7b4b7b/circuits/heir_membership/main.circom#L8),
  from `poseidon-bls12381-circom`), paired with the `soroban-poseidon` crate off-chain
  ([`tools/heir-tree/Cargo.toml:12`](https://github.com/ThaisFReis/colofon/blob/d7b4b7b/tools/heir-tree/Cargo.toml#L12)).
- **Item 5.** `docs/config.md` described `path` as a "directory containing `.circom` files". The build only compiles
  `<path>/main.circom`, and we found that by reading the source (`CIRCUIT_ENTRY_FILE`). Every Colofon circuit is now
  named `main.circom`, with helpers included next to it.
- **Item 1.** The ZK tutorial says to run `ctg zk estimate verify`, which does not exist. Colofon's cost docs use the
  real command, `ctg estimate verify`.

### What was wrong in Caatinga

- **Item 7.** The same `Poseidon(2)([1, 2])` gives a different hash depending on the curve, with no warning
  ([log](evidence/3.14.2/7-poseidon-bls-vs-bn254.log)). Caatinga's docs did not mention Poseidon or circomlib anywhere.

  ```
  -p bls12381 (what ctg zk build uses): 456009444…568185
  -p bn128:                             785320012…813530
  circomlibjs@0.1.7 poseidon([1,2]):    785320012…813530
  ```

- **Item 1.** `npx ctg zk estimate verify main` fails with `error: unknown command 'estimate'`
  ([log](evidence/3.14.2/1-3-main.log)).
- **Item 5.** A circuit not named `main.circom` fails with `CAATINGA_COMMAND_FAILED`. The real reason only shows up in
  raw circom output ([log](evidence/3.14.2/5-entry-file-main.log)).

### What could have happened to Colofon

Item 7 is the serious one. If the off-chain tree and the circuit disagree, no heir can ever produce a proof that the
contract accepts, and the inheritance cannot be claimed. We found it before deploying. A team that tests only with
fixtures generated by the circuit itself would find it only when the first real heir tried to claim.

### What we changed

- `docs/zk.md` gets a new section, "Hashes shared between a circuit and application". It explains that
  circomlib/circomlibjs Poseidon uses BN254 parameters. It says to use a BLS12-381 parameter set on both sides and to
  compare a known input and digest before building trees or proofs.
- `docs/config.md` now says that `path` is the directory containing the entry point `main.circom`.
- `docs/tutorials/zk-project.md` uses `ctg estimate verify`. We checked it against `ctg estimate verify --help`.

### Decisions and limitations

- Documentation only. We describe the parameter mismatch and how to check for it, rather than endorse a specific
  third-party library in Caatinga's docs.
- A dedicated CLI error for a missing `main.circom` would be better than the raw circom output. That is a behavior
  change, and we left it for a follow-up issue.

### Who it helps

Anyone writing their first circuit that hashes data, which covers allowlists, voting and nullifiers: most of the ZK
use cases Caatinga's own docs list.

---

## Not included, and why

- **#339 (the verifier accepts `x + r`).** We hit this in Colofon's nullifier and had a local fix. PR #399, opened by
  another contributor, takes the same approach, so a second PR would only add review work.
- **Friction items still open without a fix in this submission** (for example 21: after a network reset, `ctg deploy`
  reports success when nothing was deployed). These stay in the friction log, and some will be filed as issues.
