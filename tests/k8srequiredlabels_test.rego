package k8srequiredlabels_test

import data.k8srequiredlabels

params := {"labels": [{"key": "team"}]}

test_namespace_with_team_label_allowed if {
	count(k8srequiredlabels.violation) == 0 with input as {
		"review": {"object": {"metadata": {"name": "apps", "labels": {"team": "syseng"}}}},
		"parameters": params,
	}
}

test_namespace_without_team_label_denied if {
	count(k8srequiredlabels.violation) == 1 with input as {
		"review": {"object": {"metadata": {"name": "apps"}}},
		"parameters": params,
	}
}

test_custom_message_used if {
	some v in k8srequiredlabels.violation with input as {
		"review": {"object": {"metadata": {"name": "apps"}}},
		"parameters": {"message": "team label required", "labels": [{"key": "team"}]},
	}
	v.msg == "team label required"
}

test_label_matching_regex_allowed if {
	count(k8srequiredlabels.violation) == 0 with input as {
		"review": {"object": {"metadata": {"labels": {"env": "dev"}}}},
		"parameters": {"labels": [{"key": "env", "allowedRegex": "^(dev|stg|prd)$"}]},
	}
}

test_label_not_matching_regex_denied if {
	count(k8srequiredlabels.violation) == 1 with input as {
		"review": {"object": {"metadata": {"labels": {"env": "test"}}}},
		"parameters": {"labels": [{"key": "env", "allowedRegex": "^(dev|stg|prd)$"}]},
	}
}
