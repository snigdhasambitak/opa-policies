package k8spspprivileged_test

import data.k8spspprivileged

pod(privileged) := {"spec": {"containers": [{
	"name": "nginx",
	"image": "nginx",
	"securityContext": {"privileged": privileged},
}]}}

test_unprivileged_pod_allowed if {
	count(k8spspprivileged.violation) == 0 with input as {"review": {"operation": "CREATE", "object": pod(false)}}
}

test_privileged_pod_denied if {
	count(k8spspprivileged.violation) == 1 with input as {"review": {"operation": "CREATE", "object": pod(true)}}
}

test_privileged_init_container_denied if {
	count(k8spspprivileged.violation) == 1 with input as {"review": {"operation": "CREATE", "object": {"spec": {
		"containers": [{"name": "app", "image": "nginx"}],
		"initContainers": [{"name": "init", "image": "busybox", "securityContext": {"privileged": true}}],
	}}}}
}

test_privileged_pod_update_ignored if {
	count(k8spspprivileged.violation) == 0 with input as {"review": {"operation": "UPDATE", "object": pod(true)}}
}

test_exempt_image_prefix_allowed if {
	count(k8spspprivileged.violation) == 0 with input as {
		"review": {"operation": "CREATE", "object": pod(true)},
		"parameters": {"exemptImages": ["ngi*"]},
	}
}

test_exempt_image_exact_allowed if {
	count(k8spspprivileged.violation) == 0 with input as {
		"review": {"operation": "CREATE", "object": pod(true)},
		"parameters": {"exemptImages": ["nginx"]},
	}
}
