///|
/// Runnable demo: a small closed traverse, checked end to end.
/// Run with `moon run cmd/main`.
fn main {
  println("surveykit demo: closed traverse check")
  // Observed azimuth of one leg, as written in a field book.
  match @lib.parse_dms("123 27 36") {
    Some(az) => println("parsed azimuth 123 27 36 = " + @lib.format_dms(az))
    None => println("parse failed")
  }
  let legs = [(0.0, 100.0), (90.0, 100.0), (180.0, 100.0), (270.0, 99.0)]
  let (dx, dy, error, total, denom) = @lib.traverse_closure(legs)
  println(
    "sum dx = " + dx.to_string() + " m, sum dy = " + dy.to_string() + " m",
  )
  println(
    "closure error = " +
    error.to_string() +
    " m over " +
    total.to_string() +
    " m (relative precision about 1:" +
    denom.to_int().to_string() +
    ")",
  )
  let (x, y) = @lib.forward(1000.0, 2000.0, 45.0, 141.421356)
  println(
    "forward from (1000, 2000) az 45d dist 141.421356 -> (" +
    x.to_string() +
    ", " +
    y.to_string() +
    ")",
  )
  let square = [(0.0, 0.0), (100.0, 0.0), (100.0, 100.0), (0.0, 100.0)]
  println(
    "100m x 100m parcel area = " +
    @lib.polygon_area(square).to_string() +
    " m^2",
  )
}
