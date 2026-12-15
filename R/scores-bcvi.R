#' Denver (Biffl) Grade of Blunt Cerebrovascular Injury
#'
#' Grades an injury of the carotid or vertebral artery on the Denver grading
#' scale of Biffl et al. (1999), with the wording of the scale as printed in
#' Table 2 of Burlew et al. (2012):
#'
#' - **I**: irregularity of the vessel wall, or a dissection or intramural
#'   haematoma with less than 25 % luminal narrowing;
#' - **II**: intraluminal thrombus or a raised intimal flap, or a dissection
#'   or intramural haematoma with 25 % or more luminal narrowing;
#' - **III**: pseudoaneurysm;
#' - **IV**: occlusion;
#' - **V**: transection (the 1999 original adds free extravasation; that
#'   text was not checked for this package).
#'
#' The highest applicable grade is returned, so several lesions of one
#' vessel give the grade of the worst one (grade each vessel separately).
#' A wall irregularity with 25 % or more narrowing is graded II, as the
#' narrowing criterion of grade II applies to any intimal lesion here. A
#' dissection or intramural haematoma with unknown narrowing and no
#' feature of a higher grade gives `NA`; an irregularity alone gives I.
#'
#' The scale does not say how the narrowing is measured (diameter or area,
#' which reference segment). [stenosis_percent()] offers a NASCET-like
#' diameter ratio, a local reference and an area ratio; report the method
#' with the grade. The 2002 follow-up of Biffl et al. labels the grades in
#' short form without the 25 % threshold.
#'
#' @param irregularity Logical. Irregularity of the vessel wall.
#' @param dissection Logical. Dissection or intramural haematoma.
#' @param narrowing_pct Numeric. Luminal narrowing in percent (0-100) caused
#'   by the dissection, haematoma or irregularity.
#' @param thrombus Logical. Intraluminal thrombus.
#' @param flap Logical. Raised intimal flap.
#' @param pseudoaneurysm Logical. Pseudoaneurysm.
#' @param occlusion Logical. Vessel occlusion.
#' @param transection Logical. Vessel transection.
#' @return Integer vector, 0 (no injury feature) to 5 (grade V); `NA`
#'   where the grade cannot be decided.
#' @references Biffl WL, Moore EE, Offner PJ, Brega KE, Franciose RJ,
#'   Burch JM (1999). Blunt carotid arterial injuries: implications of a new
#'   grading scale. *Journal of Trauma* 47(5):845-853.
#'   \doi{10.1097/00005373-199911000-00004}
#'
#'   Biffl WL, Ray CE Jr, Moore EE, et al. (2002). Treatment-related
#'   outcomes from blunt cerebrovascular injuries: importance of routine
#'   follow-up arteriography. *Annals of Surgery* 235(5):699-707.
#'   \doi{10.1097/00000658-200205000-00012}
#'
#'   Burlew CC, Biffl WL, Moore EE, Barnett CC, Johnson JL, Bensard DD
#'   (2012). Blunt cerebrovascular injuries: redefining screening criteria
#'   in the era of noninvasive diagnosis. *Journal of Trauma and Acute Care
#'   Surgery* 72(2):330-335. \doi{10.1097/TA.0b013e31823de8a0}
#' @seealso [stenosis_percent()], [bcvi_screen()]
#' @export
#' @examples
#' grade_biffl(dissection = TRUE, narrowing_pct = c(10, 25, 60))
#' grade_biffl(pseudoaneurysm = TRUE, flap = TRUE)
#' grade_biffl(occlusion = c(FALSE, TRUE))
grade_biffl <- function(irregularity = FALSE, dissection = FALSE,
                        narrowing_pct = NA_real_, thrombus = FALSE,
                        flap = FALSE, pseudoaneurysm = FALSE,
                        occlusion = FALSE, transection = FALSE) {
  check_metric_inputs(narrowing_pct = narrowing_pct)
  if (any(narrowing_pct < 0 | narrowing_pct > 100, na.rm = TRUE)) {
    cli::cli_abort("{.arg narrowing_pct} must lie between 0 and 100.",
                   class = "vascimagR_error_input")
  }
  a <- recycle_args(list(
    irregularity = as_flag(irregularity), dissection = as_flag(dissection),
    narrowing_pct = narrowing_pct, thrombus = as_flag(thrombus),
    flap = as_flag(flap), pseudoaneurysm = as_flag(pseudoaneurysm),
    occlusion = as_flag(occlusion), transection = as_flag(transection)
  ))
  grade <- function(fill, narrow_fill) {
    f <- function(x) ifelse(is.na(x), fill, x)
    diss <- f(a$dissection)
    irr <- f(a$irregularity)
    nar <- ifelse(is.na(a$narrowing_pct), narrow_fill, a$narrowing_pct)
    nar[!diss] <- ifelse(is.na(a$narrowing_pct[!diss]), 0, a$narrowing_pct[!diss])
    ifelse(f(a$transection), 5L,
    ifelse(f(a$occlusion), 4L,
    ifelse(f(a$pseudoaneurysm), 3L,
    ifelse(f(a$thrombus) | f(a$flap) | ((irr | diss) & nar >= 25), 2L,
    ifelse(irr | diss, 1L, 0L)))))
  }
  lo <- grade(FALSE, 0)
  hi <- grade(TRUE, 100)
  out <- ifelse(lo == hi, lo, NA_integer_)
  as.integer(out)
}

