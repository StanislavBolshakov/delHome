# delHome

GitOps infrastructure for a home lab: every k3s cluster pulls its desired state
from this repository with [Flux](https://fluxcd.io).

```mermaid
flowchart LR
  OPS["Workstation<br/>kubectl · flux · sops · gitleaks"]
  REPO[("GitHub<br/>manifests, SOPS-encrypted secrets")]
  subgraph CL["k3s cluster"]
    FLUX["Flux"]
    INFRA["one directory per component"]
  end
  OPS -->|"git push"| REPO
  OPS -->|"kubectl"| CL
  REPO -. "anonymous HTTPS" .-> FLUX
  FLUX --> INFRA
```

## Stack

| Concern | Choice |
|---|---|
| Cluster | k3s |
| GitOps | Flux CD |
| Manifests | Kustomize; Helm charts through `HelmRelease` |
| Secrets | SOPS + age, one key per cluster |
| Service addresses | MetalLB, layer 2 |
| Ingress | Traefik: one entry point inside, one outside |
| Publishing | HOMIE: an `Exposure` makes the route and the DNS records |
| Scanning | Gitleaks |
| Dependency updates | Renovate |

## Layout

```
clusters/<site>/<cluster>/               everything that belongs to one cluster:
                                         sync.yaml, one Flux Kustomization per component,
                                         and one directory per component
bootstrap/workstation/                                  pinned installer for the tools
bootstrap/k3s/                                          configuration of a node
docs/                                                   bootstrap, databases, disaster recovery, Ferrofin, Forgejo, HOMIE, Immich, Scryer, Transmission, decisions
```

## Workstation

```sh
git clone https://github.com/StanislavBolshakov/delHome.git
cd delHome
bootstrap/workstation/install-tools.sh
```

The script installs pinned `kubectl`, `flux`, `sops`, `age`, `kustomize` and
`gitleaks` into `~/.local/bin` without sudo.
