///|
fn settle(value : @UiHostCore.AnimValue) -> Int32 {
  let mut frames = 0
  while value.is_running() && frames < 1000 {
    ignore(value.step(16.0))
    frames += 1
  }
  frames
}

///|
test "decay: a throw slows down and stops where throw_distance says" {
  let v = @UiHostCore.AnimValue::new(0.0)
  v.decay(1000.0)
  assert_eq(v.target(), 325.0)
  ignore(v.step(16.0))
  let first = v.peek()
  ignore(v.step(16.0))
  assert_true(v.peek() - first < first)
  assert_true(settle(v) < 200)
  assert_eq(v.peek(), 325.0)
}

///|
test "decay: an edge stops a throw and gives way a little" {
  let v = @UiHostCore.AnimValue::new(0.0)
  let mut done = 0
  v.decay(2000.0, min=0.0, max=100.0, on_complete=fn() { done += 1 })
  let mut most = 0.0
  while v.is_running() {
    ignore(v.step(8.0))
    most = most.max(v.peek())
  }
  assert_true(most > 105.0 && most < 180.0)
  assert_eq(v.peek(), 100.0)
  assert_eq(done, 1)
}

///|
test "spring: a long way ends when the rest cannot be seen" {
  let long = @UiHostCore.AnimValue::new(0.0)
  long.spring(300.0)
  let short = @UiHostCore.AnimValue::new(0.0)
  short.spring(1.0)
  let (a, b) = (settle(long), settle(short))
  assert_eq(long.peek(), 300.0)
  // Not twice as many frames for three hundred times the way.
  assert_true(a <= b + 10)
}

///|
test "less motion: at the target from the first frame, over at the same time" {
  let reg = @UiHostCore.AnimRegistry::new()
  reg.set_reduce_motion(true)
  let mut done = 0
  let v = @UiHostCore.AnimValue::new(0.0, registry=reg)
  v.timing(1.0, duration_ms=100.0, on_complete=fn() { done += 1 })
  ignore(reg.advance_ms(16.0))
  assert_eq(v.peek(), 1.0)
  assert_eq(done, 0)
  for _ in 0..<6 {
    ignore(reg.advance_ms(16.0))
  }
  assert_eq(done, 1)
  v.spring(5.0)
  ignore(reg.advance_ms(16.0))
  assert_eq(v.peek(), 5.0)
  let w = @UiHostCore.AnimValue::new(0.0, registry=reg)
  w.decay(1000.0, max=50.0)
  ignore(reg.advance_ms(16.0))
  assert_eq(w.peek(), 50.0)
}

///|
test "drag: follows, gives way past the edge, and is caught without a jump" {
  let v = @UiHostCore.AnimValue::new(0.0)
  let axis = @UiHostCore.DragAxis::new(v, edges=fn() { (0.0, 100.0) })
  axis.grab()
  axis.drag_to(60.0)
  assert_eq(v.peek(), 60.0)
  axis.drag_to(200.0)
  let pulled = v.peek()
  assert_true(pulled > 110.0 && pulled < 140.0)
  axis.drag_to(1.0e9)
  assert_true(v.peek() < 341.0)
  axis.drag_to(200.0)
  assert_eq(axis.let_go(0.0), 100.0)
  ignore(v.step(16.0))
  // Taken again on its way back.
  let at = v.peek()
  assert_true(at > 100.0)
  axis.grab()
  axis.drag_to(0.0)
  assert_true((v.peek() - at).abs() < 1.0e-6)
}

///|
test "drag: a throw goes to the stop it would reach, a slow end to the nearest" {
  let v = @UiHostCore.AnimValue::new(0.0)
  let axis = @UiHostCore.DragAxis::new(v, stops=fn() { [-160.0, 0.0, 160.0] })
  axis.grab()
  axis.drag_to(30.0)
  assert_eq(axis.let_go(0.0), 0.0)
  axis.grab()
  axis.drag_to(30.0)
  assert_eq(axis.let_go(600.0), 160.0)
  ignore(settle(v))
  assert_eq(v.peek(), 160.0)
  axis.grab()
  axis.drag_to(-100.0)
  axis.give_up()
  assert_eq(v.target(), 160.0)
}

///|
test "drag: keys go from stop to stop, or by a step, and stop at the end" {
  let v = @UiHostCore.AnimValue::new(0.0)
  let axis = @UiHostCore.DragAxis::new(v, stops=fn() { [-160.0, 0.0, 160.0] })
  assert_true(axis.nudge(forward=true))
  assert_eq(v.target(), 160.0)
  assert_false(axis.nudge(forward=true))
  assert_true(axis.to_end(forward=false))
  assert_eq(v.target(), -160.0)
  let w = @UiHostCore.AnimValue::new(0.0)
  let free = @UiHostCore.DragAxis::new(w)
  assert_true(free.nudge(forward=true, step=20.0))
  // Before it has arrived: quick keys add up.
  assert_true(free.nudge(forward=true, step=20.0))
  assert_eq(w.target(), 40.0)
  assert_false(free.to_end(forward=true))
}

///|
test "pan: the speed of a throw is that of its last moments, not of one step" {
  let rec = @UiHostCore.PanRecognizer::new(
    config=@UiHostCore.PanConfig::make(threshold=0.0),
  )
  ignore(rec.on_down(0.0, 0.0, 0.0))
  // One point a millisecond, seen in uneven steps of whole points.
  let mut at = 0.0
  for i in 1..<=20 {
    at = (i * 8).to_double()
    ignore(rec.on_move(at, 0.0, at))
  }
  ignore(rec.on_move(at + 3.0, 0.0, at + 1.0))
  guard rec.on_up(at + 3.0, 0.0, at + 1.0) is Some((End, g)) else {
    fail("no end")
  }
  assert_true(g.vx > 0.9 && g.vx < 1.2)
}

///|
test "drag: back is back, from a stop, from between two and by a step" {
  let v = @UiHostCore.AnimValue::new(0.0)
  let axis = @UiHostCore.DragAxis::new(v, stops=fn() { [-160.0, 0.0, 160.0] })
  assert_true(axis.nudge(forward=false))
  assert_eq(v.target(), -160.0)
  assert_false(axis.nudge(forward=false))
  axis.go_to(160.0)
  ignore(settle(v))
  assert_true(axis.nudge(forward=false))
  assert_eq(v.target(), 0.0)
  let w = @UiHostCore.AnimValue::new(50.0)
  let free = @UiHostCore.DragAxis::new(w, edges=fn() { (0.0, 100.0) })
  assert_true(free.nudge(forward=false, step=20.0))
  assert_eq(w.target(), 30.0)
  assert_true(free.nudge(forward=false, step=200.0))
  assert_eq(w.target(), 0.0)
}
