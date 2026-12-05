package terraform_test

import data.terraform

plan(profile) := {"tfplan": {"resource_changes": [{
	"address": "aws_instance.my_web_instance",
	"change": {"after": {"iam_instance_profile": profile}},
}]}}

test_allowed_iam_profile if {
	count(terraform.deny) == 0 with input as plan("my_iam_profile")
}

test_allowed_iam_profile_by_name if {
	count(terraform.deny) == 0 with input as plan([{"name": "my_iam_profile_2"}])
}

test_unknown_iam_profile_denied if {
	count(terraform.deny) == 1 with input as plan("admin")
}

test_missing_iam_profile_denied if {
	count(terraform.deny) == 1 with input as plan(null)
}
