///|
test "intrinsic_size_changed is a reserved Custom event" {
  let ev = @UiHostCore.HostEvent::intrinsic_size_changed()
  assert_true(ev.is_intrinsic_size_changed())
  assert_true(
    ev is Custom(name, args) &&
    name == @UiHostCore.custom_view_intrinsic_size_changed &&
    args.is_empty(),
  )
  assert_false(
    @UiHostCore.HostEvent::Custom("size_changed", []).is_intrinsic_size_changed(),
  )
  assert_false(@UiHostCore.HostEvent::Press.is_intrinsic_size_changed())
}
