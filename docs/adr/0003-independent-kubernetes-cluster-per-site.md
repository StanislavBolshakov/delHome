# ADR 0003: Independent Kubernetes clusters, at least one per site

- **Status:** accepted, amended 2026-12-28
- **Date:** 2026-12-24

## Context

The lab spans several home sites. Links between the sites are not always
available and do not offer the latency that quorum-based systems need. A site
can host more than one k3s installation: for example an AMD64 machine with
dedicated storage today and an ARM64 single-board computer later. The hardware
differs between sites and between machines.

## Decision

Every k3s installation is an independent cluster, whatever site it stands on.

- Each cluster has its own embedded etcd, its own Flux installation and its own
  age key.
- No etcd, control plane or storage cluster is shared between clusters, on the
  same site or on different ones.
- A cluster of one machine is still a cluster. Machines join an existing
  cluster as nodes only by a separate decision, because that changes the
  storage and failure behaviour of that cluster.
- In Git everything that belongs to one cluster is under
  `clusters/<site>/<cluster>/`: the manifests of Flux, `sync.yaml` with one
  Flux Kustomization per component, and one directory per component with its
  manifests and its encrypted secrets. The first cluster is `site-m117/prx-01`.
- Clusters share nothing, at runtime or in Git. A component lives in the
  directory of the cluster that runs it; a new cluster starts from a copy.
- Adding a cluster leaves every existing cluster untouched. No cluster is
  created before its hardware exists.

Amended 2026-12-28: a component was a base shared by every cluster and an
overlay per cluster. With one cluster the base and the overlay were folded
into the directory of the cluster; what a second cluster would share is a
question for the day there is one.

## Consequences

**Positive**

- A cluster can be upgraded, broken and repaired without consequences for any
  other.
- Each cluster stays as small as its hardware allows.

**Negative**

- Workloads do not fail over between clusters; recovering a cluster is a
  restore from backup.
- Replication of application data between clusters has to be solved by the
  applications themselves.
- There is one more cluster to maintain per machine, which GitOps keeps cheap
  but not free.
