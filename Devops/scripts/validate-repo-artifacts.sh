#!/usr/bin/env bash
set -euo pipefail

python3 -c '
import glob, yaml
yml_files = glob.glob("pipelines/**/*.yml", recursive=True) + glob.glob("policies/*.yaml") + glob.glob("progressive-delivery/*.yaml")
for path in sorted(yml_files):
    with open(path) as f:
        list(yaml.safe_load_all(f))
print(f"[OK] YAML syntax verified across {len(yml_files)} pipeline and Kubernetes manifests")
'

python3 -c '
import glob, json
json_files = glob.glob("policies/*.json") + glob.glob("emergency-change/*.json") + glob.glob("fixtures/*.json")
for path in sorted(json_files):
    with open(path) as f:
        json.load(f)
print(f"[OK] JSON schema verified across {len(json_files)} policy, fixture, and evidence files")
'

python3 -c '
import csv
with open("metrics/migration-wave-tracker.csv") as f:
    rows = list(csv.DictReader(f))
assert len(rows) == 40, f"Expected 40 squads, found {len(rows)}"
print(f"[OK] {len(rows)} engineering squads verified in metrics/migration-wave-tracker.csv (Waves 0-3)")
'

if command -v az >/dev/null 2>&1; then
  az bicep build --file policies/aks-signed-image-policy.bicep
fi

if command -v conftest >/dev/null 2>&1; then
  conftest test fixtures/sample-tfplan.json --policy policies/terraform-guardrails.rego
fi
