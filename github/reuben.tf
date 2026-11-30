# Owner-scoped (not per-repo) resources for the reuben-ssg organization.
#
# The reuben-ssg repos (repo_reuben_*.tf) share the personal repos' audited
# per-user bypass, data.github_user.personal_self in personal.tf: the same
# person owns both.

# Every workflow token in the org starts read-only, and no workflow can
# approve a pull request. A job that needs more asks for it in its own
# `permissions:` block, as the bench workflow's publish job and Reuben's
# release workflow already do, so an untrusted pull request can't borrow a
# write-scoped GITHUB_TOKEN. reuben-ssg is the org most likely to take outside
# contributions, which is the case the design doc gives for this setting.
resource "github_actions_organization_workflow_permissions" "reuben" {
  provider = github.reuben

  organization_slug                = var.github_owner_reuben
  default_workflow_permissions     = "read"
  can_approve_pull_request_reviews = false
}
