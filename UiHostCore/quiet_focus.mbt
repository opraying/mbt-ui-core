///|
/// Reserved `HostEvent::Custom` name of `HostEvent::quiet_focus()`.
let quiet_focus_event : String = "__focus_quiet"

///|
/// A node got the keyboard without the user using keys (it was pressed, or
/// focused by the app after a press): `focus:` styles apply, `focus-visible:`
/// ones do not, as in a browser. Listeners get an ordinary `focus`. A host that
/// cannot tell sends `Focus(true)`, which shows. `Focus(true)` for the node that
/// already has it makes it show, once keys are used.
pub fn HostEvent::quiet_focus() -> HostEvent {
  Custom(quiet_focus_event, [])
}

///|
pub fn HostEvent::is_quiet_focus(self : HostEvent) -> Bool {
  self is Custom(name, _) && name == quiet_focus_event
}
