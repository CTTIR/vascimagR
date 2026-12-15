#' Pelvic Haematoma Volume Above the Blackmore Threshold
#'
#' Blackmore et al. (2003) estimated the volume of pelvic haemorrhage on CT
#' after pelvic fracture: a volume above 500 mL carried a relative risk of
#' 4.8 (95 % CI 3.0-7.8) for arterial injury on angiography and of 4.7 for
#' transfusion of 6 units or more. This function flags volumes above the
#' threshold, e.g. from [haematoma_volume()].
#'
#' How the volume was estimated in the original (an ellipsoid formula or
#' planimetry) was not verified; a voxel-count volume from a mask may
#' differ from that estimate. Report the method with the result.
#'
#' @param volume_ml Numeric. Pelvic haematoma volume (mL).
#' @param threshold_ml Numeric. Threshold (mL). Default 500.
#' @return Logical vector: `TRUE` when the volume exceeds the threshold.
#' @references Blackmore CC, Jurkovich GJ, Linnau KF, Cummings P, Hoffer
#'   EK, Rivara FP (2003). Assessment of volume of hemorrhage and outcome
#'   from pelvic fracture. *Archives of Surgery* 138(5):504-508.
#'   \doi{10.1001/archsurg.138.5.504}
#' @seealso [haematoma_volume()]
#' @export
#' @examples
#' pelvic_haematoma_risk(c(120, 500, 650))
pelvic_haematoma_risk <- function(volume_ml, threshold_ml = 500) {
  check_metric_inputs(volume_ml = volume_ml)
  check_nonnegative(volume_ml = volume_ml)
  if (!is.numeric(threshold_ml) || length(threshold_ml) != 1L ||
      !is.finite(threshold_ml) || threshold_ml < 0) {
    cli::cli_abort("{.arg threshold_ml} must be one number >= 0.",
                   class = "vascimagR_error_input")
  }
  volume_ml > threshold_ml
}

#' Dynamics Class of Active Vascular Contrast Extravasation
#'
#' Chomchalerm et al. (2025) grouped active vascular contrast extravasation
#' (AVCE) into slow, moderate and rapid classes by how much it grows from
#' the arterial (AP) to the portal venous phase (PVP), and derived
#' practical cut-offs of the percentage change of 2D measures of the
#' extravasation (Table 2; the perimeter was the best surrogate):
#'
#' | Measure | Slow | Moderate | Rapid |
#' |---|---|---|---|
#' | Perimeter | < 250 % | 250-450 % | > 450 % |
#' | Area | < 800 % | 800-1500 % | > 1500 % |
#' | Minimum length | < 160 % | 160-300 % | > 300 % |
#' | Maximum length | < 20 % | 20-100 % | > 100 % |
#'
#' The percentage change is computed as `(pvp - ap) / ap * 100`; this
#' formula and the measurement on the largest axial extent are assumptions
#' that were not checked against the methods section. The study was
#' single-centre (n = 223) and included traumatic and non-traumatic
#' bleeding.
#' Boundary values belong to the moderate class.
#'
#' @param ap,pvp Numeric. The measure in the arterial and portal venous
#'   phase (any unit, the same for both; `ap` must be above 0).
#' @param measure Character. `"perimeter"` (default), `"area"`,
#'   `"min_length"` or `"max_length"`.
#' @return Tibble with `pct_change` and `class` (ordered factor `slow` <
#'   `moderate` < `rapid`).
#' @references Chomchalerm G, Kaewlai R, Tongsai S, et al. (2025). Rapid,
#'   moderate, or slow bleeding? CT analysis of abdominopelvic active
#'   vascular contrast extravasation classes and mortality outcomes.
#'   *European Radiology* 35(11):6669-6681.
#'   \doi{10.1007/s00330-025-11693-z}
#' @seealso [extravasation_dynamics()]
#' @export
#' @examples
#' avce_class(ap = c(20, 20, 20), pvp = c(60, 90, 120))
#' avce_class(ap = 30, pvp = 400, measure = "area")
avce_class <- function(ap, pvp, measure = c("perimeter", "area", "min_length",
                                            "max_length")) {
  measure <- rlang::arg_match(measure)
  check_metric_inputs(ap = ap, pvp = pvp)
  check_nonnegative(pvp = pvp)
  if (any(ap <= 0, na.rm = TRUE)) {
    cli::cli_abort("{.arg ap} must be above 0.", class = "vascimagR_error_input")
  }
  a <- recycle_args(list(ap = ap, pvp = pvp))
  cut <- switch(measure, perimeter = c(250, 450), area = c(800, 1500),
                min_length = c(160, 300), max_length = c(20, 100))
  pct <- (a$pvp - a$ap) / a$ap * 100
  # round away floating-point noise so that boundary values stay moderate
  pr <- round(pct, 8)
  cls <- ifelse(pr < cut[1], "slow", ifelse(pr > cut[2], "rapid", "moderate"))
  tibble::tibble(pct_change = pct,
                 class = factor(cls, levels = c("slow", "moderate", "rapid"),
                                ordered = TRUE))
}
