#!/usr/bin/env bash
#
# install-tools.sh - install the administrative toolset of the delhome
# workstation into a user-owned directory (~/.local/bin by default).
#
# Constraints:
#   * Linux only (WSL2); AMD64 and ARM64; no Windows binaries.
#   * No sudo, no package managers, no daemons, no "curl | bash".
#   * Versions and SHA-256 digests are pinned below, and nothing is executed
#     before its digest is verified. Digests are copied from the checksum files
#     published with the upstream releases, except for age: it publishes Sigsum
#     proofs instead (see SIGSUM.md in the age repository), so its digests were
#     computed from the official release artifacts.
#   * Idempotent: a tool already present at the pinned version is left
#     untouched; anything else is replaced atomically after verification.
#   * Upgrading a tool is a reviewed change of its version and digests in this
#     file. This is deliberate: a version bump that is not accompanied by the
#     digests of the new release must fail loudly instead of installing an
#     unverified binary.
#
# Usage:
#   bootstrap/workstation/install-tools.sh [--dir DIR] [--only TOOL[,TOOL...]]
#
# Environment:
#   INSTALL_DIR   target directory (default: ~/.local/bin)

FLUX_VERSION="2.10.2"
# Keep kubectl on the minor version of the managed Kubernetes clusters.
KUBECTL_VERSION="1.37.4"
SOPS_VERSION="3.13.3"
AGE_VERSION="1.4.0"
KUSTOMIZE_VERSION="5.8.3"
GITLEAKS_VERSION="8.30.1"

declare -A SHA256_AMD64=(
  [kubectl]="dbb78632a3ce9f64c5dbe98bf4200d3063ef67f806745cdf95caf0e1497f4ca8"
  [flux]="bb8d4e122bbd22224ecbbd519e0ef65d74e2468410f4293ad56926d1db769544"
  [sops]="e5bec3346a873ae91d871550f3e698c1aad962aff462a080e40f25fde17fef6b"
  [age]="63d2f666efd5456eff86c956449ecb322f2b6eb6c5a5af4714ebb318650867cd"
  [kustomize]="cb9e31198d3f63b44848bd0afc4c8efc56e6cfef9c93a4a39a211940e6decd61"
  [gitleaks]="551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb"
)
declare -A SHA256_ARM64=(
  [kubectl]="266da77a984d697e61062c7e37ddfee81b95804913ea7e564a9188a04784d871"
  [flux]="08465ab8689552fa14cf595e83ce643f2a8576eb8b01251d7d7e5604302a82c6"
  [sops]="53b0abacd38ef1b12a66d6c100956691b9cefce018d91f81e73ddf7438b94d77"
  [age]="2d6f8a8c3eb30f365103993601a71fce71e57eeccf6a4c43c42192f899eab436"
  [kustomize]="9867b76482cfc6d25b546abc1d2b5a32bd137505aba640649b4b378f64f6d68f"
  [gitleaks]="e4a487ee7ccd7d3a7f7ec08657610aa3606637dab924210b3aee62570fb4b080"
)

declare -A VERSION=(
  [kubectl]="$KUBECTL_VERSION"
  [flux]="$FLUX_VERSION"
  [sops]="$SOPS_VERSION"
  [age]="$AGE_VERSION"
  [kustomize]="$KUSTOMIZE_VERSION"
  [gitleaks]="$GITLEAKS_VERSION"
)
# Arguments passed to a binary to print its version.
declare -A VERSION_ARG=(
  [kubectl]="version --client"
  [flux]="version --client"
  [sops]="--version"
  [age]="--version"
  [kustomize]="version"
  [gitleaks]="version"
)
# Binaries provided by each tool; the first one is asked for the version.
declare -A FILES=(
  [kubectl]="kubectl"
  [flux]="flux"
  [sops]="sops"
  [age]="age age-keygen"
  [kustomize]="kustomize"
  [gitleaks]="gitleaks"
)
TOOLS=(kubectl flux sops age kustomize gitleaks)

set -Eeuo pipefail

log() { printf '==> %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<EOF
Usage: bootstrap/workstation/install-tools.sh [--dir DIR] [--only TOOL[,TOOL...]]

Installs pinned Linux binaries (${TOOLS[*]}) into DIR (default: ~/.local/bin)
without sudo. Tools already present at their pinned version are left untouched.
EOF
  exit "${1:-0}"
}

detect_arch() {
  case "$(uname -s):$(uname -m)" in
    Linux:x86_64 | Linux:amd64) echo amd64 ;;
    Linux:aarch64 | Linux:arm64) echo arm64 ;;
    *) die "unsupported platform '$(uname -s) $(uname -m)': Linux AMD64/ARM64 only" ;;
  esac
}

digest() {
  local -n digests="SHA256_${ARCH^^}"
  printf '%s' "${digests[$1]}"
}

# fetch URL DEST DIGEST: download over HTTPS only and verify the payload.
fetch() {
  local url=$1 dest=$2 digest=$3
  curl --fail --silent --show-error --location \
    --proto '=https' --proto-redir '=https' --tlsv1.2 \
    --retry 3 --retry-delay 2 --connect-timeout 15 --max-time 900 \
    --output "$dest" "$url"
  printf '%s  %s\n' "$digest" "$dest" | sha256sum --check --quiet - \
    || die "SHA-256 mismatch for $(basename "$dest")"
}

# install_file SRC DEST: put a verified binary in place without a partial state.
install_file() {
  chmod 0755 "$1"
  mv -f "$1" "$2"
}

