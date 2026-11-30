# reuben-ssg/.github: the reuben-ssg organization profile and brand files.

# The repo was created in the GitHub app before this context managed it, so
# the first apply adopts it instead of trying to create it.
import {
  to = module.repo_reuben_dotgithub.github_repository.this
  id = ".github"
}

module "repo_reuben_dotgithub" {
  source = "./modules/github-repo"

  providers = {
    github = github.reuben
  }

  name            = ".github"
  bypass_actor_id = tonumber(data.github_user.personal_self.id)

  settings = merge(local.repo_defaults, {
    description = "The reuben-ssg organization profile and brand files"
    topics      = []

    # No CI workflows, so no checks to require.
  })
}