#' Screening Criteria for Blunt Cerebrovascular Injury
#'
#' `bcvi_criteria()` lists the findings of four sets of screening criteria
#' for blunt cerebrovascular injury (BCVI); `bcvi_screen()` tells for each
#' patient which criteria of one set are met.
#'
#' - `"denver"`: the Denver criteria as printed in Table 1 of Burlew et al.
#'   (2012): signs and symptoms (arterial haemorrhage, cervical bruit,
#'   expanding cervical haematoma, focal neurological deficit, neurological
#'   examination incongruous with the head CT, stroke on secondary CT) and
#'   risk factors with a high-energy mechanism (LeFort II or III fracture;
#'   cervical spine subluxation, fracture extending into the transverse
#'   foramen or fracture of C1-C3; basilar skull fracture involving the
#'   carotid canal; petrous bone fracture; diffuse axonal injury with GCS
#'   below 6; near-hanging with anoxic brain injury).
#' - `"denver_expanded_2012"`: the expanded criteria of Burlew et al.
#'   (2012, algorithm figure), which add mandible fracture; complex skull,
#'   basilar skull or occipital condyle fracture; cervical ligamentous
#'   injury and any vertebral body fracture; clothesline-type injury or
#'   seat-belt abrasion with significant swelling, pain or altered mental
#'   status; traumatic brain injury with thoracic injuries; scalp degloving;
#'   thoracic vascular injury; and blunt cardiac rupture. A cervical bruit
#'   counts in patients younger than 50 years, and the focal deficit
#'   includes Horner syndrome. Basilar skull fractures involving the carotid
#'   canal or the petrous bone are kept as forms of basilar skull fracture.
#' - `"denver_expanded_2016"`: the 2012 set plus upper rib fractures,
#'   added by Geddes et al. (2016). Which ribs count as upper ribs (often
#'   ribs 1-3) was not checked in the full text; code the finding as your
#'   protocol defines it.
#' - `"memphis"`: the criteria of Miller et al. (2002): cervical spine
#'   fracture, LeFort II or III fracture, Horner syndrome, skull base
#'   fracture involving the foramen lacerum, neck soft-tissue injury, and a
#'   neurological abnormality unexplained by intracranial injury.
#'
#' Each criterion is its own column. Code every column that applies: a C2
#' fracture, for example, is both `c1_c3_fracture` and `cspine_fracture`.
#' Institutions use local versions (e.g. limiting mandible fractures to
#' complex ones); compare with the protocol in use.
#'
#' @param data Data frame (or list) with one row per patient and logical
#'   (or 0/1, yes/no) columns named by the `id`s of `bcvi_criteria()`.
#'   Columns that are absent or `NA` count as not recorded. An optional
#'   numeric `age` column (years) restricts the bruit criterion of the
#'   expanded sets to patients younger than 50; without it a bruit counts.
#' @param criteria Character. One set: `"denver"`, `"denver_expanded_2012"`,
#'   `"denver_expanded_2016"` or `"memphis"`.
#' @return `bcvi_criteria()`: tibble with `id`, `type` (`"sign"` or
#'   `"risk factor"`), `description` and one logical column per set.
#'   `bcvi_screen()`: tibble with one row per patient: `criteria`,
#'   `screen_positive` (`TRUE` if any criterion is met, `FALSE` if all are
#'   recorded and none is met, otherwise `NA`), `n_fired`, `fired` (ids of
#'   the criteria met, separated by `"; "`) and `not_recorded` (ids of the
#'   set that are absent or `NA`).
#' @references Burlew CC, Biffl WL, Moore EE, Barnett CC, Johnson JL,
#'   Bensard DD (2012). Blunt cerebrovascular injuries: redefining screening
#'   criteria in the era of noninvasive diagnosis. *Journal of Trauma and
#'   Acute Care Surgery* 72(2):330-335. \doi{10.1097/TA.0b013e31823de8a0}
#'
#'   Geddes AE, Burlew CC, Wagenaar AE, et al. (2016). Expanded screening
#'   criteria for blunt cerebrovascular injury: a bigger impact than
#'   anticipated. *American Journal of Surgery* 212(6):1167-1174.
#'   \doi{10.1016/j.amjsurg.2016.09.016}
#'
#'   Miller PR, Fabian TC, Croce MA, et al. (2002). Prospective screening
#'   for blunt cerebrovascular injuries: analysis of diagnostic modalities
#'   and outcomes. *Annals of Surgery* 236(3):386-395.
#'   \doi{10.1097/01.SLA.0000027174.01008.A0}
#'
#'   Kim DY, Biffl W, Bokhari F, et al. (2020). Evaluation and management of
#'   blunt cerebrovascular injury: a practice management guideline from the
#'   Eastern Association for the Surgery of Trauma. *Journal of Trauma and
#'   Acute Care Surgery* 88(6):875-887. \doi{10.1097/TA.0000000000002668}
#' @seealso [grade_biffl()]
#' @export
#' @examples
#' bcvi_criteria()[, c("id", "denver", "memphis")]
#' pts <- data.frame(mandible_fracture = c(TRUE, FALSE),
#'                   lefort_2_3 = c(FALSE, TRUE),
#'                   cervical_bruit = c(TRUE, FALSE), age = c(62, 30))
#' bcvi_screen(pts, "denver_expanded_2012")
#' bcvi_screen(pts, "memphis")
bcvi_criteria <- function() {
  d <- "denver"
  e <- "denver_expanded_2012"
  f <- "denver_expanded_2016"
  m <- "memphis"
  rows <- list(
    list("arterial_haemorrhage", "sign", "Arterial haemorrhage (expanded: potential arterial haemorrhage from neck, nose or mouth)", c(d, e, f)),
    list("cervical_bruit", "sign", "Cervical bruit (expanded sets: in a patient younger than 50 years)", c(d, e, f)),
    list("expanding_cervical_haematoma", "sign", "Expanding cervical haematoma", c(d, e, f)),
    list("focal_neuro_deficit", "sign", "Focal neurological deficit (expanded: TIA, hemiparesis, vertebrobasilar symptoms, Horner syndrome)", c(d, e, f)),
    list("horner_syndrome", "sign", "Horner syndrome", c(e, f, m)),
    list("neuro_exam_incongruous", "sign", "Neurological deficit incongruous with or unexplained by the head CT / intracranial injury", c(d, e, f, m)),
    list("stroke_on_imaging", "sign", "Stroke on secondary CT (expanded: CT or MRI)", c(d, e, f)),
    list("lefort_2_3", "risk factor", "LeFort II or III (displaced midface) fracture", c(d, e, f, m)),
    list("mandible_fracture", "risk factor", "Mandible fracture", c(e, f)),
    list("cervical_subluxation", "risk factor", "Cervical spine subluxation", c(d, e, f)),
    list("cervical_ligamentous_injury", "risk factor", "Cervical ligamentous injury", c(e, f)),
    list("transverse_foramen_fracture", "risk factor", "Cervical fracture extending into the transverse foramen", c(d, e, f)),
    list("c1_c3_fracture", "risk factor", "Fracture of C1, C2 or C3", c(d, e, f)),
    list("vertebral_body_fracture", "risk factor", "Any (cervical) vertebral body fracture", c(e, f)),
    list("cspine_fracture", "risk factor", "Any cervical spine fracture", m),
    list("basilar_skull_fracture_carotid_canal", "risk factor", "Basilar skull fracture involving the carotid canal", c(d, e, f)),
    list("petrous_fracture", "risk factor", "Petrous bone fracture", c(d, e, f)),
    list("basilar_skull_fracture", "risk factor", "Basilar skull fracture (any)", c(e, f)),
    list("complex_skull_fracture", "risk factor", "Complex skull fracture", c(e, f)),
    list("occipital_condyle_fracture", "risk factor", "Occipital condyle fracture", c(e, f)),
    list("skull_base_fracture_foramen_lacerum", "risk factor", "Skull base fracture involving the foramen lacerum", m),
    list("dai_gcs_lt6", "risk factor", "Diffuse axonal injury (closed head injury consistent with it) with GCS < 6", c(d, e, f)),
    list("near_hanging_anoxic", "risk factor", "Near-hanging with anoxic brain injury", c(d, e, f)),
    list("clothesline_seatbelt", "risk factor", "Clothesline-type injury or seat-belt abrasion with significant swelling, pain or altered mental status", c(e, f)),
    list("tbi_with_thoracic_injury", "risk factor", "Traumatic brain injury with thoracic injuries", c(e, f)),
    list("scalp_degloving", "risk factor", "Scalp degloving", c(e, f)),
    list("thoracic_vascular_injury", "risk factor", "Thoracic vascular injury", c(e, f)),
    list("blunt_cardiac_rupture", "risk factor", "Blunt cardiac rupture", c(e, f)),
    list("upper_rib_fracture", "risk factor", "Upper rib fracture (definition of 'upper' not verified)", f),
    list("neck_soft_tissue_injury", "risk factor", "Neck soft-tissue injury (e.g. seat-belt sign, hanging, haematoma)", m)
  )
  sets <- c(d, e, f, m)
  out <- tibble::tibble(
    id = vapply(rows, `[[`, "", 1),
    type = vapply(rows, `[[`, "", 2),
    description = vapply(rows, `[[`, "", 3)
  )
  for (s in sets) {
    out[[s]] <- vapply(rows, function(r) s %in% r[[4]], logical(1))
  }
  out
}

