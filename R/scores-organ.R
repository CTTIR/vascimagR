#' Vascular Component of the AAST 2018 Organ Injury Scale
#'
#' The 2018 update of the American Association for the Surgery of Trauma
#' (AAST) organ injury scale for spleen, liver and kidney (Kozar et al.
#' 2018) grades vascular injuries and active bleeding seen on CT. This
#' function derives the grade that these vascular findings alone give and
#' combines it with a parenchymal grade supplied by the user.
#'
#' Definitions used (imaging criteria; the logic is paraphrased here, the
#' AAST tables are not reproduced). A *vascular injury* is a pseudoaneurysm
#' or arteriovenous fistula: a focal collection of vascular contrast that
#' fades on delayed images. *Active bleeding* is vascular contrast, focal or
#' diffuse, that grows or becomes denser on the delayed phase
#' ([extravasation_dynamics()] separates the two).
#'
#' - Spleen: a vascular injury, or active bleeding confined within the
#'   splenic capsule, gives grade IV; active bleeding extending beyond the
#'   spleen into the peritoneum gives grade V.
#' - Liver: a vascular injury, or active bleeding contained within the liver
#'   parenchyma, gives grade III; active bleeding extending beyond the
#'   parenchyma into the peritoneum gives grade IV.
#' - Kidney: a vascular injury, or active bleeding contained within Gerota's
#'   fascia, gives grade III; active bleeding beyond Gerota's fascia, or an
#'   injury of a segmental renal artery or vein, gives grade IV; a
#'   laceration of the main renal artery or vein or hilar avulsion, or a
#'   devascularised kidney with active bleeding, gives grade V.
#'
#' The parenchymal criteria (haematoma, laceration, devascularisation) and
#' the rules that advance a grade for multiple or bilateral injuries are
#' not derived here: grade them by reading the original publication and
#' pass the result as `parenchymal_grade`. The final grade is the higher of
#' the two components.
#'
#' Source note: the full text of Kozar et al. (2018) was not accessible
#' when this function was written; the definitions follow secondary
#' sources citing it (teaching references and reviews). A correction was
#' published in 2019 whose content was not verified. Check against the
#' original before clinical or research use.
#'
#' @param organ Character. `"spleen"`, `"liver"` or `"kidney"`.
#' @param vascular_injury Logical. Pseudoaneurysm or arteriovenous fistula.
#' @param active_bleeding Logical. Active bleeding.
#' @param bleeding_beyond Logical. The active bleeding extends beyond the
#'   splenic capsule, the liver parenchyma or Gerota's fascia (see
#'   [bleed_containment()]). Only used when there is active bleeding.
#' @param parenchymal_grade Integer 0-5. Grade from the parenchymal
#'   criteria, or `NA` if not graded.
#' @param segmental_vessel_injury Logical. Kidney only: segmental renal
#'   artery or vein injury.
#' @param main_vessel_injury Logical. Kidney only: laceration of the main
#'   renal artery or vein, or hilar avulsion.
#' @param devascularised Logical. Kidney only: devascularised kidney (used
#'   with active bleeding).
#' @return Tibble with `organ`, `vascular_grade` (0 if no vascular
#'   finding), `parenchymal_grade`, `grade` (the higher of both) and
#'   `complete` (`FALSE` when the parenchymal grade is missing, so `grade`
#'   is only the vascular component).
#' @references Kozar RA, Crandall M, Shanmuganathan K, et al. (2018). Organ
#'   injury scaling 2018 update: spleen, liver, and kidney. *Journal of
#'   Trauma and Acute Care Surgery* 85(6):1119-1122.
#'   \doi{10.1097/TA.0000000000002058}. Correction: 87(2):512 (2019),
#'   \doi{10.1097/TA.0000000000002419}.
#' @seealso [wses_class()], [extravasation_dynamics()], [bleed_containment()]
#' @export
#' @examples
#' grade_aast_vascular("spleen", active_bleeding = TRUE,
#'                     bleeding_beyond = c(FALSE, TRUE))
#' grade_aast_vascular(c("liver", "kidney"), vascular_injury = TRUE,
#'                     parenchymal_grade = c(2, 4))
grade_aast_vascular <- function(organ, vascular_injury = FALSE,
                                active_bleeding = FALSE,
                                bleeding_beyond = FALSE,
                                parenchymal_grade = NA_integer_,
                                segmental_vessel_injury = FALSE,
                                main_vessel_injury = FALSE,
                                devascularised = FALSE) {
  organ <- as_level(organ, c("spleen", "liver", "kidney"))
  parenchymal_grade <- check_whole_in(parenchymal_grade, 0:5)
  a <- recycle_args(list(
    organ = organ, vi = as_flag(vascular_injury),
    ab = as_flag(active_bleeding), beyond = as_flag(bleeding_beyond),
    par = parenchymal_grade, seg = as_flag(segmental_vessel_injury),
    main = as_flag(main_vessel_injury), devasc = as_flag(devascularised)
  ))
  kidney_extra <- a$organ %in% c("spleen", "liver") &
    (a$seg %in% TRUE | a$main %in% TRUE | a$devasc %in% TRUE)
  if (any(kidney_extra)) {
    cli::cli_abort(
      "{.arg segmental_vessel_injury}, {.arg main_vessel_injury} and {.arg devascularised} apply to the kidney only.",
      class = "vascimagR_error_input"
    )
  }
  grade <- function(fill) {
    f <- function(x) ifelse(is.na(x), fill, x)
    vi <- f(a$vi)
    ab <- f(a$ab)
    beyond <- ab & f(a$beyond)
    contained <- vi | ab
    g <- ifelse(a$organ == "spleen",
                ifelse(beyond, 5L, ifelse(contained, 4L, 0L)),
         ifelse(a$organ == "liver",
                ifelse(beyond, 4L, ifelse(contained, 3L, 0L)),
                ifelse(f(a$main) | (f(a$devasc) & ab), 5L,
                ifelse(beyond | f(a$seg), 4L,
                ifelse(contained, 3L, 0L)))))
    g
  }
  lo <- grade(FALSE)
  hi <- grade(TRUE)
  vg <- as.integer(ifelse(lo == hi, lo, NA_integer_))
  tibble::tibble(
    organ = a$organ,
    vascular_grade = vg,
    parenchymal_grade = a$par,
    grade = as.integer(ifelse(is.na(a$par), vg, pmax(vg, a$par))),
    complete = !is.na(a$par) & !is.na(vg)
  )
}

