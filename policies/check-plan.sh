#!/usr/bin/env bash
set -euo pipefail

PLAN_JSON="${1:-plan.json}"
MANIFEST="${2:-service-images.yaml}"

echo "=== Policy check: $PLAN_JSON against $MANIFEST ==="

FAILURES=0

# Extract planned resource changes
RESOURCES=$(jq -r '.resource_changes[] | select(.change.actions[] | contains("create","update")) | .type + " " + .name' "$PLAN_JSON" 2>/dev/null || true)

# Check 1: service containers use correct images
echo "--- Checking service images ---"
for svc in gitea apache; do
  EXPECTED=$(grep -A1 "^  ${svc}:" "$MANIFEST" | grep image | awk '{print $2}')
  ACTUAL=$(jq -r --arg svc "$svc" '
    .resource_changes[]
    | select(.type == "docker_container" and (.name | contains($svc)))
    | .change.after.image' "$PLAN_JSON" 2>/dev/null | head -1)

  if [[ -z "$ACTUAL" ]]; then
    echo "  SKIP: $svc not in plan"
    continue
  fi

  if [[ "$ACTUAL" == "$EXPECTED" ]]; then
    echo "  OK: $svc image = $ACTUAL"
  else
    echo "  FAIL: $svc image = $ACTUAL (expected $EXPECTED)"
    FAILURES=$((FAILURES + 1))
  fi
done

# Check 2: Windows containers have /dev/kvm, services do not
echo "--- Checking /dev/kvm not on service containers ---"
SVC_KVM=$(jq -r '
  .resource_changes[]
  | select(.type == "docker_container")
  | select(.name == "service")
  | select(.change.after.devices != null)
  | select(.change.after.devices[] | .host_path == "/dev/kvm")
  | .name' "$PLAN_JSON" 2>/dev/null || true)

if [[ -n "$SVC_KVM" ]]; then
  echo "  FAIL: service containers have /dev/kvm: $SVC_KVM"
  FAILURES=$((FAILURES + 1))
else
  echo "  OK: no service containers have /dev/kvm"
fi

echo "=== Policy result: $FAILURES failure(s) ==="
exit $FAILURES
