# reuben-ssg/reuben: the Reuben static site generator.

# The repo was created in the GitHub app before this context managed it, so
# the first apply adopts it instead of trying to create it.
import {
  to = module.repo_reuben_reuben.github_repository.this
  id = "reuben"
}

# The `main` ruleset was created by hand before this context managed it, so
# adopt it rather than create a second one (GitHub rejects duplicate names).
# It required ci-ok with strict status checks; both are kept below. Its
# bypass was the repository admin role; the module's audited per-user bypass
# replaces it, as on every other managed repo.
import {
  to = module.repo_reuben_reuben.github_repository_ruleset.main[0]
  id = "reuben:26667089"
}

module "repo_reuben_reuben" {
  source = "./modules/github-repo"

  providers = {
    github = github.reuben
  }

  name            = "reuben"
  bypass_actor_id = tonumber(data.github_user.personal_self.id)

  settings = merge(local.repo_defaults, {
    description = "The tastiest static site generator available. Chips and pickle included."
    topics      = []

    # ci-ok in .github/workflows/ci.yml waits on every other CI job, so it
    # is the one check to require. Strict, as the hand-made ruleset had it.
    required_status_check_contexts = ["ci-ok"]
    required_status_checks_strict  = true
  })
}
