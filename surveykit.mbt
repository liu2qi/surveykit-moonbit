///|
/// surveykit: surveying angle and coordinate calculations in pure MoonBit.
///
/// Real problem: in field surveying practice (total station / traverse work),
/// the same handful of conversions is repeated by hand and in spreadsheets:
/// degrees-minutes-seconds (DMS) <-> decimal degrees, azimuth from coordinate
/// differences, forward intersection from azimuth + distance, traverse
/// closure error, trigonometric height difference and polygon area.
/// A sign or quadrant mistake silently ruins a whole traverse. This library
/// pins those calculations down with validated inputs and tests, with no
/// dependencies, so it runs anywhere MoonBit runs (wasm / js / native).

///|
pub const PI : Double = 3.141592653589793

///|
fn abs_d(x : Double) -> Double {
  if x < 0.0 {
    -x
  } else {
    x
  }
}

///|
/// Square root by Newton iteration with range scaling. Negative input -> 0.
pub fn sqrt_d(x : Double) -> Double {
  if x <= 0.0 {
    return 0.0
  }
  let mut scale = 1.0
  let mut v = x
  while v > 4.0 {
    v = v / 4.0
    scale = scale * 2.0
  }
  while v < 0.25 {
    v = v * 4.0
    scale = scale / 2.0
  }
  let mut guess = (v + 1.0) / 2.0
  let mut i = 0
  while i < 40 {
    guess = (guess + v / guess) / 2.0
    i += 1
  }
  guess * scale
}

///|
/// Normalize an angle in degrees into [0, 360).
pub fn normalize_deg(deg : Double) -> Double {
  let mut d = deg
  while d >= 360.0 {
    d -= 360.0
  }
  while d < 0.0 {
    d += 360.0
  }
  // Guard against 359.9999999 style residue from repeated subtraction.
  if d >= 360.0 {
    0.0
  } else {
    d
  }
}

///|
pub fn deg_to_rad(deg : Double) -> Double {
  deg * PI / 180.0
}

///|
pub fn rad_to_deg(rad : Double) -> Double {
  rad * 180.0 / PI
}

///|
fn sin_rad(x : Double) -> Double {
  // Range-reduce to [-PI, PI], then Taylor series.
  let mut r = x
  while r > PI {
    r -= 2.0 * PI
  }
  while r < -PI {
    r += 2.0 * PI
  }
  let mut term = r
  let mut sum = r
  let mut n = 1
  while n <= 12 {
    term = -term * r * r / ((2 * n).to_double() * (2 * n + 1).to_double())
    sum += term
    n += 1
  }
  sum
}

///|
fn cos_rad(x : Double) -> Double {
  sin_rad(x + PI / 2.0)
}

///|
pub fn sin_deg(deg : Double) -> Double {
  sin_rad(deg_to_rad(normalize_deg(deg)))
}

///|
pub fn cos_deg(deg : Double) -> Double {
  cos_rad(deg_to_rad(normalize_deg(deg)))
}

///|
pub fn tan_deg(deg : Double) -> Double {
  let c = cos_deg(deg)
  if abs_d(c) < 1.0e-12 {
    0.0
  } else {
    sin_deg(deg) / c
  }
}

///|
fn atan_rad(x : Double) -> Double {
  if x == 0.0 {
    return 0.0
  }
  let sign = if x < 0.0 { -1.0 } else { 1.0 }
  let mut v = abs_d(x)
  let mut flip = false
  if v > 1.0 {
    v = 1.0 / v
    flip = true
  }
  // atan(v) = 2 * atan(v / (1 + sqrt(1 + v^2))); apply 6 times.
  let mut factor = 1.0
  let mut i = 0
  while i < 6 {
    v = v / (1.0 + sqrt_d(1.0 + v * v))
    factor = factor * 2.0
    i += 1
  }
  let mut term = v
  let mut sum = v
  let mut n = 1
  while n <= 10 {
    term = -term * v * v
    sum += term / (2 * n + 1).to_double()
    n += 1
  }
  let base = factor * sum
  let result = if flip { PI / 2.0 - base } else { base }
  sign * result
}