#' WSES Classification of Spleen, Liver, Kidney and Pelvic Trauma
#'
#' The World Society of Emergency Surgery (WSES) classes combine the
#' anatomical grade with the haemodynamic status: WSES I minor, II and III
#' moderate, IV severe.
#'
#' - Spleen (Coccolini et al. 2017) and liver (Coccolini et al. 2020): I =
#'   AAST grade I-II, II = AAST III, III = AAST IV-V, in haemodynamically
#'   stable patients; IV = any AAST grade in an unstable patient.
#' - Kidney (Coccolini et al. 2019): I = AAST I-II; II = AAST III or a
#'   segmental vascular injury; III = AAST IV-V or a parenchymal lesion of
#'   any grade with dissection or occlusion of a main vessel; all in stable
#'   patients; IV = unstable, any grade.
#' - Pelvis (Coccolini et al. 2017): I = APC-I or LC-I pattern; II = LC-II,
#'   LC-III, APC-II or APC-III; III = vertical shear (VS) or combined
#'   mechanism (CM); in haemodynamically stable patients (II and III with or
#'   without mechanical instability); IV = haemodynamically unstable, any
#'   pattern. The pelvic class uses the Young-Burgess pattern instead of an
#'   AAST grade.
#'
#' Haemodynamic instability follows the WSES definition, see
#' [wses_instability()]. Transient responders count as unstable.
#'
#' @param organ Character. `"spleen"`, `"liver"`, `"kidney"` or `"pelvis"`.
#' @param aast_grade Integer 1-5 (liver up to 6 is accepted, as in the WSES
#'   table). Not used for the pelvis.
#' @param unstable Logical. Haemodynamically unstable.
#' @param segmental_vascular Logical. Kidney: segmental vascular injury.
#' @param main_vessel_lesion Logical. Kidney: dissection or occlusion of a
#'   main renal vessel.
#' @param pelvic_pattern Character. Pelvis: `"APC-I"`, `"LC-I"`, `"LC-II"`,
#'   `"LC-III"`, `"APC-II"`, `"APC-III"`, `"VS"` or `"CM"`.
#' @return Integer vector, 1 to 4 (WSES I-IV); `NA` where it cannot be
#'   decided.
#' @references Coccolini F, Montori G, Catena F, et al. (2017). Splenic
#'   trauma: WSES classification and guidelines for adult and paediatric
#'   patients. *World Journal of Emergency Surgery* 12:40.
#'   \doi{10.1186/s13017-017-0151-4}
#'
#'   Coccolini F, Coimbra R, Ordonez C, et al. (2020). Liver trauma: WSES
#'   2020 guidelines. *World Journal of Emergency Surgery* 15:24.
#'   \doi{10.1186/s13017-020-00302-7}
#'
#'   Coccolini F, Moore EE, Kluger Y, et al. (2019). Kidney and uro-trauma:
#'   WSES-AAST guidelines. *World Journal of Emergency Surgery* 14:54.
#'   \doi{10.1186/s13017-019-0274-x}
#'
#'   Coccolini F, Stahel PF, Montori G, et al. (2017). Pelvic trauma: WSES
#'   classification and guidelines. *World Journal of Emergency Surgery*
#'   12:5. \doi{10.1186/s13017-017-0117-6}
#' @seealso [wses_instability()], [grade_aast_vascular()]
#' @export
#' @examples
#' wses_class("spleen", aast_grade = 1:5, unstable = FALSE)
#' wses_class("kidney", aast_grade = 2, unstable = FALSE,
#'            segmental_vascular = TRUE)
#' wses_class("pelvis", pelvic_pattern = c("LC-I", "APC-III", "VS"),
#'            unstable = c(FALSE, FALSE, TRUE))
wses_class <- function(organ, aast_grade = NA_integer_, unstable,
                       segmental_vascular = FALSE, main_vessel_lesion = FALSE,
                       pelvic_pattern = NA_character_) {
  organ <- as_level(organ, c("spleen", "liver", "kidney", "pelvis"))
  aast_grade <- check_whole_in(aast_grade, 1:6)
  patterns <- c("apc-i", "lc-i", "lc-ii", "lc-iii", "apc-ii", "apc-iii",
                "vs", "cm")
  pelvic_pattern <- as_level(pelvic_pattern, patterns)
  a <- recycle_args(list(
    organ = organ, g = aast_grade, unstable = as_flag(unstable),
    seg = as_flag(segmental_vascular), main = as_flag(main_vessel_lesion),
    pat = pelvic_pattern
  ))
  if (any(a$g == 6L & a$organ != "liver", na.rm = TRUE)) {
    cli::cli_abort("{.arg aast_grade} 6 is accepted for the liver only.",
                   class = "vascimagR_error_input")
  }
  stable_class <- function(fill) {
    f <- function(x) ifelse(is.na(x), fill, x)
    g <- a$g
    sol <- ifelse(g <= 2L, 1L, ifelse(g == 3L, 2L, 3L))
    kid_lo <- pmax(ifelse(is.na(g), 0L, sol),
                   ifelse(f(a$seg), 2L, 0L), ifelse(f(a$main), 3L, 0L))
    kid <- ifelse(is.na(g) & kid_lo < 3L, NA_integer_, kid_lo)
    pel <- ifelse(a$pat %in% c("apc-i", "lc-i"), 1L,
           ifelse(a$pat %in% c("vs", "cm"), 3L,
           ifelse(is.na(a$pat), NA_integer_, 2L)))
    ifelse(a$organ %in% c("spleen", "liver"), sol,
           ifelse(a$organ == "kidney", kid, pel))
  }
  lo <- stable_class(FALSE)
  hi <- stable_class(TRUE)
  st <- ifelse(!is.na(lo) & !is.na(hi) & lo == hi, lo, NA_integer_)
  as.integer(ifelse(a$unstable %in% TRUE, 4L,
                    ifelse(is.na(a$unstable), NA_integer_, st)))
}

