extends Resource
class_name MatchConfig
## Data-only rules configuration for an offline match.

@export_range(1, 10, 1) var wicket_limit: int = 2

func is_valid() -> bool:
	return wicket_limit >= 1 and wicket_limit <= 10
