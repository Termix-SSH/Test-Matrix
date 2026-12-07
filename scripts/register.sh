#!/usr/bin/env bash
# Tells the Lab where this target is, then waits until the Lab says done or
# 90 minutes pass. Env: LAB_URL, LAB_RUN, LAB_TOKEN, TARGET, TARGET_SHELL,
# TARGET_PORT, LAB_PASSWORD, TARGET_HOME (unset on FreeBSD).
set -euo pipefail
case "$TARGET" in
  freebsd)
    os="FreeBSD $(ssh -o LogLevel=ERROR freebsd freebsd-version 2>/dev/null || echo unknown)"
    home=/home/labuser
    ;;
  macos-*)
    os="macOS $(sw_vers -productVersion)"
    home=$TARGET_HOME
    ;;
  *)
    os="$(. /etc/os-release && echo "$PRETTY_NAME")"
    home=$TARGET_HOME
    ;;
esac
body() {
  jq -n --arg run "$LAB_RUN" --arg token "$LAB_TOKEN" --arg target "$TARGET" \
    --arg os "$os" --arg arch "$(uname -m)" --arg shell "$TARGET_SHELL" \
    --arg port "${TARGET_PORT:-22}" --arg password "$LAB_PASSWORD" \
    --arg tree "$home/fixture" --arg runner "${RUNNER_NAME:-}" \
    --arg job "${GITHUB_SERVER_URL:-}/${GITHUB_REPOSITORY:-}/actions/runs/${GITHUB_RUN_ID:-}" \
    "{run:\$run, token:\$token, target:\$target, os:\$os, arch:\$arch,
      shell:\$shell, port:(\$port|tonumber), user:\"labuser\",
      password:\$password, tree:\$tree, sudo:\"nopasswd\", runner:\$runner, job:\$job}"
}
post() {
  curl -sS --max-time 20 -H 'content-type: application/json' --data @- "$LAB_URL/$1"
}

registered=""
for _ in $(seq 1 30); do
  if answer=$(body | post register) && jq -e '.ok == true' >/dev/null <<<"$answer"; then
    registered=1
    break
  fi
  echo "register: ${answer:-no answer}"
  sleep 10
done
[ -n "$registered" ] || { echo "::error::the Lab never took the registration"; exit 1; }
echo "registered $TARGET ($os) with the Lab"

deadline=$(($(date +%s) + 90 * 60))
while [ "$(date +%s)" -lt "$deadline" ]; do
  sleep 20
  state=$(jq -n --arg run "$LAB_RUN" --arg token "$LAB_TOKEN" --arg target "$TARGET" \
    '{run:$run, token:$token, target:$target}' | post poll | jq -r '.state // "unknown"' 2>/dev/null || echo "unreachable")
  case "$state" in
    done | gone) echo "the Lab says $state"; exit 0 ;;
    *) ;;
  esac
done
echo "90 minutes passed, stopping"
