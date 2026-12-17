///|
/// Reserved `HostEvent::Custom` name of the native component `setSize`
/// request: a custom view emits it through its `attach` emitter when its
/// intrinsic size changed (video metadata loaded, web content resized, …).
/// `UiHostSession` intercepts it (it never reaches guest listeners), re-runs
/// the view's `measure_leaf` and relayouts. Build it with
/// `HostEvent::intrinsic_size_changed()`.
pub let custom_view_intrinsic_size_changed : String = "__intrinsic_size_changed"

///|
/// The `setSize` request a custom view emits (through the emitter its
/// `HostCustomViewSpec.attach` receives) when `measure_leaf` would now
/// return a different size; see `custom_view_intrinsic_size_changed`.
pub fn HostEvent::intrinsic_size_changed() -> HostEvent {
  Custom(custom_view_intrinsic_size_changed, [])
}

///|
/// Whether `ev` is the reserved `setSize` request
/// (`HostEvent::intrinsic_size_changed()`).
pub fn HostEvent::is_intrinsic_size_changed(self : HostEvent) -> Bool {
  self is Custom(name, _) && name == custom_view_intrinsic_size_changed
}
