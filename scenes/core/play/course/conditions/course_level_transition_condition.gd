@abstract class_name CourseLevelTransitionCondition
extends RefCounted
## What the result of a course level must be for a way out of it to be open. Each kind of
## condition extends this; [CourseFormat] knows how each is written. CRS-02.

## Whether [param result] is what this condition asks for.
@abstract func holds_for(result: LevelResult) -> bool
