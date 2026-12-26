class_name StorageId
extends RefCounted
## The ids data is known by in files: lower-case letters, digits and underscores, so an id is
## safe as the name of a file and can name no other folder.

## The longest id.
const MAX_LENGTH: int = 64

const _PATTERN: String = "^[a-z0-9_]+\\z"

static var _format: RegEx = RegEx.create_from_string(_PATTERN)


## Whether [param text] can be an id.
static func is_valid(text: String) -> bool:
	return text.length() <= MAX_LENGTH and _format.search(text) != null
