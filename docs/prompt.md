# Context
I'm studying how Rails upgrades works. I'm want to upgrade an old app like from Rails 3.2 to Rails 8 so I can see the caveats of upgrading Rails versions too far behind latest.

# References
The `rails-upgrade.md` is our reference and I want to use these skills for upgrading: https://github.com/ombulabs/claude-code_rails-upgrade-skill. Use these skill for incremental each version upgrade.

# The application
Regarding our application, there's none. I want you to create one starting application starting point that begins at Rails 3.2. It can be simple application like a pomodoro timer.

# Project structure
For each version create a separate branch. For example, starting from main branch, it should contain Rails 3.2 version. A new branch for 3.2 -> 4.0, then a new  branch for 4.0 -> 4.1, etc... Until we reach Rails 8.0 version.

For each version write down on a README file the key points for the upgrade.

If any Ruby upgrade need to happen first, do it with the same structure. For example, a new branch for version 2.1.3 -> 2.1.4, then a new branch to 2.1.4 -> 2.1.5, etc... Until we reach the latest Ruby version the Rails version requires. Rails 5 requires Ruby 2.2.2 or newer, Rails 6 requires Ruby 2.5.0 or newer, etc...

Let's start by /grill-me-with-docs and /grill-me for any additional question.