///|
/// atan2 in degrees, mathematical convention (from +x axis, CCW), (-180, 180].
pub fn atan2_deg(y : Double, x : Double) -> Double {
  if x > 0.0 {
    rad_to_deg(atan_rad(y / x))
  } else if x < 0.0 {
    if y >= 0.0 {
      rad_to_deg(atan_rad(y / x)) + 180.0
    } else {
      rad_to_deg(atan_rad(y / x)) - 180.0
    }
  } else if y > 0.0 {
    90.0
  } else if y < 0.0 {
    -90.0
  } else {
    0.0
  }
}

///|
/// DMS -> decimal degrees. Minutes/seconds must be in [0, 60).
/// The sign is taken from degrees; for angles between -1 and 0 degrees pass
/// degrees = 0 and use `dms_to_deg_signed` instead.
pub fn dms_to_deg(
  degrees : Int32,
  minutes : Int32,
  seconds : Double,
) -> Double? {
  if minutes < 0 || minutes >= 60 || seconds < 0.0 || seconds >= 60.0 {
    return None
  }
  let sign = if degrees < 0 { -1.0 } else { 1.0 }
  let d = abs_d(degrees.to_double())
  Some(sign * (d + minutes.to_double() / 60.0 + seconds / 3600.0))
}

///|
/// DMS with explicit sign, for values like -0°30'00".
pub fn dms_to_deg_signed(
  negative : Bool,
  degrees : Int32,
  minutes : Int32,
  seconds : Double,
) -> Double? {
  if degrees < 0 {
    return None
  }
  match dms_to_deg(degrees, minutes, seconds) {
    Some(v) => Some(if negative { -v } else { v })
    None => None
  }
}

///|
/// Decimal degrees -> (degrees, minutes, seconds), sign on degrees.
/// Seconds are rounded to 0.01" with carry into minutes/degrees.
pub fn deg_to_dms(deg : Double) -> (Int32, Int32, Double) {
  let sign = if deg < 0.0 { -1 } else { 1 }
  let a = abs_d(deg)
  let mut d = a.to_int()
  let rem_min = (a - d.to_double()) * 60.0
  let mut m = rem_min.to_int()
  let mut s = (rem_min - m.to_double()) * 60.0
  s = (s * 100.0 + 0.5).to_int().to_double() / 100.0
  if s >= 60.0 {
    s -= 60.0
    m += 1
  }
  if m >= 60 {
    m -= 60
    d += 1
  }
  (sign * d, m, s)
}

///|
fn pad2(n : Int32) -> String {
  if n < 10 {
    "0" + n.to_string()
  } else {
    n.to_string()
  }
}

///|
fn format_seconds(s : Double) -> String {
  let whole = s.to_int()
  let frac = ((s - whole.to_double()) * 100.0 + 0.5).to_int()
  if frac >= 100 {
    pad2(whole + 1) + ".00"
  } else {
    pad2(whole) + "." + pad2(frac)
  }
}

///|
/// Format decimal degrees as e.g. 123°27'36.00" (ASCII: 123d27'36.00").
/// ASCII marker is used so the output is safe in any terminal/log file.
pub fn format_dms(deg : Double) -> String {
  let (d, m, s) = deg_to_dms(deg)
  d.to_string() + "d" + pad2(m) + "'" + format_seconds(s) + "\""
}

///|
fn is_digit(c : Char) -> Bool {
  c >= '0' && c <= '9'
}

///|
/// Parse an angle written as "123 27 36.5", "123:27:36.5", "-0 30 0",
/// "123d27'36.5\"" or a plain decimal "123.46". Returns None on bad input
/// (including minutes/seconds >= 60, which is a classic field-book typo).
pub fn parse_dms(text : String) -> Double? {
  let nums : Array[Double] = []
  let mut negative = false
  let mut current = 0.0
  let mut frac_scale = 0.0
  let mut in_number = false
  let mut seen_digit = false
  for c in text {
    if c == '-' && nums.length() == 0 && !in_number {
      negative = true
    } else if is_digit(c) {
      seen_digit = true
      in_number = true
      let digit = (c.to_int() - 48).to_double()
      if frac_scale == 0.0 {
        current = current * 10.0 + digit
      } else {
        current = current + digit * frac_scale
        frac_scale = frac_scale / 10.0
      }
    } else if c == '.' && in_number && frac_scale == 0.0 {
      frac_scale = 0.1
    } else if in_number {
      nums.push(current)
      current = 0.0
      frac_scale = 0.0
      in_number = false
    }
  }
  if in_number {
    nums.push(current)
  }
  if !seen_digit || nums.length() == 0 || nums.length() > 3 {
    return None
  }
  if nums.length() == 1 {
    return Some(if negative { -nums[0] } else { nums[0] })
  }
  let minutes = nums[1]
  let seconds = if nums.length() == 3 { nums[2] } else { 0.0 }
  if minutes >= 60.0 || seconds >= 60.0 {
    return None
  }
  // Minutes must be whole when seconds are present.
  if nums.length() == 3 && minutes != minutes.to_int().to_double() {
    return None
  }
  let value = nums[0] + minutes / 60.0 + seconds / 3600.0
  Some(if negative { -value } else { value })
}

