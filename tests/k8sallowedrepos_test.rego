package k8sallowedrepos_test

import data.k8sallowedrepos

params := {"repos": ["openpolicyagent/"]}

test_allowed_repo if {
	count(k8sallowedrepos.violation) == 0 with input as {
		"review": {"object": {"spec": {"containers": [{"name": "opa", "image": "openpolicyagent/opa:1.0.0"}]}}},
		"parameters": params,
	}
}

test_disallowed_repo_denied if {
	count(k8sallowedrepos.violation) == 1 with input as {
		"review": {"object": {"spec": {"containers": [{"name": "nginx", "image": "nginx"}]}}},
		"parameters": params,
	}
}

test_disallowed_init_and_ephemeral_containers_denied if {
	count(k8sallowedrepos.violation) == 2 with input as {
		"review": {"object": {"spec": {
			"containers": [{"name": "opa", "image": "openpolicyagent/opa:1.0.0"}],
			"initContainers": [{"name": "init", "image": "busybox"}],
			"ephemeralContainers": [{"name": "debug", "image": "busybox"}],
		}}},
		"parameters": params,
	}
}
