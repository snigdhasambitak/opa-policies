OPA ?= opa
KUBECONFORM ?= kubeconform
TEMPLATES := $(wildcard constraint-template-*.yaml)
REGO := policy.rego infra-policies tests build/gatekeeper
ENGINE := .spec.targets[0].code[] | select(.engine == "Rego") | .source

.PHONY: all extract fmt check test kubeconform clean

all: fmt check test kubeconform

extract:
	mkdir -p build/gatekeeper
	for t in $(TEMPLATES); do \
		n=$$(basename $$t .yaml); \
		yq '$(ENGINE) | .rego | sub("\n$$"; "")' $$t > build/gatekeeper/$$n.rego; \
		libs=$$(yq '$(ENGINE) | .libs // [] | length' $$t); \
		i=0; while [ $$i -lt $$libs ]; do \
			I=$$i yq '$(ENGINE) | .libs[env(I)] | sub("\n$$"; "")' $$t > build/gatekeeper/$$n.lib$$i.rego; \
			i=$$((i + 1)); \
		done; \
	done

fmt: extract
	$(OPA) fmt --list --fail $(REGO)

check: extract
	$(OPA) check --strict $(REGO)

test: extract
	$(OPA) test -v $(REGO)

kubeconform:
	$(KUBECONFORM) -strict -summary -verbose \
		-skip K8sRequiredLabels,K8sAllowedRepos,K8sPSPPrivilegedContainer \
		-schema-location default \
		-schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
		*.yaml vap/*.yaml

clean:
	rm -r build
