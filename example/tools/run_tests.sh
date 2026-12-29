#!/usr/bin/env bash
# Without a target, run only resource and local Hypium checks.
# Supplying an emulator ID also installs the unsigned sample and its test module on that emulator.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [[ $# -gt 1 || "${1:-}" == --help ]]; then
  echo 'Usage: tools/run_tests.sh [emulator-target-from-hdc-list-targets]'
  exit 2
fi

# aa test can exit with status 0 even when a test case failed. Check Hypium's own result.
check_results() {
  node - "$1" <<'JS'
const report = require('node:fs').readFileSync(process.argv[2], 'utf8')
const result = /Tests run:\s*(\d+),\s*Failure:\s*(\d+),\s*Error:\s*(\d+),\s*Pass:\s*(\d+),\s*Ignore:\s*(\d+)/.exec(report)
if (!result || +result[1] === 0 || +result[2] || +result[3] || +result[5] || +result[4] !== +result[1]) {
  console.error('Missing or unsuccessful Hypium summary')
  process.exit(1)
}
console.log(result[0])
JS
}

node tools/check_resources.mjs
ohpm install --all
options=(--mode module -p product=default -p buildMode=debug --no-daemon)
hvigorw test -p module=entry@default "${options[@]}"
check_results entry/.test/default/intermediates/test/coverage_data/test_result.txt
if [[ -z "${1:-}" ]]; then exit 0; fi

target="$1"
device() { hdc -t "$target" "$@"; }
if [[ "$(device shell param get const.product.model | tr -d '[:space:]')" != emulator ]]; then
  echo 'Select a DevEco emulator. This script does not install on physical devices.' >&2
  exit 1
fi
hvigorw assembleHap -p module=entry@default "${options[@]}"
hvigorw assembleHap -p module=entry@ohosTest "${options[@]}"
output=entry/build/default/outputs
log="$(mktemp "${TMPDIR:-/tmp}/atomic-tests.XXXXXXXX")"
trap 'rm -f -- "$log"' EXIT
device install -r "$output/default/entry-default-unsigned.hap" "$output/ohosTest/entry-ohosTest-unsigned.hap" | tee "$log"
grep -q 'install bundle successfully' "$log"
device shell aa test -b com.tencent.atomicapiexample.live -m entry_test \
  -s unittest OpenHarmonyTestRunner -w 60000 | tee "$log"
grep -q 'TestFinished-ResultCode: 0' "$log"
check_results "$log"