///|
/// Azimuth (surveying convention: clockwise from north, [0, 360)) of the
/// line from point A to point B. Coordinates: x = east, y = north.
pub fn azimuth_deg(
  ax : Double,
  ay : Double,
  bx : Double,
  by : Double,
) -> Double {
  let dx = bx - ax
  let dy = by - ay
  normalize_deg(atan2_deg(dx, dy))
}

///|
pub fn back_azimuth_deg(azimuth : Double) -> Double {
  normalize_deg(azimuth + 180.0)
}

///|
/// Smallest signed difference a - b in degrees, in (-180, 180].
/// Used to compare observed vs. computed azimuths.
pub fn angle_diff_deg(a : Double, b : Double) -> Double {
  let d = normalize_deg(a - b)
  if d > 180.0 {
    d - 360.0
  } else {
    d
  }
}

///|
pub fn distance(ax : Double, ay : Double, bx : Double, by : Double) -> Double {
  let dx = bx - ax
  let dy = by - ay
  sqrt_d(dx * dx + dy * dy)
}

///|
/// Forward computation: from (x, y) along azimuth for `dist` metres.
pub fn forward(
  x : Double,
  y : Double,
  azimuth : Double,
  dist : Double,
) -> (Double, Double) {
  (x + dist * sin_deg(azimuth), y + dist * cos_deg(azimuth))
}

///|
/// Horizontal distance from slope distance and vertical angle (degrees,
/// positive = uphill). 
pub fn horizontal_distance(slope : Double, vertical_deg : Double) -> Double {
  slope * cos_deg(vertical_deg)
}

///|
/// Trigonometric height difference: horizontal distance * tan(vertical angle)
/// + instrument height - target height.
pub fn height_difference(
  horizontal : Double,
  vertical_deg : Double,
  instrument_height : Double,
  target_height : Double,
) -> Double {
  horizontal * tan_deg(vertical_deg) + instrument_height - target_height
}

///|
/// Traverse closure. Legs are (azimuth_deg, distance). Returns
/// (sum_dx, sum_dy, closure_error, total_length, relative_denominator)
/// where relative precision is 1 : relative_denominator (0 if perfect).
pub fn traverse_closure(
  legs : Array[(Double, Double)],
) -> (Double, Double, Double, Double, Double) {
  let mut sum_dx = 0.0
  let mut sum_dy = 0.0
  let mut total = 0.0
  for leg in legs {
    let (az, dist) = leg
    sum_dx += dist * sin_deg(az)
    sum_dy += dist * cos_deg(az)
    total += abs_d(dist)
  }
  let error = sqrt_d(sum_dx * sum_dx + sum_dy * sum_dy)
  let denominator = if error < 1.0e-9 { 0.0 } else { total / error }
  (sum_dx, sum_dy, error, total, denominator)
}

///|
/// Polygon area by the shoelace formula. Points are (x=east, y=north),
/// in order, without repeating the first point. Returns absolute area.
pub fn polygon_area(points : Array[(Double, Double)]) -> Double {
  let n = points.length()
  if n < 3 {
    return 0.0
  }
  let mut sum = 0.0
  let mut i = 0
  while i < n {
    let (x1, y1) = points[i]
    let (x2, y2) = points[(i + 1) % n]
    sum += x1 * y2 - x2 * y1
    i += 1
  }
  abs_d(sum) / 2.0
}

///|
/// Interior-angle sum check for a closed polygon with n sides, in degrees:
/// observed sum minus theoretical (n - 2) * 180. Positive = excess.
pub fn angle_sum_misclosure(observed_sum_deg : Double, sides : Int32) -> Double {
  observed_sum_deg - (sides - 2).to_double() * 180.0
}