#' Haemodynamic Instability and Shock Index
#'
#' `wses_instability()` applies the definition of haemodynamic instability
#' of the WSES guidelines (footnote of the spleen classification, Coccolini
#' et al. 2017): a patient is unstable with a systolic blood pressure below
#' 90 mmHg and signs of hypoperfusion (skin vasoconstriction, altered
#' consciousness, shortness of breath), or with a systolic pressure of 90
#' mmHg or more that needs bolus infusions, transfusions or vasopressors,
#' and/or a base excess worse than -5 mmol/L, and/or a shock index above 1,
#' and/or a transfusion of at least 4-6 units of packed red blood cells in
#' the first 24 hours. Transient responders count as unstable.
#'
#' The source writes "BE > -5 mmol/L"; this is read as a base excess below
#' -5 mmol/L (a base deficit above 5 mmol/L), the clinically meaningful
#' reading. The transfusion criterion is given as a range (4-6 units);
#' `prbc_threshold` sets the lower limit used (default 4).
#'
#' `shock_index()` is heart rate divided by systolic blood pressure
#' (Allgöwer and Burri 1967).
#'
#' @param sbp Numeric. Systolic blood pressure (mmHg).
#' @param hr Numeric. Heart rate (beats per minute).
#' @param signs_of_hypoperfusion Logical. Skin vasoconstriction, altered
#'   consciousness or shortness of breath.
#' @param needs_bolus_transfusion_vasopressors Logical. Bolus infusions,
#'   transfusions or vasopressors needed to keep the pressure.
#' @param base_excess Numeric. Base excess (mmol/L).
#' @param prbc_units_24h Numeric. Units of packed red blood cells in the
#'   first 24 hours.
#' @param transient_responder Logical. Transient response to fluids.
#' @param prbc_threshold Numeric. Units from which transfusion means
#'   instability. Default 4.
#' @return `wses_instability()`: logical; `TRUE` if any criterion is met,
#'   `FALSE` if none is met and all inputs are known, `NA` otherwise.
#'   `shock_index()`: numeric.
#' @references Coccolini F, Montori G, Catena F, et al. (2017). Splenic
#'   trauma: WSES classification and guidelines for adult and paediatric
#'   patients. *World Journal of Emergency Surgery* 12:40.
#'   \doi{10.1186/s13017-017-0151-4}
#'
#'   Allgöwer M, Burri C (1967). "Schockindex". *Deutsche Medizinische
#'   Wochenschrift* 92(43):1947-1950. \doi{10.1055/s-0028-1106070}
#' @seealso [wses_class()]
#' @export
#' @examples
#' shock_index(hr = c(80, 120), sbp = c(120, 100))
#' wses_instability(sbp = c(85, 110, 120), hr = c(110, 120, 70),
#'                  signs_of_hypoperfusion = c(TRUE, FALSE, FALSE),
#'                  needs_bolus_transfusion_vasopressors = FALSE,
#'                  base_excess = c(-8, -2, 0), prbc_units_24h = 0,
#'                  transient_responder = FALSE)
wses_instability <- function(sbp, hr = NA_real_, signs_of_hypoperfusion = NA,
                             needs_bolus_transfusion_vasopressors = NA,
                             base_excess = NA_real_, prbc_units_24h = NA_real_,
                             transient_responder = NA, prbc_threshold = 4) {
  check_metric_inputs(sbp = sbp, hr = hr, base_excess = base_excess,
                      prbc_units_24h = prbc_units_24h)
  check_nonnegative(sbp = sbp, hr = hr, prbc_units_24h = prbc_units_24h)
  if (!is.numeric(prbc_threshold) || length(prbc_threshold) != 1L ||
      !is.finite(prbc_threshold) || prbc_threshold <= 0) {
    cli::cli_abort("{.arg prbc_threshold} must be one positive number.",
                   class = "vascimagR_error_input")
  }
  a <- recycle_args(list(
    sbp = sbp, hr = hr, signs = as_flag(signs_of_hypoperfusion),
    support = as_flag(needs_bolus_transfusion_vasopressors),
    be = base_excess, prbc = prbc_units_24h,
    transient = as_flag(transient_responder)
  ))
  si <- a$hr / a$sbp
  crit <- cbind(
    a$sbp < 90 & a$signs,
    a$sbp >= 90 & a$support,
    a$be < -5,
    si > 1,
    a$prbc >= prbc_threshold,
    a$transient
  )
  row_any_na(crit)
}

#' @rdname wses_instability
#' @export
shock_index <- function(hr, sbp) {
  check_metric_inputs(hr = hr, sbp = sbp)
  check_nonnegative(hr = hr, sbp = sbp)
  if (any(sbp == 0, na.rm = TRUE)) {
    cli::cli_abort("{.arg sbp} must be above 0.", class = "vascimagR_error_input")
  }
  hr / sbp
}