# at_version TOOL: true if the tool is installed and reports the pinned version.
at_version() {
  local tool=$1 first=""
  read -r first _ <<<"${FILES[$tool]}"
  local file
  for file in ${FILES[$tool]}; do
    [[ -x "$INSTALL_DIR/$file" ]] || return 1
  done
  local out
  out=$("$INSTALL_DIR/$first" ${VERSION_ARG[$tool]} 2>&1) || return 1
  [[ "$out" == *"${VERSION[$tool]}"* ]]
}

install_kubectl() {
  fetch "https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/${ARCH}/kubectl" \
    "$WORK/kubectl" "$(digest kubectl)"
  install_file "$WORK/kubectl" "$INSTALL_DIR/kubectl"
}

install_flux() {
  fetch "https://github.com/fluxcd/flux2/releases/download/v${FLUX_VERSION}/flux_${FLUX_VERSION}_linux_${ARCH}.tar.gz" \
    "$WORK/flux.tar.gz" "$(digest flux)"
  tar -xzf "$WORK/flux.tar.gz" -C "$WORK" flux
  install_file "$WORK/flux" "$INSTALL_DIR/flux"
}

install_sops() {
  fetch "https://github.com/getsops/sops/releases/download/v${SOPS_VERSION}/sops-v${SOPS_VERSION}.linux.${ARCH}" \
    "$WORK/sops" "$(digest sops)"
  install_file "$WORK/sops" "$INSTALL_DIR/sops"
}

install_age() {
  fetch "https://github.com/FiloSottile/age/releases/download/v${AGE_VERSION}/age-v${AGE_VERSION}-linux-${ARCH}.tar.gz" \
    "$WORK/age.tar.gz" "$(digest age)"
  tar -xzf "$WORK/age.tar.gz" -C "$WORK" age/age age/age-keygen
  install_file "$WORK/age/age" "$INSTALL_DIR/age"
  install_file "$WORK/age/age-keygen" "$INSTALL_DIR/age-keygen"
}

install_kustomize() {
  fetch "https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize%2Fv${KUSTOMIZE_VERSION}/kustomize_v${KUSTOMIZE_VERSION}_linux_${ARCH}.tar.gz" \
    "$WORK/kustomize.tar.gz" "$(digest kustomize)"
  tar -xzf "$WORK/kustomize.tar.gz" -C "$WORK" kustomize
  install_file "$WORK/kustomize" "$INSTALL_DIR/kustomize"
}

install_gitleaks() {
  local platform
  [[ "$ARCH" == amd64 ]] && platform=x64 || platform=arm64
  fetch "https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}/gitleaks_${GITLEAKS_VERSION}_linux_${platform}.tar.gz" \
    "$WORK/gitleaks.tar.gz" "$(digest gitleaks)"
  tar -xzf "$WORK/gitleaks.tar.gz" -C "$WORK" gitleaks
  install_file "$WORK/gitleaks" "$INSTALL_DIR/gitleaks"
}

main() {
  local only="" tool dep
  while (($#)); do
    case $1 in
      --dir) [[ -n ${2:-} ]] || usage 1; INSTALL_DIR=$2; shift 2 ;;
      --only) [[ -n ${2:-} ]] || usage 1; only=$2; shift 2 ;;
      -h | --help) usage 0 ;;
      *) printf 'unknown argument: %s\n\n' "$1" >&2; usage 1 ;;
    esac
  done
  INSTALL_DIR=${INSTALL_DIR:-"$HOME/.local/bin"}

  ARCH=$(detect_arch)
  for dep in curl tar sha256sum; do
    command -v "$dep" >/dev/null 2>&1 || die "missing dependency: $dep"
  done
  mkdir -p -- "$INSTALL_DIR"
  [[ -w "$INSTALL_DIR" ]] || die "$INSTALL_DIR is not writable; this script never uses sudo"
  INSTALL_DIR=$(cd "$INSTALL_DIR" && pwd)

  local selected=("${TOOLS[@]}")
  if [[ -n "$only" ]]; then
    IFS=, read -r -a selected <<<"$only"
    for tool in "${selected[@]}"; do
      [[ -n ${VERSION[$tool]:-} ]] || die "unknown tool: $tool (known: ${TOOLS[*]})"
    done
  fi

  # Scratch space lives next to the target so that replacement is a rename.
  WORK=$(mktemp -d "$INSTALL_DIR/.install-tools.XXXXXX")
  trap 'rm -rf -- "$WORK"' EXIT

  for tool in "${selected[@]}"; do
    if at_version "$tool"; then
      log "$tool ${VERSION[$tool]} already installed"
    else
      log "installing $tool ${VERSION[$tool]} (linux/$ARCH)"
      "install_$tool"
    fi
  done

  log "verifying installed binaries"
  local file resolved status=0
  for tool in "${selected[@]}"; do
    at_version "$tool" || { printf 'error: %s does not report version %s\n' "$tool" "${VERSION[$tool]}" >&2; status=1; }
    for file in ${FILES[$tool]}; do
      resolved=$(command -v "$file" || true)
      if [[ "$resolved" != "$INSTALL_DIR/$file" ]]; then
        printf 'warning: %s resolves to %s instead of %s (check PATH)\n' \
          "$file" "${resolved:-nothing}" "$INSTALL_DIR/$file" >&2
      fi
    done
  done
  exit "$status"
}

main "$@"
