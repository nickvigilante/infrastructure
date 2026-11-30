# reuben-ssg/docs: the Reuben documentation site, reuben-ssg.dev, built with Reuben.

# The repo was created in the GitHub app before this context managed it, so
# the first apply adopts it instead of trying to create it.
import {
  to = module.repo_reuben_docs.github_repository.this
  id = "docs"
}

module "repo_reuben_docs" {
  source = "./modules/github-repo"

  providers = {
    github = github.reuben
  }

  name            = "docs"
  bypass_actor_id = tonumber(data.github_user.personal_self.id)

  settings = merge(local.repo_defaults, {
    description = "The Reuben documentation site, reuben-ssg.dev, built with Reuben"
    topics      = []

    # The single job in docs' .github/workflows/check.yml, which runs on
    # every pull request.
    required_status_check_contexts = ["check"]
  })
}
