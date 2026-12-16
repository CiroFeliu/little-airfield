class_name SceneFixtures
extends RefCounted


static func worktree(path: String, branch: String = "feature/x") -> WorktreeModel:
	var item := WorktreeModel.new()
	item.path = path
	item.branch = branch
	item.uncommitted_changes = 0
	return item


static func main_worktree(path: String) -> WorktreeModel:
	var item := worktree(path, "main")
	item.is_main = true
	return item


static func agent(state: AgentModel.State) -> AgentModel:
	var item := AgentModel.new()
	item.name = "claude"
	item.state = state
	return item


static func project(project_name: String, worktrees: Array[WorktreeModel]) -> ProjectModel:
	var item := ProjectModel.new()
	item.id = project_name
	item.name = project_name
	item.repository = "/demo/" + project_name
	item.worktrees = worktrees
	return item


static func airfield(projects: Array[ProjectModel]) -> AirfieldModel:
	var item := AirfieldModel.new()
	item.projects = projects
	return item


static func single(item: WorktreeModel) -> AirfieldModel:
	return airfield([project("alpha", [item] as Array[WorktreeModel])] as Array[ProjectModel])


static func busy(path: String, branch: String = "feature/x", state: AgentModel.State = AgentModel.State.WORKING) -> WorktreeModel:
	var item := worktree(path, branch)
	item.agents = [agent(state)] as Array[AgentModel]
	return item


static func busy_main(path: String) -> WorktreeModel:
	var item := main_worktree(path)
	item.agents = [agent(AgentModel.State.WORKING)] as Array[AgentModel]
	return item
