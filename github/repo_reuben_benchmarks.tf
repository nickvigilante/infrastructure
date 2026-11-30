# reuben-ssg/benchmarks: Reuben's build time, memory and page weight against
# other static site generators.

# The repo was created in the GitHub app before this context managed it, so
# the first apply adopts it instead of trying to create it.
import {
  to = module.repo_reuben_benchmarks.github_repository.this
  id = "benchmarks"
}

module "repo_reuben_benchmarks" {
  source = "./modules/github-repo"

  providers = {
    github = github.reuben
  }

  name            = "benchmarks"
  bypass_actor_id = tonumber(data.github_user.personal_self.id)

  settings = merge(local.repo_defaults, {
    description = "Build time, memory and page weight: Reuben against other static site generators"
    topics      = []

    # No required checks: the bench workflow's pull-request smoke test only
    # runs when scripts/, tools/ or the workflow change, so a required check
    # would never report on any other pull request and would block it.
  })
}

# The bench workflow publishes datasets to the `results` branch, not to main,
# so main keeps the full ruleset above with no exception for a bot. The
# workflow commits through GitHub's API, which signs the commit, so the
# module's all-branches signed-commits ruleset covers `results` too. This
# ruleset keeps the published history append-only: the branch can't be
# deleted or force-pushed, but the workflow can add commits.
resource "github_repository_ruleset" "benchmarks_results" {
  provider = github.reuben

  name        = "results"
  repository  = module.repo_reuben_benchmarks.repo_name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["refs/heads/results"]
      exclude = []
    }
  }

  # Same audited emergency bypass as every managed repo's main ruleset.
  bypass_actors {
    actor_id    = tonumber(data.github_user.personal_self.id)
    actor_type  = "User"
    bypass_mode = "always"
  }

  rules {
    deletion         = true
    non_fast_forward = true
  }
}
