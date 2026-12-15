#' Mangled Extremity Severity Score
#'
#' The Mangled Extremity Severity Score (MESS) of Johansen et al. (1990)
#' sums four components: skeletal and soft-tissue injury, limb ischaemia,
#' shock and age. In the derivation study a score of 7 or more predicted
#' amputation (abstract of the original paper).
#'
#' Component points used here:
#'
#' | Component | Points |
#' |---|---|
#' | Skeletal / soft-tissue injury | low energy 1, medium 2, high 3, very high (with contamination or avulsion) 4 |
#' | Limb ischaemia | none 0, pulse reduced or absent but perfusion normal 1, pulseless with paraesthesias and slow capillary refill 2, cool, paralysed and insensate 3; doubled if ischaemia lasts more than 6 hours |
#' | Shock | systolic pressure always above 90 mmHg 0, transient hypotension 1, persistent hypotension 2 |
#' | Age | below 30 years 0, 30-50 years 1, above 50 years 2 |
#'
#' Source note: the full text of the original was not accessible; these
#' points follow the widely used secondary reproductions of the MESS table
#' and should be checked against Johansen et al. (1990) before use.
#'
#' @param skeletal Integer 1-4 or `"low"`, `"medium"`, `"high"`,
#'   `"very_high"`.
#' @param ischaemia Integer 0-3 or `"none"`, `"reduced_pulse"`,
#'   `"pulseless"`, `"cool_insensate"`.
#' @param ischaemia_hours Numeric. Duration of ischaemia in hours; above 6
#'   doubles the ischaemia points. `NA` (default) gives `NA` when there is
#'   ischaemia.
#' @param shock Integer 0-2 or `"normotensive"`, `"transient"`,
#'   `"persistent"`.
#' @param age Numeric. Age in years.
#' @return Integer vector (1 to 14); `NA` where an input is missing.
#' @references Johansen K, Daines M, Howey T, Helfet D, Hansen ST Jr
#'   (1990). Objective criteria accurately predict amputation following
#'   lower extremity trauma. *Journal of Trauma* 30(5):568-573.
#'   \doi{10.1097/00005373-199005000-00007}
#' @export
#' @examples
#' mess(skeletal = "high", ischaemia = "pulseless", ischaemia_hours = c(2, 8),
#'      shock = "transient", age = 45)
mess <- function(skeletal, ischaemia, ischaemia_hours = NA_real_, shock,
                 age) {
  check_metric_inputs(ischaemia_hours = ischaemia_hours, age = age)
  check_nonnegative(ischaemia_hours = ischaemia_hours, age = age)
  sk <- as_points_or_level(skeletal, c(low = 1L, medium = 2L, high = 3L,
                                       very_high = 4L))
  is <- as_points_or_level(ischaemia, c(none = 0L, reduced_pulse = 1L,
                                        pulseless = 2L, cool_insensate = 3L))
  sh <- as_points_or_level(shock, c(normotensive = 0L, transient = 1L,
                                    persistent = 2L))
  a <- recycle_args(list(sk = sk, is = is, h = ischaemia_hours, sh = sh,
                         age = age))
  factor_isch <- ifelse(a$is == 0L, 1L, ifelse(a$h > 6, 2L, 1L))
  p_age <- ifelse(a$age < 30, 0L, ifelse(a$age <= 50, 1L, 2L))
  as.integer(a$sk + a$is * factor_isch + a$sh + p_age)
}

#' Arterial Pressure Index
#'
#' The arterial pressure index (API) of Lynch and Johansen (1991): the
#' Doppler systolic pressure distal to the injury divided by that of an
#' uninjured arm. An API below 0.90 detected arterial injury with a
#' sensitivity of 87 % and a specificity of 97 % against arteriography.
#'
#' @param distal_pressure Numeric. Systolic Doppler pressure distal to the
#'   injury (mmHg).
#' @param reference_pressure Numeric. Systolic Doppler pressure of the
#'   uninjured upper limb (mmHg).
#' @return Numeric vector.
#' @references Lynch K, Johansen K (1991). Can Doppler pressure measurement
#'   replace "exclusion" arteriography in the diagnosis of occult extremity
#'   arterial trauma? *Annals of Surgery* 214(6):737-741.
#'   \doi{10.1097/00000658-199112000-00016}
#'
#'   Fox N, Rajani RR, Bokhari F, et al. (2012). Evaluation and management
#'   of penetrating lower extremity arterial trauma: an Eastern Association
#'   for the Surgery of Trauma practice management guideline. *Journal of
#'   Trauma and Acute Care Surgery* 73(5 Suppl 4):S315-S320.
#'   \doi{10.1097/TA.0b013e31827018e4}
#' @export
#' @examples
#' api <- api_index(distal_pressure = c(120, 95), reference_pressure = 125)
#' api
#' api < 0.90
api_index <- function(distal_pressure, reference_pressure) {
  check_metric_inputs(distal_pressure = distal_pressure,
                      reference_pressure = reference_pressure)
  check_nonnegative(distal_pressure = distal_pressure)
  if (any(reference_pressure <= 0, na.rm = TRUE)) {
    cli::cli_abort("{.arg reference_pressure} must be above 0.",
                   class = "vascimagR_error_input")
  }
  distal_pressure / reference_pressure
}

#' Bowel Injury Prediction Score
#'
#' The Bowel Injury Prediction Score (BIPS) of McNutt et al. (2015): one
#' point each for a white blood cell count of 17.0 x 10^9/L or more,
#' abdominal tenderness, and a CT grade of mesenteric injury of 4 or more.
#' A score of 2 or more was associated with blunt bowel and mesenteric
#' injury needing surgery (odds ratio 19.2).
#'
#' The CT mesenteric injury grade (1-5) is defined in an earlier paper
#' cited by McNutt et al.; its definition was not verified for this
#' package, so grade the CT as that source describes.
#'
#' @param wbc Numeric. White blood cell count (10^9/L, i.e. 10^3/µL).
#' @param tenderness Logical. Abdominal tenderness on examination.
#' @param mesenteric_ct_grade Integer 0-5. CT grade of mesenteric injury.
#' @return Integer vector, 0 to 3.
#' @references McNutt MK, Chinapuvvula NR, Beckmann NM, et al. (2015).
#'   Early surgical intervention for blunt bowel injury: the Bowel Injury
#'   Prediction Score (BIPS). *Journal of Trauma and Acute Care Surgery*
#'   78(1):105-111. \doi{10.1097/TA.0000000000000471}
#' @export
#' @examples
#' bips(wbc = c(12, 18), tenderness = c(TRUE, TRUE),
#'      mesenteric_ct_grade = c(2, 4))
bips <- function(wbc, tenderness, mesenteric_ct_grade) {
  check_metric_inputs(wbc = wbc)
  check_nonnegative(wbc = wbc)
  g <- check_whole_in(mesenteric_ct_grade, 0:5)
  a <- recycle_args(list(wbc = wbc, t = as_flag(tenderness), g = g))
  as.integer((a$wbc >= 17) + a$t + (a$g >= 4L))
}
