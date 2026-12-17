extends RefCounted
class_name PlayerData

const PARTS := [&"profile", &"settings", &"records", &"progress"]

var profile := PlayerProfile.new()
var settings := PlayerSettings.new()
var records := PlayerRecords.new()
var progress := PlayerProgress.new()
