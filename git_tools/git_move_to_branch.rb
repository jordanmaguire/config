#!/usr/bin/env ruby

require "open3"

require_relative "lib/branch_parser"

# Brings a branch back from its linked worktree: removes the worktree, then checks the branch out in
# the main worktree. A script can't change its parent shell's directory, so the `gmtb` shell
# function passes a file in GMTB_CD_FILE for us to write the destination to, and does the cd itself.
# That matters when it's run from inside the worktree being removed.

requested_branch_name = ARGV.first || abort("Usage: gmtb <branch>")

# Forget worktrees whose directories have been deleted by hand, otherwise git still considers their
# branches checked out and won't check them out anywhere else
system("git", "worktree", "prune")

branches = BranchParser.new(`git branch --format="#{BranchParser::FORMAT}"`).branches
branch = branches.find { _1.name == requested_branch_name } || abort("No branch named #{ requested_branch_name }")

# The main worktree is always listed first
main_worktree_path = `git worktree list --porcelain`.lines.first.delete_prefix("worktree ").strip
# Land in the same subdirectory we're in now (e.g. app/), if the main worktree has it
subdirectory = `git rev-parse --show-prefix`.strip
# We might be standing in the worktree we're about to remove
Dir.chdir(main_worktree_path)

def change_directory_to(main_worktree_path, subdirectory, message)
  destination = File.expand_path(subdirectory, main_worktree_path)
  destination = main_worktree_path unless Dir.exist?(destination)

  if ENV["GMTB_CD_FILE"]
    File.write(ENV["GMTB_CD_FILE"], destination)
  else
    puts message
    puts
    puts "  cd #{ destination }"
  end
end

if branch.worktree_path && File.expand_path(branch.worktree_path) == File.expand_path(main_worktree_path)
  puts "#{ branch.name } is already checked out in the main worktree"
  change_directory_to(main_worktree_path, subdirectory, "#{ branch.name } is in the main worktree:")
  exit
end

# Check before removing anything, so a refused checkout doesn't leave the branch with no worktree
unless `git status --porcelain --untracked-files=no`.empty?
  abort("The main worktree has uncommitted changes. Commit or stash them first.")
end

if branch.worktree_path
  # No --force: git refuses to remove a worktree with modified or untracked files, or a locked one.
  # Moving the branch shouldn't throw work away, so that's left for the user to sort out.
  output, status = Open3.capture2e("git", "worktree", "remove", branch.worktree_path)
  abort(output) unless status.success?

  puts "Removed worktree #{ branch.worktree_path }"
else
  puts "#{ branch.name } isn't checked out in a worktree"
end

exit(1) unless system("git", "checkout", branch.name)

change_directory_to(main_worktree_path, subdirectory, "Checked out #{ branch.name } in the main worktree:")
