package policy

default all_policies := false

import input as params

all_policies if {
	#loop for each resource
	every resource in params.changedResources {
		checkPoliciesForResource(resource)
	}
}

checkPoliciesForResource(resource) if {
	checkTags(resource)
}
