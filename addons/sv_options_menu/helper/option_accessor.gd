class_name OptionAccessor
extends Node
## A [Node] that controls access to an option in SV Options.
##
## `OptionsAccessor` listens for and emits changes to a configured option as a
## signal, and also can be used to change that option. It is a kind of two-way
## sync.

## Path of option to link to. See [GameOptions].
@export var option_path := ""

## Set to `true` if the option specified by [member option_path] is found on
## cloud options instead of local options.
@export var cloud := false

var _has_last_checked_value := false
var _last_checked_value: Variant

## Emitted when the linked option is changed, or a [GameOptions] on [OptionProvider]
## is switched out such that the option has a new value.
##
## Note that this may be emitted on SV Options start if you instantiate OptionAccessor
## before then, because starting SV Options sets GameOptions on OptionProvider.
signal option_modified(new_value: Variant)


var _local_options: GameOptions:
	set(value):
		var old := _local_options
		if old != null:
			if old.option_modified.is_connected(_on_local_options_option_modified):
				old.option_modified.disconnect(_on_local_options_option_modified)
		_local_options = value
		if value != null:
			if not value.option_modified.is_connected(_on_local_options_option_modified):
				value.option_modified.connect(_on_local_options_option_modified)
	get:
		return _local_options
var _cloud_options: GameOptions:
	set(value):
		var old := _cloud_options
		if old != null:
			if old.option_modified.is_connected(_on_cloud_options_option_modified):
				old.option_modified.disconnect(_on_cloud_options_option_modified)
		_cloud_options = value
		if value != null:
			if not value.option_modified.is_connected(_on_cloud_options_option_modified):
				value.option_modified.connect(_on_cloud_options_option_modified)
	get:
		return _cloud_options


# Override
func _ready() -> void:
	OptionsProvider.local_options_changed.connect(_on_options_provider_local_options_changed)
	OptionsProvider.cloud_options_changed.connect(_on_options_provider_cloud_options_changed)
	OptionsProvider.default_options_changed.connect(_on_options_provider_default_options_changed)
	
	_local_options = OptionsProvider.get_local_options()
	_cloud_options = OptionsProvider.get_cloud_options()
	
	var options = _cloud_options if cloud else _local_options
	if option_exists():
		_has_last_checked_value = true
		_last_checked_value = get_value()


# Override
func _exit_tree() -> void:
	if OptionsProvider.local_options_changed.is_connected(_on_options_provider_local_options_changed):
		OptionsProvider.local_options_changed.disconnect(_on_options_provider_local_options_changed)
	
	if OptionsProvider.local_options_changed.is_connected(_on_options_provider_cloud_options_changed):
		OptionsProvider.local_options_changed.disconnect(_on_options_provider_cloud_options_changed)
	
	if OptionsProvider.default_options_changed.is_connected(_on_options_provider_default_options_changed):
		OptionsProvider.default_options_changed.disconnect(_on_options_provider_default_options_changed)
	
	# Disconnects signals
	_local_options = null
	_cloud_options = null


## Returns [code]true[/code] if SV Options is started, and [code]false[/code]
## otherwise.
func has_started() -> bool:
	return OptionsLifecycle.has_started()


## Returns [code]true[/code] if the tracked option has a value set. This uses
## the return value of [method GameOptions.has_option].
##
## Will also return [code]false[/code] if there are no [GameOptions] at all
## because SV Options hasn't fully started yet.
func option_exists() -> bool:
	var options = _cloud_options if cloud else _local_options
	if options == null:
		return false
	
	return options.has_option(option_path)


## Sets the linked option to the given value.
func set_value(value: Variant) -> void:
	var options = _cloud_options if cloud else _local_options
	if options == null:
		push_error("OptionAccessor cannot set option because options resource is null.")
		return
	
	options.set_option(option_path, value)


## Gets the current value of the linked option.
func get_value() -> Variant:
	var options = _cloud_options if cloud else _local_options
	if options == null:
		push_error("OptionAccessor cannot get option because options resource is null. Returning default of null.")
		return null
	
	return options.get_option(option_path)


func _check_value() -> void:
	if not _has_last_checked_value:
		if option_exists():
			_has_last_checked_value = true
			_last_checked_value = get_value()
			option_modified.emit(_last_checked_value)
		return
	
	var new_value = get_value()
	if new_value != _last_checked_value:
		_last_checked_value = new_value
		option_modified.emit(new_value)


# Signal connection
func _on_options_provider_local_options_changed(new_value: GameOptions) -> void:
	_local_options = new_value
	
	_check_value()


# Signal connection
func _on_options_provider_cloud_options_changed(new_value: GameOptions) -> void:
	_cloud_options = new_value
	
	_check_value()


# Signal connection
func _on_options_provider_default_options_changed(_new_value: GameOptions) -> void:
	# If the option is not set on local or cloud options, then it falls back
	# to the default option. Meaning local or cloud options may now give a different
	# value.
	_check_value()


# Signal connection
func _on_local_options_option_modified(path: String, new_value: Variant) -> void:
	if cloud:
		return
	
	if path != option_path:
		return
	
	_has_last_checked_value = true
	_last_checked_value = new_value
	option_modified.emit(new_value)


# Signal connection
func _on_cloud_options_option_modified(path: String, new_value: Variant) -> void:
	if not cloud:
		return
	
	if path != option_path:
		return
	
	_has_last_checked_value = true
	_last_checked_value = new_value
	option_modified.emit(new_value)
