# ADR 0002: Local Path Provisioner instead of a CSI driver

- **Status:** accepted
- **Date:** 2026-12-24

## Context

The cluster `prx-01` at the site `site-m117` runs on a single node with two
node-local virtual disks: a small fast one and a large slow one, both formatted
with ext4 and mounted by UUID. Kubernetes must not start before both disks are
mounted. Workloads need two storage tiers with different performance and
capacity. There is no second node to replicate to, and storage clusters that
span machines or sites are ruled out.

## Decision

Keep [Rancher local-path-provisioner](https://github.com/rancher/local-path-provisioner)
as the only storage system:

- It is deployed from its upstream manifest, pinned to one version, extended
  with the storage classes of the cluster. It is not replaced by a Helm chart.
- Three storage classes exist (`nvme`, `hdd`, `local-path`) and none is the
  default, so every claim names its tier explicitly.
- The two data classes use the `Retain` reclaim policy: deleting a claim never
  deletes data.
- The provisioner is managed by Flux like any other component, with two
  exceptions that reflect its role: its Kustomization never prunes and never
  forces, and the data directories are outside of what Flux touches.

## Consequences

**Positive**

- One small deployment, no CRDs, no operators.
- Every volume is a plain directory on a known disk, which makes placement
  visible and backups straightforward.
- Adopting the existing deployment under Flux does not restart or recreate it.

**Negative**

- Volumes are bound to the node. A node loss means restoring from backup, not
  rescheduling.
- `Retain` keeps a directory when its claim is deleted. It does not protect
  the directory from a failing disk, and nothing in this repository copies it.
- The capacity of a claim is not enforced: a volume grows until its disk is
  full.
- No snapshots, clones or volume expansion.
- Provisioned directories are created as root on the node.
