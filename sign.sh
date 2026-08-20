#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
VOID_PACKAGES="${ROOT}/../void-packages"

REPO_ROOT="${VOID_PACKAGES}/hostdir/binpkgs"
KEY="${XBPS_SIGNING_KEY:-${HOME}/.config/xbps/repository.pem}"
SIGNED_BY="${XBPS_SIGNED_BY:-Phrolova\'s Void Linux repository}"

if [[ ! -d "${REPO_ROOT}" ]]; then
	echo "error: repository root not found at ${REPO_ROOT}" >&2
	exit 1
fi

if [[ ! -f "${KEY}" ]]; then
	echo "error: signing key not found at ${KEY}" >&2
	echo "set XBPS_SIGNING_KEY to override the location" >&2
	exit 1
fi

if ! command -v xbps-rindex >/dev/null 2>&1; then
	echo "error: xbps-rindex is not installed" >&2
	exit 1
fi

mapfile -t repositories < <(
	find "${REPO_ROOT}" \
		-type f \
		-name '*-repodata' \
		-printf '%h\n' |
	sort -u
)

if [[ ${#repositories[@]} -eq 0 ]]; then
	echo "error: no XBPS repositories found under ${REPO_ROOT}" >&2
	exit 1
fi

signed_packages=0

for repo in "${repositories[@]}"; do
	echo
	echo "==> signing repository:"
	echo "    ${repo}"

	xbps-rindex \
		--sign \
		--signedby "${SIGNED_BY}" \
		--privkey "${KEY}" \
		"${repo}"

	shopt -s nullglob
	packages=("${repo}"/*.xbps)
	shopt -u nullglob

	if [[ ${#packages[@]} -eq 0 ]]; then
		echo "    no packages found, skipping package signatures"
		continue
	fi

	echo "    signing ${#packages[@]} package(s)..."

	xbps-rindex \
		--sign-pkg \
		--privkey "${KEY}" \
		"${packages[@]}"

	((signed_packages += ${#packages[@]}))
done

echo
echo "done."
echo "repositories signed: ${#repositories[@]}"
echo "packages signed:     ${signed_packages}"
