///|
/// The same drawing in one colour, each part keeping how opaque it was: how an
/// icon takes the colour of the text around it. Pictures are left alone, and so
/// are bytes that are no batch.
pub fn draw_batch_recolor(
  bytes : Bytes,
  r : Double,
  g : Double,
  b : Double,
  a~ : Double = 1.0,
) -> Bytes {
  guard draw_batch_decode(bytes) is Some(cmds) else { return bytes }
  let paint = fn(old : CanvasPaint) -> CanvasPaint {
    match old {
      Solid(_, _, _, alpha) => Solid(r, g, b, alpha * a)
      LinearGradient(x0, y0, x1, y1, stops) =>
        LinearGradient(
          x0,
          y0,
          x1,
          y1,
          stops.map(fn(stop) { { ..stop, r, g, b, a: stop.a * a, } }),
        )
    }
  }
  let out = DrawBatchBuilder::new()
  for cmd in cmds {
    out.push_cmd(
      match cmd {
        FillRect(x, y, w, h, _, _, _, o) => FillRect(x, y, w, h, r, g, b, o * a)
        StrokeRect(x, y, w, h, s, _, _, _, o) =>
          StrokeRect(x, y, w, h, s, r, g, b, o * a)
        FillRoundRect(x, y, w, h, rx, ry, _, _, _, o) =>
          FillRoundRect(x, y, w, h, rx, ry, r, g, b, o * a)
        StrokeRoundRect(x, y, w, h, rx, ry, s, _, _, _, o) =>
          StrokeRoundRect(x, y, w, h, rx, ry, s, r, g, b, o * a)
        DrawLine(x0, y0, x1, y1, s, _, _, _, o) =>
          DrawLine(x0, y0, x1, y1, s, r, g, b, o * a)
        FillCircle(x, y, radius, _, _, _, o) =>
          FillCircle(x, y, radius, r, g, b, o * a)
        StrokeCircle(x, y, radius, s, _, _, _, o) =>
          StrokeCircle(x, y, radius, s, r, g, b, o * a)
        DrawArc(x, y, radius, from, to, s, _, _, _, o, stroke, ccw) =>
          DrawArc(x, y, radius, from, to, s, r, g, b, o * a, stroke, ccw)
        DrawText(text, x, y, size, weight, align, _, _, _, o, italic~) =>
          DrawText(text, x, y, size, weight, align, r, g, b, o * a, italic~)
        FillPath(verbs, rule, p) => FillPath(verbs, rule, paint(p))
        StrokePath(verbs, style, p) => StrokePath(verbs, style, paint(p))
        FillBand(x, w, lo, hi, p) => FillBand(x, w, lo, hi, paint(p))
        _ => cmd
      },
    )
  }
  out.to_bytes()
}
