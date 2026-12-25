# Bootstrap

How a cluster of this repository is installed, in the order used for
`site-m117/prx-01`. Running the same steps again changes nothing.

## Node

1. Two data disks, formatted with ext4 and mounted by UUID:

   ```
   UUID=<disk> /data/nvme ext4 defaults,noatime 0 2
   UUID=<disk> /data/hdd  ext4 defaults,noatime 0 2
   ```

   The storage classes provision from `/data/nvme/pv` and `/data/hdd/pv`.

2. k3s `v1.37.4+k3s1`. The binary and the installer script are downloaded
   from the release and checked before anything runs. On `arm64` the file is
   `k3s-arm64` and is installed under the same name.

   | File | SHA-256 |
   |---|---|
   | `k3s` | `ad6b0a993104a25431e33689048daa021c446e0dbe084da22ab3efe4cea65107` |
   | `k3s-arm64` | `01b36617b995c4f796072a711c52eb82631cb7340e0de07884b80ff6125118f0` |
   | `install.sh` | `ed01f89fd977bf20ac1516bbebf8370bf3ddbaa55dac8aba610956a4c78cc00b` |

   ```sh
   release=https://github.com/k3s-io/k3s/releases/download/v1.37.4%2Bk3s1
   curl -fLO "$release/k3s"
   sha256sum k3s
   install -m 755 k3s /usr/local/bin/k3s
   curl -fLo install.sh "$release/install.sh"
   sha256sum install.sh
   INSTALL_K3S_SKIP_DOWNLOAD=true INSTALL_K3S_SKIP_ENABLE=true sh install.sh server
   ```

   `INSTALL_K3S_SKIP_ENABLE` leaves the service off, so that it starts once
   with its configuration in place.

3. Configuration, from `bootstrap/k3s/`:

   ```sh
   install -m 644 bootstrap/k3s/config.yaml /etc/rancher/k3s/config.yaml
   install -D -m 644 bootstrap/k3s/k3s.service.d/storage.conf \
     /etc/systemd/system/k3s.service.d/storage.conf
   systemctl daemon-reload
   ```

   The drop-in keeps k3s from starting before both data disks are mounted.

4. What identifies the machine is not in Git. Put it on the node, where k3s
   reads every `*.yaml` in `/etc/rancher/k3s/config.yaml.d/` after
   `config.yaml`:

   ```yaml
   node-name: <name>
   node-ip: <address>
   tls-san:
     - <name>
     - <address>
   ```

   The names and addresses in `tls-san` are the ones the kubeconfig of the
   workstation will point at.

5. Start and check:

   ```sh
   systemctl enable --now k3s
   kubectl get nodes
   ```

6. Kubeconfig for the workstation: copy `/etc/rancher/k3s/k3s.yaml`, point
   its server at the node and keep it readable by its owner only.

## Flux

```sh
flux install --version=v2.10.2 \
  --components=source-controller,kustomize-controller,helm-controller \
  --namespace=flux-system
grep -v '^#' keys.txt \
  | kubectl -n flux-system create secret generic sops-age --from-file=age.agekey=/dev/stdin
kubectl apply --server-side --field-manager=kustomize-controller \
  -f clusters/<site>/<cluster>/flux-system/gotk-sync.yaml
flux get kustomizations --namespace=flux-system
```

The Secret is needed as soon as the cluster has encrypted files; without it
the Kustomizations that hold such files keep retrying and nothing else is
affected.
`gotk-sync.yaml` is the whole bootstrap: the repository, and the Kustomization
that pulls the directory of the cluster, which lists Flux itself and one
Kustomization per component. Flux applies under the same field manager, so
the first apply is never a conflict later.

## Adding a cluster

1. Create `clusters/<site>/<cluster>/` after the pattern of `site-m117/prx-01`,
   and `infrastructure/<component>/overlays/<site>/<cluster>/` for every
   component it uses. `flux install --export` writes the component manifests.
2. Add a rule for the cluster to `.sops.yaml` with a recipient of its own, and
   generate its identity with `age-keygen`. No identity is shared between
   clusters.
3. Install the node and bootstrap Flux as above.
