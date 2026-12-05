package policy_test

import data.policy

instance(tags) := {"type": "aws_instance", "changedAttributes": {"tags": tags}}

valid_tags := {"team": {"value": "Digital"}, "service": {"value": "tomcat"}, "env": {"value": "dev"}}

test_all_tags_present_allowed if {
	policy.all_policies with input as {"changedResources": [instance(valid_tags)]}
}

test_env_not_allowed_denied if {
	not policy.all_policies with input as {"changedResources": [instance(object.union(valid_tags, {"env": {"value": "Dev"}}))]}
}

test_missing_team_denied if {
	not policy.all_policies with input as {"changedResources": [instance(object.remove(valid_tags, ["team"]))]}
}

test_blank_service_denied if {
	not policy.all_policies with input as {"changedResources": [instance(object.union(valid_tags, {"service": {"value": " "}}))]}
}

test_one_bad_resource_denies_plan if {
	not policy.all_policies with input as {"changedResources": [
		instance(valid_tags),
		instance(object.remove(valid_tags, ["env"])),
	]}
}

test_missing_resources_denied if {
	not policy.all_policies with input as {}
}
