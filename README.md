# OPA on Kubernetes: Security policies

Gatekeeper constraint templates and Kubernetes ValidatingAdmissionPolicy equivalents for cluster admission, plus Rego policies for Terraform plans. All Rego uses Rego v1 syntax and needs OPA 1.0 or later.

## Layout

| Path | What it holds |
| --- | --- |
| `constraint-template-*.yaml` | Gatekeeper ConstraintTemplates with Rego v1 code |
| `constraint-instance-*.yaml`, `constraint-allowed-repo.yaml` | Gatekeeper constraints that use the templates |
| `example_*.yaml`, `apps-ns.yaml`, `test-ns.yaml` | Objects to try against the policies |
| `vap/` | ValidatingAdmissionPolicy and binding equivalents of the constraints |
| `policy.rego` | Terraform plan policy for allowed IAM instance profiles |
| `infra-policies/` | Terraform plan policy for mandatory tags |
| `main.tf`, `provider.tf` | Small Terraform example to produce a plan |
| `tests/` | `opa test` unit tests for every policy |
| `Makefile` | Runs the same checks as CI |

## Install Gatekeeper

Rego v1 in ConstraintTemplates needs Gatekeeper 3.19 or later.

```sh
helm repo add gatekeeper https://open-policy-agent.github.io/gatekeeper/charts
helm install gatekeeper/gatekeeper --name-template=gatekeeper --namespace gatekeeper-system --create-namespace

kubectl get all -n gatekeeper-system
```

## Required labels

```sh
kubectl apply -f constraint-template-labels.yaml
kubectl apply -f constraint-instance-ns.yaml

kubectl apply -f example_allowed_ns.yaml
kubectl apply -f example_disallowed_ns.yaml
```

`constraint-instance-pod.yaml` applies the same template to pods and requires an `env` label.

## Privileged containers

```sh
kubectl apply -f constraint-template-priviledged.yaml
kubectl apply -f constraint-instance-priviledge.yaml

kubectl apply -f example_allowed_pod.yaml
kubectl apply -f example_disallowed_pod.yaml
```

## Allowed repos

The constraint only matches pods in the `apps` namespace, so create it first and apply the examples there. `apps-ns.yaml` carries the `team` label, so the required labels policy lets it through.

```sh
kubectl apply -f constraint-template-repos.yaml
kubectl apply -f constraint-allowed-repo.yaml

kubectl apply -f apps-ns.yaml

kubectl apply -n apps -f example_allowed_repo.yaml
kubectl apply -n apps -f example_disallowed_repo.yaml
```

## ValidatingAdmissionPolicy

Kubernetes 1.30 and later can enforce the same rules natively with ValidatingAdmissionPolicy and CEL. The `vap/` folder holds one policy and binding per Gatekeeper constraint, with the same names.

```sh
kubectl apply -f vap/vap-required-labels-ns.yaml
kubectl apply -f vap/vap-privileged.yaml
kubectl apply -f vap/vap-allowed-repo.yaml
```

`vap/vap-required-labels-pod.yaml` is the equivalent of `constraint-instance-pod.yaml`. It requires an `env` label on every pod, so the example pods above are denied while it is applied.

| | Gatekeeper | ValidatingAdmissionPolicy |
| --- | --- | --- |
| Runs in | A webhook deployed in the cluster | The API server itself |
| Language | Rego | CEL |
| Extra components | Gatekeeper controller and audit pods | None |
| Parameters | Typed constraint objects created from the template | Values written into the policy here, or a separate `paramKind` resource |
| Audit of existing objects | Built in | Not included |
| Mutation | Supported | Not supported, it only validates |

The policies in `vap/` write their values directly into the CEL expressions to keep them short. Gatekeeper 3.17 and later can also run CEL in a template through the `K8sNativeValidation` engine and generate the ValidatingAdmissionPolicy for you.

## Terraform example

`policy.rego` reads the plan under `input.tfplan`. `infra-policies/` reads a list of changed resources with their tags. The `jq` commands below build both inputs from the plan JSON. The plan files are not committed, so generate them locally with AWS credentials and a region configured.

```sh
terraform init
terraform plan -out planfile
terraform show -json planfile > plan.json

jq '{tfplan: .}' plan.json > tfplan-input.json
opa eval -f pretty -d policy.rego -i tfplan-input.json data.terraform.deny

jq '{changedResources: [.resource_changes[] | {type, changedAttributes: {tags: (.change.after.tags // {} | map_values({value: .}))}}]}' plan.json > infra-input.json
opa eval -f pretty -d infra-policies -i infra-input.json data.policy.all_policies
```

## Tests

The checks need `opa` 1.x, `yq` 4.x and `kubeconform`. The Makefile copies the Rego out of the constraint templates into `build/gatekeeper/` so that OPA can format check, compile and test it.

```sh
make fmt          # opa fmt
make check        # opa check --strict
make test         # opa test
make kubeconform  # schema validation of all manifests
make              # all of the above
```

The same checks run in GitHub Actions on every pull request.
