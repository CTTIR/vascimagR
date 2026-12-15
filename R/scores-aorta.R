#' Grade a Blunt Thoracic Aortic Injury
#'
#' Grades a blunt thoracic aortic injury (BTAI) on CT angiography with one
#' of four schemes, all derived from the same five findings, so that the
#' measures of [flap_length()] and [contour_abnormality()] can feed any of
#' them. A rupture is free extravasation of contrast, or an external
#' contour abnormality together with a haemothorax.
#'
#' - `"svs"`: the grades of Azizzadeh et al. (2009), adopted by the Society
#'   for Vascular Surgery guideline (Lee et al. 2011): 1 intimal tear, 2
#'   intramural haematoma, 3 pseudoaneurysm, 4 rupture. Any flap length
#'   above 0 counts as an intimal tear; an external contour abnormality
#'   counts as a pseudoaneurysm.
#' - `"harborview2012"`: Starnes et al. (2012), built on the presence of an
#'   external contour abnormality: 1 intimal tear (no contour abnormality,
#'   intimal defect or thrombus shorter than 10 mm in length or width), 2
#'   large intimal flap (no contour abnormality, 10 mm or more), 3
#'   pseudoaneurysm (contour abnormality, contained), 4 rupture (contour
#'   abnormality with free extravasation or haemothorax). An intramural
#'   haematoma without contour abnormality is graded 1, as a minimal aortic
#'   injury in the sense of Gunn et al. (2014); free extravasation alone is
#'   graded 4.
#' - `"harborview2016"`: the simplified scheme of Heneghan et al. (2016):
#'   `"minimal"` (SVS 1-2), `"moderate"` (SVS 3), `"severe"` (SVS 4).
#' - `"vancouver"`: Lamarche et al. (2012): I minimal aortic injury, II
#'   intimal flap longer than 1 cm, III traumatic pseudoaneurysm, IV active
#'   contrast extravasation. Grade I is assigned to a flap of 10 mm or less
#'   or an intramural haematoma without contour abnormality; the exact
#'   wording of grade I in the full text was not verified. A flap of exactly
#'   10 mm is grade II at Harborview and grade I at Vancouver.
#'
#' Flap length is the longest extent of the intimal defect or thrombus in
#' mm, 0 when there is none. The same lesion types are used for
#' blunt abdominal aortic injury, with the zones of Shalhub et al. (2012).
#'
#' @param flap_length_mm Numeric. Length (or width, the larger) of the
#'   intimal flap, defect or thrombus in mm; 0 if none.
#' @param imh Logical. Intramural haematoma.
#' @param external_contour_abnormality Logical. Abnormal external contour of
#'   the aorta (pseudoaneurysm, contained rupture).
#' @param free_extravasation Logical. Free (active) extravasation of
#'   contrast.
#' @param haemothorax Logical. Haemothorax.
#' @param scheme Character. `"svs"` (default), `"harborview2012"`,
#'   `"harborview2016"` or `"vancouver"`.
#' @return For `"svs"`, `"harborview2012"` and `"vancouver"`: integer
#'   vector, 0 (no injury) to 4. For `"harborview2016"`: character,
#'   `"none"`, `"minimal"`, `"moderate"` or `"severe"`. `NA` where a
#'   missing finding could change the grade.
#' @references Azizzadeh A, Keyhani K, Miller CC 3rd, Coogan SM, Safi HJ,
#'   Estrera AL (2009). Blunt traumatic aortic injury: initial experience
#'   with endovascular repair. *Journal of Vascular Surgery*
#'   49(6):1403-1408. \doi{10.1016/j.jvs.2009.02.234}
#'
#'   Lee WA, Matsumura JS, Mitchell RS, et al. (2011). Endovascular repair
#'   of traumatic thoracic aortic injury: clinical practice guidelines of
#'   the Society for Vascular Surgery. *Journal of Vascular Surgery*
#'   53(1):187-192. \doi{10.1016/j.jvs.2010.08.027}
#'
#'   Starnes BW, Lundgren RS, Gunn M, et al. (2012). A new classification
#'   scheme for treating blunt aortic injury. *Journal of Vascular Surgery*
#'   55(1):47-54. \doi{10.1016/j.jvs.2011.07.073}
#'
#'   Heneghan RE, Aarabi S, Quiroga E, Gunn ML, Singh N, Starnes BW (2016).
#'   Call for a new classification system and treatment strategy in blunt
#'   aortic injury. *Journal of Vascular Surgery* 64(1):171-176.
#'   \doi{10.1016/j.jvs.2016.02.047}
#'
#'   Lamarche Y, Berger FH, Nicolaou S, et al. (2012). Vancouver simplified
#'   grading system with computed tomographic angiography for blunt aortic
#'   injury. *Journal of Thoracic and Cardiovascular Surgery*
#'   144(2):347-354. \doi{10.1016/j.jtcvs.2011.10.011}
#'
#'   Gunn ML, Lehnert BE, Lungren RS, et al. (2014). Minimal aortic injury
#'   of the thoracic aorta: imaging appearances and outcome. *Emergency
#'   Radiology* 21(3):227-233. \doi{10.1007/s10140-013-1187-8}
#'
#'   Shalhub S, Starnes BW, Tran NT, et al. (2012). Blunt abdominal aortic
#'   injury. *Journal of Vascular Surgery* 55(5):1277-1285.
#'   \doi{10.1016/j.jvs.2011.10.132}
#' @seealso [btai_crosswalk()], [flap_length()], [contour_abnormality()]
#' @export
#' @examples
#' grade_btai(flap_length_mm = c(0, 6, 10, 14))
#' grade_btai(flap_length_mm = c(0, 6, 10, 14), scheme = "vancouver")
#' grade_btai(external_contour_abnormality = TRUE, haemothorax = c(FALSE, TRUE),
#'            scheme = "harborview2016")
grade_btai <- function(flap_length_mm = 0, imh = FALSE,
                       external_contour_abnormality = FALSE,
                       free_extravasation = FALSE, haemothorax = FALSE,
                       scheme = c("svs", "harborview2012", "harborview2016",
                                  "vancouver")) {
  scheme <- rlang::arg_match(scheme)
  a <- btai_features(flap_length_mm, imh, external_contour_abnormality,
                     free_extravasation, haemothorax)
  grade <- function(fill, flap_fill) {
    f <- function(x) ifelse(is.na(x), fill, x)
    flap <- ifelse(is.na(a$flap), flap_fill, a$flap)
    contour <- f(a$contour)
    ext <- f(a$ext)
    rupture <- ext | (contour & f(a$htx))
    imh <- f(a$imh)
    switch(scheme,
      svs = , harborview2016 = ifelse(rupture, 4L, ifelse(contour, 3L,
              ifelse(imh, 2L, ifelse(flap > 0, 1L, 0L)))),
      harborview2012 = ifelse(rupture, 4L, ifelse(contour, 3L,
              ifelse(flap >= 10, 2L, ifelse(flap > 0 | imh, 1L, 0L)))),
      vancouver = ifelse(ext, 4L, ifelse(contour, 3L,
              ifelse(flap > 10, 2L, ifelse(flap > 0 | imh, 1L, 0L))))
    )
  }
  lo <- grade(FALSE, 0)
  hi <- grade(TRUE, Inf)
  out <- as.integer(ifelse(lo == hi, lo, NA_integer_))
  if (scheme == "harborview2016") {
    out <- c("none", "minimal", "minimal", "moderate", "severe")[out + 1L]
  }
  out
}