#' @rdname bcvi_criteria
#' @export
bcvi_screen <- function(data, criteria = c("denver", "denver_expanded_2012",
                                           "denver_expanded_2016", "memphis")) {
  criteria <- rlang::arg_match(criteria)
  if (is.list(data) && !is.data.frame(data)) {
    check_lengths(data)
    data <- as.data.frame(data, stringsAsFactors = FALSE)
  }
  if (!is.data.frame(data)) {
    cli::cli_abort("{.arg data} must be a data frame or a list of columns.",
                   class = "vascimagR_error_input")
  }
  tab <- bcvi_criteria()
  unknown <- setdiff(names(data), c(tab$id, "age"))
  if (length(unknown)) {
    cli::cli_abort(c("{.arg data} has columns that are not BCVI criteria: {.val {unknown}}.",
                     "i" = "See {.fn bcvi_criteria} for the ids."),
                   class = "vascimagR_error_input")
  }
  ids <- tab$id[tab[[criteria]]]
  n <- nrow(data)
  m <- matrix(NA, nrow = n, ncol = length(ids), dimnames = list(NULL, ids))
  for (id in intersect(ids, names(data))) {
    m[, id] <- as_flag(data[[id]], arg = id)
  }
  if ("age" %in% names(data) && "cervical_bruit" %in% ids &&
      criteria != "denver") {
    age <- data$age
    if (!is.numeric(age) && !all(is.na(age))) {
      cli::cli_abort("{.arg age} must be numeric.", class = "vascimagR_error_input")
    }
    old <- !is.na(age) & age >= 50
    m[old & m[, "cervical_bruit"] %in% TRUE, "cervical_bruit"] <- FALSE
  }
  fired <- apply(m, 1, function(r) paste(ids[r %in% TRUE], collapse = "; "))
  n_fired <- as.integer(rowSums(matrix(m %in% TRUE, nrow = n)))
  nrec <- apply(m, 1, function(r) paste(ids[is.na(r)], collapse = "; "))
  tibble::tibble(
    criteria = rep(criteria, n),
    screen_positive = row_any_na(m),
    n_fired = n_fired,
    fired = fired,
    not_recorded = nrec
  )
}
