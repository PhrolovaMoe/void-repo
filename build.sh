#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
VOID_PACKAGES="${ROOT}/../void-packages"
SRCPKGS="${ROOT}/srcpkgs"

if [[ ! -x "${VOID_PACKAGES}/xbps-src" ]]; then
    echo "error: void-packages not found at ${VOID_PACKAGES}" >&2
    exit 1
fi

if [[ ! -d "${SRCPKGS}" ]]; then
    echo "error: srcpkgs directory not found at ${SRCPKGS}" >&2
    exit
fi

if [[ $# -gt 0 ]]; then
    packages=("$@")
else
    mapfile -t packages < <(
        find "${SRCPKGS}" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort
    )
fi

if [[ ${#packages[@]} -eq 0 ]]; then
    echo "nothing to build"
    exit 0
fi

for pkg in "${packages[@]}"; do
    src="${SRCPKGS}/${pkg}"
	dst="${VOID_PACKAGES}/srcpkgs/${pkg}"

	if [[ ! -f "${src}/template" ]]; then
		echo "error: ${pkg} has no template" >&2
		exit 1
	fi

	if [[ -L "${dst}" ]]; then
		rm -- "${dst}"
	elif [[ -e "${dst}" ]]; then
		echo "error: ${dst} already exists in void-packages" >&2
		exit 1
	fi

	cp -a -- "${src}" "${dst}"
done

cd "${VOID_PACKAGES}"

if [[ ! -d masterdir ]]; then
    echo "initialising xbps-src..."
    ./xbps-src binary-bootstrap
fi

for pkg in "${packages[@]}"; do
    echo
    echo "==> building ${pkg}"
    ./xbps-src pkg "${pkg}"
done

echo
echo "built packages are in:"
echo "${VOID_PACKAGES}/hostdir/binpkgs"
