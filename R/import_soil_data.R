#' Importer et valider les donnees pedologiques de terrain
#'
#' @description
#' Lit un fichier de donnees de sol au format CSV ou Excel, valide les colonnes
#' requises (longitude, latitude, variables pedologiques), gere les valeurs
#' manquantes et cree un objet spatial `sf` avec geometrie POINT.
#'
#' Les variables pedologiques typiquement attendues sont :
#' - `pH` : pH du sol (mesure eau, ratio 1:2.5)
#' - `MO` : teneur en matiere organique (%)
#' - `texture` : classe texturale simplifiee
#'
#' @param fichier Chemin vers le fichier d'entree (CSV ou Excel `.xlsx`/`.xls`).
#' @param col_lon Nom de la colonne longitude. Par defaut : `"longitude"`.
#' @param col_lat Nom de la colonne latitude. Par defaut : `"latitude"`.
#' @param crs Code EPSG du systeme de coordonnees. Par defaut : `4326` (WGS 84).
#' @param seuil_na Proportion maximale de valeurs manquantes autorisees par
#'   colonne (0-1). Les colonnes depassant ce seuil sont supprimees.
#'   Par defaut : `0.5`.
#' @param verbose Logique ; si `TRUE`, affiche un resume apres import.
#'   Par defaut : `TRUE`.
#'
#' @return Une liste avec deux elements :
#'   \describe{
#'     \item{`spatial`}{Objet `sf` avec geometrie POINT et toutes les
#'       variables pedologiques.}
#'     \item{`donnees`}{`data.frame` nettoye (memes donnees, sans geometrie).}
#'   }
#'
#' @examples
#' # Utiliser le fichier CSV inclus dans le package
#' fichier_csv <- system.file("extdata", "sol_exemple.csv", package = "soilML")
#' resultat <- import_soil_data(fichier_csv)
#' head(resultat$donnees)
#' nrow(resultat$donnees)
#'
#' @export
import_soil_data <- function(fichier,
                             col_lon   = "longitude",
                             col_lat   = "latitude",
                             crs       = 4326,
                             seuil_na  = 0.5,
                             verbose   = TRUE) {

  # ---- 1. Verifier que le fichier existe ------------------------------------
  if (!file.exists(fichier)) {
    stop(sprintf("Fichier introuvable : %s", fichier))
  }

  # ---- 2. Lire selon le format ----------------------------------------------
  ext <- tolower(tools::file_ext(fichier))

  if (ext == "csv") {
    df <- as.data.frame(readr::read_csv(fichier, show_col_types = FALSE))
  } else if (ext %in% c("xlsx", "xls")) {
    df <- as.data.frame(readxl::read_excel(fichier))
  } else {
    stop(paste("Format non supporte :", ext,
               "- Veuillez fournir un fichier CSV ou Excel."))
  }

  # ---- 3. Verifier colonnes coordonnees ------------------------------------
  if (!col_lon %in% names(df)) {
    stop(sprintf("Colonne longitude '%s' absente. Colonnes disponibles : %s",
                 col_lon, paste(names(df), collapse = ", ")))
  }
  if (!col_lat %in% names(df)) {
    stop(sprintf("Colonne latitude '%s' absente. Colonnes disponibles : %s",
                 col_lat, paste(names(df), collapse = ", ")))
  }

  # ---- 4. Supprimer lignes sans coordonnees --------------------------------
  n_avant <- nrow(df)
  df <- df[!is.na(df[[col_lon]]) & !is.na(df[[col_lat]]), ]
  n_sup_coords <- n_avant - nrow(df)

  # ---- 5. Supprimer colonnes avec trop de NA --------------------------------
  fractions_na <- colMeans(is.na(df))
  mauvaises_cols <- names(fractions_na[fractions_na > seuil_na])
  mauvaises_cols <- setdiff(mauvaises_cols, c(col_lon, col_lat))

  if (length(mauvaises_cols) > 0 && verbose) {
    message(sprintf(
      "  Colonnes supprimees (> %.0f%% NA) : %s",
      seuil_na * 100, paste(mauvaises_cols, collapse = ", ")
    ))
    df <- df[, !names(df) %in% mauvaises_cols]
  }

  # ---- 6. Convertir variables numeriques ------------------------------------
  vars_sol <- c("pH", "ph", "MO", "mo", "matiere_organique",
                "argile", "limon", "sable", "altitude")
  for (v in intersect(vars_sol, names(df))) {
    if (!is.numeric(df[[v]])) {
      df[[v]] <- suppressWarnings(as.numeric(df[[v]]))
    }
  }

  # ---- 7. Creer objet spatial sf -------------------------------------------
  if (requireNamespace("sf", quietly = TRUE)) {
    objet_sf <- sf::st_as_sf(
      df,
      coords = c(col_lon, col_lat),
      crs    = crs,
      remove = FALSE
    )
  } else {
    message("  Package 'sf' non disponible — objet spatial non cree.")
    objet_sf <- df
  }

  # ---- 8. Resume -----------------------------------------------------------
  if (verbose) {
    message("=== soilML :: import_soil_data() ===")
    message(sprintf("  Fichier      : %s", basename(fichier)))
    message(sprintf("  Format       : %s", toupper(ext)))
    message(sprintf("  Observations : %d  (supprimees coords manquantes : %d)",
                    nrow(df), n_sup_coords))
    message(sprintf("  Variables    : %s", paste(names(df), collapse = ", ")))
    vars_detectees <- intersect(c("pH", "MO", "texture"), names(df))
    if (length(vars_detectees) > 0) {
      message(sprintf("  Vars sol     : %s", paste(vars_detectees, collapse = ", ")))
    }
    message(sprintf("  CRS          : EPSG:%d", crs))
  }

  list(spatial = objet_sf, donnees = df)
}
