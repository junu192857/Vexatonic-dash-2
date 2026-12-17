extends Resource
class_name PlayerSection

# 최초 저장 형식의 기본값은 계속 1로 둔다. 변환 성공 후에만 버전을 올린다.
@export_storage var schema_version: int = 1


func prepare() -> Error:
	return OK if schema_version == 1 else ERR_UNAVAILABLE
