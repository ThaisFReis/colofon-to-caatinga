#!/usr/bin/env bash
set -eu

baseline=${1:?Pass the built baseline checkout}
candidate=${2:?Pass the built candidate checkout}
scenario=$(mktemp -d)
trap 'rm -rf "$scenario"' EXIT
mkdir "$scenario/bin"

cat > "$scenario/caatinga.config.ts" <<'TS'
export default {
  project: "devex-smoke",
  defaultNetwork: "testnet",
  contracts: {
    registry: { path: "./contracts/registry", wasm: "./registry.wasm" },
    vault: { path: "./contracts/vault", wasm: "./vault.wasm", dependsOn: ["registry"] },
  },
  networks: { testnet: { rpcUrl: "http://127.0.0.1:9", networkPassphrase: "Test SDF Network ; September 2015" } },
  postDeployRead: [{
    contract: "vault",
    method: "registry",
    expect: { matcher: "contains", value: "${contracts.registry.contractId}" },
  }],
};
TS

node --input-type=module - "$candidate" "$scenario" <<'JS'
const [checkout, output] = process.argv.slice(2);
const { createInitialArtifacts, updateArtifact, writeArtifacts } =
  await import(`${checkout}/packages/core/dist/index.js`);
let artifacts = createInitialArtifacts("devex-smoke", { networks: ["testnet"] });
for (const [contract, digit] of [["registry", "5"], ["vault", "7"]]) {
  artifacts = updateArtifact(artifacts, "testnet", contract, {
    contractId: `C${digit.repeat(55)}`,
    wasmHash: "a".repeat(64),
    deployedAt: "2026-01-01T00:00:00Z",
    sourcePath: `./contracts/${contract}`,
    wasmPath: `./${contract}.wasm`,
    dependencies: [],
    resolvedDeployArgs: {},
  });
}
await writeArtifacts(artifacts, output);
JS

cat > "$scenario/bin/stellar" <<'MOCK'
#!/usr/bin/env bash
if [ "$1" = "--version" ]; then
  printf '%s\n' 'stellar 28.0.0'
elif [ "$1" = "keys" ] && [ "$2" = "address" ]; then
  printf '%s\n' 'GAAZI4TCR3TY5OJHCTJC2A4QSY6CJWJH5IAJTGKIN2ER7LBNVKOCCWN7'
elif [ "$1" = "contract" ] && [ "${3:-}" = "--help" ]; then
  printf 'Usage: stellar contract %s\n' "$2"
elif [ "$1" = "contract" ] && [ "$2" = "invoke" ]; then
  printf '%s\n' '"C5555555555555555555555555555555555555555555555555555555"'
else
  printf 'unexpected Stellar command: %s\n' "$*" >&2
  exit 2
fi
MOCK
chmod +x "$scenario/bin/stellar"
# The CLI prioritizes Cargo binaries over PATH. Inject the fixture at the
# process boundary so the real Stellar CLI and RPC are never called.
cat > "$scenario/mock-stellar.cjs" <<'JS'
const childProcess = require("node:child_process");
const { syncBuiltinESMExports } = require("node:module");
const path = require("node:path");
const spawn = childProcess.spawn;
childProcess.spawn = (file, ...args) =>
  spawn(file === "stellar" ? path.join(__dirname, "bin", "stellar") : file, ...args);
syncBuiltinESMExports();
JS
run_ctg() {
  local checkout=$1
  shift
  node --require "$scenario/mock-stellar.cjs" "$checkout/packages/cli/dist/index.js" "$@"
}
cd "$scenario"

echo 'Same fixture in both checkouts. Stellar CLI is mocked; no RPC call.'
printf '\nBaseline 3.14.2\n$ ctg wire --source alice\n'
run_ctg "$baseline" wire --source alice
printf '\n$ ctg smoke --source alice\n'
before=0
run_ctg "$baseline" smoke --source alice || before=$?
printf 'exit %s\n' "$before"
test "$before" -eq 1

printf '\nLocal fix\n$ ctg smoke --source alice\n'
run_ctg "$candidate" smoke --source alice
printf 'exit 0\n\n$ ctg estimate verify --help\n'
run_ctg "$candidate" estimate verify --help
