///|
fn approx(a : Double, b : Double, eps : Double) -> Bool {
  let d = a - b
  (if d < 0.0 { -d } else { d }) < eps
}

///|
test "sqrt" {
  assert_eq(approx(sqrt_d(2.0), 1.41421356237, 1.0e-9), true)
  assert_eq(approx(sqrt_d(10000.0), 100.0, 1.0e-9), true)
  assert_eq(sqrt_d(0.0), 0.0)
}

///|
test "normalize and trig" {
  assert_eq(normalize_deg(370.0), 10.0)
  assert_eq(normalize_deg(-10.0), 350.0)
  assert_eq(approx(sin_deg(30.0), 0.5, 1.0e-9), true)
  assert_eq(approx(cos_deg(60.0), 0.5, 1.0e-9), true)
  assert_eq(approx(tan_deg(45.0), 1.0, 1.0e-9), true)
  assert_eq(approx(sin_deg(123.456), 0.8343, 1.0e-3), true)
}

///|
test "dms conversion" {
  match dms_to_deg(123, 27, 36.0) {
    Some(v) => assert_eq(approx(v, 123.46, 1.0e-9), true)
    None => assert_eq(1, 0)
  }
  assert_eq(dms_to_deg(10, 60, 0.0), None)
  assert_eq(dms_to_deg(10, 0, 60.0), None)
  match dms_to_deg_signed(true, 0, 30, 0.0) {
    Some(v) => assert_eq(v, -0.5)
    None => assert_eq(1, 0)
  }
  let (d, m, s) = deg_to_dms(123.46)
  assert_eq(d, 123)
  assert_eq(m, 27)
  assert_eq(approx(s, 36.0, 1.0e-9), true)
  // carry: 59.999" rounds up into the next minute
  let (d2, m2, s2) = deg_to_dms(10.9999999)
  assert_eq(d2, 11)
  assert_eq(m2, 0)
  assert_eq(approx(s2, 0.0, 1.0e-9), true)
  assert_eq(format_dms(123.46), "123d27'36.00\"")
}

///|
test "parse dms" {
  match parse_dms("123 27 36") {
    Some(v) => assert_eq(approx(v, 123.46, 1.0e-9), true)
    None => assert_eq(1, 0)
  }
  match parse_dms("-0:30:00") {
    Some(v) => assert_eq(v, -0.5)
    None => assert_eq(1, 0)
  }
  match parse_dms("45.5") {
    Some(v) => assert_eq(v, 45.5)
    None => assert_eq(1, 0)
  }
  assert_eq(parse_dms("10 75 00"), None)
  assert_eq(parse_dms("abc"), None)
  assert_eq(parse_dms("1 2 3 4"), None)
}

///|
test "azimuth quadrants" {
  assert_eq(approx(azimuth_deg(0.0, 0.0, 0.0, 10.0), 0.0, 1.0e-9), true)
  assert_eq(approx(azimuth_deg(0.0, 0.0, 10.0, 0.0), 90.0, 1.0e-9), true)
  assert_eq(approx(azimuth_deg(0.0, 0.0, 0.0, -10.0), 180.0, 1.0e-9), true)
  assert_eq(approx(azimuth_deg(0.0, 0.0, -10.0, 0.0), 270.0, 1.0e-9), true)
  assert_eq(approx(azimuth_deg(0.0, 0.0, 10.0, 10.0), 45.0, 1.0e-9), true)
  assert_eq(approx(azimuth_deg(0.0, 0.0, -10.0, -10.0), 225.0, 1.0e-9), true)
  assert_eq(back_azimuth_deg(45.0), 225.0)
  assert_eq(angle_diff_deg(10.0, 350.0), 20.0)
  assert_eq(angle_diff_deg(350.0, 10.0), -20.0)
}

///|
test "forward and inverse round trip" {
  let (x, y) = forward(1000.0, 2000.0, 123.46, 250.0)
  assert_eq(approx(distance(1000.0, 2000.0, x, y), 250.0, 1.0e-6), true)
  assert_eq(approx(azimuth_deg(1000.0, 2000.0, x, y), 123.46, 1.0e-6), true)
}

///|
test "traverse closure" {
  // Perfect square traverse: 100 m each side.
  let legs = [(0.0, 100.0), (90.0, 100.0), (180.0, 100.0), (270.0, 100.0)]
  let (_, _, error, total, _) = traverse_closure(legs)
  assert_eq(error < 1.0e-6, true)
  assert_eq(total, 400.0)
  // Last leg 1 m short: closure error 1 m over 399 m -> about 1:399.
  let legs2 = [(0.0, 100.0), (90.0, 100.0), (180.0, 100.0), (270.0, 99.0)]
  let (_, _, error2, _, denom) = traverse_closure(legs2)
  assert_eq(approx(error2, 1.0, 1.0e-6), true)
  assert_eq(approx(denom, 399.0, 1.0e-3), true)
}

///|
test "area and heights" {
  let square = [(0.0, 0.0), (100.0, 0.0), (100.0, 100.0), (0.0, 100.0)]
  assert_eq(polygon_area(square), 10000.0)
  assert_eq(polygon_area([(0.0, 0.0), (1.0, 1.0)]), 0.0)
  assert_eq(approx(horizontal_distance(100.0, 60.0), 50.0, 1.0e-6), true)
  assert_eq(
    approx(height_difference(100.0, 45.0, 1.5, 1.5), 100.0, 1.0e-6),
    true,
  )
  assert_eq(approx(angle_sum_misclosure(540.01, 5), 0.01, 1.0e-9), true)
}
