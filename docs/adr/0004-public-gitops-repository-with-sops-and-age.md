# ADR 0004: A public GitOps repository with SOPS and age

- **Status:** accepted, amended by [ADR 0005](0005-private-addresses-and-host-names-in-the-repository.md) for the addresses of the private ranges and the host names
- **Date:** 2026-12-24

## Context

The repository doubles as a public showcase of the architecture, which argues
for making it public. That is only acceptable if no secret and no real address
can ever leak into it, past or present, and if the clusters can read it without
holding a GitHub credential.

## Decision

Publish the repository and make the absence of secrets enforceable:

- Secrets exist only as SOPS-encrypted `kind: Secret` files named `*.sops.yaml`.
  Only the values under `data` and `stringData` are encrypted; names, structure
  and metadata are readable and must therefore stay free of sensitive
  information.
- Every cluster has its own age key. Recipients use the post-quantum hybrid
  format of age (ML-KEM-768 with X25519), which needs age 1.3.0 or newer to
  decrypt. The private key lives in a Secret in the `flux-system` namespace of
  its cluster and in an offline copy held by the operator. It never enters Git.
- `.sops.yaml` has one creation rule per cluster and no fallback rule, so a file
  cannot be encrypted until the cluster it belongs to has a key.
- Flux pulls over anonymous HTTPS. No GitHub credential is stored in a cluster.
- Documentation uses RFC 5737 addresses, RFC 3849 addresses and `example.com`
  names only.
- Gitleaks scans every push and pull request in CI, together with the full
  history. Its rules cover secret formats, real addresses and private-use
  host names.

## Consequences

**Positive**

- The cluster holds no credential for GitHub, and Git is enough to rebuild.
- The architecture is inspectable, and the guarantees are visible in the
  repository itself.

**Negative**

- Encryption protects values only; a careless key name or label is public.
- Keeping real addresses out is a discipline enforced by scanners, not by
  encryption.
- Scanning runs in CI, after a push: it finds a secret in the history of a
  branch, it does not keep the secret out of the repository.
- A post-quantum recipient adds about two kilobytes of metadata to every
  encrypted file.
