///|
test "draw_batch_recolor: one colour, each part as opaque as it was" {
  let batch = @UiCanvas.DrawBatchBuilder::new()
  batch.save()
  batch.fill_rect(0.0, 0.0, 4.0, 4.0, 1.0, 0.0, 0.0, a=0.5)
  batch.stroke_path(
    [MoveTo(0.0, 0.0), LineTo(4.0, 4.0)],
    @UiCanvas.StrokeStyle::new(2.0),
    Solid(0.0, 1.0, 0.0, 1.0),
  )
  batch.restore()
  let blue = @UiCanvas.draw_batch_recolor(
    batch.to_bytes(),
    0.0,
    0.0,
    1.0,
    a=0.5,
  )
  guard @UiCanvas.draw_batch_decode(blue) is Some(cmds) else {
    fail("no batch")
  }
  guard cmds
    is [
      Save,
      FillRect(_, _, 4, _, 0, 0, 1, 0.25),
      StrokePath(verbs, _, paint),
      Restore,
    ] else {
    fail("wrong commands")
  }
  assert_eq(verbs.length(), 2)
  assert_true(paint is Solid(0, 0, 1, 0.5))
  let other = b"not a batch"
  assert_eq(@UiCanvas.draw_batch_recolor(other, 0.0, 0.0, 1.0), other)
}
