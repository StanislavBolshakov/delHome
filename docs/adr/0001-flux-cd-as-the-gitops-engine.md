# ADR 0001: Flux CD as the GitOps engine

- **Status:** accepted
- **Date:** 2026-12-24

## Context

The desired state of every cluster lives in one Git repository. The clusters stand
in home networks that are not reachable from the Internet, so delivery has to
pull from Git rather than push into the clusters. Plain Kustomize
manifests are the primary format, Helm charts are the exception, and secrets
are encrypted with SOPS and must be decrypted as part of delivery.

## Decision

Use Flux CD, version 2, in its minimal form:

- `source-controller`, `kustomize-controller` and `helm-controller` are
  installed from the start, so that the first `HelmRelease` needs no change
  to Flux itself.
- No image automation and no web interface.
- The repository is read anonymously over HTTPS, so no GitHub credential exists
  inside a cluster.
- The component manifests are pinned in Git under
  `clusters/<site>/<cluster>/flux-system/` and are upgraded as one reviewed
  change.

## Consequences

**Positive**

- Strictly pull-based: no inbound access to a cluster is needed.
- Small footprint, native Kustomize support, SOPS decryption included.
- The exact controller version that runs in a cluster is visible in Git.

**Negative**

- Without a notification controller there is no webhook, so a change becomes
  visible to a cluster only at the next reconciliation interval.
- Upgrading Flux is a deliberate act: every cluster updates its pinned manifests
  separately.
