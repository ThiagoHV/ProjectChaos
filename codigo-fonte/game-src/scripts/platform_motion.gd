extends RefCounted
## Shared support displacement for live movement and route prediction.
static func carry(position: Vector2,grounded: bool,gravity: float,before: Array,after: Array) -> Vector2:
	if not grounded: return position
	for old: Rect2 in before:
		var surface=old.position.y-12 if gravity>0 else old.end.y+12
		if absf(position.y-surface)>0.1 or position.x<=old.position.x-8 or position.x>=old.end.x+8: continue
		for next: Rect2 in after:
			# These platforms have stable, distinct size/height pairs, even after erasure.
			if next.size==old.size and next.position.y==old.position.y:
				return position+next.position-old.position
	return position
