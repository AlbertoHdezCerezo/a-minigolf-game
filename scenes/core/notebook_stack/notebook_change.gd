class_name NotebookChange
extends Resource
## Every move of the notebooks as the menu goes from one page to another. FRONT-02.

@export var from: StringName
@export var to: StringName
@export var moves: Array[NotebookMove] = []
