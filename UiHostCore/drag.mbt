///|
/// One direction of something that is dragged: an `AnimValue` with edges, places
/// to stop at, and a way on when it is thrown. Knows nothing of views, so own
/// controls, canvases and tests can use it as they are; `draggable` puts it on a
/// view.
pub struct DragAxis {
  /// Where it is.
  value : AnimValue
  priv edges : () -> (Double, Double)
  priv stops : () -> Array[Double]
  priv give : Double
  priv throws : Bool
  priv settle : AnimTransition
  priv mut origin : Double
  priv mut held : Bool
}

///|
/// How far past an edge it can be pulled at most.
const DRAG_GIVE_MOST : Double = 240.0

///|
/// - `edges`: least and greatest value, asked for when needed, so that they may
///   depend on a size; without them it goes anywhere.
/// - `stops`: when let go it goes to the nearest of these.
/// - `give`: how much of a pull past an edge it follows at first, from 0 (a wall)
///   to 1; the further, the less.
/// - `throws`: whether it goes on with the speed it had when let go.
/// - `settle`: how it goes to a stop, or back to an edge.
pub fn DragAxis::new(
  value : AnimValue,
  edges~ : () -> (Double, Double) = fn() {
    (@double.neg_infinity, @double.infinity)
  },
  stops~ : () -> Array[Double] = fn() { [] },
  give~ : Double = 0.35,
  throws~ : Bool = true,
  settle~ : AnimTransition = Spring(
    stiffness=300.0,
    damping=30.0,
    mass=1.0,
    velocity=0.0,
  ),
) -> DragAxis {
  {
    value,
    edges,
    stops,
    give: give.max(0.0).min(1.0),
    throws,
    settle,
    origin: value.peek(),
    held: false,
  }
}

///|
/// Whether it is being dragged.
pub fn DragAxis::is_held(self : DragAxis) -> Bool {
  self.held
}

///|
fn drag_give(over : Double, give : Double) -> Double {
  if give <= 0.0 {
    0.0
  } else {
    DRAG_GIVE_MOST * (1.0 - 1.0 / (over * give / DRAG_GIVE_MOST + 1.0))
  }
}

///|
/// How far it was pulled to be given `shown`.
fn drag_pulled(shown : Double, give : Double) -> Double {
  if give <= 0.0 || shown >= DRAG_GIVE_MOST {
    0.0
  } else {
    DRAG_GIVE_MOST * shown / (give * (DRAG_GIVE_MOST - shown))
  }
}

///|
/// Take hold of it where it is, also in the middle of a movement.
pub fn DragAxis::grab(self : DragAxis) -> Unit {
  self.value.stop()
  self.held = true
  let at = self.value.peek()
  let (low, high) = (self.edges)()
  self.origin = if at < low {
    low - drag_pulled(low - at, self.give)
  } else if at > high {
    high + drag_pulled(at - high, self.give)
  } else {
    at
  }
}

///|
/// Be `way` from where it was taken.
pub fn DragAxis::drag_to(self : DragAxis, way : Double) -> Unit {
  guard self.held else { return }
  let raw = self.origin + way
  let (low, high) = (self.edges)()
  self.value.set(
    if raw < low {
      low - drag_give(low - raw, self.give)
    } else if raw > high {
      high + drag_give(raw - high, self.give)
    } else {
      raw
    },
  )
}

///|
fn DragAxis::go(
  self : DragAxis,
  to : Double,
  speed : Double,
  on_settle : (() -> Unit)?,
) -> Unit {
  if to == self.value.peek() && speed == 0.0 {
    self.value.set(to)
    if on_settle is Some(f) {
      f()
    }
    return
  }
  let settle = match self.settle {
    Spring(stiffness~, damping~, mass~, ..) =>
      AnimTransition::Spring(stiffness~, damping~, mass~, velocity=speed)
    other => other
  }
  self.value.animate(to, settle, on_complete?=on_settle)
}

///|
/// Let go with `speed` in units per second. It goes to the stop nearest to where
/// it would come to rest, on by itself, or back to its edge. Returns where it
/// is going.
pub fn DragAxis::let_go(
  self : DragAxis,
  speed : Double,
  on_settle? : () -> Unit,
) -> Double {
  self.held = false
  let at = self.value.peek()
  let speed = if self.throws { speed } else { 0.0 }
  let (low, high) = (self.edges)()
  let aim = (at + throw_distance(speed)).max(low).min(high)
  match nearest((self.stops)(), aim) {
    Some(stop) => self.go(stop.max(low).min(high), speed, on_settle)
    None =>
      if at < low || at > high || speed == 0.0 {
        self.go(at.max(low).min(high), speed, on_settle)
      } else {
        self.value.decay(
          speed,
          min=low,
          max=high,
          edge=self.settle,
          on_complete?=on_settle,
        )
      }
  }
  self.value.target()
}

///|
/// The drag was taken away: go back to where it began.
pub fn DragAxis::give_up(self : DragAxis) -> Unit {
  guard self.held else { return }
  self.held = false
  let (low, high) = (self.edges)()
  self.go(self.origin.max(low).min(high), 0.0, None)
}

///|
/// Go to `to` the way it settles, within its edges.
pub fn DragAxis::go_to(
  self : DragAxis,
  to : Double,
  on_settle? : () -> Unit,
) -> Unit {
  self.held = false
  let (low, high) = (self.edges)()
  self.go(to.max(low).min(high), 0.0, on_settle)
}

///|
/// A step with the keyboard: to the next stop, or by `step` where there are none.
/// Counts from where it is going, so that quick keys add up. Returns `false` when
/// it is at the end already.
pub fn DragAxis::nudge(
  self : DragAxis,
  forward~ : Bool,
  step~ : Double = 10.0,
  on_settle? : () -> Unit,
) -> Bool {
  let from = self.value.target()
  let (low, high) = (self.edges)()
  let stops = (self.stops)()
  let to = if stops.is_empty() {
    from + (if forward { step } else { -step })
  } else {
    let mut next = from
    let mut found = false
    for stop in stops {
      if (if forward { stop > from } else { stop < from }) &&
        (!found || (stop - from).abs() < (next - from).abs()) {
        next = stop
        found = true
      }
    }
    next
  }
  let to = to.max(low).min(high)
  if to == from {
    return false
  }
  self.go_to(to, on_settle?)
  true
}

///|
/// To the first (`forward=false`) or the last place it can be at. Returns
/// `false` when there is none.
pub fn DragAxis::to_end(
  self : DragAxis,
  forward~ : Bool,
  on_settle? : () -> Unit,
) -> Bool {
  let (low, high) = (self.edges)()
  let mut end = if forward { high } else { low }
  let stops = (self.stops)()
  if !stops.is_empty() {
    end = stops[0]
    for stop in stops {
      if (if forward { stop > end } else { stop < end }) {
        end = stop
      }
    }
  }
  if end.is_inf() {
    return false
  }
  self.go_to(end, on_settle?)
  true
}

///|
fn nearest(places : Array[Double], to : Double) -> Double? {
  let mut best : Double? = None
  for place in places {
    match best {
      Some(b) if (b - to).abs() <= (place - to).abs() => ()
      _ => best = Some(place)
    }
  }
  best
}