#' Cross-Walk Between Aortic Injury Grading Schemes
#'
#' With findings, grades each case in all four schemes of [grade_btai()]
#' side by side. Without arguments, returns a reference table of the
#' typical lesion types and the grade each scheme gives them.
#'
#' @inheritParams grade_btai
#' @return Tibble. With findings: the five findings and the columns `svs`,
#'   `harborview2012`, `harborview2016` and `vancouver`. Without: one row
#'   per lesion type with its defining findings and grades.
#' @inherit grade_btai references
#' @export
#' @examples
#' btai_crosswalk()
#' btai_crosswalk(flap_length_mm = c(5, 12), imh = c(TRUE, FALSE))
btai_crosswalk <- function(flap_length_mm, imh = FALSE,
                           external_contour_abnormality = FALSE,
                           free_extravasation = FALSE, haemothorax = FALSE) {
  if (missing(flap_length_mm) && missing(imh) &&
      missing(external_contour_abnormality) && missing(free_extravasation) &&
      missing(haemothorax)) {
    ref <- tibble::tibble(
      lesion = c("no injury", "intimal tear < 10 mm", "intimal flap 10 mm",
                 "large intimal flap > 10 mm", "intramural haematoma",
                 "pseudoaneurysm", "rupture with haemothorax",
                 "active extravasation"),
      flap_length_mm = c(0, 5, 10, 15, 0, 0, 0, 0),
      imh = c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE),
      external_contour_abnormality = c(rep(FALSE, 5), TRUE, TRUE, TRUE),
      free_extravasation = c(rep(FALSE, 7), TRUE),
      haemothorax = c(rep(FALSE, 6), TRUE, FALSE)
    )
    grades <- btai_crosswalk(ref$flap_length_mm, ref$imh,
                             ref$external_contour_abnormality,
                             ref$free_extravasation, ref$haemothorax)
    return(dplyr::bind_cols(ref["lesion"], grades))
  }
  a <- btai_features(flap_length_mm, imh, external_contour_abnormality,
                     free_extravasation, haemothorax)
  args <- list(flap_length_mm = a$flap, imh = a$imh,
               external_contour_abnormality = a$contour,
               free_extravasation = a$ext, haemothorax = a$htx)
  tibble::tibble(
    flap_length_mm = a$flap, imh = a$imh,
    external_contour_abnormality = a$contour,
    free_extravasation = a$ext, haemothorax = a$htx,
    svs = do.call(grade_btai, c(args, scheme = "svs")),
    harborview2012 = do.call(grade_btai, c(args, scheme = "harborview2012")),
    harborview2016 = do.call(grade_btai, c(args, scheme = "harborview2016")),
    vancouver = do.call(grade_btai, c(args, scheme = "vancouver"))
  )
}

btai_features <- function(flap_length_mm, imh, external_contour_abnormality,
                          free_extravasation, haemothorax,
                          call = rlang::caller_env()) {
  check_metric_inputs(flap_length_mm = flap_length_mm, call = call)
  check_nonnegative(flap_length_mm = flap_length_mm, call = call)
  recycle_args(list(
    flap = as.numeric(flap_length_mm),
    imh = as_flag(imh, arg = "imh", call = call),
    contour = as_flag(external_contour_abnormality,
                      arg = "external_contour_abnormality", call = call),
    ext = as_flag(free_extravasation, arg = "free_extravasation", call = call),
    htx = as_flag(haemothorax, arg = "haemothorax", call = call)
  ))
}
